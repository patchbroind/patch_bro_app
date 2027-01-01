
-- ============================================================
-- PatchBro: Job skill mapping
-- Multiple skills per job
-- ============================================================

-- 1. Ensure the mapping table exists.
-- Existing primary key and foreign keys are preserved.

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


-- 2. Securely replace job skill mappings.

CREATE OR REPLACE FUNCTION public.replace_job_skills(
    p_job_id UUID,
    p_skill_ids UUID[]
)
RETURNS VOID
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = pg_catalog, public
AS $$
DECLARE
    v_job_category TEXT;
    v_requested_count INTEGER;
    v_valid_count INTEGER;
    v_category_count INTEGER;
BEGIN

    -- Verify job exists and retrieve its category.

    SELECT j.category
    INTO v_job_category
    FROM public.jobs j
    WHERE j.id = p_job_id;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Job not found';
    END IF;


    -- Empty selection clears existing mappings.

    IF p_skill_ids IS NULL OR CARDINALITY(p_skill_ids) = 0 THEN

        DELETE FROM public.job_skills
        WHERE job_id = p_job_id;

        RETURN;
    END IF;


    -- Reject NULL skill IDs.

    IF ARRAY_POSITION(p_skill_ids, NULL) IS NOT NULL THEN
        RAISE EXCEPTION 'Skill IDs cannot contain NULL values';
    END IF;


    -- Count distinct requested IDs.

    SELECT COUNT(DISTINCT selected.skill_id)
    INTO v_requested_count
    FROM UNNEST(p_skill_ids) AS selected(skill_id);


    -- Validate active skills and their category.

    SELECT
        COUNT(DISTINCT s.id),
        COUNT(DISTINCT s.category_id)
    INTO
        v_valid_count,
        v_category_count
    FROM public.skills s
    JOIN public.categories c
        ON c.id = s.category_id
    WHERE
        s.id = ANY(p_skill_ids)
        AND s.is_active = TRUE
        AND c.is_active = TRUE
        AND (
            LOWER(TRIM(c.name)) = LOWER(TRIM(v_job_category))
            OR LOWER(TRIM(c.slug)) = LOWER(TRIM(v_job_category))
        );


    IF v_valid_count <> v_requested_count THEN
        RAISE EXCEPTION
            'One or more selected skills are invalid, inactive, or do not belong to the job category';
    END IF;


    IF v_category_count <> 1 THEN
        RAISE EXCEPTION
            'All job skills must belong to the same category';
    END IF;


    -- Replace mappings atomically.

    DELETE FROM public.job_skills
    WHERE job_id = p_job_id;

    INSERT INTO public.job_skills (
        job_id,
        skill_id
    )
    SELECT
        p_job_id,
        selected.skill_id
    FROM UNNEST(p_skill_ids) AS selected(skill_id)
    ON CONFLICT (job_id, skill_id) DO NOTHING;

END;
$$;


-- 3. Only service_role can execute this function.

REVOKE ALL ON FUNCTION
    public.replace_job_skills(UUID, UUID[])
FROM PUBLIC, anon, authenticated;

GRANT EXECUTE ON FUNCTION
    public.replace_job_skills(UUID, UUID[])
TO service_role;


-- ============================================================
-- End migration
-- ============================================================
