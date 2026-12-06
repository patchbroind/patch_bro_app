
import { createClient } from "npm:@supabase/supabase-js@2";

type EliteProgressResponse = {
  completed_jobs: number;
  target_jobs: number;
  remaining_jobs: number;
  is_elite: boolean;
  is_enabled: boolean;
};

type HandlerParams = {
  req: Request;
  userId: string;
  supabaseAdmin: ReturnType<typeof createClient>;
  jsonCorsResponse: (
    body: Record<string, unknown>,
    status?: number,
  ) => Response;
};

export async function handleWorkerEliteProgressRequest({
  req,
  userId,
  supabaseAdmin,
  jsonCorsResponse,
}: HandlerParams): Promise<Response> {

  // Only GET is supported.
  if (req.method !== "GET") {
    return jsonCorsResponse(
      {
        success: false,
        message: "Method not allowed",
      },
      405,
    );
  }

  try {
    // ----------------------------------------------------------
    // Verify that the authenticated user is a registered worker.
    // ----------------------------------------------------------

    const {
      data: workerProfile,
      error: workerError,
    } = await supabaseAdmin
      .from("worker_profiles")
      .select("id")
      .eq("id", userId)
      .maybeSingle();

    if (workerError) {
      console.error(
        "Elite progress worker verification failed:",
        workerError,
      );

      return jsonCorsResponse(
        {
          success: false,
          message: "Unable to verify worker profile",
        },
        500,
      );
    }

    if (!workerProfile) {
      return jsonCorsResponse(
        {
          success: false,
          message: "Worker profile not found",
        },
        404,
      );
    }

    // ----------------------------------------------------------
    // Fetch authoritative progress from PostgreSQL.
    // The worker ID always comes from the authenticated session.
    // ----------------------------------------------------------

    const {
      data,
      error,
    } = await supabaseAdmin.rpc(
      "get_worker_elite_progress",
      {
        p_worker_id: userId,
      },
    );

    if (error) {
      console.error(
        "Elite progress RPC failed:",
        error,
      );

      return jsonCorsResponse(
        {
          success: false,
          message: "Unable to load Elite Worker progress",
        },
        500,
      );
    }

    const progressRow = Array.isArray(data)
      ? data[0]
      : null;

    if (!progressRow) {
      console.error(
        "Elite progress returned no data",
      );

      return jsonCorsResponse(
        {
          success: false,
          message: "Elite Worker progress not available",
        },
        500,
      );
    }

    const progress: EliteProgressResponse = {
      completed_jobs: Number(progressRow.completed_jobs),
      target_jobs: Number(progressRow.target_jobs),
      remaining_jobs: Number(progressRow.remaining_jobs),
      is_elite: Boolean(progressRow.is_elite),
      is_enabled: Boolean(progressRow.is_enabled),
    };

    // ----------------------------------------------------------
    // Return progress.
    // ----------------------------------------------------------

    return jsonCorsResponse({
      success: true,
      message: "Elite Worker progress loaded successfully",
      data: progress,
    });

  } catch (error) {
    console.error(
      "Unexpected Elite progress error:",
      error,
    );

    return jsonCorsResponse(
      {
        success: false,
        message: "Something went wrong while loading Elite progress",
      },
      500,
    );
  }
}
