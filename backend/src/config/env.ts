import { z } from 'zod';

export const envSchema = z.object({
  NODE_ENV: z.enum(['development', 'test', 'production']).default('development'),
  PORT: z.coerce.number().int().positive().default(4000),

  // Supabase project (asimos-dev locally, asimos-prod on Render)
  SUPABASE_URL: z.url(),
  // Secret key (sb_secret_… or legacy service_role). Server-side only — never shipped to a client.
  SUPABASE_SECRET_KEY: z.string().min(20),
  // Postgres connection string — Supabase → Connect → "Transaction pooler" (port 6543)
  DATABASE_URL: z.string().regex(/^postgres(ql)?:\/\//, 'must be a postgres:// URL'),

  // Comma-separated browser origins allowed to call the API (web + admin)
  CORS_ORIGINS: z.string().default('http://localhost:3000'),
});

export type Env = z.infer<typeof envSchema>;
