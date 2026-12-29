import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:patch_bro/features/chat/data/datasouces/chat_remote_data_source.dart';
import 'package:patch_bro/features/chat/data/services/chat_voice_player.dart';
import 'package:patch_bro/features/chat/data/services/chat_voice_recorder_service.dart';
import 'package:patch_bro/features/chat/domain/entities/chat_conversation.dart';
import 'package:patch_bro/features/chat/domain/repository/chat_repository.dart';

import '../../../../features/auth/presentation/providers/auth_providers.dart';
import '../../data/repositories/chat_repository_impl.dart';

final chatRemoteDataSourceProvider = Provider<ChatRemoteDataSource>((ref) {
  return ChatRemoteDataSource(ref.watch(supabaseClientProvider));
});

final chatRepositoryProvider = Provider<ChatRepository>((ref) {
  return ChatRepositoryImpl(ref.watch(chatRemoteDataSourceProvider));
});

/// Current authenticated user's profile UUID.
final chatCurrentUserIdProvider = Provider<String?>((ref) {
  return ref.watch(currentUserProvider)?.id;
});

final chatVoiceRecorderProvider = Provider<ChatVoiceRecorder>((ref) {
  final recorder = ChatVoiceRecorder();

  ref.onDispose(() {
    unawaited(recorder.dispose());
  });

  return recorder;
});

final chatVoicePlayerProvider = Provider<ChatVoicePlayer>((ref) {
  final player = ChatVoicePlayer();

  ref.onDispose(() {
    unawaited(player.dispose());
  });

  return player;
});

final chatConversationByJobIdProvider = FutureProvider.family<ChatConversation?, String>((
  ref,
  jobId,
) {
  final repository = ref.watch(chatRepositoryProvider);
  return repository.getConversationByJobId(jobId);
});
