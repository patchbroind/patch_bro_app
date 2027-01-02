import { createClient } from "npm:@supabase/supabase-js@2";

type SupabaseAdmin = ReturnType<typeof createClient>;
type JsonCorsResponse = (
  body: Record<string, unknown>,
  status?: number,
) => Response;

export type WorkerProfileHandlerArgs = {
  req: Request;
  userId: string;
  workerProfileRoute: boolean;
  supabaseAdmin: SupabaseAdmin;
  jsonCorsResponse: JsonCorsResponse;
};

/**
 * Handles GET and PATCH requests for /worker/profile.
 * Returns null when this handler does not own the request.
 */
export async function handleWorkerProfileRequest({
  req,
  userId,
  workerProfileRoute,
  supabaseAdmin,
  jsonCorsResponse,
}: WorkerProfileHandlerArgs): Promise<Response | null> {

  if (
    req.method === "GET" &&
    workerProfileRoute
  ) {
    const {
      data: workerProfile,
      error: workerError,
    } = await supabaseAdmin
      .from("worker_profiles")
      .select(
        "id, profession, skills, about, " +
        "experience_years, availability_days, " +
        "available_today, available_tomorrow, " +
        "availability_schedule, avatar_url",
      )
      .eq("id", userId)
      .maybeSingle();

    if (workerError) {
      console.error(
        "Worker profile lookup failed:",
        workerError,
      );

      return jsonCorsResponse(
        {
          success: false,
          message: "Unable to load worker profile",
        },
        500,
      );
    }

    if (!workerProfile) {
      return jsonCorsResponse({
        success: true,
        message: "Worker profile not found",
        data: null,
      });
    }

    // ----------------------------------------------------------
    // Load normalized worker skill mappings.
    // ----------------------------------------------------------

    const {
      data: mappingRows,
      error: mappingError,
    } = await supabaseAdmin
      .from("worker_profile_skills")
      .select("skill_id")
      .eq("worker_id", userId);

    if (mappingError) {
      console.error(
        "Worker profile skill mapping lookup failed:",
        mappingError,
      );

      return jsonCorsResponse(
        {
          success: false,
          message: "Unable to load worker skill selections",
        },
        500,
      );
    }

    const skillIds = (mappingRows ?? []).map(
      (row) => String(row.skill_id),
    );

    let skillNames: string[] = [];
    let categoryId: string | null = null;

    if (skillIds.length > 0) {
      const {
        data: mappedSkills,
        error: mappedSkillsError,
      } = await supabaseAdmin
        .from("skills")
        .select("id, name, category_id")
        .in("id", skillIds);

      if (mappedSkillsError) {
        console.error(
          "Worker mapped skills lookup failed:",
          mappedSkillsError,
        );

        return jsonCorsResponse(
          {
            success: false,
            message: "Unable to load worker skill details",
          },
          500,
        );
      }

      const categoryIds = [
        ...new Set(
          (mappedSkills ?? []).map(
            (skill) => String(skill.category_id),
          ),
        ),
      ];

      if (categoryIds.length > 1) {
        console.error(
          "Worker profile contains skills from multiple categories:",
          userId,
        );

        return jsonCorsResponse(
          {
            success: false,
            message: "Worker skill category data is inconsistent",
          },
          500,
        );
      }

      categoryId = categoryIds[0] ?? null;

      skillNames = (mappedSkills ?? []).map(
        (skill) => String(skill.name),
      );
    }

    return jsonCorsResponse({
      success: true,
      message: "Worker profile loaded successfully",
      data: {
        ...workerProfile,

        // Normalized fields.
        category_id: categoryId,
        skill_ids: skillIds,
        skill_names: skillNames,
      },
    });
  }


  if (
    req.method === "PATCH" &&
    workerProfileRoute
  ) {
    let body: Record<string, unknown>;

    try {
      const parsedBody = await req.json();

      if (
        !parsedBody ||
        typeof parsedBody !== "object" ||
        Array.isArray(parsedBody)
      ) {
        return jsonCorsResponse(
          {
            success: false,
            message: "Invalid request body",
          },
          400,
        );
      }

      body = parsedBody as Record<string, unknown>;
    } catch {
      return jsonCorsResponse(
        {
          success: false,
          message: "Invalid request body",
        },
        400,
      );
    }

    const hasField = (key: string): boolean =>
      Object.prototype.hasOwnProperty.call(body, key);

    // ------------------------------------------------------------
    // Load existing worker profile.
    // ------------------------------------------------------------

    const {
      data: existingProfile,
      error: existingProfileError,
    } = await supabaseAdmin
      .from("worker_profiles")
      .select(
        "id, profession, skills, about, " +
        "experience_years, availability_days, " +
        "available_today, available_tomorrow, " +
        "availability_schedule, avatar_url",
      )
      .eq("id", userId)
      .maybeSingle();

    if (existingProfileError) {
      console.error(
        "Existing worker profile lookup failed:",
        existingProfileError,
      );

      return jsonCorsResponse(
        {
          success: false,
          message: "Unable to load existing worker profile",
        },
        500,
      );
    }

    // ------------------------------------------------------------
    // Profession
    // ------------------------------------------------------------

    let profession =
      existingProfile?.profession ?? "";

    if (hasField("profession")) {
      if (typeof body.profession !== "string") {
        return jsonCorsResponse(
          {
            success: false,
            message: "Invalid profession",
          },
          400,
        );
      }

      profession = body.profession.trim();

      if (!profession) {
        return jsonCorsResponse(
          {
            success: false,
            message: "Profession is required",
          },
          400,
        );
      }
    }

    // A new worker profile requires profession.
    if (!existingProfile && !profession) {
      return jsonCorsResponse(
        {
          success: false,
          message: "Profession is required",
        },
        400,
      );
    }

    // ------------------------------------------------------------
    // Skills
    // ------------------------------------------------------------

    let skills: string[] =
      existingProfile?.skills ?? [];

    if (hasField("skills")) {
      if (!Array.isArray(body.skills)) {
        return jsonCorsResponse(
          {
            success: false,
            message: "Skills must be an array",
          },
          400,
        );
      }

      skills = body.skills
        .filter(
          (item): item is string =>
            typeof item === "string",
        )
        .map((item) => item.trim())
        .filter((item) => item.length > 0);
    }

    // ------------------------------------------------------------
    // Normalized category and skill IDs
    // ------------------------------------------------------------

    let skillIds: string[] | null = null;

    if (hasField("skill_ids")) {
      if (!Array.isArray(body.skill_ids)) {
        return jsonCorsResponse(
          {
            success: false,
            message: "skill_ids must be an array",
          },
          400,
        );
      }

      const uuidPattern =
        /^[0-9a-f]{8}-[0-9a-f]{4}-[1-8][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i;

      // An empty list with no category means this request is not
      // changing skills. This supports availability-only updates
      // from legacy worker profiles.
      if (
        body.skill_ids.length === 0 &&
        (typeof body.category_id !== "string" ||
          body.category_id.trim().length === 0)
      ) {
        skillIds = null;
      } else {
        if (body.skill_ids.length === 0) {
          return jsonCorsResponse(
            {
              success: false,
              message: "Please select at least one skill",
            },
            400,
          );
        }

        if (
          body.skill_ids.some(
            (id) =>
              typeof id !== "string" ||
              !uuidPattern.test(id),
          )
        ) {
          return jsonCorsResponse(
            {
              success: false,
              message: "One or more skill IDs are invalid",
            },
            400,
          );
        }

        skillIds = (body.skill_ids as string[]).map(
          (id) => id.trim(),
        );

        if (new Set(skillIds).size !== skillIds.length) {
          return jsonCorsResponse(
            {
              success: false,
              message: "Duplicate skill IDs are not allowed",
            },
            400,
          );
        }

        if (
          typeof body.category_id !== "string" ||
          !uuidPattern.test(body.category_id)
        ) {
          return jsonCorsResponse(
            {
              success: false,
              message: "A valid category_id is required",
            },
            400,
          );
        }

        const categoryId = body.category_id.trim();

        const {
          data: selectedSkillRows,
          error: selectedSkillsError,
        } = await supabaseAdmin
          .from("skills")
          .select("id, name, category_id, is_active")
          .in("id", skillIds);

        if (selectedSkillsError) {
          console.error(
            "Selected worker skills validation failed:",
            selectedSkillsError,
          );

          return jsonCorsResponse(
            {
              success: false,
              message: "Unable to validate selected skills",
            },
            500,
          );
        }

        if (
          !selectedSkillRows ||
          selectedSkillRows.length !== skillIds.length
        ) {
          return jsonCorsResponse(
            {
              success: false,
              message: "One or more selected skills do not exist",
            },
            400,
          );
        }

        const invalidSkill = selectedSkillRows.some(
          (skill) =>
            skill.is_active !== true ||
            String(skill.category_id) !== categoryId,
        );

        if (invalidSkill) {
          return jsonCorsResponse(
            {
              success: false,
              message:
                "All selected skills must be active and belong to the selected category",
            },
            400,
          );
        }

        const {
          data: selectedCategory,
          error: selectedCategoryError,
        } = await supabaseAdmin
          .from("categories")
          .select("id, name, is_active")
          .eq("id", categoryId)
          .maybeSingle();

        if (selectedCategoryError) {
          console.error(
            "Selected worker category lookup failed:",
            selectedCategoryError,
          );

          return jsonCorsResponse(
            {
              success: false,
              message: "Unable to validate selected category",
            },
            500,
          );
        }

        if (
          !selectedCategory ||
          selectedCategory.is_active !== true
        ) {
          return jsonCorsResponse(
            {
              success: false,
              message: "Selected category is unavailable",
            },
            400,
          );
        }

        // Use canonical catalogue names for legacy compatibility.
        profession = String(selectedCategory.name);

        skills = selectedSkillRows.map(
          (skill) => String(skill.name),
        );
      }
    }

    // ------------------------------------------------------------
    // About
    // ------------------------------------------------------------

    let about = existingProfile?.about ?? "";

    if (hasField("about")) {
      if (typeof body.about !== "string") {
        return jsonCorsResponse(
          {
            success: false,
            message: "Invalid about information",
          },
          400,
        );
      }

      about = body.about.trim();
    }

    // ------------------------------------------------------------
    // Experience years
    // ------------------------------------------------------------

    let experienceYears =
      existingProfile?.experience_years ?? 0;

    if (hasField("experience_years")) {
      experienceYears = Number(body.experience_years);
    } else if (!existingProfile) {
      return jsonCorsResponse(
        {
          success: false,
          message: "Experience years are required",
        },
        400,
      );
    }

    if (
      !Number.isInteger(experienceYears) ||
      experienceYears < 0
    ) {
      return jsonCorsResponse(
        {
          success: false,
          message:
            "Experience years must be a valid non-negative integer",
        },
        400,
      );
    }

    // ------------------------------------------------------------
    // Availability days
    // ------------------------------------------------------------

    let availabilityDays: string[] =
      existingProfile?.availability_days ?? [];

    if (hasField("availability_days")) {
      if (!Array.isArray(body.availability_days)) {
        return jsonCorsResponse(
          {
            success: false,
            message: "Availability days must be an array",
          },
          400,
        );
      }

      availabilityDays = body.availability_days
        .filter(
          (item): item is string =>
            typeof item === "string",
        )
        .map((item) => item.trim())
        .filter((item) => item.length > 0);
    }

    // ------------------------------------------------------------
    // Available today
    // ------------------------------------------------------------

    let availableToday =
      existingProfile?.available_today ?? false;

    if (hasField("available_today")) {
      if (typeof body.available_today !== "boolean") {
        return jsonCorsResponse(
          {
            success: false,
            message: "available_today must be a boolean",
          },
          400,
        );
      }

      availableToday = body.available_today;
    }

    // ------------------------------------------------------------
    // Available tomorrow
    // ------------------------------------------------------------

    let availableTomorrow =
      existingProfile?.available_tomorrow ?? false;

    if (hasField("available_tomorrow")) {
      if (typeof body.available_tomorrow !== "boolean") {
        return jsonCorsResponse(
          {
            success: false,
            message: "available_tomorrow must be a boolean",
          },
          400,
        );
      }

      availableTomorrow = body.available_tomorrow;
    }

    // ------------------------------------------------------------
    // Availability schedule
    // ------------------------------------------------------------

    let availabilitySchedule:
      Record<string, Record<string, string>> =
        existingProfile?.availability_schedule ?? {};

    if (hasField("availability_schedule")) {
      const schedule = body.availability_schedule;

      if (
        schedule === null ||
        typeof schedule !== "object" ||
        Array.isArray(schedule)
      ) {
        return jsonCorsResponse(
          {
            success: false,
            message: "Invalid availability schedule",
          },
          400,
        );
      }

      availabilitySchedule =
        schedule as Record<string, Record<string, string>>;
    }

    // ------------------------------------------------------------
    // Save worker profile.
    //
    // All existing fields are included so that an availability-only
    // update does not overwrite unrelated profile information.
    // ------------------------------------------------------------

    const {
      data: updatedWorkerProfile,
      error: updateWorkerError,
    } = await supabaseAdmin
      .from("worker_profiles")
      .upsert(
        {
          id: userId,
          profession,
          skills,
          about,
          experience_years: experienceYears,
          availability_days: availabilityDays,
          available_today: availableToday,
          available_tomorrow: availableTomorrow,
          availability_schedule: availabilitySchedule,
          avatar_url: existingProfile?.avatar_url ?? null,
        },
        {
          onConflict: "id",
        },
      )
      .select(
        "id, profession, skills, about, " +
        "experience_years, availability_days, " +
        "available_today, available_tomorrow, " +
        "availability_schedule, avatar_url",
      )
      .single();

    if (
      updateWorkerError ||
      !updatedWorkerProfile
    ) {
      console.error(
        "Worker profile update failed:",
        updateWorkerError,
      );

      return jsonCorsResponse(
        {
          success: false,
          message: "Failed to save worker profile",
        },
        500,
      );
    }


    // ------------------------------------------------------------
    // Synchronize normalized worker skill mappings.
    // ------------------------------------------------------------

    if (skillIds !== null) {
      const {
        error: replaceSkillsError,
      } = await supabaseAdmin.rpc(
        "replace_worker_profile_skills",
        {
          p_worker_id: userId,
          p_skill_ids: skillIds,
        },
      );

      if (replaceSkillsError) {
        console.error(
          "Worker profile skill mapping update failed:",
          replaceSkillsError,
        );

        return jsonCorsResponse(
          {
            success: false,
            message: "Failed to save worker skill selections",
          },
          500,
        );
      }
    }

    // ------------------------------------------------------------
    // Reload profile after normalized skill synchronization.
    // ------------------------------------------------------------

    const {
      data: finalWorkerProfile,
      error: finalProfileError,
    } = await supabaseAdmin
      .from("worker_profiles")
      .select(
        "id, profession, skills, about, " +
        "experience_years, availability_days, " +
        "available_today, available_tomorrow, " +
        "availability_schedule, avatar_url",
      )
      .eq("id", userId)
      .single();

    if (finalProfileError || !finalWorkerProfile) {
      console.error(
        "Final worker profile lookup failed:",
        finalProfileError,
      );

      return jsonCorsResponse(
        {
          success: false,
          message: "Profile saved but unable to reload profile",
        },
        500,
      );
    }

    const {
      data: finalMappingRows,
      error: finalMappingError,
    } = await supabaseAdmin
      .from("worker_profile_skills")
      .select("skill_id")
      .eq("worker_id", userId);

    if (finalMappingError) {
      console.error(
        "Final worker skill mapping lookup failed:",
        finalMappingError,
      );

      return jsonCorsResponse(
        {
          success: false,
          message: "Profile saved but unable to reload skill selections",
        },
        500,
      );
    }

    const finalSkillIds = (finalMappingRows ?? []).map(
      (row) => String(row.skill_id),
    );

    let finalCategoryId: string | null = null;
    let finalSkillNames: string[] = [];

    if (finalSkillIds.length > 0) {
      const {
        data: finalSkills,
        error: finalSkillsError,
      } = await supabaseAdmin
        .from("skills")
        .select("id, name, category_id")
        .in("id", finalSkillIds);

      if (finalSkillsError) {
        console.error(
          "Final worker skill details lookup failed:",
          finalSkillsError,
        );

        return jsonCorsResponse(
          {
            success: false,
            message: "Unable to reload worker skill details",
          },
          500,
        );
      }

      const categoryIds = [
        ...new Set(
          (finalSkills ?? []).map(
            (skill) => String(skill.category_id),
          ),
        ),
      ];

      if (categoryIds.length > 1) {
        return jsonCorsResponse(
          {
            success: false,
            message: "Worker skill category data is inconsistent",
          },
          500,
        );
      }

      finalCategoryId = categoryIds[0] ?? null;

      finalSkillNames = (finalSkills ?? []).map(
        (skill) => String(skill.name),
      );
    }

    return jsonCorsResponse({
      success: true,
      message: "Worker profile saved successfully",
      data: {
        ...finalWorkerProfile,
        category_id: finalCategoryId,
        skill_ids: finalSkillIds,
        skill_names: finalSkillNames,
      },
    });
  }

  return null;
}
