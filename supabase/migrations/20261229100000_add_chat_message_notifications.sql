
-- ============================================================
-- PATCHBRO
-- CHAT MESSAGE NOTIFICATIONS
-- ============================================================

CREATE OR REPLACE FUNCTION public.notify_chat_message()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_recipient_id uuid;
  v_job_id uuid;
BEGIN
  -- Find the active conversation and its associated job.
  -- Only notify the other participant.
  SELECT
    c.job_id,
    CASE
      WHEN NEW.sender_id = c.employer_id THEN c.worker_id
      WHEN NEW.sender_id = c.worker_id THEN c.employer_id
      ELSE NULL
    END
  INTO
    v_job_id,
    v_recipient_id
  FROM public.job_conversations c
  INNER JOIN public.jobs j
    ON j.id = c.job_id
  WHERE c.id = NEW.conversation_id
    AND c.status = 'active'
    AND j.accepted_worker_id = c.worker_id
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
      (now() AT TIME ZONE 'Asia/Kolkata')::date;

  -- Do not create a notification if the conversation
  -- is no longer active or the sender is not a participant.
  IF v_recipient_id IS NULL THEN
    RETURN NEW;
  END IF;

  INSERT INTO public.notifications (
    user_id,
    type,
    title,
    message,
    data
  )
  VALUES (
    v_recipient_id,
    'message_chat',
    'New Message',
    CASE
      WHEN NEW.message_type = 'voice'
        THEN 'You received a voice message.'
      ELSE 'You received a new message.'
    END,
    jsonb_build_object(
      'job_id', v_job_id,
      'conversation_id', NEW.conversation_id,
      'message_id', NEW.id,
      'sender_id', NEW.sender_id,
      'message_type', NEW.message_type
    )
  );

  RETURN NEW;
END;
$$;


DROP TRIGGER IF EXISTS trigger_notify_chat_message
ON public.job_messages;


CREATE TRIGGER trigger_notify_chat_message
AFTER INSERT ON public.job_messages
FOR EACH ROW
EXECUTE FUNCTION public.notify_chat_message();


REVOKE ALL ON FUNCTION public.notify_chat_message()
FROM PUBLIC, anon, authenticated;
