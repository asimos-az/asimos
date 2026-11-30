import { Inject, Module, type OnApplicationShutdown } from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import postgres, { type Sql } from 'postgres';
import type { Env } from '../config/env.js';

export const SQL = Symbol('SQL');
export const InjectSql = () => Inject(SQL);
export type { Sql };

@Module({
  providers: [
    {
      provide: SQL,
      inject: [ConfigService],
      useFactory: (config: ConfigService<Env, true>): Sql =>
        postgres(config.get('DATABASE_URL', { infer: true }), {
          max: 10,
          prepare: false, // Supabase transaction pooler (Supavisor) does not support prepared statements
          idle_timeout: 20,
          connect_timeout: 10,
          connection: { application_name: 'asimos-backend' },
        }),
    },
  ],
  exports: [SQL],
})
export class DatabaseModule implements OnApplicationShutdown {
  constructor(@InjectSql() private readonly sql: Sql) {}

  async onApplicationShutdown() {
    await this.sql.end({ timeout: 5 });
  }
}
