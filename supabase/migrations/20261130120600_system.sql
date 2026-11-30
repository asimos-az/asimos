-- Asimos · 0007 · System: platform settings, banned phrases, audit log

-- Admin → Ayarlar. Every value the admin can change lives here (seeded in 0010).
create table public.platform_settings (
  key          text primary key check (key ~ '^[a-z0-9_.]+$'),
  value        jsonb not null,
  description  text,
  is_locked    boolean not null default false,     -- "Məcburi qayda — dəyişdirilə bilməz"
  updated_by   uuid references public.profiles (id) on delete set null,
  updated_at   timestamptz not null default now()
);
create index platform_settings_updated_by_idx on public.platform_settings (updated_by);
create trigger platform_settings_set_updated_at before update on public.platform_settings for each row execute function private.set_updated_at();

-- Qadağan ifadələr: checked by the pre-publish AI/safety scan
create table public.banned_phrases (
  id          smallint generated always as identity primary key,
  phrase      extensions.citext not null unique check (char_length(phrase) between 2 and 100),
  created_by  uuid references public.profiles (id) on delete set null,
  created_at  timestamptz not null default now()
);
create index banned_phrases_created_by_idx on public.banned_phrases (created_by);

-- Audit jurnalı: append-only
create table public.audit_logs (
  id           bigint generated always as identity primary key,
  actor_id     uuid,                              -- no FK: the log must outlive deleted users
  actor_role   public.user_role,
  action       text not null,                     -- e.g. approval.approve, vacancy.hide, settings.update
  entity_type  text not null,
  entity_id    text,
  before       jsonb,
  after        jsonb,
  ip           inet,
  user_agent   text,
  created_at   timestamptz not null default now()
);
create index audit_logs_created_at_idx on public.audit_logs (created_at desc);
create index audit_logs_entity_idx     on public.audit_logs (entity_type, entity_id);
create index audit_logs_actor_id_idx   on public.audit_logs (actor_id);

create or replace function private.audit_logs_append_only()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  raise exception 'audit_logs is append-only';
end;
$$;

create trigger audit_logs_no_update before update on public.audit_logs
  for each row execute function private.audit_logs_append_only();
create trigger audit_logs_no_delete before delete on public.audit_logs
  for each row execute function private.audit_logs_append_only();
