import 'package:material_ui/material_ui.dart';
import 'package:patch_bro/core/scheduling/work_time_slot.dart';
import 'package:patch_bro/core/theme/app_colors.dart';

class WorkTimeSlotGrid extends StatelessWidget {
  const WorkTimeSlotGrid({
    super.key,
    required this.selectedSlotIds,
    this.onSlotToggled,
    this.availabilityBySlot,
    this.onAvailabilityChanged,
    this.readOnly = false,
    this.color = AppColors.employerPrimary,
    this.statusCardHeight = 220,
    this.selectionCardHeight = 100,
  });

  final Set<String> selectedSlotIds;
  final ValueChanged<String>? onSlotToggled;
  final Map<String, WorkerSlotAvailability>? availabilityBySlot;
  final ValueChanged<({String slotId, WorkerSlotAvailability availability})>? onAvailabilityChanged;
  final bool readOnly;
  final Color color;
  final double statusCardHeight;
  final double selectionCardHeight;

  String _statusLabel(WorkerSlotAvailability availability) {
    return switch (availability) {
      WorkerSlotAvailability.unavailable => 'Off',
      WorkerSlotAvailability.booked => 'Booked',
      WorkerSlotAvailability.available => 'Available',
    };
  }

  Color _statusColor(WorkerSlotAvailability availability) {
    return switch (availability) {
      WorkerSlotAvailability.unavailable => color,
      WorkerSlotAvailability.booked => Colors.orange.shade700,
      WorkerSlotAvailability.available => AppColors.success,
    };
  }

  Widget _buildStatusButton({
    required BuildContext context,
    required String slotId,
    required WorkerSlotAvailability current,
    required WorkerSlotAvailability option,
  }) {
    final selected = current == option;
    final statusColor = _statusColor(option);

    return SizedBox(
      height: 30,
      child: OutlinedButton(
        onPressed: readOnly
            ? null
            : () {
                onAvailabilityChanged?.call((slotId: slotId, availability: option));
              },
        style: OutlinedButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 9),
          minimumSize: const Size(0, 30),
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          visualDensity: VisualDensity.compact,
          backgroundColor: selected ? statusColor : AppColors.white,
          foregroundColor: selected ? AppColors.white : AppColors.textPrimary,
          side: BorderSide(color: selected ? statusColor : AppColors.border),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (selected) ...[const Icon(Icons.check, size: 14), const SizedBox(width: 3)],
            Flexible(
              child: Text(
                _statusLabel(option),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w500),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAvailabilityControls({
    required BuildContext context,
    required String slotId,
    required WorkerSlotAvailability current,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: _buildStatusButton(
                context: context,
                slotId: slotId,
                current: current,
                option: WorkerSlotAvailability.unavailable,
              ),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: _buildStatusButton(
                context: context,
                slotId: slotId,
                current: current,
                option: WorkerSlotAvailability.booked,
              ),
            ),
          ],
        ),
        const SizedBox(height: 5),
        SizedBox(
          width: double.infinity,
          child: _buildStatusButton(
            context: context,
            slotId: slotId,
            current: current,
            option: WorkerSlotAvailability.available,
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth < 300 ? 1 : 2;
        final hasStatusControls = onAvailabilityChanged != null;

        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: WorkTimeSlot.values.length,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: columns,
            mainAxisExtent: hasStatusControls ? statusCardHeight : selectionCardHeight,
            crossAxisSpacing: 10,
            mainAxisSpacing: 10,
          ),
          itemBuilder: (context, index) {
            final slot = WorkTimeSlot.values[index];
            final selected = selectedSlotIds.contains(slot.id);

            final availability = availabilityBySlot?[slot.id] ?? WorkerSlotAvailability.unavailable;

            final isAvailable = availability == WorkerSlotAvailability.available;

            final borderColor = hasStatusControls
                ? (isAvailable ? color : AppColors.border)
                : (selected ? color : AppColors.border);

            return AnimatedContainer(
              duration: const Duration(milliseconds: 150),
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: selected && !hasStatusControls
                    ? color.withValues(alpha: 0.09)
                    : AppColors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: borderColor, width: selected || isAvailable ? 1.5 : 1),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          slot.shortLabel,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.titleSmall?.copyWith(
                            color: AppColors.textPrimary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      if (hasStatusControls)
                        Icon(
                          switch (availability) {
                            WorkerSlotAvailability.unavailable => Icons.circle_outlined,
                            WorkerSlotAvailability.booked => Icons.event_busy,
                            WorkerSlotAvailability.available => Icons.check_circle,
                          },
                          size: 18,
                          color: _statusColor(availability),
                        )
                      else if (readOnly)
                        Icon(
                          selected ? Icons.check_circle : Icons.circle_outlined,
                          color: selected ? color : AppColors.textSecondary,
                          size: 20,
                        ),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    slot.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(
                      context,
                    ).textTheme.bodySmall?.copyWith(color: AppColors.textSecondary, fontSize: 10),
                  ),
                  if (hasStatusControls) ...[
                    const SizedBox(height: 16),
                    _buildAvailabilityControls(
                      context: context,
                      slotId: slot.id,
                      current: availability,
                    ),
                  ] else if (!readOnly && onSlotToggled != null) ...[
                    const Spacer(),
                    Align(
                      alignment: Alignment.centerRight,
                      child: InkWell(
                        onTap: readOnly || hasStatusControls || onSlotToggled == null
                            ? null
                            : () => onSlotToggled!.call(slot.id),
                        child: Icon(
                          selected ? Icons.check_circle : Icons.circle_outlined,
                          color: selected ? color : AppColors.textSecondary,
                          size: 20,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            );
          },
        );
      },
    );
  }
}
