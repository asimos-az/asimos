import { Module } from '@nestjs/common';
import { APP_GUARD } from '@nestjs/core';
import { DatabaseModule } from '../database/database.module.js';
import { SupabaseModule } from '../supabase/supabase.module.js';
import { AuthGuard } from './auth.guard.js';

@Module({
  imports: [DatabaseModule, SupabaseModule],
  providers: [{ provide: APP_GUARD, useClass: AuthGuard }],
})
export class AuthModule {}
