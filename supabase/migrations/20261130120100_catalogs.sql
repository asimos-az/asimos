-- Asimos · 0002 · Catalogs managed by admin (Admin → Kataloqlar)

create table public.cities (
  id          smallint generated always as identity primary key,
  name        text not null unique,
  slug        text not null unique check (slug ~ '^[a-z0-9-]+$'),
  has_metro   boolean not null default false,
  location    extensions.geography(point, 4326),
  sort_order  smallint not null default 0,
  is_active   boolean not null default true,
  created_at  timestamptz not null default now(),
  updated_at  timestamptz not null default now()
);

create table public.metro_lines (
  id          smallint generated always as identity primary key,
  city_id     smallint not null references public.cities (id) on delete restrict,
  code        text not null unique check (code ~ '^[a-z0-9-]+$'),   -- red | green | purple
  name        text not null,
  color       text not null check (color ~ '^#[0-9A-Fa-f]{6}$'),
  sort_order  smallint not null default 0,
  created_at  timestamptz not null default now(),
  updated_at  timestamptz not null default now()
);
create index metro_lines_city_id_idx on public.metro_lines (city_id);

create table public.metro_stations (
  id          smallint generated always as identity primary key,
  line_id     smallint not null references public.metro_lines (id) on delete restrict,
  name        text not null,
  location    extensions.geography(point, 4326) not null,
  sort_order  smallint not null default 0,
  is_active   boolean not null default true,
  created_at  timestamptz not null default now(),
  updated_at  timestamptz not null default now(),
  unique (line_id, name)
);
create index metro_stations_line_id_idx  on public.metro_stations (line_id);
create index metro_stations_location_idx on public.metro_stations using gist (location);

create table public.categories (
  id          smallint generated always as identity primary key,
  name        text not null unique,
  slug        text not null unique check (slug ~ '^[a-z0-9-]+$'),
  icon        text,
  sort_order  smallint not null default 0,
  is_visible  boolean not null default true,
  created_at  timestamptz not null default now(),
  updated_at  timestamptz not null default now()
);

create trigger cities_set_updated_at         before update on public.cities         for each row execute function private.set_updated_at();
create trigger metro_lines_set_updated_at    before update on public.metro_lines    for each row execute function private.set_updated_at();
create trigger metro_stations_set_updated_at before update on public.metro_stations for each row execute function private.set_updated_at();
create trigger categories_set_updated_at     before update on public.categories     for each row execute function private.set_updated_at();

-- Nearest metro stations to a point (used to auto-suggest stations for a vacancy address)
create or replace function public.nearest_metro_stations(p_lat double precision, p_lng double precision, p_limit integer default 3)
returns table (station_id smallint, name text, line_code text, distance_m integer)
language sql
stable
set search_path = ''
as $$
  select s.id, s.name, l.code,
         round(extensions.st_distance(s.location, extensions.st_setsrid(extensions.st_makepoint(p_lng, p_lat), 4326)::extensions.geography))::integer
  from public.metro_stations s
  join public.metro_lines l on l.id = s.line_id
  where s.is_active
  order by s.location operator(extensions.<->) extensions.st_setsrid(extensions.st_makepoint(p_lng, p_lat), 4326)::extensions.geography
  limit least(greatest(p_limit, 1), 10);
$$;
