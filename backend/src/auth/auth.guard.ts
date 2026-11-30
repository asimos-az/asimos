import { type CanActivate, type ExecutionContext, ForbiddenException, Injectable, Logger, UnauthorizedException } from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import { Reflector } from '@nestjs/core';
import type { SupabaseClient } from '@supabase/supabase-js';
import { createRemoteJWKSet, errors as joseErrors, jwtVerify } from 'jose';
import type { Env } from '../config/env.js';
import { InjectSql, type Sql } from '../database/database.module.js';
import { InjectSupabaseAdmin } from '../supabase/supabase.module.js';
import type { AccountStatus, AuthUser, UserRole } from './auth-user.js';
import { ALLOW_INACTIVE, type AuthedRequest, IS_PUBLIC, ROLES } from './decorators.js';

/**
 * Global guard. Verifies the Supabase access token (Authorization: Bearer …),
 * loads the caller's profile from the database, then applies @Public / @Roles / @AllowInactive.
 */
@Injectable()
export class AuthGuard implements CanActivate {
  private readonly logger = new Logger(AuthGuard.name);
  private readonly jwks: ReturnType<typeof createRemoteJWKSet>;
  private readonly issuer: string;

  constructor(
    private readonly reflector: Reflector,
    config: ConfigService<Env, true>,
    @InjectSql() private readonly sql: Sql,
    @InjectSupabaseAdmin() private readonly supabase: SupabaseClient,
  ) {
    const url = config.get('SUPABASE_URL', { infer: true }).replace(/\/$/, '');
    this.issuer = `${url}/auth/v1`;
    this.jwks = createRemoteJWKSet(new URL(`${this.issuer}/.well-known/jwks.json`));
  }

  async canActivate(context: ExecutionContext): Promise<boolean> {
    const targets = [context.getHandler(), context.getClass()];
    const isPublic = this.reflector.getAllAndOverride<boolean>(IS_PUBLIC, targets) ?? false;
    const req = context.switchToHttp().getRequest<AuthedRequest>();

    const token = this.bearer(req);
    if (!token) {
      if (isPublic) return true;
      throw new UnauthorizedException('Sign-in required');
    }

    const identity = await this.verify(token);
    if (!identity) {
      if (isPublic) return true;
      throw new UnauthorizedException('Invalid or expired token');
    }

    const user = await this.loadUser(identity.sub, identity.email);
    if (!user) {
      if (isPublic) return true;
      throw new UnauthorizedException('Account not found');
    }
    req.user = user;
    if (isPublic) return true;

    if (user.status === 'banned' || user.status === 'suspended') {
      throw new ForbiddenException({ message: 'Account is blocked', code: 'ACCOUNT_BLOCKED' });
    }
    const allowInactive = this.reflector.getAllAndOverride<boolean>(ALLOW_INACTIVE, targets) ?? false;
    if (user.status !== 'active' && !allowInactive) {
      throw new ForbiddenException({ message: 'Account is awaiting admin approval', code: 'ACCOUNT_NOT_ACTIVE', status: user.status });
    }

    const roles = this.reflector.getAllAndOverride<UserRole[]>(ROLES, targets);
    if (roles?.length && !roles.includes(user.role)) {
      throw new ForbiddenException('Not allowed for this role');
    }
    return true;
  }

  private bearer(req: AuthedRequest): string | null {
    const header = req.headers.authorization;
    if (!header?.startsWith('Bearer ')) return null;
    const token = header.slice(7).trim();
    return token.length > 0 ? token : null;
  }

  /** Asymmetric-key projects: verify locally via JWKS. Legacy HS256 projects: ask Supabase Auth. */
  private async verify(token: string): Promise<{ sub: string; email: string | null } | null> {
    try {
      const { payload } = await jwtVerify(token, this.jwks, { issuer: this.issuer, audience: 'authenticated' });
      return payload.sub ? { sub: payload.sub, email: typeof payload.email === 'string' ? payload.email : null } : null;
    } catch (error) {
      if (!(error instanceof joseErrors.JWKSNoMatchingKey)) return null;
    }
    const { data, error } = await this.supabase.auth.getUser(token);
    if (error || !data.user) return null;
    return { sub: data.user.id, email: data.user.email ?? null };
  }

  private async loadUser(id: string, email: string | null): Promise<AuthUser | null> {
    try {
      const [row] = await this.sql<{ id: string; role: UserRole; status: AccountStatus }[]>`
        select id, role, status from public.profiles where id = ${id}
      `;
      return row ? { id: row.id, email, role: row.role, status: row.status } : null;
    } catch (error) {
      this.logger.error('Profile lookup failed', { error: String(error) });
      throw error;
    }
  }
}
