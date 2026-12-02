
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:patch_bro/features/worker/home/domain/entities/worker_home_job_entity.dart';
import 'package:patch_bro/features/worker/home/presentation/providers/worker_home_providers.dart';


class WorkerPerformancePage extends ConsumerStatefulWidget {
  const WorkerPerformancePage({super.key});

  @override
  ConsumerState<WorkerPerformancePage> createState() =>
      _WorkerPerformancePageState();
}

class _WorkerPerformancePageState
    extends ConsumerState<WorkerPerformancePage> {
  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      final state = ref.read(workerHomeControllerProvider);

      if (state.jobs.isEmpty && !state.isLoading) {
        ref.read(workerHomeControllerProvider.notifier).load();
      }
    });
  }

  String _status(WorkerHomeJobEntity job) =>
      job.status.trim().toLowerCase();

  bool _isCompleted(WorkerHomeJobEntity job) =>
      _status(job) == 'completed';

  bool _isCancelled(WorkerHomeJobEntity job) =>
      const {'cancelled', 'canceled'}.contains(_status(job));

  bool _isActive(WorkerHomeJobEntity job) =>
      const {'assigned', 'job_sheet_confirmed', 'in_progress'}
          .contains(_status(job));

  String _formatDate(DateTime date) {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];

    return '${date.day.toString().padLeft(2, '0')} '
        '${months[date.month - 1]} ${date.year}';
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(workerHomeControllerProvider);
    final jobs = state.jobs;

    final completedJobs = jobs.where(_isCompleted).toList();
    final cancelledCount = jobs.where(_isCancelled).length;
    final activeCount = jobs.where(_isActive).length;

    final finishedCount = completedJobs.length + cancelledCount;
    final completionRate = finishedCount == 0
        ? 0
        : (completedJobs.length / finishedCount * 100).round();

    final recentCompletedJobs = [...completedJobs]
      ..sort((a, b) {
        final aDate = a.updatedAt ?? a.scheduledDate;
        final bDate = b.updatedAt ?? b.scheduledDate;
        return bDate.compareTo(aDate);
      });

    return Scaffold(
      appBar: AppBar(
        title: const Text('My Performance'),
        centerTitle: false,
      ),
      body: RefreshIndicator(
        onRefresh: () =>
            ref.read(workerHomeControllerProvider.notifier).load(),
        child: _buildBody(
          context,
          state: state,
          completedCount: completedJobs.length,
          cancelledCount: cancelledCount,
          activeCount: activeCount,
          completionRate: completionRate,
          recentJobs: recentCompletedJobs,
        ),
      ),
    );
  }

  Widget _buildBody(
    BuildContext context, {
    required dynamic state,
    required int completedCount,
    required int cancelledCount,
    required int activeCount,
    required int completionRate,
    required List<WorkerHomeJobEntity> recentJobs,
  }) {
    if (state.isLoading && state.jobs.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    if (state.errorMessage != null && state.jobs.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          const SizedBox(height: 160),
          const Icon(Icons.error_outline, size: 44),
          const SizedBox(height: 12),
          const Center(child: Text('Unable to load performance')),
          const SizedBox(height: 8),
          Center(child: Text(state.errorMessage.toString())),
          const SizedBox(height: 12),
          Center(
            child: TextButton(
              onPressed: () =>
                  ref.read(workerHomeControllerProvider.notifier).load(),
              child: const Text('Try again'),
            ),
          ),
        ],
      );
    }

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(16),
      children: [
        const Text(
          'Your work summary',
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 6),
        const Text(
          'An overview of your jobs and completed work.',
          style: TextStyle(color: Colors.grey),
        ),
        const SizedBox(height: 20),

        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          childAspectRatio: 1.45,
          children: [
            _StatCard(
              title: 'Completed Jobs',
              value: completedCount.toString(),
              icon: Icons.check_circle_outline,
            ),
            _StatCard(
              title: 'Active Jobs',
              value: activeCount.toString(),
              icon: Icons.work_outline,
            ),
            _StatCard(
              title: 'Cancelled Jobs',
              value: cancelledCount.toString(),
              icon: Icons.cancel_outlined,
            ),
            _StatCard(
              title: 'Completion Rate',
              value: '$completionRate%',
              icon: Icons.trending_up,
            ),
          ],
        ),

        const SizedBox(height: 28),
        const Text(
          'Recently Completed',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),

        if (recentJobs.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 32),
            child: Center(
              child: Text('No completed jobs yet.'),
            ),
          )
        else
          ...recentJobs.take(10).map(
                (job) => _CompletedJobTile(
                  title: job.title,
                  category: job.category,
                  date: _formatDate(job.updatedAt ?? job.scheduledDate),
                ),
              ),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.title,
    required this.value,
    required this.icon,
  });

  final String title;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: Theme.of(context).dividerColor),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Icon(icon, size: 24),
            Text(
              value,
              style: const TextStyle(
                fontSize: 25,
                fontWeight: FontWeight.bold,
              ),
            ),
            Text(
              title,
              style: const TextStyle(fontSize: 13),
            ),
          ],
        ),
      ),
    );
  }
}

class _CompletedJobTile extends StatelessWidget {
  const _CompletedJobTile({
    required this.title,
    required this.category,
    required this.date,
  });

  final String title;
  final String category;
  final String date;

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: Theme.of(context).dividerColor),
      ),
      child: ListTile(
        leading: const CircleAvatar(
          child: Icon(Icons.check),
        ),
        title: Text(
          title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        subtitle: Text('$category • $date'),
        trailing: const Icon(
          Icons.check_circle,
          color: Colors.green,
        ),
      ),
    );
  }
}
