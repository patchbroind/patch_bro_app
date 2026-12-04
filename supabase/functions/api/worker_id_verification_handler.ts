
import { createClient } from "npm:@supabase/supabase-js@2";

type JsonResponse = (
  body: Record<string, unknown>,
  status?: number,
) => Response;

type HandlerArgs = {
  req: Request;
  userId: string;
  supabaseAdmin: ReturnType<typeof createClient>;
  jsonCorsResponse: JsonResponse;
};

const BUCKET = "worker-aadhaar-documents";
const MAX_FILE_SIZE = 5 * 1024 * 1024;

const ALLOWED_TYPES = new Set([
  "image/jpeg",
  "image/jpg",
  "image/png",
  "image/webp",
]);

type AadhaarSide = "front" | "back";

function extensionFromMimeType(mimeType: string): string {
  switch (mimeType) {
    case "image/jpeg":
    case "image/jpg":
      return "jpg";
    case "image/png":
      return "png";
    case "image/webp":
      return "webp";
    default:
      throw new Error("Unsupported image format");
  }
}

function validateFile(
  value: FormDataEntryValue | null,
  side: AadhaarSide,
): File {
  if (!(value instanceof File) || value.size === 0) {
    throw {
      status: 400,
      message: `Aadhaar ${side} image is required`,
    };
  }

  const mimeType = value.type.toLowerCase();

  if (!ALLOWED_TYPES.has(mimeType)) {
    throw {
      status: 400,
      message: `Unsupported Aadhaar ${side} image format`,
    };
  }

  if (value.size > MAX_FILE_SIZE) {
    throw {
      status: 400,
      message: `Aadhaar ${side} image must be 5 MB or smaller`,
    };
  }

  return value;
}

async function removeFiles(
  supabaseAdmin: ReturnType<typeof createClient>,
  paths: string[],
): Promise<void> {
  const validPaths = paths.filter((path) => path.trim().length > 0);

  if (validPaths.length === 0) return;

  const { error } = await supabaseAdmin.storage
    .from(BUCKET)
    .remove(validPaths);

  if (error) {
    console.error("Aadhaar file cleanup failed:", error);
  }
}

