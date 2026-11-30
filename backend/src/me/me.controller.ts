import { Controller, Get, NotFoundException } from '@nestjs/common';
import { ApiBearerAuth, ApiTags } from '@nestjs/swagger';
import type { AuthUser } from '../auth/auth-user.js';
import { AllowInactive, CurrentUser } from '../auth/decorators.js';
import { InjectSql, type Sql } from '../database/database.module.js';

@ApiTags('me')
@ApiBearerAuth()
@Controller('me')
export class MeController {
  constructor(@InjectSql() private readonly sql: Sql) {}

  /** The signed-in user's profile. Works for employers still awaiting approval, so the app can show their status. */
  @Get()
  @AllowInactive()
  async me(@CurrentUser() user: AuthUser) {
    const [p] = await this.sql<{
      first_name: string | null; last_name: string | null; phone: string | null; avatar_path: string | null;
      status_reason: string | null; business_id: string | null; business_status: string | null;
    }[]>`
      select p.first_name, p.last_name, p.phone, p.avatar_path, p.status_reason,
             b.id as business_id, b.status as business_status
      from public.profiles p
      left join public.businesses b on b.owner_id = p.id
      where p.id = ${user.id}
    `;
    if (!p) throw new NotFoundException('Profile not found');
    return {
      id: user.id,
      email: user.email,
      role: user.role,
      status: user.status,
      statusReason: p.status_reason,
      firstName: p.first_name,
      lastName: p.last_name,
      phone: p.phone,
      avatarPath: p.avatar_path,
      business: p.business_id ? { id: p.business_id, status: p.business_status } : null,
    };
  }
}
