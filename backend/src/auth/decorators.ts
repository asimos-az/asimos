import { createParamDecorator, type ExecutionContext, SetMetadata } from '@nestjs/common';
import type { Request } from 'express';
import type { AuthUser, UserRole } from './auth-user.js';

export const IS_PUBLIC = 'auth:public';
export const ROLES = 'auth:roles';
export const ALLOW_INACTIVE = 'auth:allow-inactive';

/** No sign-in needed. A valid token, if sent, is still read (so `@CurrentUser()` may be set). */
export const Public = () => SetMetadata(IS_PUBLIC, true);

/** Only these roles may call the route (403 otherwise). */
export const Roles = (...roles: UserRole[]) => SetMetadata(ROLES, roles);

/**
 * Lets accounts that are not `active` yet (e.g. employer `pending_approval` / `changes_requested`)
 * through — for onboarding and "fix and resubmit" routes. Suspended and banned accounts are still refused.
 */
export const AllowInactive = () => SetMetadata(ALLOW_INACTIVE, true);

export type AuthedRequest = Request & { user?: AuthUser };

export const CurrentUser = createParamDecorator((_: unknown, ctx: ExecutionContext): AuthUser | undefined => {
  return ctx.switchToHttp().getRequest<AuthedRequest>().user;
});
