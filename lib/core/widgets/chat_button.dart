import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:patch_bro/app/router/route_names.dart';
import 'package:patch_bro/core/theme/worker/worker_colors.dart';

class ChatButton extends StatelessWidget {
  const ChatButton({
    super.key,
    required this.jobId,
    this.color,
  });

  final String jobId;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: OutlinedButton.icon(
        onPressed: () {
          context.pushNamed(RouteNames.chat, pathParameters: {'jobId': jobId});
        },
        icon: const Icon(Icons.chat_bubble_outline_rounded),
        label: const Text('Chat'),
        style: OutlinedButton.styleFrom(
          foregroundColor: color ?? WorkerColors.homePrimary,
          side:  BorderSide(color: color?? WorkerColors.homePrimary),
          padding: const EdgeInsets.symmetric(vertical: 15),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
        ),
      ),
    );
  }
}