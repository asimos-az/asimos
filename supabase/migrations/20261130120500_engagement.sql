-- Asimos · 0006 · Engagement: saved vacancies, search criteria, notifications, devices

create table public.saved_vacancies (
  user_id     uuid not null references public.profiles (id) on delete cascade,
  vacancy_id  uuid not null references public.vacancies (id) on delete cascade,
  created_at  timestamptz not null default now(),
  primary key (user_id, vacancy_id)
);
create index saved_vacancies_vacancy_id_idx on public.saved_vacancies (vacancy_id);

-- Kriteriyalarım: saved searches that trigger "new matching vacancy" alerts
create table public.search_criteria (
  id                uuid primary key default gen_random_uuid(),
  user_id           uuid not null references public.profiles (id) on delete cascade,
  name              text not null check (char_length(name) between 1 and 80),
  keyword           text check (char_length(keyword) <= 80),
  category_ids      smallint[] not null default '{}',
  employment_types  public.employment_type[] not null default '{}',
  min_salary        numeric(10, 2) check (min_salary >= 0),
  city_id           smallint references public.cities (id) on delete set null,
  center            extensions.geography(point, 4326),
  radius_m          integer check (radius_m between 500 and 50000),
  station_ids       smallint[] not null default '{}',
  channels          public.notification_channel[] not null default '{push}',
  frequency         public.alert_frequency not null default 'instant',
  is_active         boolean not null default true,
  last_notified_at  timestamptz,
  created_at        timestamptz not null default now(),
  updated_at        timestamptz not null default now(),
  constraint search_criteria_radius_needs_center check (radius_m is null or center is not null)
);
create index search_criteria_user_id_idx   on public.search_criteria (user_id);
create index search_criteria_city_id_idx   on public.search_criteria (city_id);
create index search_criteria_active_geo_idx on public.search_criteria using gist (center) where is_active;
create index search_criteria_active_categories_idx on public.search_criteria using gin (category_ids) where is_active;
create trigger search_criteria_set_updated_at before update on public.search_criteria for each row execute function private.set_updated_at();

create table public.notifications (
  id          uuid primary key default gen_random_uuid(),
  user_id     uuid not null references public.profiles (id) on delete cascade,
  type        text not null,                    -- e.g. vacancy.match, application.status, approval.result
  title       text not null,
  body        text,
  data        jsonb not null default '{}' check (jsonb_typeof(data) = 'object'),
  read_at     timestamptz,
  pushed_at   timestamptz,
  emailed_at  timestamptz,
  created_at  timestamptz not null default now()
);
create index notifications_user_recent_idx on public.notifications (user_id, created_at desc);
create index notifications_user_unread_idx on public.notifications (user_id) where read_at is null;

create table public.devices (
  id            uuid primary key default gen_random_uuid(),
  user_id       uuid not null references public.profiles (id) on delete cascade,
  platform      public.device_platform not null,
  push_token    text not null unique,
  last_seen_at  timestamptz not null default now(),
  created_at    timestamptz not null default now()
);
create index devices_user_id_idx on public.devices (user_id);
