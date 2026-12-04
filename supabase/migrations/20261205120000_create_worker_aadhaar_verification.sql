
-- ============================================================
-- PATCHBRO: WORKER AADHAAR VERIFICATION
-- ============================================================

create table public.worker_id_verifications (
  worker_id uuid primary key
    references public.profiles(id) on delete cascade,

  status text not null default 'pending'
    check (status in ('pending', 'verified', 'rejected')),

  front_storage_path text not null,
  back_storage_path text not null,

  front_mime_type text not null,
  back_mime_type text not null,

  front_file_size bigint not null,
  back_file_size bigint not null,

  rejection_reason text,

  reviewed_by uuid references auth.users(id) on delete set null,
  reviewed_at timestamptz,

  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

comment on table public.worker_id_verifications is
  'Private Aadhaar front and back document verification records for workers';

-- ============================================================
-- INDEXES
-- ============================================================

create index worker_id_verifications_status_idx
  on public.worker_id_verifications(status);

-- ============================================================
-- ROW LEVEL SECURITY
-- ============================================================

alter table public.worker_id_verifications
  enable row level security;

-- Workers can only read their own verification status.
-- Storage paths are deliberately not returned by the API.

create policy "Workers can view their own Aadhaar verification"
on public.worker_id_verifications
for select
to authenticated
using (auth.uid() = worker_id);

-- No authenticated INSERT, UPDATE or DELETE policies.
-- All document submissions and administrative changes
-- must go through the authenticated Edge Function using
-- the server-side service role.

revoke insert, update, delete
on public.worker_id_verifications
from authenticated;

grant select
on public.worker_id_verifications
to authenticated;

-- ============================================================
-- PRIVATE STORAGE BUCKET
-- ============================================================

insert into storage.buckets (
  id,
  name,
  public,
  file_size_limit,
  allowed_mime_types
)
values (
  'worker-aadhaar-documents',
  'worker-aadhaar-documents',
  false,
  5242880,
  array[
    'image/jpeg',
    'image/png',
    'image/webp'
  ]
)
on conflict (id)
do update set
  public = false,
  file_size_limit = 5242880,
  allowed_mime_types = array[
    'image/jpeg',
    'image/png',
    'image/webp'
  ];

-- IMPORTANT:
-- Do not create public or authenticated storage policies.
-- Upload and file access are handled by the server-side API.
-- The service_role bypasses storage RLS.
