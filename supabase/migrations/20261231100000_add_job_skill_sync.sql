
-- Create the job-to-skill mapping table if it does not exist.
-- This is safe if the table was already created manually.

CREATE TABLE IF NOT EXISTS public.job_skills (
    job_id UUID NOT NULL
        REFERENCES public.jobs(id) ON DELETE CASCADE,
    skill_id UUID NOT NULL
        REFERENCES public.skills(id) ON DELETE RESTRICT,
    PRIMARY KEY (job_id, skill_id)
);

CREATE INDEX IF NOT EXISTS idx_job_skills_skill_id
    ON public.job_skills(skill_id);

ALTER TABLE public.job_skills ENABLE ROW LEVEL SECURITY;


-- Atomically replace the skill mappings for one job.
-- The Edge Function calls this using the service-role client.

CREATE OR REPLACE FUNCTION public.replace_job_skills(
    p_job_id UUID,
    p_skill_ids UUID[]
)
RETURNS VOID
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
    DELETE FROM public.job_skills
    WHERE job_id = p_job_id;

    INSERT INTO public.job_skills (job_id, skill_id)
    SELECT p_job_id, selected.skill_id
    FROM unnest(
        COALESCE(p_skill_ids, '{}'::UUID[])
    ) AS selected(skill_id)
    ON CONFLICT (job_id, skill_id) DO NOTHING;
END;
$$;

-- Only the service role should execute this function.
REVOKE ALL ON FUNCTION public.replace_job_skills(UUID, UUID[])
    FROM PUBLIC, anon, authenticated;

GRANT EXECUTE ON FUNCTION public.replace_job_skills(UUID, UUID[])
    TO service_role;
