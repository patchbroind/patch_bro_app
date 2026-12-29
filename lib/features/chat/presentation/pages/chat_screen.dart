
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../controllers/chat_controller.dart';
import '../providers/chat_providers.dart';
import '../widgets/chat_message_input.dart';
import '../widgets/chat_message_list.dart';

class ChatScreen extends ConsumerStatefulWidget {
  const ChatScreen({
    super.key,
    required this.jobId,
  });

  final String jobId;

  @override
  ConsumerState<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends ConsumerState<ChatScreen> {
  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;

      final controller =
          ref.read(chatControllerProvider.notifier);

      // Clear any previous conversation before opening another.
      controller.clearChat();

      controller.loadConversation(widget.jobId);
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final chatState = ref.watch(chatControllerProvider);
    final currentUserId = ref.watch(chatCurrentUserIdProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Job Chat'),
        centerTitle: false,
      ),
      body: SafeArea(
        child: _buildBody(
          context,
          theme,
          chatState,
          currentUserId,
        ),
      ),
    );
  }

  Widget _buildBody(
    BuildContext context,
    ThemeData theme,
    dynamic chatState,
    String? currentUserId,
  ) {
    if (chatState.isLoadingConversation) {
      return const Center(
        child: CircularProgressIndicator(),
      );
    }

    if (chatState.conversation == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.chat_bubble_outline,
                size: 52,
                color: theme.colorScheme.onSurfaceVariant,
              ),
              const SizedBox(height: 16),
              Text(
                'Chat unavailable',
                style: theme.textTheme.titleLarge,
              ),
              const SizedBox(height: 8),
              Text(
                'Chat is unavailable for this job. '
                'It may have been completed, cancelled, '
                'expired or reassigned.',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium,
              ),
            ],
          ),
        ),
      );
    }

    if (currentUserId == null) {
      return const Center(
        child: Text('Unable to identify the current user.'),
      );
    }

    return Column(
      children: [
        Expanded(
          child: ChatMessageList(
            currentUserId: currentUserId,
          ),
        ),
        const ChatMessageInput(),
      ],
    );
  }
}
