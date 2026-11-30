-- Asimos · 0008 · Security: RLS, grants, storage buckets
--
-- Model: deny-by-default for anon/authenticated on everything in `public`.
-- The NestJS backend (service_role / postgres) is the only reader/writer and
-- enforces roles. Policies for direct client access (e.g. Realtime on
-- notifications) are added explicitly in later migrations when needed.

do $$
declare
  t record;
begin
  for t in select tablename from pg_tables where schemaname = 'public' loop
    execute format('alter table public.%I enable row level security', t.tablename);
  end loop;
end $$;

-- No Data API access for browser roles
revoke all on all tables    in schema public from anon, authenticated;
revoke all on all sequences in schema public from anon, authenticated;
revoke all on all functions in schema public from public, anon, authenticated;
alter default privileges in schema public revoke all on tables    from anon, authenticated;
alter default privileges in schema public revoke all on sequences from anon, authenticated;
alter default privileges in schema public revoke all on functions from public, anon, authenticated;

-- Backend role
grant usage on schema public to service_role;
grant all on all tables    in schema public to service_role;
grant all on all sequences in schema public to service_role;
grant execute on all functions in schema public to service_role;
alter default privileges in schema public grant all on tables    to service_role;
alter default privileges in schema public grant all on sequences to service_role;
alter default privileges in schema public grant execute on functions to service_role;

-- Storage. Public buckets are readable by URL; all uploads go through
-- backend-issued signed upload URLs, so no storage.objects policies are needed.
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types) values
  ('avatars',            'avatars',            true,  2097152,  array['image/jpeg', 'image/png', 'image/webp']),
  ('business-logos',     'business-logos',     true,  2097152,  array['image/jpeg', 'image/png', 'image/webp']),
  ('business-documents', 'business-documents', false, 10485760, array['application/pdf', 'image/jpeg', 'image/png'])
on conflict (id) do nothing;
