-- Asimos · 0003 · Accounts: profiles, seekers, businesses, branches, documents

create table public.profiles (
  id             uuid primary key references auth.users (id) on delete cascade,
  role           public.user_role not null default 'seeker',
  status         public.account_status not null default 'active',
  status_reason  text,                                   -- admin note shown on "Admin düzəliş istədi"
  first_name     text,
  last_name      text,
  phone          text check (phone ~ '^\+994[0-9]{9}$'),
  avatar_path    text,
  notify_push    boolean not null default true,
  notify_email   boolean not null default true,
  last_seen_at   timestamptz,
  created_at     timestamptz not null default now(),
  updated_at     timestamptz not null default now()
);
create index profiles_role_status_idx on public.profiles (role, status);

-- İş axtaran: location, availability and preferences (Profil və ayarlar)
create table public.seeker_profiles (
  user_id             uuid primary key references public.profiles (id) on delete cascade,
  city_id             smallint references public.cities (id) on delete set null,
  home_address        text,
  home_location       extensions.geography(point, 4326),
  search_radius_m     integer not null default 3000 check (search_radius_m between 500 and 50000),
  languages           text[] not null default '{}',
  experience_summary  text check (char_length(experience_summary) <= 1000),
  bio                 text check (char_length(bio) <= 1000),
  available_days      smallint[] not null default '{}' check (available_days <@ array[1,2,3,4,5,6,7]::smallint[]),  -- ISO: 1 = B.e … 7 = B
  available_slots     public.day_slot[] not null default '{}',
  created_at          timestamptz not null default now(),
  updated_at          timestamptz not null default now()
);
create index seeker_profiles_city_id_idx       on public.seeker_profiles (city_id);
create index seeker_profiles_home_location_idx on public.seeker_profiles using gist (home_location);

create table public.seeker_categories (
  user_id      uuid     not null references public.seeker_profiles (user_id) on delete cascade,
  category_id  smallint not null references public.categories (id) on delete cascade,
  primary key (user_id, category_id)
);
create index seeker_categories_category_id_idx on public.seeker_categories (category_id);

-- İşçi axtaran (employer business). One business per employer account for now.
create table public.businesses (
  id             uuid primary key default gen_random_uuid(),
  owner_id       uuid not null unique references public.profiles (id) on delete restrict,
  name           text not null check (char_length(name) between 2 and 120),
  legal_name     text,                                   -- VÖEN sahibinin adı
  voen           text not null unique check (voen ~ '^[0-9]{10}$'),
  description    text check (char_length(description) <= 2000),
  logo_path      text,
  category_id    smallint references public.categories (id) on delete set null,
  contact_name   text,
  contact_phone  text check (contact_phone ~ '^\+994[0-9]{9}$'),
  contact_email  extensions.citext,
  status         public.business_status not null default 'pending',
  status_note    text,
  verified_at    timestamptz,
  verified_by    uuid references public.profiles (id) on delete set null,
  created_at     timestamptz not null default now(),
  updated_at     timestamptz not null default now()
);
create index businesses_status_idx      on public.businesses (status);
create index businesses_category_id_idx on public.businesses (category_id);
create index businesses_verified_by_idx on public.businesses (verified_by);

create table public.business_documents (
  id            uuid primary key default gen_random_uuid(),
  business_id   uuid not null references public.businesses (id) on delete cascade,
  kind          public.document_kind not null default 'other',
  storage_path  text not null,
  file_name     text,
  mime_type     text,
  size_bytes    integer check (size_bytes between 0 and 10485760),
  uploaded_by   uuid references public.profiles (id) on delete set null,
  created_at    timestamptz not null default now()
);
create index business_documents_business_id_idx on public.business_documents (business_id);
create index business_documents_uploaded_by_idx on public.business_documents (uploaded_by);

-- Filiallar: every address is checked on the map by admin before use
create table public.branches (
  id           uuid primary key default gen_random_uuid(),
  business_id  uuid not null references public.businesses (id) on delete cascade,
  name         text not null,
  city_id      smallint not null references public.cities (id) on delete restrict,
  address      text not null,
  location     extensions.geography(point, 4326) not null,
  is_primary   boolean not null default false,
  status       public.branch_status not null default 'pending',
  created_at   timestamptz not null default now(),
  updated_at   timestamptz not null default now()
);
create index branches_business_id_idx on public.branches (business_id);
create index branches_city_id_idx     on public.branches (city_id);
create index branches_location_idx    on public.branches using gist (location);
create unique index branches_one_primary_per_business on public.branches (business_id) where is_primary;

create trigger profiles_set_updated_at        before update on public.profiles        for each row execute function private.set_updated_at();
create trigger seeker_profiles_set_updated_at before update on public.seeker_profiles for each row execute function private.set_updated_at();
create trigger businesses_set_updated_at      before update on public.businesses      for each row execute function private.set_updated_at();
create trigger branches_set_updated_at        before update on public.branches        for each row execute function private.set_updated_at();

-- New Supabase Auth user → profile row.
-- Role comes from sign-up metadata but can only ever be seeker or employer;
-- admins are promoted manually. Employers start as pending_approval
-- ("İşçi axtaran hesabı təsdiq olmadan açılmır").
create or replace function private.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_role public.user_role;
begin
  v_role := case new.raw_user_meta_data ->> 'role'
              when 'employer' then 'employer'::public.user_role
              else 'seeker'::public.user_role
            end;

  insert into public.profiles (id, role, status, first_name, last_name)
  values (
    new.id,
    v_role,
    case when v_role = 'employer' then 'pending_approval'::public.account_status
         else 'active'::public.account_status end,
    nullif(btrim(new.raw_user_meta_data ->> 'first_name'), ''),
    nullif(btrim(new.raw_user_meta_data ->> 'last_name'), '')
  );

  if v_role = 'seeker' then
    insert into public.seeker_profiles (user_id) values (new.id);
  end if;

  return new;
end;
$$;
revoke execute on function private.handle_new_user() from public, anon, authenticated;

create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function private.handle_new_user();
