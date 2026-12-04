
-- ============================================================
-- Worker Work Location
-- Stores the worker's currently selected work-ready location.
-- This is separate from their personal profile address.
-- ============================================================

alter table public.worker_profiles
  add column if not exists work_location_latitude double precision,
  add column if not exists work_location_longitude double precision,
  add column if not exists work_location_address text;

-- Ensure coordinates are valid when supplied.
alter table public.worker_profiles
  drop constraint if exists worker_profiles_work_location_latitude_check;

alter table public.worker_profiles
  add constraint worker_profiles_work_location_latitude_check
  check (
    work_location_latitude is null
    or (
      work_location_latitude >= -90
      and work_location_latitude <= 90
    )
  );

alter table public.worker_profiles
  drop constraint if exists worker_profiles_work_location_longitude_check;

alter table public.worker_profiles
  add constraint worker_profiles_work_location_longitude_check
  check (
    work_location_longitude is null
    or (
      work_location_longitude >= -180
      and work_location_longitude <= 180
    )
  );

-- Either all location values are set, or all remain null.
alter table public.worker_profiles
  drop constraint if exists worker_profiles_work_location_complete_check;

alter table public.worker_profiles
  add constraint worker_profiles_work_location_complete_check
  check (
    (
      work_location_latitude is null
      and work_location_longitude is null
      and work_location_address is null
    )
    or
    (
      work_location_latitude is not null
      and work_location_longitude is not null
      and work_location_address is not null
      and length(trim(work_location_address)) > 0
    )
  );

comment on column public.worker_profiles.work_location_latitude is
  'Latitude of the worker current work-ready location.';

comment on column public.worker_profiles.work_location_longitude is
  'Longitude of the worker current work-ready location.';

comment on column public.worker_profiles.work_location_address is
  'Display address of the worker current work-ready location.';
