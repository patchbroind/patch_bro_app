ALTER TABLE public.profiles
ADD COLUMN IF NOT EXISTS email TEXT;

-- Backfill existing accounts where an email is available.
-- Prefer the Supabase Auth email, then the email collected
-- during phone-based signup.
UPDATE public.profiles AS p
SET email = COALESCE(
  NULLIF(BTRIM(u.email), ''),
  NULLIF(BTRIM(u.raw_user_meta_data ->> 'email'), '')
)
FROM auth.users AS u
WHERE u.id = p.id
  AND p.email IS NULL;