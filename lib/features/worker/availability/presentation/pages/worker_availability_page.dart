import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:patch_bro/core/scheduling/work_time_slot.dart';
import 'package:patch_bro/core/theme/worker/worker_colors.dart';
import 'package:patch_bro/core/utils/app_snackbar.dart';
import 'package:patch_bro/core/widgets/app_primary_button.dart';
import 'package:patch_bro/core/widgets/work_time_slot_grid.dart';
import 'package:patch_bro/features/worker/profile/presentation/providers/worker_profile_providers.dart';

class WorkerAvailabilityPage extends ConsumerStatefulWidget {
  const WorkerAvailabilityPage({super.key});

  @override
  ConsumerState<WorkerAvailabilityPage> createState() =>
      _WorkerAvailabilityPageState();
}

class _WorkerAvailabilityPageState
    extends ConsumerState<WorkerAvailabilityPage> {
  static const String _weeklyScheduleKey = 'weekly';

  static const List<String> _days = [
    'Mon',
    'Tue',
    'Wed',
    'Thu',
    'Fri',
    'Sat',
    'Sun',
  ];

  final Set<String> _selectedDays = {};

  Map<String, Map<String, String>> _schedule = {};

  bool _availableToday = false;
  bool _availableTomorrow = false;
  bool _initialized = false;

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;

      final controller = ref.read(workerProfileControllerProvider.notifier);

      if (ref.read(workerProfileControllerProvider).profile == null) {
        controller.loadProfile();
      }
    });
  }

  void _syncProfile() {
    if (_initialized) return;

    final profile = ref.read(workerProfileControllerProvider).profile;

    if (profile == null) return;

    _selectedDays
      ..clear()
      ..addAll(profile.availabilityDays);

    _availableToday = profile.availableToday;
    _availableTomorrow = profile.availableTomorrow;

    _schedule = {
      for (final entry in profile.availabilitySchedule.entries)
        entry.key: Map<String, String>.from(entry.value),
    };

    _initialized = true;
  }

  Map<String, String> get _weeklySchedule {
    return Map<String, String>.from(_schedule[_weeklyScheduleKey] ?? const {});
  }

  void _toggleDay(String day) {
    setState(() {
      if (_selectedDays.contains(day)) {
        _selectedDays.remove(day);
      } else {
        _selectedDays.add(day);
      }
    });
  }

  void _setAvailability(String slotId, WorkerSlotAvailability availability) {
    setState(() {
      final weekly = _weeklySchedule;

      weekly[slotId] = availability.name;

      _schedule[_weeklyScheduleKey] = weekly;
    });
  }

  Future<void> _save() async {
    if (_selectedDays.isEmpty) {
      AppSnackbar.error(context, 'Please select at least one available day.');
      return;
    }

    final weekly = _weeklySchedule;

    final hasAvailableSlot = WorkTimeSlot.values.any(
      (slot) => weekly[slot.id] == WorkerSlotAvailability.available.name,
    );

    if (!hasAvailableSlot) {
      AppSnackbar.error(
        context,
        'Please mark at least one time slot as Available.',
      );
      return;
    }

    final profile = ref.read(workerProfileControllerProvider).profile;

    if (profile == null) {
      AppSnackbar.error(context, 'Worker profile not found.');
      return;
    }

    final updatedSchedule = {
      for (final entry in _schedule.entries)
        entry.key: Map<String, String>.from(entry.value),
      _weeklyScheduleKey: weekly,
    };

    final success = await ref
        .read(workerProfileControllerProvider.notifier)
        .saveProfile(
          profession: profile.profession,
          skills: profile.skills,
          categoryId: profile.categoryId,
          skillIds: profile.skillIds,
          about: profile.about,
          experienceYears: profile.experienceYears,
          availabilityDays: _days.where(_selectedDays.contains).toList(),
          availableToday: _availableToday,
          availableTomorrow: _availableTomorrow,
          availabilitySchedule: updatedSchedule,
        );

    if (!mounted) return;

    if (success) {
      setState(() {
        _schedule = updatedSchedule;
      });

      AppSnackbar.success(context, 'Availability saved successfully.');
    } else {
      final message = ref.read(workerProfileControllerProvider).errorMessage;

      AppSnackbar.error(context, message ?? 'Unable to save availability.');
    }
  }

  Widget _buildDaySelector() {
    return Wrap(
      spacing: 10,
      runSpacing: 12,
      children: _days.map((day) {
        final selected = _selectedDays.contains(day);

        return SizedBox(
          width: 76,
          child: FilterChip(
            label: SizedBox(
              width: double.infinity,
              child: Text(day, textAlign: TextAlign.center),
            ),
            selected: selected,
            showCheckmark: true,
            onSelected: (_) => _toggleDay(day),
            selectedColor: WorkerColors.primary.withValues(alpha: 0.12),
            checkmarkColor: WorkerColors.primary,
            labelStyle: TextStyle(
              color: selected ? WorkerColors.primary : WorkerColors.textPrimary,
              fontWeight: FontWeight.w600,
            ),
            side: BorderSide(
              color: selected ? WorkerColors.primary : WorkerColors.border,
            ),
            backgroundColor: WorkerColors.surface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildAvailabilitySwitch({
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: WorkerColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: WorkerColors.border),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: WorkerColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: WorkerColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Switch.adaptive(
            value: value,
            activeTrackColor: WorkerColors.primary,
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(workerProfileControllerProvider);

    _syncProfile();

    final weekly = _weeklySchedule;

    final availabilityBySlot = {
      for (final slot in WorkTimeSlot.values)
        slot.id: WorkerSlotAvailability.values.firstWhere(
          (value) => value.name == weekly[slot.id],
          orElse: () => WorkerSlotAvailability.unavailable,
        ),
    };

    final availableSlotIds = availabilityBySlot.entries
        .where((entry) => entry.value == WorkerSlotAvailability.available)
        .map((entry) => entry.key)
        .toSet();

    return Scaffold(
      backgroundColor: WorkerColors.background,
      appBar: AppBar(
        title: const Text('Availability'),
        backgroundColor: WorkerColors.background,
        foregroundColor: WorkerColors.textPrimary,
        elevation: 0,
      ),
      body: SafeArea(
        child: state.isLoading && state.profile == null
            ? const Center(
                child: CircularProgressIndicator(color: WorkerColors.primary),
              )
            : state.isFailure && state.profile == null
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        state.errorMessage ??
                            'Unable to load your availability.',
                        textAlign: TextAlign.center,
                      ),
                      TextButton(
                        onPressed: () {
                          ref
                              .read(workerProfileControllerProvider.notifier)
                              .loadProfile();
                        },
                        child: const Text('Retry'),
                      ),
                    ],
                  ),
                ),
              )
            : ListView(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
                children: [
                  Text(
                    'Set your weekly availability',
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: WorkerColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Choose the days you normally accept jobs.',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: WorkerColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 22),

                  _buildDaySelector(),

                  const SizedBox(height: 28),

                  Text(
                    'Choose your time slots',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: WorkerColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'These time slots will apply to all selected days.',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: WorkerColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 16),

                  WorkTimeSlotGrid(
                    selectedSlotIds: availableSlotIds,
                    availabilityBySlot: availabilityBySlot,
                    onAvailabilityChanged: (change) {
                      _setAvailability(change.slotId, change.availability);
                    },
                    color: WorkerColors.primary,
                    statusCardHeight: 160,
                  ),

                  const SizedBox(height: 24),

                  _buildAvailabilitySwitch(
                    title: 'Available today',
                    subtitle: 'Let employers know you can accept jobs today.',
                    value: _availableToday,
                    onChanged: (value) {
                      setState(() {
                        _availableToday = value;
                      });
                    },
                  ),

                  const SizedBox(height: 12),

                  _buildAvailabilitySwitch(
                    title: 'Available tomorrow',
                    subtitle:
                        'Let employers know you can accept jobs tomorrow.',
                    value: _availableTomorrow,
                    onChanged: (value) {
                      setState(() {
                        _availableTomorrow = value;
                      });
                    },
                  ),

                  const SizedBox(height: 28),

                  AppPrimaryButton(
                    label: 'Save Availability',
                    isLoading: state.isSaving,
                    backgroundColor: WorkerColors.primary,
                    onPressed: state.isSaving ? null : _save,
                  ),
                ],
              ),
      ),
    );
  }
}
