-- ============================================================
-- PatchBro: Two-stage Job Sheet workflow
--
-- 1. work_confirmation: before work begins
-- 2. work_completion: after work is finished
--
-- Existing Job Sheets are preserved as completion reports.
-- ============================================================

-- ------------------------------------------------------------
-- 1. Add sheet type
-- ------------------------------------------------------------

alter table public.job_sheets
  add column if not exists sheet_type text;

-- Preserve existing sheets as completion reports.
update public.job_sheets
set sheet_type = 'work_completion'
where sheet_type is null;

alter table public.job_sheets
  alter column sheet_type set default 'work_confirmation';

alter table public.job_sheets
  alter column sheet_type set not null;

alter table public.job_sheets
  drop constraint if exists job_sheets_sheet_type_check;

alter table public.job_sheets
  add constraint job_sheets_sheet_type_check
  check (
    sheet_type in (
      'work_confirmation',
      'work_completion'
    )
  );

-- Replace the old one-sheet-per-job constraint.
alter table public.job_sheets
  drop constraint if exists job_sheets_one_per_job;

create unique index if not exists
  job_sheets_one_per_job_and_type
on public.job_sheets(job_id, sheet_type);

-- ------------------------------------------------------------
-- 2. Employer confirmation workflow
-- ------------------------------------------------------------

alter table public.job_sheets
  add column if not exists confirmation_status text
  not null default 'pending';

alter table public.job_sheets
  add column if not exists confirmed_by uuid
  references public.profiles(id) on delete set null;

alter table public.job_sheets
  add column if not exists confirmed_at timestamptz;

alter table public.job_sheets
  add column if not exists employer_response text;

alter table public.job_sheets
  drop constraint if exists job_sheets_confirmation_status_check;

alter table public.job_sheets
  add constraint job_sheets_confirmation_status_check
  check (
    confirmation_status in (
      'pending',
      'confirmed',
      'changes_requested'
    )
  );

-- Existing completion sheets were created before this workflow.
-- Keep them pending so they can be reviewed by the employer.
-- Do not automatically mark them as confirmed.

-- ------------------------------------------------------------
-- 3. Add lifecycle timestamps
-- ------------------------------------------------------------

alter table public.job_sheets
  add column if not exists confirmation_requested_at timestamptz;

alter table public.job_sheets
  add column if not exists version integer
  not null default 1;

-- ------------------------------------------------------------
-- 4. Indexes
-- ------------------------------------------------------------

create index if not exists
  job_sheets_job_id_type_idx
on public.job_sheets(job_id, sheet_type);

create index if not exists
  job_sheets_confirmation_status_idx
on public.job_sheets(confirmation_status);

create index if not exists
  job_sheets_submitted_at_idx
on public.job_sheets(submitted_at);

-- ------------------------------------------------------------
-- 5. Document audit fields
-- ------------------------------------------------------------

comment on column public.job_sheets.sheet_type is
'work_confirmation is the agreed work scope before starting. work_completion is the work completed report.';

comment on column public.job_sheets.confirmation_status is
'Employer approval state: pending, confirmed or changes_requested.';

comment on column public.job_sheets.job_snapshot is
'Immutable snapshot of original job details and employer attachments.';