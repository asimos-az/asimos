-- Asimos · 0004 · Vacancies, their metro stations and candidate questions

create table public.vacancies (
  id               uuid primary key default gen_random_uuid(),
  business_id      uuid not null references public.businesses (id) on delete cascade,
  branch_id        uuid references public.branches (id) on delete set null,
  created_by       uuid references public.profiles (id) on delete set null,

  -- 1 · Əsas məlumat
  title            text not null check (char_length(title) between 2 and 120),
  category_id      smallint references public.categories (id) on delete restrict,
  description      text not null default '' check (char_length(description) <= 2000),

  -- 2 · Maaş (₼)
  salary_type      public.salary_type not null default 'range',
  salary_min       numeric(10, 2) check (salary_min >= 0),
  salary_max       numeric(10, 2) check (salary_max >= 0),
  salary_period    public.salary_period not null default 'monthly',

  -- 3 · Lokasiya
  city_id          smallint references public.cities (id) on delete restrict,
  address          text,
  location         extensions.geography(point, 4326),

  -- 4 · İş saatı
  employment_type  public.employment_type,
  work_start       time,
  work_end         time,
  work_days        smallint[] not null default '{}' check (work_days <@ array[1,2,3,4,5,6,7]::smallint[]),

  -- 5 · Paylaşma vaxtı & lifecycle
  status           public.vacancy_status not null default 'draft',
  status_note      text,
  publish_at       timestamptz,          -- requested publish time; null = right after approval
  published_at     timestamptz,
  expires_at       timestamptz,          -- published_at + vacancy.lifetime_days
  expiry_warned_at timestamptz,          -- "3 gün qalmış xəbərdarlıq" sent
  extension_count  smallint not null default 0 check (extension_count >= 0),
  closed_at        timestamptz,

  view_count       integer not null default 0 check (view_count >= 0),
  search_vector    tsvector generated always as (to_tsvector('simple', title || ' ' || description)) stored,
  created_at       timestamptz not null default now(),
  updated_at       timestamptz not null default now(),

  -- Drafts may be incomplete; anything sent for review must be complete.
  constraint vacancies_complete_unless_draft check (
    status = 'draft' or (
      category_id is not null and city_id is not null and address is not null
      and location is not null and employment_type is not null
    )
  ),
  constraint vacancies_salary_shape check (
    status = 'draft'
    or (salary_type = 'negotiable' and salary_min is null and salary_max is null)
    or (salary_type = 'fixed'      and salary_min is not null and salary_max is null)
    or (salary_type = 'range'      and salary_min is not null and salary_max is not null and salary_max >= salary_min)
  ),
  constraint vacancies_published_has_dates check (
    status <> 'published' or (published_at is not null and expires_at is not null)
  )
);

create index vacancies_business_id_idx on public.vacancies (business_id);
create index vacancies_branch_id_idx   on public.vacancies (branch_id);
create index vacancies_created_by_idx  on public.vacancies (created_by);
create index vacancies_category_id_idx on public.vacancies (category_id);
create index vacancies_city_id_idx     on public.vacancies (city_id);
create index vacancies_status_idx      on public.vacancies (status);

-- Public listing & map: only published rows are ever searched
create index vacancies_published_recent_idx on public.vacancies (published_at desc) where status = 'published';
create index vacancies_published_geo_idx    on public.vacancies using gist (location) where status = 'published';
create index vacancies_search_idx           on public.vacancies using gin (search_vector);
create index vacancies_title_trgm_idx       on public.vacancies using gin (title extensions.gin_trgm_ops);

-- Background jobs: publish scheduled, warn & expire published
create index vacancies_scheduled_idx on public.vacancies (publish_at) where status = 'scheduled';
create index vacancies_expiring_idx  on public.vacancies (expires_at) where status = 'published';

create trigger vacancies_set_updated_at before update on public.vacancies for each row execute function private.set_updated_at();

create table public.vacancy_metro_stations (
  vacancy_id  uuid     not null references public.vacancies (id) on delete cascade,
  station_id  smallint not null references public.metro_stations (id) on delete cascade,
  distance_m  integer check (distance_m >= 0),
  primary key (vacancy_id, station_id)
);
create index vacancy_metro_stations_station_id_idx on public.vacancy_metro_stations (station_id);

-- Sürətli müraciət: short screening questions shown when applying
create table public.vacancy_questions (
  id           uuid primary key default gen_random_uuid(),
  vacancy_id   uuid not null references public.vacancies (id) on delete cascade,
  kind         public.question_kind not null default 'yes_no',
  question     text not null check (char_length(question) between 3 and 200),
  options      jsonb not null default '[]' check (jsonb_typeof(options) = 'array'),
  is_required  boolean not null default true,
  sort_order   smallint not null default 0,
  created_at   timestamptz not null default now(),
  updated_at   timestamptz not null default now()
);
create index vacancy_questions_vacancy_id_idx on public.vacancy_questions (vacancy_id, sort_order);
create trigger vacancy_questions_set_updated_at before update on public.vacancy_questions for each row execute function private.set_updated_at();
