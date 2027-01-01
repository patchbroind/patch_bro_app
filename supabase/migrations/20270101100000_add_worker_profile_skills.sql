
-- ============================================================
-- PatchBro: Normalized worker profile skills
-- Option A: One category per worker, multiple skills
-- ============================================================

-- 1. Create worker-to-skill mapping table.

CREATE TABLE IF NOT EXISTS public.worker_profile_skills (
    worker_id UUID NOT NULL
        REFERENCES public.worker_profiles(id) ON DELETE CASCADE,

    skill_id UUID NOT NULL
        REFERENCES public.skills(id) ON DELETE RESTRICT,

    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),

    CONSTRAINT worker_profile_skills_pkey
        PRIMARY KEY (worker_id, skill_id)
);

CREATE INDEX IF NOT EXISTS idx_worker_profile_skills_skill_id
    ON public.worker_profile_skills(skill_id);


-- 2. Enable RLS.

ALTER TABLE public.worker_profile_skills
    ENABLE ROW LEVEL SECURITY;


-- 3. Allow workers to view their own mappings
--    and employers to view worker skill mappings.

DROP POLICY IF EXISTS
    "Workers and employers can view worker profile skills"
    ON public.worker_profile_skills;

CREATE POLICY
    "Workers and employers can view worker profile skills"
ON public.worker_profile_skills
FOR SELECT
TO authenticated
USING (
    EXISTS (
        SELECT 1
        FROM public.worker_profiles wp
        WHERE wp.id = worker_profile_skills.worker_id
        AND (
            wp.id = (SELECT auth.uid())
            OR EXISTS (
                SELECT 1
                FROM public.employer_profiles ep
                WHERE ep.id = (SELECT auth.uid())
            )
        )
    )
);


-- 4. Backfill only unambiguous legacy worker skills.
--    A skill is migrated only when:
--    - Its name matches an existing master skill.
--    - Its category matches the worker's profession.
--
--    Unmatched legacy text remains untouched.

INSERT INTO public.worker_profile_skills (
    worker_id,
    skill_id
)
SELECT DISTINCT
    wp.id,
    s.id
FROM public.worker_profiles wp
CROSS JOIN LATERAL
    UNNEST(COALESCE(wp.skills, ARRAY[]::TEXT[]))
    AS legacy(skill_name)
JOIN public.categories c
    ON LOWER(TRIM(c.name)) = LOWER(TRIM(wp.profession))
    OR LOWER(TRIM(c.slug)) = LOWER(TRIM(wp.profession))
JOIN public.skills s
    ON s.category_id = c.id
    AND LOWER(TRIM(s.name)) = LOWER(TRIM(legacy.skill_name))
WHERE
    c.is_active = TRUE
    AND s.is_active = TRUE
ON CONFLICT (worker_id, skill_id) DO NOTHING;


-- 5. Atomic function to replace worker skill mappings.
--
--    The Edge Function will call this with the service-role client.
--    All selected skills must belong to one active category.

CREATE OR REPLACE FUNCTION public.replace_worker_profile_skills(
    p_worker_id UUID,
    p_skill_ids UUID[]
)
RETURNS VOID
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = pg_catalog, public
AS $$
DECLARE
    v_requested_count INTEGER;
    v_valid_count INTEGER;
    v_category_count INTEGER;
    v_category_id UUID;
    v_profession TEXT;
    v_skill_names TEXT[];
BEGIN

    -- Ensure worker profile exists.

    IF NOT EXISTS (
        SELECT 1
        FROM public.worker_profiles wp
        WHERE wp.id = p_worker_id
    ) THEN
        RAISE EXCEPTION 'Worker profile not found';
    END IF;


    -- Treat NULL as an empty selection.

    IF p_skill_ids IS NULL OR CARDINALITY(p_skill_ids) = 0 THEN

        DELETE FROM public.worker_profile_skills
        WHERE worker_id = p_worker_id;

        UPDATE public.worker_profiles
        SET skills = ARRAY[]::TEXT[]
        WHERE id = p_worker_id;

        RETURN;
    END IF;


    -- Reject NULL IDs.

    IF ARRAY_POSITION(p_skill_ids, NULL) IS NOT NULL THEN
        RAISE EXCEPTION 'Skill IDs cannot contain NULL values';
    END IF;


    -- Count distinct requested IDs.

    SELECT COUNT(DISTINCT selected.skill_id)
    INTO v_requested_count
    FROM UNNEST(p_skill_ids) AS selected(skill_id);


    -- Validate that every requested skill exists and is active.

    SELECT
        COUNT(DISTINCT s.id),
        COUNT(DISTINCT s.category_id)
    INTO
        v_valid_count,
        v_category_count
    FROM public.skills s
    WHERE
        s.id = ANY(p_skill_ids)
        AND s.is_active = TRUE;


    IF v_valid_count <> v_requested_count THEN
        RAISE EXCEPTION
            'One or more selected skills are invalid or inactive';
    END IF;


    -- Option A: all selected skills must belong to one category.

    IF v_category_count <> 1 THEN
        RAISE EXCEPTION
            'Worker skills must belong to one category';
    END IF;


    -- Retrieve category and corresponding skill names.

    SELECT
        MIN(c.id::TEXT)::UUID,
        MIN(c.name),
        ARRAY_AGG(DISTINCT s.name ORDER BY s.name)
    INTO
        v_category_id,
        v_profession,
        v_skill_names
    FROM public.skills s
    JOIN public.categories c
        ON c.id = s.category_id
    WHERE
        s.id = ANY(p_skill_ids)
        AND s.is_active = TRUE
        AND c.is_active = TRUE;


    IF v_category_id IS NULL THEN
        RAISE EXCEPTION 'Selected category is inactive or unavailable';
    END IF;


    -- Replace mappings atomically.

    DELETE FROM public.worker_profile_skills
    WHERE worker_id = p_worker_id;

    INSERT INTO public.worker_profile_skills (
        worker_id,
        skill_id
    )
    SELECT
        p_worker_id,
        selected.skill_id
    FROM UNNEST(p_skill_ids) AS selected(skill_id)
    ON CONFLICT (worker_id, skill_id) DO NOTHING;


    -- Maintain legacy fields for backward compatibility.

    UPDATE public.worker_profiles
    SET
        profession = v_profession,
        skills = v_skill_names
    WHERE id = p_worker_id;

END;
$$;


-- 6. Restrict function execution to service_role.

REVOKE ALL ON FUNCTION
    public.replace_worker_profile_skills(UUID, UUID[])
FROM PUBLIC, anon, authenticated;

GRANT EXECUTE ON FUNCTION
    public.replace_worker_profile_skills(UUID, UUID[])
TO service_role;


-- ============================================================
-- End migration
-- ============================================================
