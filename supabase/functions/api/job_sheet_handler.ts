
import { createClient } from "npm:@supabase/supabase-js@2";

type SupabaseAdmin = ReturnType<typeof createClient>;

type HandlerParams = {
  req: Request;
  jobId: string;
  userId: string;
  supabaseAdmin: SupabaseAdmin;
  jsonCorsResponse: (
    body: Record<string, unknown>,
    status?: number,
  ) => Response;
};

const BUCKET = "job-media";

const MAX_IMAGES = 5;
const MAX_IMAGE_SIZE = 6 * 1024 * 1024;
const MAX_AUDIO_SIZE = 10 * 1024 * 1024;

const IMAGE_TYPES = new Set([
  "image/jpeg",
  "image/jpg",
  "image/png",
  "image/webp",
]);

const AUDIO_TYPES = new Set([
  "audio/m4a",
  "audio/mp4",
  "audio/aac",
  "audio/x-m4a",
  "audio/mpeg",
  "audio/mp3",
  "audio/wav",
  "audio/x-wav",
  "audio/webm",
  "audio/ogg",
]);

type SheetType = "work_confirmation" | "work_completion";

function isSheetType(value: string | null): value is SheetType {
  return value === "work_confirmation" || value === "work_completion";
}

function getExtension(mime: string): string {
  const extensions: Record<string, string> = {
    "image/jpeg": "jpg",
    "image/jpg": "jpg",
    "image/png": "png",
    "image/webp": "webp",
    "audio/m4a": "m4a",
    "audio/x-m4a": "m4a",
    "audio/mp4": "m4a",
    "audio/aac": "aac",
    "audio/mpeg": "mp3",
    "audio/mp3": "mp3",
    "audio/wav": "wav",
    "audio/x-wav": "wav",
    "audio/webm": "webm",
    "audio/ogg": "ogg",
  };

  return extensions[mime.toLowerCase()] ?? "bin";
}

function requiredString(form: FormData, key: string): string | null {
  const value = form.get(key);

  if (typeof value !== "string") return null;

  const result = value.trim();
  return result.length > 0 ? result : null;
}

function optionalString(form: FormData, key: string): string | null {
  const value = form.get(key);

  if (typeof value !== "string") return null;

  const result = value.trim();
  return result.length > 0 ? result : null;
}

async function signMedia(
  admin: SupabaseAdmin,
  rows: Record<string, unknown>[],
): Promise<Record<string, unknown>[]> {
  const result: Record<string, unknown>[] = [];

  for (const row of rows) {
    const path = String(row.storage_path ?? "");

    if (!path) continue;

    const { data, error } = await admin.storage
      .from(BUCKET)
      .createSignedUrl(path, 3600);

    if (error || !data?.signedUrl) {
      console.error("Job Sheet media signing failed:", error);
      continue;
    }

    result.push({
      media_type: row.media_type,
      url: data.signedUrl,
      mime_type: row.mime_type,
      file_size: row.file_size,
      sort_order: row.sort_order,
    });
  }

  return result;
}

async function getSheet(
  admin: SupabaseAdmin,
  jobId: string,
  sheetType: SheetType,
) {
  return await admin
    .from("job_sheets")
    .select("*")
    .eq("job_id", jobId)
    .eq("sheet_type", sheetType)
    .maybeSingle();
}

