
-- ============================================================
-- PATCHBRO
-- JOB CHAT + AUTOMATIC JOB EXPIRY
-- Migration: 20261220190000
-- ============================================================


-- ============================================================
-- 1. AUTOMATIC JOB EXPIRY
-- ============================================================

CREATE OR REPLACE FUNCTION public.expire_due_jobs()
RETURNS integer
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_expired_count integer;
BEGIN

  UPDATE public.jobs
  SET
    status = 'expired',
    updated_at = now()
  WHERE scheduled_date <
        (now() AT TIME ZONE 'Asia/Kolkata')::date
    AND status NOT IN (
      'completed',
      'cancelled',
      'expired'
    );

  GET DIAGNOSTICS v_expired_count = ROW_COUNT;

  RETURN v_expired_count;

END;
$$;


REVOKE ALL ON FUNCTION public.expire_due_jobs()
FROM PUBLIC, anon, authenticated;

GRANT EXECUTE ON FUNCTION public.expire_due_jobs()
TO service_role;


-- Expire existing overdue jobs immediately.
SELECT public.expire_due_jobs();


-- Schedule daily expiry at midnight IST.
-- 18:30 UTC = 00:00 Asia/Kolkata.

DO $$
DECLARE
  v_job_id bigint;
BEGIN

  SELECT jobid
  INTO v_job_id
  FROM cron.job
  WHERE jobname = 'patchbro-expire-due-jobs';

  IF v_job_id IS NOT NULL THEN
    PERFORM cron.unschedule(v_job_id);
  END IF;

  PERFORM cron.schedule(
    'patchbro-expire-due-jobs',
    '30 18 * * *',
    'SELECT public.expire_due_jobs();'
  );

END;
$$;


-- ============================================================
-- 2. JOB CONVERSATIONS
-- ============================================================

CREATE TABLE IF NOT EXISTS public.job_conversations (

  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),

  job_id uuid NOT NULL
    REFERENCES public.jobs(id)
    ON DELETE CASCADE,

  employer_id uuid NOT NULL
    REFERENCES public.profiles(id)
    ON DELETE CASCADE,

  -- Worker ID references worker_profiles.id.
  -- This is the verified existing jobs foreign key.

  worker_id uuid NOT NULL
    REFERENCES public.worker_profiles(id)
    ON DELETE CASCADE,

  status text NOT NULL DEFAULT 'active'
    CHECK (
      status IN ('active', 'closed')
    ),

  closed_reason text
    CHECK (
      closed_reason IS NULL
      OR closed_reason IN (
        'completed',
        'cancelled',
        'expired',
        'reassigned',
        'unassigned',
        'job_inactive'
      )
    ),

  created_at timestamptz NOT NULL DEFAULT now(),

  closed_at timestamptz,

  CONSTRAINT job_conversations_different_users
    CHECK (employer_id <> worker_id),

  CONSTRAINT job_conversations_closed_state
    CHECK (
      (
        status = 'active'
        AND closed_at IS NULL
      )
      OR
      (
        status = 'closed'
        AND closed_at IS NOT NULL
      )
    )

);


CREATE INDEX IF NOT EXISTS idx_job_conversations_job_id
ON public.job_conversations(job_id);

CREATE INDEX IF NOT EXISTS idx_job_conversations_employer_id
ON public.job_conversations(employer_id);

CREATE INDEX IF NOT EXISTS idx_job_conversations_worker_id
ON public.job_conversations(worker_id);


-- Only one active conversation per job.
-- Historical closed conversations are retained.

CREATE UNIQUE INDEX IF NOT EXISTS
  idx_job_conversations_one_active_per_job
ON public.job_conversations(job_id)
WHERE status = 'active';


ALTER TABLE public.job_conversations
ENABLE ROW LEVEL SECURITY;


-- ============================================================
-- 3. JOB MESSAGES
-- ============================================================

CREATE TABLE IF NOT EXISTS public.job_messages (

  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),

  conversation_id uuid NOT NULL
    REFERENCES public.job_conversations(id)
    ON DELETE CASCADE,

  sender_id uuid NOT NULL
    REFERENCES public.profiles(id)
    ON DELETE CASCADE,

  message_type text NOT NULL
    CHECK (
      message_type IN ('text', 'voice')
    ),

  message_text text,

  voice_storage_path text,

  voice_duration_ms integer,

  created_at timestamptz NOT NULL DEFAULT now(),

  read_at timestamptz,

  CONSTRAINT job_messages_content_check
  CHECK (
    (
      message_type = 'text'
      AND message_text IS NOT NULL
      AND length(trim(message_text)) > 0
      AND voice_storage_path IS NULL
      AND voice_duration_ms IS NULL
    )
    OR
    (
      message_type = 'voice'
      AND message_text IS NULL
      AND voice_storage_path IS NOT NULL
      AND voice_duration_ms IS NOT NULL
      AND voice_duration_ms > 0
    )
  )

);


CREATE INDEX IF NOT EXISTS
  idx_job_messages_conversation_created
ON public.job_messages(
  conversation_id,
  created_at
);


CREATE INDEX IF NOT EXISTS
  idx_job_messages_unread
