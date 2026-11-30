-- Asimos · 0005 · Workflow: admin approvals, applications, reports

-- Təsdiq mərkəzi queue. Every publish/change request lands here.
-- For edits/extensions/profile changes the proposed values live in `payload`
-- and are applied to the target row only when an admin approves.
create table public.approval_requests (
  id             uuid primary key default gen_random_uuid(),
  type           public.approval_type not null,
  status         public.approval_status not null default 'pending',
  business_id    uuid references public.businesses (id) on delete cascade,
  vacancy_id     uuid references public.vacancies (id) on delete cascade,
  branch_id      uuid references public.branches (id) on delete cascade,
  submitted_by   uuid references public.profiles (id) on delete set null,
  payload        jsonb not null default '{}' check (jsonb_typeof(payload) = 'object'),

  -- AI köməkçi: ranks by risk, never decides (ai.auto_decide = false)
  ai_risk_score  smallint check (ai_risk_score between 0 and 100),
  ai_flags       jsonb not null default '[]' check (jsonb_typeof(ai_flags) = 'array'),
  ai_checked_at  timestamptz,

  admin_note     text,                 -- Admin qeydi / rədd səbəbi
  reviewed_by    uuid references public.profiles (id) on delete set null,
  reviewed_at    timestamptz,
  created_at     timestamptz not null default now(),
  updated_at     timestamptz not null default now(),

  constraint approval_requests_has_subject check (num_nonnulls(business_id, vacancy_id, branch_id) >= 1),
  constraint approval_requests_review_consistent check (
    (status in ('pending', 'cancelled')) = (reviewed_at is null)
  )
);

create index approval_requests_queue_idx       on public.approval_requests (ai_risk_score desc nulls last, created_at) where status = 'pending';
create index approval_requests_type_status_idx on public.approval_requests (type, status);
create index approval_requests_business_id_idx on public.approval_requests (business_id);
create index approval_requests_vacancy_id_idx  on public.approval_requests (vacancy_id);
create index approval_requests_branch_id_idx   on public.approval_requests (branch_id);
create index approval_requests_submitted_by_idx on public.approval_requests (submitted_by);
create index approval_requests_reviewed_by_idx on public.approval_requests (reviewed_by);
create index approval_requests_reviewed_at_idx on public.approval_requests (reviewed_at desc) where reviewed_at is not null;

-- At most one open request of a given type per subject
create unique index approval_requests_one_pending_per_vacancy
  on public.approval_requests (type, vacancy_id) where status = 'pending' and vacancy_id is not null;
create unique index approval_requests_one_pending_per_branch
  on public.approval_requests (type, branch_id) where status = 'pending' and branch_id is not null;
create unique index approval_requests_one_pending_per_business
  on public.approval_requests (type, business_id) where status = 'pending' and vacancy_id is null and branch_id is null;

create trigger approval_requests_set_updated_at before update on public.approval_requests for each row execute function private.set_updated_at();

-- Müraciətlər
create table public.applications (
  id                 uuid primary key default gen_random_uuid(),
  vacancy_id         uuid not null references public.vacancies (id) on delete cascade,
  seeker_id          uuid not null references public.profiles (id) on delete cascade,
  status             public.application_status not null default 'submitted',
  cover_note         text check (char_length(cover_note) <= 1000),
  commute_minutes    smallint check (commute_minutes >= 0),
  match_score        smallint check (match_score between 0 and 100),   -- AI sıralama
  match_reasons      jsonb not null default '[]' check (jsonb_typeof(match_reasons) = 'array'),
  employer_note      text,
  status_changed_at  timestamptz not null default now(),
  created_at         timestamptz not null default now(),
  updated_at         timestamptz not null default now(),
  unique (vacancy_id, seeker_id)
);
create index applications_seeker_id_idx      on public.applications (seeker_id, created_at desc);
create index applications_vacancy_status_idx on public.applications (vacancy_id, status);
create trigger applications_set_updated_at before update on public.applications for each row execute function private.set_updated_at();

create table public.application_answers (
  application_id  uuid not null references public.applications (id) on delete cascade,
  question_id     uuid not null references public.vacancy_questions (id) on delete cascade,
  answer          text not null check (char_length(answer) <= 500),
  primary key (application_id, question_id)
);
create index application_answers_question_id_idx on public.application_answers (question_id);

-- Şikayətlər ("Elan barədə şikayət et")
create table public.reports (
  id           uuid primary key default gen_random_uuid(),
  vacancy_id   uuid references public.vacancies (id) on delete set null,
  business_id  uuid references public.businesses (id) on delete set null,
  reporter_id  uuid references public.profiles (id) on delete set null,
  reason       public.report_reason not null,
  message      text check (char_length(message) <= 2000),
  status       public.report_status not null default 'open',
  priority     smallint not null default 0 check (priority between 0 and 3),
  resolution   text,
  resolved_by  uuid references public.profiles (id) on delete set null,
  resolved_at  timestamptz,
  created_at   timestamptz not null default now(),
  updated_at   timestamptz not null default now()
);
create index reports_open_idx        on public.reports (priority desc, created_at) where status in ('open', 'in_review');
create index reports_vacancy_id_idx  on public.reports (vacancy_id);
create index reports_business_id_idx on public.reports (business_id);
create index reports_reporter_id_idx on public.reports (reporter_id);
create index reports_resolved_by_idx on public.reports (resolved_by);
create trigger reports_set_updated_at before update on public.reports for each row execute function private.set_updated_at();