async function fetchSheetResponse(
  admin: SupabaseAdmin,
  jobId: string,
  sheetType: SheetType,
  jsonCorsResponse: HandlerParams["jsonCorsResponse"],
) {
  const { data: savedSheet, error: sheetError } = await getSheet(
    admin,
    jobId,
    sheetType,
  );

  if (sheetError) {
    console.error("Job Sheet fetch failed:", sheetError);

    return jsonCorsResponse(
      {
        success: false,
        message: "Unable to load Job Sheet",
      },
      500,
    );
  }

  if (!savedSheet) {
    return jsonCorsResponse({
      success: true,
      message: "No Job Sheet submitted yet",
      data: null,
    });
  }

  const { data: media, error: mediaError } = await admin
    .from("job_sheet_media")
    .select("media_type, storage_path, mime_type, file_size, sort_order")
    .eq("job_sheet_id", savedSheet.id)
    .order("sort_order", { ascending: true });

  if (mediaError) {
    console.error("Job Sheet media fetch failed:", mediaError);

    return jsonCorsResponse(
      {
        success: false,
        message: "Unable to load Job Sheet attachments",
      },
      500,
    );
  }

  const snapshot = (savedSheet.job_snapshot ?? {}) as Record<string, unknown>;

  const originalRows = Array.isArray(snapshot.original_media)
    ? snapshot.original_media as Record<string, unknown>[]
    : [];

  const [originalSigned, workerSigned, workerProfile] = await Promise.all([
    signMedia(admin, originalRows),
    signMedia(admin, (media ?? []) as Record<string, unknown>[]),
    admin
      .from("profiles")
      .select("name")
      .eq("id", savedSheet.worker_id)
      .maybeSingle(),
  ]);

  const signedWorkerMedia = workerSigned;

  return jsonCorsResponse({
    success: true,
    message: "Job Sheet fetched successfully",
    data: {
      id: savedSheet.id,
      job_id: savedSheet.job_id,
      worker_id: savedSheet.worker_id,
      employer_id: savedSheet.employer_id,
      sheet_type: savedSheet.sheet_type,
      confirmation_status: savedSheet.confirmation_status,
      confirmed_by: savedSheet.confirmed_by,
      confirmed_at: savedSheet.confirmed_at,
      employer_response: savedSheet.employer_response,
      confirmation_requested_at: savedSheet.confirmation_requested_at,
      version: savedSheet.version,
      work_summary: savedSheet.work_summary,
      additional_notes: savedSheet.additional_notes,
      materials_used: savedSheet.materials_used,
      submitted_at: savedSheet.submitted_at,
      worker_name: workerProfile.data?.name ?? "Worker",
      original_job: {
        ...snapshot,
        original_media: originalSigned,
      },
      worker_media: {
        images: signedWorkerMedia.filter(
          (item) => item.media_type === "image",
        ),
        audio: signedWorkerMedia.find(
          (item) => item.media_type === "audio",
        ) ?? null,
      },
    },
  });
}

