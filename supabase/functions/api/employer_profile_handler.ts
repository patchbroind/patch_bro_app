import { createClient } from "npm:@supabase/supabase-js@2";

type AuthUser = {
  email?: string;
  email_confirmed_at?: string | null;
  phone_confirmed_at?: string | null;
  user_metadata?: Record<string, unknown> | null;
};

type EmployerProfileHandlerParams = {
  req: Request;
  userId: string;
  employerProfileRoute: boolean;
  employerAddressesRoute: boolean;
  authUser: AuthUser;
  supabaseAdmin: ReturnType<typeof createClient>;
  jsonCorsResponse: (
    body: Record<string, unknown>,
    status?: number,
  ) => Response;
};

export async function handleEmployerProfileRequest({
  req,
  userId,
  employerProfileRoute,
  employerAddressesRoute,
  authUser,
  supabaseAdmin,
  jsonCorsResponse,
}: EmployerProfileHandlerParams): Promise<Response | null> {
  // ============================================================
  // GET EMPLOYER PROFILE
  // ============================================================

  if (
    req.method === "GET" &&
    employerProfileRoute
  ) {
    const {
      data: profile,
      error: profileError,
    } = await supabaseAdmin
      .from("profiles")
      .select("id, name, phone, location_address")
      .eq("id", userId)
      .maybeSingle();

    if (profileError) {
      console.error(
        "Employer profile lookup failed:",
        profileError,
      );

      return jsonCorsResponse(
        {
          success: false,
          message: "Unable to load employer profile",
        },
        500,
      );
    }

    if (!profile) {
      return jsonCorsResponse(
        {
          success: false,
          message: "Employer profile not found",
        },
        404,
      );
    }

    const {
      data: employerProfile,
      error: employerProfileError,
    } = await supabaseAdmin
      .from("employer_profiles")
      .select("id")
      .eq("id", userId)
      .maybeSingle();

    if (employerProfileError) {
      console.error(
        "Employer profile status lookup failed:",
        employerProfileError,
      );

      return jsonCorsResponse(
        {
          success: false,
          message: "Unable to verify employer profile",
        },
        500,
      );
    }

    if (!employerProfile) {
      return jsonCorsResponse(
        {
          success: false,
          message: "Employer profile not found",
        },
        404,
      );
    }

    const metadata = authUser.user_metadata ?? {};

    const avatarValue =
      typeof metadata.avatar_url === "string"
        ? metadata.avatar_url
        : typeof metadata.picture === "string"
          ? metadata.picture
          : typeof metadata.avatar === "string"
            ? metadata.avatar
            : null;

    return jsonCorsResponse({
      success: true,
      message: "Employer profile loaded successfully",
      data: {
        id: profile.id,
        name: profile.name,
        full_name: profile.name,
        role_label: "Employer",
        is_trusted: false,
        jobs_posted: 0,
        jobs_completed: 0,
        cancelled_jobs: 0,
        successful_jobs: 0,
        has_worker_profile: false,
        qualifying_worker_jobs: 0,
        required_worker_jobs: 0,
        platform_fee_benefit_eligible: false,
        phone: profile.phone,
        phone_verified:
          authUser.phone_confirmed_at != null,
        email: authUser.email ?? null,
        email_verified:
          authUser.email_confirmed_at != null,
        avatar_url: avatarValue,
        location_address: profile.location_address,
      },
    });
  }

  // ============================================================
  // GET EMPLOYER ADDRESSES
  // ============================================================

  if (
    req.method === "GET" &&
    employerAddressesRoute
  ) {
    const {
      data: profile,
      error: profileError,
    } = await supabaseAdmin
      .from("profiles")
      .select(
        "id, address_1, address_2, state, pin_code, location_address",
      )
      .eq("id", userId)
      .maybeSingle();

    if (profileError) {
      console.error(
        "Employer address lookup failed:",
        profileError,
      );

      return jsonCorsResponse(
        {
          success: false,
          message: "Unable to load employer address",
        },
        500,
      );
    }

    if (
      !profile ||
      typeof profile.address_1 !== "string" ||
      profile.address_1.trim().length === 0
    ) {
      return jsonCorsResponse({
        success: true,
        message: "Employer addresses loaded successfully",
        data: [],
      });
    }

    return jsonCorsResponse({
      success: true,
      message: "Employer addresses loaded successfully",
      data: [
        {
          id: profile.id,
          address: profile.address_1,
          address_line_2: profile.address_2,
          state: profile.state,
          postal_code: profile.pin_code,
          location_address: profile.location_address,
        },
      ],
    });
  }

  return null;
}