ON public.job_messages(
  conversation_id,
  read_at
)
WHERE read_at IS NULL;


ALTER TABLE public.job_messages
ENABLE ROW LEVEL SECURITY;


-- ============================================================
-- 4. CHAT ACCESS VALIDATION
-- ============================================================

CREATE OR REPLACE FUNCTION public.can_access_job_chat(
  p_conversation_id uuid
)
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
  SELECT EXISTS (

    SELECT 1

    FROM public.job_conversations c

    INNER JOIN public.jobs j
      ON j.id = c.job_id

    WHERE c.id = p_conversation_id

      AND c.status = 'active'

      AND j.status IN (
        'assigned',
        'on_the_way',
        'arrived',
        'identity_verified',
        'job_sheet_pending',
        'job_sheet_confirmed',
        'in_progress',
        'completion_pending'
      )

      AND j.accepted_worker_id = c.worker_id

      AND auth.uid() IN (
        c.employer_id,
        c.worker_id
      )

      AND j.scheduled_date >=
          (now() AT TIME ZONE 'Asia/Kolkata')::date

  );
$$;


REVOKE ALL ON FUNCTION public.can_access_job_chat(uuid)
FROM PUBLIC, anon;

GRANT EXECUTE ON FUNCTION public.can_access_job_chat(uuid)
TO authenticated;


-- ============================================================
-- 5. CONVERSATION RLS
-- ============================================================

DROP POLICY IF EXISTS
  "Chat participants can view conversations"
ON public.job_conversations;


CREATE POLICY
  "Chat participants can view conversations"
ON public.job_conversations

FOR SELECT
TO authenticated

USING (
  employer_id = auth.uid()
  OR worker_id = auth.uid()
);


REVOKE ALL ON public.job_conversations
FROM anon, authenticated;

GRANT SELECT ON public.job_conversations
TO authenticated;


-- No direct INSERT, UPDATE or DELETE permissions.
-- Conversation lifecycle is managed by database triggers.


-- ============================================================
-- 6. MESSAGE RLS
-- ============================================================

DROP POLICY IF EXISTS
  "Participants can view active chat messages"
ON public.job_messages;


CREATE POLICY
  "Participants can view active chat messages"
ON public.job_messages

FOR SELECT
TO authenticated

USING (
  public.can_access_job_chat(conversation_id)
);


DROP POLICY IF EXISTS
  "Participants can send active chat messages"
ON public.job_messages;


CREATE POLICY
  "Participants can send active chat messages"
ON public.job_messages

FOR INSERT
TO authenticated

WITH CHECK (
  sender_id = auth.uid()
  AND public.can_access_job_chat(conversation_id)
);


REVOKE ALL ON public.job_messages
FROM anon, authenticated;

GRANT SELECT, INSERT ON public.job_messages
TO authenticated;


-- ============================================================
-- 7. MARK MESSAGES AS READ
-- ============================================================

CREATE OR REPLACE FUNCTION public.mark_job_messages_read(
  p_conversation_id uuid
)
RETURNS integer
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_updated_count integer;
BEGIN

  IF auth.uid() IS NULL THEN
    RAISE EXCEPTION 'Authentication required';
  END IF;


  IF NOT public.can_access_job_chat(p_conversation_id) THEN
    RAISE EXCEPTION 'Chat is not accessible';
  END IF;


  UPDATE public.job_messages

  SET read_at = now()

  WHERE conversation_id = p_conversation_id
    AND sender_id <> auth.uid()
    AND read_at IS NULL;


  GET DIAGNOSTICS v_updated_count = ROW_COUNT;

  RETURN v_updated_count;

END;
$$;


REVOKE ALL ON FUNCTION public.mark_job_messages_read(uuid)
FROM PUBLIC, anon;

GRANT EXECUTE ON FUNCTION public.mark_job_messages_read(uuid)
TO authenticated;


-- ============================================================
-- 8. PRIVATE VOICE MESSAGE STORAGE
-- ============================================================

INSERT INTO storage.buckets (
  id,
  name,
  public,
  file_size_limit,
  allowed_mime_types
)

VALUES (
  'job-chat-voice',
  'job-chat-voice',
  false,
  20971520,
  ARRAY[
    'audio/mp4',
    'audio/m4a',
    'audio/aac',
    'audio/mpeg',
    'audio/wav',
    'audio/webm',
    'audio/ogg',
    'audio/x-m4a'
  ]
)

ON CONFLICT (id)

DO UPDATE SET
  public = false,
  file_size_limit = 20971520,
  allowed_mime_types = EXCLUDED.allowed_mime_types;


-- Voice upload policy.

DROP POLICY IF EXISTS
  "Chat participants can upload voice messages"
ON storage.objects;


CREATE POLICY
  "Chat participants can upload voice messages"
ON storage.objects

FOR INSERT
TO authenticated

WITH CHECK (

  bucket_id = 'job-chat-voice'

  AND EXISTS (

    SELECT 1

    FROM public.job_conversations c

    WHERE c.id::text = (storage.foldername(name))[1]

      AND public.can_access_job_chat(c.id)

  )

);


-- Voice playback/download policy.

