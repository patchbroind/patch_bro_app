
-- Add completion_pending to the job lifecycle.
-- This status means the worker submitted the completion sheet
-- and is waiting for employer confirmation.

alter table public.jobs
  drop constraint if exists jobs_status_check;

alter table public.jobs
  add constraint jobs_status_check
  check (
    status in (
      'open',
      'assigned',
      'on_the_way',
      'arrived',
      'identity_verified',
      'job_sheet_pending',
      'job_sheet_confirmed',
      'in_progress',
      'completion_pending',
      'completed',
      'cancelled',
      'expired'
    )
  );

comment on column public.jobs.status is
'Job lifecycle: open, assigned, on_the_way, arrived, identity_verified, job_sheet_pending, job_sheet_confirmed, in_progress, completion_pending, completed, cancelled, expired.';