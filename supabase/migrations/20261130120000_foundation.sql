-- Asimos · 0001 · Foundation: extensions, private schema, enum types, helpers
--
-- Access model: the NestJS backend is the only data client (service_role /
-- direct Postgres connection). Browsers and the mobile app use Supabase only
-- for Auth (and Storage via signed URLs). All public tables have RLS enabled
-- and NO grants to anon/authenticated — see 0008_security.

create extension if not exists pg_trgm with schema extensions;
create extension if not exists citext  with schema extensions;

create schema if not exists private;
revoke all on schema private from public, anon, authenticated;

-- ── Roles & account state ────────────────────────────────────────────────
create type public.user_role      as enum ('seeker', 'employer', 'admin');
create type public.account_status as enum ('active', 'pending_approval', 'changes_requested', 'suspended', 'banned');

-- ── Businesses ───────────────────────────────────────────────────────────
create type public.business_status as enum ('pending', 'changes_requested', 'verified', 'rejected');
create type public.branch_status   as enum ('pending', 'approved', 'rejected');
create type public.document_kind   as enum ('registration_certificate', 'contract', 'id_card', 'other');

-- ── Vacancies ────────────────────────────────────────────────────────────
-- draft → pending_review → (changes_requested ↺) → scheduled | published
-- published → expired (28-day lifetime) | closed (by employer) | hidden (by admin)
create type public.vacancy_status  as enum ('draft', 'pending_review', 'changes_requested', 'rejected',
                                            'scheduled', 'published', 'hidden', 'closed', 'expired');
create type public.salary_type     as enum ('fixed', 'range', 'negotiable');
create type public.salary_period   as enum ('hourly', 'daily', 'weekly', 'monthly');
create type public.employment_type as enum ('full_time', 'part_time', 'shift', 'flexible');
create type public.day_slot        as enum ('morning', 'day', 'evening', 'night');
create type public.question_kind   as enum ('yes_no', 'text', 'single_choice');

-- ── Admin approval workflow ("nothing is published without admin approval")
create type public.approval_type as enum (
  'vacancy_new',              -- Yeni vakansiya (dərhal və ya planlı)
  'vacancy_edit',             -- Dərcdə olan vakansiyanın redaktəsi
  'vacancy_extension',        -- Müddətin uzadılması (28 gün)
  'urgent_shift',             -- Təcili növbə elanı
  'employer_account',         -- Yeni işçi axtaran hesabı (VÖEN + ünvan)
  'business_profile_change',  -- Biznes profili dəyişikliyi (ad, loqo, VÖEN)
  'branch_new',               -- Yeni filial / ünvan
  'vacancy_questions'         -- Namizəd sualları (sürətli müraciət)
);
create type public.approval_status as enum ('pending', 'approved', 'rejected', 'changes_requested', 'cancelled');

-- ── Applications, reports, notifications ────────────────────────────────
create type public.application_status   as enum ('submitted', 'viewed', 'shortlisted', 'invited', 'hired', 'rejected', 'withdrawn');
create type public.report_reason        as enum ('fraud', 'payment_request', 'salary_mismatch', 'position_closed', 'inappropriate', 'other');
create type public.report_status        as enum ('open', 'in_review', 'resolved', 'dismissed');
create type public.notification_channel as enum ('push', 'email');
create type public.alert_frequency      as enum ('instant', 'daily');
create type public.device_platform      as enum ('ios', 'android', 'web');

-- ── Helpers ──────────────────────────────────────────────────────────────
create or replace function private.set_updated_at()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  new.updated_at := now();
  return new;
end;
$$;
