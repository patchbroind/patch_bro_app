import 'package:patch_bro/features/worker/invitations/domain/entities/worker_invitation_media.dart';
import 'package:patch_bro/features/shared/invitations/domain/entities/job_invitation_entity.dart';
import 'package:patch_bro/features/shared/invitations/domain/entities/realtime_sync_event.dart';

import '../../domain/repository/worker_invitations_repository.dart';
import '../datasource/worker_invitations_remote_data_source.dart';

class WorkerInvitationsRepositoryImpl implements WorkerInvitationsRepository {
  WorkerInvitationsRepositoryImpl(this._remoteDataSource);

  final WorkerInvitationsRemoteDataSource _remoteDataSource;

  @override
  Future<List<JobInvitationEntity>> getInvitations() async {
    final models = await _remoteDataSource.getInvitations();

    return models.map((model) => model.toEntity()).toList(growable: false);
  }

  @override
  Future<void> acceptInvitation(String invitationId) {
    return _remoteDataSource.acceptInvitation(invitationId);
  }

  @override
  Future<void> rejectInvitation(String invitationId) {
    return _remoteDataSource.rejectInvitation(invitationId);
  }

  @override
  Stream<RealtimeSyncEvent> watchInvitations({required String workerProfileId}) {
    return _remoteDataSource.watchInvitations(workerProfileId: workerProfileId);
  }

    @override
  Future<WorkerInvitationMedia> getInvitationMedia(
    String invitationId,
  ) {
    return _remoteDataSource.getInvitationMedia(invitationId);
  }
}
