import { Inject, Module } from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import { createClient, type SupabaseClient } from '@supabase/supabase-js';
import type { Env } from '../config/env.js';

/** Supabase admin client (secret key): Auth admin + Storage signed URLs. Never for table access — use SQL. */
export const SUPABASE_ADMIN = Symbol('SUPABASE_ADMIN');
export const InjectSupabaseAdmin = () => Inject(SUPABASE_ADMIN);

@Module({
  providers: [
    {
      provide: SUPABASE_ADMIN,
      inject: [ConfigService],
      useFactory: (config: ConfigService<Env, true>): SupabaseClient =>
        createClient(config.get('SUPABASE_URL', { infer: true }), config.get('SUPABASE_SECRET_KEY', { infer: true }), {
          auth: { persistSession: false, autoRefreshToken: false },
        }),
    },
  ],
  exports: [SUPABASE_ADMIN],
})
export class SupabaseModule {}
