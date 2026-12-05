
-- ============================================================
-- PatchBro: Worker Avatar Storage
-- ============================================================

-- Public bucket: profile pictures are visible to employers.
-- Aadhaar documents must remain in a separate private bucket.

insert into storage.buckets (
  id,
  name,
  public,
  file_size_limit,
  allowed_mime_types
)
values (
  'worker-avatars',
  'worker-avatars',
  true,
  5242880,
  array[
    'image/jpeg',
    'image/png',
    'image/webp'
  ]
)
on conflict (id) do update
set
  public = true,
  file_size_limit = 5242880,
  allowed_mime_types = excluded.allowed_mime_types;


-- ============================================================
-- Workers can upload only into their own folder.
-- Object path: {auth.uid()}/{filename}
-- ============================================================

drop policy if exists
  "Workers can upload their own avatars"
on storage.objects;

create policy
  "Workers can upload their own avatars"
on storage.objects
for insert
to authenticated
with check (
  bucket_id = 'worker-avatars'
  and (storage.foldername(name))[1] = auth.uid()::text
);


-- ============================================================
-- Workers can delete only their own avatars.
-- ============================================================

drop policy if exists
  "Workers can delete their own avatars"
on storage.objects;

create policy
  "Workers can delete their own avatars"
on storage.objects
for delete
to authenticated
using (
  bucket_id = 'worker-avatars'
  and (storage.foldername(name))[1] = auth.uid()::text
);