DROP POLICY IF EXISTS
  "Chat participants can read voice messages"
ON storage.objects;


CREATE POLICY
  "Chat participants can read voice messages"
ON storage.objects

FOR SELECT
TO authenticated

USING (

  bucket_id = 'job-chat-voice'

  AND EXISTS (

    SELECT 1

    FROM public.job_conversations c

    WHERE c.id::text = (storage.foldername(name))[1]

      AND public.can_access_job_chat(c.id)

  )

);


-- ============================================================
-- 9. JOB CONVERSATION LIFECYCLE TRIGGER
-- ============================================================

CREATE OR REPLACE FUNCTION public.sync_job_chat_lifecycle()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN

  -- ----------------------------------------------------------
  -- Completed, cancelled or expired jobs.
  -- ----------------------------------------------------------

  IF NEW.status IN (
    'completed',
    'cancelled',
    'expired'
  ) THEN

    UPDATE public.job_conversations

    SET
      status = 'closed',
      closed_reason = NEW.status,
      closed_at = now()

    WHERE job_id = NEW.id
      AND status = 'active';

    RETURN NEW;

  END IF;


  -- ----------------------------------------------------------
  -- Worker assignment removed.
  -- ----------------------------------------------------------

  IF NEW.accepted_worker_id IS NULL THEN

    UPDATE public.job_conversations

    SET
      status = 'closed',
      closed_reason = 'unassigned',
      closed_at = now()

    WHERE job_id = NEW.id
      AND status = 'active';

    RETURN NEW;

  END IF;


  -- ----------------------------------------------------------
  -- Job is not in an active workflow.
  -- ----------------------------------------------------------

  IF NEW.status NOT IN (
    'assigned',
    'on_the_way',
    'arrived',
    'identity_verified',
    'job_sheet_pending',
    'job_sheet_confirmed',
    'in_progress',
    'completion_pending'
  ) THEN

    UPDATE public.job_conversations

    SET
      status = 'closed',
      closed_reason = 'job_inactive',
      closed_at = now()

    WHERE job_id = NEW.id
      AND status = 'active';

    RETURN NEW;

  END IF;


  -- ----------------------------------------------------------
  -- Close previous worker conversation after reassignment.
  -- ----------------------------------------------------------

  UPDATE public.job_conversations

  SET
    status = 'closed',
    closed_reason = 'reassigned',
    closed_at = now()

  WHERE job_id = NEW.id
    AND status = 'active'
    AND worker_id <> NEW.accepted_worker_id;


  -- ----------------------------------------------------------
  -- Create conversation for currently assigned worker.
  -- ----------------------------------------------------------

  INSERT INTO public.job_conversations (
    job_id,
    employer_id,
    worker_id
  )

  SELECT
    NEW.id,
    NEW.employer_id,
    NEW.accepted_worker_id

  WHERE NOT EXISTS (

    SELECT 1

    FROM public.job_conversations c

    WHERE c.job_id = NEW.id
      AND c.status = 'active'

  );


  RETURN NEW;

END;
$$;


DROP TRIGGER IF EXISTS
  trigger_sync_job_chat_lifecycle
ON public.jobs;


CREATE TRIGGER
  trigger_sync_job_chat_lifecycle

AFTER INSERT OR UPDATE OF status, accepted_worker_id

ON public.jobs

FOR EACH ROW

EXECUTE FUNCTION public.sync_job_chat_lifecycle();


-- ============================================================
-- 10. BACKFILL EXISTING ACTIVE ASSIGNED JOBS
-- ============================================================

INSERT INTO public.job_conversations (
  job_id,
  employer_id,
  worker_id
)

SELECT
  j.id,
  j.employer_id,
  j.accepted_worker_id

FROM public.jobs j

WHERE j.accepted_worker_id IS NOT NULL

  AND j.status IN (
    'assigned',
    'on_the_way',
    'arrived',
    'identity_verified',
    'job_sheet_pending',
    'job_sheet_confirmed',
    'in_progress',
    'completion_pending'
  )

  AND j.scheduled_date >=
      (now() AT TIME ZONE 'Asia/Kolkata')::date

  AND NOT EXISTS (

    SELECT 1

    FROM public.job_conversations c

    WHERE c.job_id = j.id
      AND c.status = 'active'

  );


-- ============================================================
-- 11. ENABLE SUPABASE REALTIME
-- ============================================================

DO $$
BEGIN

  IF NOT EXISTS (

    SELECT 1

    FROM pg_publication_tables

    WHERE pubname = 'supabase_realtime'
      AND schemaname = 'public'
      AND tablename = 'job_messages'

  ) THEN

    ALTER PUBLICATION supabase_realtime
    ADD TABLE public.job_messages;

  END IF;


  IF NOT EXISTS (

    SELECT 1

    FROM pg_publication_tables

    WHERE pubname = 'supabase_realtime'
      AND schemaname = 'public'
      AND tablename = 'job_conversations'

  ) THEN

    ALTER PUBLICATION supabase_realtime
    ADD TABLE public.job_conversations;

  END IF;

END;
$$;


-- ============================================================
-- END OF MIGRATION
-- ============================================================