export async function handleJobSheetRequest({
  req,
  jobId,
  userId,
  supabaseAdmin,
  jsonCorsResponse,
}: HandlerParams): Promise<Response> {
  const url = new URL(req.url);
  const isConfirmationRoute = url.pathname.endsWith("/job-sheet/confirmation");

  if (
    req.method !== "GET" &&
    req.method !== "POST" &&
    !(req.method === "PATCH" && isConfirmationRoute)
  ) {
    return jsonCorsResponse(
      { success: false, message: "Method not allowed" },
      405,
    );
  }

  // ------------------------------------------------------------
  // VERIFY JOB AND ASSIGNED PARTIES
  // ------------------------------------------------------------

  const { data: job, error: jobError } = await supabaseAdmin
    .from("jobs")
    .select(`
      id,
      employer_id,
      category,
      skill,
      scheduled_date,
      scheduled_time,
      scheduled_slots,
      latitude,
      longitude,
      location_address,
      description,
      status,
      created_at,
      updated_at,
      accepted_worker_id,
      worker_progress_status
    `)
    .eq("id", jobId)
    .maybeSingle();

  if (jobError) {
    console.error("Job Sheet job lookup failed:", jobError);

    return jsonCorsResponse(
      { success: false, message: "Unable to verify job" },
      500,
    );
  }

  if (!job) {
    return jsonCorsResponse(
      { success: false, message: "Job not found" },
      404,
    );
  }

  const isWorker = job.accepted_worker_id === userId;
  const isEmployer = job.employer_id === userId;

  if (!isWorker && !isEmployer) {
    return jsonCorsResponse(
      {
        success: false,
        message: "You are not allowed to access this Job Sheet",
      },
      403,
    );
  }

  // ============================================================
  // EMPLOYER CONFIRMATION / REQUEST CHANGES
  // ============================================================

  if (req.method === "PATCH" && isConfirmationRoute) {
    if (!isEmployer) {
      return jsonCorsResponse(
        {
          success: false,
          message: "Only the employer can confirm a Job Sheet",
        },
        403,
      );
    }

    let body: {
      sheet_type?: string;
      action?: string;
      message?: string;
    };

    try {
      body = await req.json();
    } catch {
      return jsonCorsResponse(
        { success: false, message: "Invalid request body" },
        400,
      );
    }

    const sheetType = body.sheet_type;
    const action = body.action;
    const message = typeof body.message === "string"
      ? body.message.trim()
      : null;

    if (!isSheetType(sheetType ?? null)) {
      return jsonCorsResponse(
        { success: false, message: "Invalid Job Sheet type" },
        400,
      );
    }

    if (action !== "confirm" && action !== "request_changes") {
      return jsonCorsResponse(
        {
          success: false,
          message: "Action must be confirm or request_changes",
        },
        400,
      );
    }

    if (action === "request_changes" && (!message || message.length < 3)) {
      return jsonCorsResponse(
        {
          success: false,
          message: "Please provide a reason for requesting changes",
        },
        400,
      );
    }

    const { data: sheet, error: sheetError } = await getSheet(
      supabaseAdmin,
      jobId,
      sheetType,
    );

    if (sheetError) {
      console.error("Confirmation sheet lookup failed:", sheetError);

      return jsonCorsResponse(
        { success: false, message: "Unable to load Job Sheet" },
        500,
      );
    }

    if (!sheet) {
      return jsonCorsResponse(
        { success: false, message: "Job Sheet has not been submitted" },
        404,
      );
    }

    if (sheet.confirmation_status !== "pending") {
      return jsonCorsResponse(
        {
          success: false,
          message: "This Job Sheet has already been reviewed",
        },
        409,
      );
    }

    // Atomic review: updates sheet and job status in one database transaction.
    const { error: reviewError } = await supabaseAdmin.rpc(
      "review_job_sheet_atomic",
      {
        p_sheet_id: sheet.id,
        p_employer_id: userId,
        p_action: action,
        p_message: message,
      },
    );

    if (reviewError) {
      console.error("Atomic Job Sheet review failed:", reviewError);
      const errorMessage = reviewError.message ?? "";
      const conflict =
        errorMessage.includes("already been reviewed") ||
        errorMessage.includes("not awaiting") ||
        errorMessage.includes("Unauthorized") ||
        errorMessage.includes("not found");

      return jsonCorsResponse(
        {
          success: false,
          message: conflict ? errorMessage : "Failed to review Job Sheet",
        },
        conflict ? 409 : 500,
      );
    }

    const { data: updatedSheet, error: updatedSheetError } = await getSheet(
      supabaseAdmin,
      jobId,
      sheetType,
    );

    if (updatedSheetError || !updatedSheet) {
      console.error("Reviewed Job Sheet fetch failed:", updatedSheetError);
      return jsonCorsResponse(
        {
          success: false,
          message: "Review completed, but failed to reload Job Sheet",
        },
        500,
      );
    }

    return jsonCorsResponse({
      success: true,
      message: action === "confirm"
        ? sheetType === "work_confirmation"
          ? "Work Confirmation Sheet confirmed"
          : "Work Completion Sheet confirmed. Job completed."
        : "Changes requested successfully",
      data: updatedSheet,
    });
  }

  // ============================================================
  // CREATE / RESUBMIT JOB SHEET
  // ============================================================

  if (req.method === "POST") {
    if (!isWorker) {
      return jsonCorsResponse(
        {
          success: false,
          message: "Only the assigned worker can submit this Job Sheet",
        },
        403,
      );
    }

    let form: FormData;

    try {
      form = await req.formData();
    } catch {
      return jsonCorsResponse(
        { success: false, message: "Invalid multipart form data" },
        400,
      );
    }

    const sheetTypeValue = requiredString(form, "sheet_type");

    if (!isSheetType(sheetTypeValue)) {
      return jsonCorsResponse(
        {
          success: false,
          message: "sheet_type must be work_confirmation or work_completion",
        },
        400,
      );
    }

    const sheetType = sheetTypeValue;

    const workSummary = requiredString(form, "work_summary");
    const additionalNotes = optionalString(form, "additional_notes");
    const materialsUsed = optionalString(form, "materials_used");

    if (!workSummary || workSummary.length < 5) {
      return jsonCorsResponse(
        {
          success: false,
          message: "Work summary must contain at least 5 characters",
        },
        400,
      );
    }

    const jobStatus = String(job.status);

    // Work Confirmation must be created before work begins.
    if (sheetType === "work_confirmation") {
      if (job.worker_progress_status !== "reached") {
        return jsonCorsResponse(
          {
            success: false,
            message: "You must reach the job location first",
          },
          409,
        );
      }

      if (!["assigned", "job_sheet_pending"].includes(jobStatus)) {
        return jsonCorsResponse(
          {
            success: false,
            message: "Work Confirmation Sheet is not available at this stage",
          },
          409,
        );
      }
    }

    // Work Completion must be created after work has started.
    if (sheetType === "work_completion") {
      if (jobStatus !== "in_progress") {
        return jsonCorsResponse(
          {
            success: false,
            message: "Work must be started before creating the Completion Sheet",
          },
          409,
        );
      }

      if (job.worker_progress_status !== "reached") {
        return jsonCorsResponse(
          {
            success: false,
            message: "Worker must have reached the job location",
          },
          409,
        );
      }
    }

    const images = form.getAll("images").filter(
      (item): item is File => item instanceof File,
    );

    const audioValue = form.get("audio");
    const audio = audioValue instanceof File ? audioValue : null;

    if (images.length > MAX_IMAGES) {
      return jsonCorsResponse(
        {
          success: false,
          message: `Maximum ${MAX_IMAGES} images are allowed`,
        },
        400,
      );
    }

    for (const image of images) {
      if (!IMAGE_TYPES.has(image.type.toLowerCase())) {
        return jsonCorsResponse(
          {
            success: false,
            message: `Unsupported image format: ${image.type}`,
          },
          400,
        );
      }

      if (image.size <= 0 || image.size > MAX_IMAGE_SIZE) {
        return jsonCorsResponse(
          {
            success: false,
            message: "Each image must be 6 MB or smaller",
          },
          400,
        );
      }
    }

    if (audio) {
      if (!AUDIO_TYPES.has(audio.type.toLowerCase())) {
        return jsonCorsResponse(
          {
            success: false,
            message: `Unsupported audio format: ${audio.type}`,
          },
          400,
        );
      }

      if (audio.size <= 0 || audio.size > MAX_AUDIO_SIZE) {
        return jsonCorsResponse(
          {
            success: false,
            message: "Voice recording must be 10 MB or smaller",
          },
          400,
        );
      }
    }

    // Fetch the original employer attachments.
    const { data: originalMedia, error: originalMediaError } =
      await supabaseAdmin
        .from("job_media")
        .select("media_type, storage_path, mime_type, file_size, sort_order")
        .eq("job_id", jobId)
        .order("sort_order", { ascending: true });

    if (originalMediaError) {
      console.error("Original job media lookup failed:", originalMediaError);

      return jsonCorsResponse(
        {
          success: false,
          message: "Unable to load original job attachments",
        },
        500,
      );
    }

    const jobSnapshot = {
      id: job.id,
      employer_id: job.employer_id,
      category: job.category,
      skill: job.skill,
      scheduled_date: job.scheduled_date,
      scheduled_time: job.scheduled_time,
      scheduled_slots: job.scheduled_slots,
      latitude: job.latitude,
      longitude: job.longitude,
      location_address: job.location_address,
      description: job.description,
      status: job.status,
      created_at: job.created_at,
      updated_at: job.updated_at,
      original_media: originalMedia ?? [],
    };

    // Check whether this is a resubmission after changes were requested.
    const { data: existingSheet, error: existingSheetError } =
      await getSheet(supabaseAdmin, jobId, sheetType);

    if (existingSheetError) {
      console.error("Existing Job Sheet lookup failed:", existingSheetError);

      return jsonCorsResponse(
        { success: false, message: "Unable to verify existing Job Sheet" },
        500,
      );
    }

    if (
      existingSheet &&
      existingSheet.confirmation_status !== "changes_requested"
    ) {
      return jsonCorsResponse(
        {
          success: false,
          message: "A Job Sheet of this type already exists",
        },
        409,
      );
    }

    // Create an initial sheet row first (needed for storage path). On failure
    // it is removed. For resubmission, keep the old sheet/media untouched
    // until replacement uploads and media rows have succeeded.
    let sheet: Record<string, unknown>;
    const submittedAt = new Date().toISOString();

    if (existingSheet) {
      sheet = existingSheet;
    } else {
      const { data: insertedSheet, error: insertError } = await supabaseAdmin
        .from("job_sheets")
        .insert({
          job_id: jobId,
          worker_id: userId,
          employer_id: job.employer_id,
          sheet_type: sheetType,
          confirmation_status: "pending",
          confirmation_requested_at: submittedAt,
          version: 1,
          work_summary: workSummary,
          additional_notes: additionalNotes,
          materials_used: materialsUsed,
          job_snapshot: jobSnapshot,
          submitted_at: submittedAt,
        })
        .select("*")
        .single();

      if (insertError || !insertedSheet) {
        if (insertError?.code === "23505") {
          return jsonCorsResponse(
            { success: false, message: "A Job Sheet of this type already exists" },
            409,
          );
        }
        console.error("Job Sheet insert failed:", insertError);
        return jsonCorsResponse(
          { success: false, message: "Failed to create Job Sheet" },
          500,
        );
      }
      sheet = insertedSheet;
    }

    const sheetId = String(sheet.id);
    const uploadedPaths: string[] = [];
    const mediaRows: Record<string, unknown>[] = [];
    let insertedMediaRows = false;

    // Capture existing media before uploading. They remain intact until commit.
    let oldMediaRows: Record<string, unknown>[] = [];
    if (existingSheet) {
      const { data, error } = await supabaseAdmin
        .from("job_sheet_media")
        .select("storage_path, media_type, mime_type, file_size, sort_order")
        .eq("job_sheet_id", sheetId);
      if (error) {
        console.error("Existing sheet media lookup failed:", error);
        return jsonCorsResponse(
          { success: false, message: "Unable to load existing attachments" },
          500,
        );
      }
      oldMediaRows = (data ?? []) as Record<string, unknown>[];
    }

    try {
      for (let index = 0; index < images.length; index++) {
        const image = images[index];
        const mime = image.type.toLowerCase();
        const path =
          `${jobId}/job-sheets/${sheetId}/images/${crypto.randomUUID()}.${getExtension(mime)}`;

        const { error } = await supabaseAdmin.storage.from(BUCKET).upload(
          path,
          new Uint8Array(await image.arrayBuffer()),
          { contentType: mime, upsert: false },
        );
        if (error) throw error;

        uploadedPaths.push(path);
        mediaRows.push({
          job_sheet_id: sheetId,
          media_type: "image",
          storage_path: path,
          mime_type: mime,
          file_size: image.size,
          sort_order: index,
        });
      }

      if (audio) {
        const mime = audio.type.toLowerCase();
        const path =
          `${jobId}/job-sheets/${sheetId}/audio/${crypto.randomUUID()}.${getExtension(mime)}`;

        const { error } = await supabaseAdmin.storage.from(BUCKET).upload(
          path,
          new Uint8Array(await audio.arrayBuffer()),
          { contentType: mime, upsert: false },
        );
        if (error) throw error;

        uploadedPaths.push(path);
        mediaRows.push({
          job_sheet_id: sheetId,
          media_type: "audio",
          storage_path: path,
          mime_type: mime,
          file_size: audio.size,
          sort_order: 0,
        });
      }

      if (mediaRows.length > 0) {
        const { error } = await supabaseAdmin
          .from("job_sheet_media")
          .insert(mediaRows);
        if (error) throw error;
        insertedMediaRows = true;
      }
    } catch (error) {
      console.error("Job Sheet attachment upload failed:", error);

      if (insertedMediaRows) {
        await supabaseAdmin.from("job_sheet_media")
          .delete().in("storage_path", uploadedPaths);
      }
      if (uploadedPaths.length > 0) {
        await supabaseAdmin.storage.from(BUCKET).remove(uploadedPaths);
      }
      if (!existingSheet) {
        await supabaseAdmin.from("job_sheets").delete().eq("id", sheetId);
      }

      return jsonCorsResponse(
        { success: false, message: "Failed to upload Job Sheet attachments" },
        500,
      );
    }

    // Save metadata only after all new attachments are safely uploaded.
    if (existingSheet) {
      const { data: updatedSheet, error: updateError } = await supabaseAdmin
        .from("job_sheets")
        .update({
          work_summary: workSummary,
          additional_notes: additionalNotes,
          materials_used: materialsUsed,
          job_snapshot: jobSnapshot,
          confirmation_status: "pending",
          confirmed_by: null,
          confirmed_at: null,
          employer_response: null,
          confirmation_requested_at: submittedAt,
          version: Number(existingSheet.version ?? 1) + 1,
          submitted_at: submittedAt,
        })
        .eq("id", existingSheet.id)
        .eq("confirmation_status", "changes_requested")
        .select("*")
        .maybeSingle();

      if (updateError || !updatedSheet) {
        console.error("Job Sheet resubmission update failed:", updateError);
        if (uploadedPaths.length > 0) {
          await supabaseAdmin.from("job_sheet_media")
            .delete().in("storage_path", uploadedPaths);
          await supabaseAdmin.storage.from(BUCKET).remove(uploadedPaths);
        }
        return jsonCorsResponse(
          { success: false, message: "Failed to resubmit Job Sheet. Previous submission was preserved." },
          updateError ? 500 : 409,
        );
      }
      sheet = updatedSheet;


    }

    // Update lifecycle status with a guarded transition.
    const nextStatus = sheetType === "work_confirmation"
      ? "job_sheet_pending"
      : "completion_pending";

    const expectedStatuses = sheetType === "work_confirmation"
      ? existingSheet
        ? ["job_sheet_pending"]
        : ["assigned"]
      : ["in_progress"];

    const { data: statusUpdated, error: jobStatusError } = await supabaseAdmin
      .from("jobs")
      .update({ status: nextStatus })
      .eq("id", jobId)
      .in("status", expectedStatuses)
      .select("id")
      .maybeSingle();

    if (jobStatusError || !statusUpdated) {
      console.error("Guarded job status update failed:", jobStatusError);

      // Best-effort rollback of newly submitted content.
      if (uploadedPaths.length > 0) {
        await supabaseAdmin.from("job_sheet_media")
          .delete().in("storage_path", uploadedPaths);
        await supabaseAdmin.storage.from(BUCKET).remove(uploadedPaths);
      }

      if (!existingSheet) {
        await supabaseAdmin.from("job_sheets").delete().eq("id", sheetId);
      } else {
        await supabaseAdmin.from("job_sheets")
          .update({
            work_summary: existingSheet.work_summary,
            additional_notes: existingSheet.additional_notes,
            materials_used: existingSheet.materials_used,
            job_snapshot: existingSheet.job_snapshot,
            confirmation_status: "changes_requested",
            confirmed_by: existingSheet.confirmed_by,
            confirmed_at: existingSheet.confirmed_at,
            employer_response: existingSheet.employer_response,
            confirmation_requested_at: existingSheet.confirmation_requested_at,
            version: existingSheet.version,
            submitted_at: existingSheet.submitted_at,
          })
          .eq("id", sheetId);
      }

      return jsonCorsResponse(
        { success: false, message: "Job status changed. Please refresh and try again." },
        409,
      );
    }

    if (existingSheet) {
      // Cleanup old attachments only after the guarded job transition succeeds.
      const oldPaths = oldMediaRows
        .map((row) => String(row.storage_path ?? ""))
        .filter(Boolean);
      if (oldPaths.length > 0) {
        const { error: deleteRowsError } = await supabaseAdmin
          .from("job_sheet_media")
          .delete()
          .in("storage_path", oldPaths);
        if (deleteRowsError) {
          console.error("Old media row cleanup failed:", deleteRowsError);
        } else {
          const { error: removeFilesError } = await supabaseAdmin.storage
            .from(BUCKET)
            .remove(oldPaths);
          if (removeFilesError) {
            console.error("Old media file cleanup failed:", removeFilesError);
          }
        }
      }
    }

    return await fetchSheetResponse(
      supabaseAdmin,
      jobId,
      sheetType,
      jsonCorsResponse,
    );
  }

  // ============================================================
  // GET JOB SHEET
  // ============================================================

  if (req.method === "GET") {
    const typeValue = url.searchParams.get("type");

    const sheetType: SheetType = isSheetType(typeValue)
      ? typeValue
      : "work_confirmation";

    return await fetchSheetResponse(
      supabaseAdmin,
      jobId,
      sheetType,
      jsonCorsResponse,
    );
  }

  return jsonCorsResponse(
    { success: false, message: "Unsupported request" },
    405,
  );
}