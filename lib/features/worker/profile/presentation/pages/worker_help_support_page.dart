
import 'package:material_ui/material_ui.dart';

import 'package:patch_bro/core/theme/worker/worker_colors.dart';

class WorkerHelpSupportPage extends StatelessWidget {
  const WorkerHelpSupportPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: WorkerColors.background,
      appBar: AppBar(
        title: const Text('Help & Support'),
        backgroundColor: WorkerColors.background,
        foregroundColor: WorkerColors.textPrimary,
        elevation: 0,
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [
                  Color(0xFFFFEDD5),
                  Color(0xFFFFF7ED),
                ],
              ),
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Column(
              children: [
                Icon(
                  Icons.support_agent_rounded,
                  color: WorkerColors.primary,
                  size: 48,
                ),
                SizedBox(height: 12),
                Text(
                  'How can we help?',
                  style: TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.w800,
                    color: WorkerColors.textPrimary,
                  ),
                ),
                SizedBox(height: 6),
                Text(
                  'Find answers to common questions about your PatchBro worker account.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12,
                    height: 1.5,
                    color: WorkerColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 25),

          const Text(
            'Frequently Asked Questions',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: WorkerColors.textPrimary,
            ),
          ),
          const SizedBox(height: 12),

          const _FaqTile(
            question: 'How can I update my professional information?',
            answer:
                'Open Profile, select Professional Information, and tap Edit Professional Information.',
          ),
          const _FaqTile(
            question: 'How can I verify my identity?',
            answer:
                'Open Profile, select ID Verification, and upload both the front and back sides of your Aadhaar card.',
          ),
          const _FaqTile(
            question: 'How can I change my password?',
            answer:
                'Open Profile, go to Settings, and select Change Password.',
          ),
          const _FaqTile(
            question: 'How can I update my work location?',
            answer:
                'Open the Location tab and choose the location where you are currently available for work.',
          ),

          const SizedBox(height: 20),

          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: WorkerColors.surface,
              borderRadius: BorderRadius.circular(15),
              border: Border.all(color: WorkerColors.border),
            ),
            child: const Row(
              children: [
                Icon(
                  Icons.info_outline,
                  color: WorkerColors.primary,
                ),
                SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Official support contact details can be added here when the PatchBro support channel is configured.',
                    style: TextStyle(
                      fontSize: 12,
                      height: 1.5,
                      color: WorkerColors.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _FaqTile extends StatelessWidget {
  const _FaqTile({
    required this.question,
    required this.answer,
  });

  final String question;
  final String answer;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: WorkerColors.surface,
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(15),
        side: const BorderSide(color: WorkerColors.border),
      ),
      child: ExpansionTile(
        iconColor: WorkerColors.primary,
        collapsedIconColor: WorkerColors.textSecondary,
        title: Text(
          question,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: WorkerColors.textPrimary,
          ),
        ),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        children: [
          Text(
            answer,
            style: const TextStyle(
              fontSize: 12,
              height: 1.6,
              color: WorkerColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}
