-- PATCHBRO: atomic employer review of job sheets
-- Sheet confirmation/request changes and the job lifecycle update are one transaction.

CREATE OR REPLACE FUNCTION public.review_job_sheet_atomic(
  p_sheet_id uuid,
  p_employer_id uuid,
  p_action text,
  p_message text DEFAULT NULL
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_sheet public.job_sheets%ROWTYPE;
  v_job public.jobs%ROWTYPE;
  v_next_status text;
  v_now timestamptz := now();
BEGIN
  IF p_action NOT IN ('confirm', 'request_changes') THEN
    RAISE EXCEPTION 'Invalid action';
  END IF;

  IF p_action = 'request_changes'
     AND (p_message IS NULL OR length(trim(p_message)) < 3) THEN
    RAISE EXCEPTION 'A reason is required to request changes';
  END IF;

  SELECT * INTO v_sheet
  FROM public.job_sheets
  WHERE id = p_sheet_id
  FOR UPDATE;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Job Sheet not found';
  END IF;

  IF v_sheet.employer_id <> p_employer_id THEN
    RAISE EXCEPTION 'Unauthorized employer';
  END IF;

  IF v_sheet.confirmation_status <> 'pending' THEN
    RAISE EXCEPTION 'Job Sheet has already been reviewed';
  END IF;

  SELECT * INTO v_job
  FROM public.jobs
  WHERE id = v_sheet.job_id
  FOR UPDATE;
  
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Job not found';
  END IF;

  IF v_sheet.sheet_type = 'work_confirmation'
     AND v_job.status <> 'job_sheet_pending' THEN
    RAISE EXCEPTION 'Job is not awaiting work confirmation';
  END IF;

  IF v_sheet.sheet_type = 'work_completion'
     AND v_job.status <> 'completion_pending' THEN
    RAISE EXCEPTION 'Job is not awaiting completion confirmation';
  END IF;

  IF p_action = 'request_changes' THEN
    v_next_status := CASE
      WHEN v_sheet.sheet_type = 'work_confirmation' THEN 'job_sheet_pending'
      ELSE 'in_progress'
    END;

    UPDATE public.job_sheets
    SET confirmation_status = 'changes_requested',
        employer_response = trim(p_message),
        confirmed_by = NULL,
        confirmed_at = NULL
    WHERE id = v_sheet.id;

    UPDATE public.jobs
    SET status = v_next_status,
        updated_at = v_now
    WHERE id = v_job.id;
  ELSE
    v_next_status := CASE
      WHEN v_sheet.sheet_type = 'work_confirmation' THEN 'job_sheet_confirmed'
      ELSE 'completed'
    END;

    UPDATE public.job_sheets
    SET confirmation_status = 'confirmed',
        confirmed_by = p_employer_id,
        confirmed_at = v_now,
        employer_response = NULLIF(trim(p_message), '')
    WHERE id = v_sheet.id;

    UPDATE public.jobs
    SET status = v_next_status,
        updated_at = v_now
    WHERE id = v_job.id;
  END IF;
  
  RETURN jsonb_build_object(
    'success', true,
    'action', p_action,
    'sheet_type', v_sheet.sheet_type,
    'job_status', v_next_status
  );
END;
$$;

REVOKE ALL ON FUNCTION public.review_job_sheet_atomic(uuid, uuid, text, text)
FROM PUBLIC, anon, authenticated;

GRANT EXECUTE ON FUNCTION public.review_job_sheet_atomic(uuid, uuid, text, text)
TO service_role;