export async function handleWorkerIdVerificationRequest({
  req,
  userId,
  supabaseAdmin,
  jsonCorsResponse,
}: HandlerArgs): Promise<Response> {
  try {
    // ==========================================================
    // GET CURRENT VERIFICATION STATUS
    // ==========================================================

    if (req.method === "GET") {
      const { data, error } = await supabaseAdmin
        .from("worker_id_verifications")
        .select(`
          status,
          rejection_reason,
          created_at,
          updated_at,
          reviewed_at
        `)
        .eq("worker_id", userId)
        .maybeSingle();

      if (error) {
        console.error("Aadhaar status lookup failed:", error);

        return jsonCorsResponse({
          success: false,
          message: "Unable to load verification status",
        }, 500);
      }

      return jsonCorsResponse({
        success: true,
        message: "Verification status loaded",
        data: data ?? {
          status: "not_submitted",
          rejection_reason: null,
          created_at: null,
          updated_at: null,
          reviewed_at: null,
        },
      });
    }

    // ==========================================================
    // SUBMIT / RESUBMIT AADHAAR
    // ==========================================================

    if (req.method === "POST") {
      const {
        data: existing,
        error: existingError,
      } = await supabaseAdmin
        .from("worker_id_verifications")
        .select(`
          status,
          front_storage_path,
          back_storage_path
        `)
        .eq("worker_id", userId)
        .maybeSingle();

      if (existingError) {
        console.error("Existing verification lookup failed:", existingError);

        return jsonCorsResponse({
          success: false,
          message: "Unable to check existing verification",
        }, 500);
      }

      if (existing?.status === "verified") {
        return jsonCorsResponse({
          success: false,
          message: "Your Aadhaar verification is already approved",
        }, 409);
      }

      if (existing?.status === "pending") {
        return jsonCorsResponse({
          success: false,
          message: "Your Aadhaar verification is already under review",
        }, 409);
      }

      const formData = await req.formData();

      const frontFile = validateFile(
        formData.get("front_image"),
        "front",
      );

      const backFile = validateFile(
        formData.get("back_image"),
        "back",
      );

      const frontMime = frontFile.type.toLowerCase();
      const backMime = backFile.type.toLowerCase();

      const frontPath =
        `${userId}/${crypto.randomUUID()}-front.${extensionFromMimeType(frontMime)}`;

      const backPath =
        `${userId}/${crypto.randomUUID()}-back.${extensionFromMimeType(backMime)}`;

      const uploadedPaths: string[] = [];

      try {
        // Upload front side.
        const frontBytes = new Uint8Array(
          await frontFile.arrayBuffer(),
        );

        const { error: frontUploadError } =
          await supabaseAdmin.storage
            .from(BUCKET)
            .upload(frontPath, frontBytes, {
              contentType: frontMime,
              upsert: false,
            });

        if (frontUploadError) {
          console.error("Aadhaar front upload failed:", frontUploadError);

          return jsonCorsResponse({
            success: false,
            message: "Failed to upload Aadhaar front image",
          }, 500);
        }

        uploadedPaths.push(frontPath);

        // Upload back side.
        const backBytes = new Uint8Array(
          await backFile.arrayBuffer(),
        );

        const { error: backUploadError } =
          await supabaseAdmin.storage
            .from(BUCKET)
            .upload(backPath, backBytes, {
              contentType: backMime,
              upsert: false,
            });

        if (backUploadError) {
          console.error("Aadhaar back upload failed:", backUploadError);

          await removeFiles(supabaseAdmin, uploadedPaths);

          return jsonCorsResponse({
            success: false,
            message: "Failed to upload Aadhaar back image",
          }, 500);
        }

        uploadedPaths.push(backPath);

        // Save verification record.
        const { data: saved, error: saveError } =
          await supabaseAdmin
            .from("worker_id_verifications")
            .upsert({
              worker_id: userId,
              status: "pending",
              front_storage_path: frontPath,
              back_storage_path: backPath,
              front_mime_type: frontMime,
              back_mime_type: backMime,
              front_file_size: frontFile.size,
              back_file_size: backFile.size,
              rejection_reason: null,
              reviewed_by: null,
              reviewed_at: null,
              updated_at: new Date().toISOString(),
            }, {
              onConflict: "worker_id",
            })
            .select(`
              status,
              rejection_reason,
              created_at,
              updated_at
            `)
            .single();

        if (saveError || !saved) {
          console.error("Aadhaar record save failed:", saveError);

          await removeFiles(supabaseAdmin, uploadedPaths);

          return jsonCorsResponse({
            success: false,
            message: "Unable to submit Aadhaar verification",
          }, 500);
        }

        // Delete old rejected documents only after new submission succeeds.
        if (existing) {
          await removeFiles(supabaseAdmin, [
            existing.front_storage_path,
            existing.back_storage_path,
          ]);
        }

        return jsonCorsResponse({
          success: true,
          message: "Aadhaar submitted successfully for verification",
          data: saved,
        }, 201);
      } catch (error) {
        await removeFiles(supabaseAdmin, uploadedPaths);
        throw error;
      }
    }

    return jsonCorsResponse({
      success: false,
      message: "Method not allowed",
    }, 405);
  } catch (error) {
    const apiError = error as {
      status?: number;
      message?: string;
    };

    if (
      typeof apiError.status === "number" &&
      typeof apiError.message === "string"
    ) {
      return jsonCorsResponse({
        success: false,
        message: apiError.message,
      }, apiError.status);
    }

    console.error("Worker Aadhaar verification error:", error);

    return jsonCorsResponse({
      success: false,
      message: "Something went wrong while processing Aadhaar verification",
    }, 500);
  }
}
