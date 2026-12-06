
-- ============================================================
-- PATCHBRO: WORKER ELITE PROGRESS
-- ============================================================

-- Configurable Elite membership settings.
CREATE TABLE IF NOT EXISTS public.elite_worker_settings (
    setting_key TEXT PRIMARY KEY DEFAULT 'default',

    target_completed_jobs INTEGER NOT NULL DEFAULT 10
        CHECK (target_completed_jobs > 0),

    is_enabled BOOLEAN NOT NULL DEFAULT TRUE,

    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),

    CONSTRAINT elite_worker_settings_singleton
        CHECK (setting_key = 'default')
);

-- Insert default configuration.
INSERT INTO public.elite_worker_settings (
    setting_key,
    target_completed_jobs,
    is_enabled
)
VALUES (
    'default',
    10,
    TRUE
)
ON CONFLICT (setting_key) DO NOTHING;

-- Enable RLS.
ALTER TABLE public.elite_worker_settings
    ENABLE ROW LEVEL SECURITY;

-- Only backend service role should access settings.
REVOKE ALL ON public.elite_worker_settings
    FROM PUBLIC, anon, authenticated;

GRANT SELECT ON public.elite_worker_settings
    TO service_role;

-- Efficient lifetime completed-job counting.
CREATE INDEX IF NOT EXISTS jobs_worker_elite_progress_idx
    ON public.jobs (accepted_worker_id)
    WHERE status = 'completed';


-- ============================================================
-- ELITE PROGRESS FUNCTION
-- ============================================================

CREATE OR REPLACE FUNCTION public.get_worker_elite_progress(
    p_worker_id UUID
)
RETURNS TABLE (
    completed_jobs BIGINT,
    target_jobs INTEGER,
    remaining_jobs INTEGER,
    is_elite BOOLEAN,
    is_enabled BOOLEAN
)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
    v_completed_jobs BIGINT;
    v_target_jobs INTEGER;
    v_is_enabled BOOLEAN;
BEGIN

    IF p_worker_id IS NULL THEN
        RAISE EXCEPTION 'Worker ID is required';
    END IF;

    -- Load Elite configuration.
    SELECT
        s.target_completed_jobs,
        s.is_enabled
    INTO
        v_target_jobs,
        v_is_enabled
    FROM public.elite_worker_settings s
    WHERE s.setting_key = 'default';

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Elite Worker settings not configured';
    END IF;

    -- Count only employer-confirmed completed jobs.
    SELECT COUNT(*)
    INTO v_completed_jobs
    FROM public.jobs j
    WHERE j.accepted_worker_id = p_worker_id
      AND j.status = 'completed';

    RETURN QUERY
    SELECT
        v_completed_jobs,
        v_target_jobs,
        GREATEST(
            v_target_jobs - v_completed_jobs,
            0
        ),
        (
            v_is_enabled
            AND v_completed_jobs >= v_target_jobs
        ),
        v_is_enabled;

END;
$$;


-- Restrict function execution to backend service role.
REVOKE ALL ON FUNCTION public.get_worker_elite_progress(UUID)
    FROM PUBLIC, anon, authenticated;

GRANT EXECUTE ON FUNCTION public.get_worker_elite_progress(UUID)
    TO service_role;
