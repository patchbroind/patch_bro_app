import 'package:patch_bro/features/shared/invitations/domain/entities/job_invitation_entity.dart';
import 'package:patch_bro/features/shared/invitations/domain/entities/realtime_sync_event.dart';

abstract class EmployerInvitationsRepository {
  Future<JobInvitationEntity> inviteWorker({
    required String jobId,
    required String workerId,
  });

  Future<List<JobInvitationEntity>>
      getJobInvitations(
    String jobId,
  );

  Future<List<JobInvitationEntity>>
      getWorkerInvitationStatuses(
    String workerId,
  );

  Stream<RealtimeSyncEvent> watchJobInvitations(
    String jobId,
  );
}
