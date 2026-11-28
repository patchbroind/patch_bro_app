/// Centralized API endpoint definitions.
///
/// Keep endpoint paths here instead of scattering strings throughout
/// feature implementations.
///
/// The Flutter application depends only on these API contracts.
/// The backend can later be replaced with FastAPI / Node.js without
/// changing feature data sources.
abstract final class ApiEndpoints {
  ApiEndpoints._();

  // ================================================================
  // AUTH
  // ================================================================

  static const signIn = '/auth/sign-in';
  static const signUp = '/auth/sign-up';
  static const refreshToken = '/auth/refresh';
  static const signOut = '/auth/sign-out';

  // ================================================================
  // PROFILE
  // ================================================================

  static const profile = '/profile';

  static const profileLocation = '/profile/location';

  static const workerProfileStatus = '/profile/worker-status';

  static const employerProfileStatus = '/profile/employer-status';

  // ================================================================
  // WORKER
  // ================================================================

  static const workerProfile = '/worker/profile';

  static const workerJobs = '/worker/jobs';

  static String workerInvitationMedia(String invitationId) {
    return '/worker/invitations/${Uri.encodeComponent(invitationId)}/media';
  }

  static String workerJobProgress(String jobId) {
    return '/worker/jobs/${Uri.encodeComponent(jobId)}/progress';
  }

  static String workerJobStart(String jobId) {
  return '/worker/jobs/$jobId/start';
}

  // ================================================================
  // JOBS
  // ================================================================

  static const jobs = '/jobs';

  static String jobById(String id) => '/jobs/$id';

  static String jobCancel(String id) => '/employer/jobs/$id/cancel';

  static String jobSheet(String jobId) {
    return '/jobs/${Uri.encodeComponent(jobId)}/job-sheet';
  }

  // ================================================================
  // EMPLOYER
  // ================================================================

  static const employerProfile = '/employer/profile';

  static const employerHome = '/employer/home';

  static const employerHomeLocation = '/employer/home/location';

  static const employerJobs = '/employer/jobs';

  static const employerAddresses = '/employer/addresses';

  static String employerAddressById(String id) {
    return '/employer/addresses/$id';
  }

  static const employerWorkers = '/employer/workers';

  static String employerWorkerFavourite(String workerId) {
    return '/employer/workers/$workerId/favourite';
  }

  static const employerBenefits = '/employer/benefits';

  static const employerTrust = '/employer/trust';

  static const employerFavouriteWorkers = '/employer/favourite-workers';

  // ================================================================
  // NOTIFICATIONS
  // ================================================================

  static const notifications = '/notifications';
}
