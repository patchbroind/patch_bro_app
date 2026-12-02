import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:material_ui/material_ui.dart';

import 'package:patch_bro/core/theme/worker/worker_colors.dart';
import 'package:patch_bro/core/utils/app_snackbar.dart';
import 'package:patch_bro/features/profile/domain/entities/profile_location.dart';
import 'package:patch_bro/features/profile/presentation/pages/location_picker_page.dart';
import 'package:patch_bro/features/worker/location/presentation/providers/work_location_providers.dart';
import '../controllers/work_location_state.dart';

class WorkerLocationPage extends ConsumerStatefulWidget {
  const WorkerLocationPage({super.key});

  @override
  ConsumerState<WorkerLocationPage> createState() =>
      _WorkerLocationPageState();
}

class _WorkerLocationPageState extends ConsumerState<WorkerLocationPage> {
  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;

      ref
          .read(workLocationControllerProvider.notifier)
          .loadSavedLocation();
    });
  }

  Future<void> _changeLocation(WorkLocationState state) async {
    final initialLocation = state.hasLocation
        ? ProfileLocation(
            latitude: state.latitude!,
            longitude: state.longitude!,
            address: state.address!,
          )
        : null;

    final selectedLocation =
        await Navigator.of(context).push<ProfileLocation>(
      MaterialPageRoute(
        builder: (_) => LocationPickerPage(
          initialLocation: initialLocation,
        ),
      ),
    );

    if (!mounted || selectedLocation == null) return;

    ref.read(workLocationControllerProvider.notifier).selectLocation(
          latitude: selectedLocation.latitude,
          longitude: selectedLocation.longitude,
          address: selectedLocation.address,
        );
  }

  Future<void> _saveLocation() async {
    final success = await ref
        .read(workLocationControllerProvider.notifier)
        .saveLocation();

    if (!mounted) return;

    if (success) {
      AppSnackbar.success(context, 'Work location saved successfully.');

      // Refresh the saved-location FutureProvider.
      ref.invalidate(workLocationProvider);
    } else {
      final message =
          ref.read(workLocationControllerProvider).errorMessage;

      AppSnackbar.error(
        context,
        message ?? 'Unable to save work location.',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(workLocationControllerProvider);

    return Scaffold(
      backgroundColor: WorkerColors.background,
      appBar: AppBar(
        title: const Text('Work Location'),
        backgroundColor: WorkerColors.background,
        foregroundColor: WorkerColors.textPrimary,
        elevation: 0,
      ),
      body: SafeArea(
        child: _buildBody(state),
      ),
    );
  }

  Widget _buildBody(WorkLocationState state) {
    if (state.isLoading && !state.hasLocation) {
      return const Center(
        child: CircularProgressIndicator(
          color: WorkerColors.primary,
        ),
      );
    }

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Text(
          'Where are you ready to work?',
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.bold,
                color: WorkerColors.textPrimary,
              ),
        ),
        const SizedBox(height: 8),
        Text(
          'Choose the area where you are currently available to accept jobs. '
          'You can select only one work location at a time.',
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: WorkerColors.textSecondary,
              ),
        ),
        const SizedBox(height: 24),

        _buildLocationCard(state),

        const SizedBox(height: 20),

        OutlinedButton.icon(
          onPressed: state.isSaving
              ? null
              : () => _changeLocation(state),
          icon: const Icon(Icons.location_searching),
          label: const Text('Change Location'),
          style: OutlinedButton.styleFrom(
            foregroundColor: WorkerColors.primary,
            side: const BorderSide(color: WorkerColors.primary),
            padding: const EdgeInsets.symmetric(vertical: 15),
          ),
        ),

        const SizedBox(height: 16),

        SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            onPressed: !state.hasLocation || state.isSaving
                ? null
                : _saveLocation,
            icon: state.isSaving
                ? const SizedBox(
                    height: 18,
                    width: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Icon(Icons.check_circle_outline),
            label: Text(
              state.isSaving ? 'Saving...' : 'Save Work Location',
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: WorkerColors.primary,
              foregroundColor: Colors.white,
              disabledBackgroundColor: WorkerColors.border,
              padding: const EdgeInsets.symmetric(vertical: 16),
            ),
          ),
        ),

        if (state.errorMessage != null) ...[
          const SizedBox(height: 16),
          Text(
            state.errorMessage!,
            style: const TextStyle(
              color: WorkerColors.error,
              fontSize: 13,
            ),
          ),
          TextButton(
            onPressed: () {
              ref
                  .read(workLocationControllerProvider.notifier)
                  .loadSavedLocation();
            },
            child: const Text('Retry loading'),
          ),
        ],
      ],
    );
  }

  Widget _buildLocationCard(WorkLocationState state) {
    if (!state.hasLocation) {
      return Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: WorkerColors.surfaceSecondary,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: WorkerColors.border),
        ),
        child: Column(
          children: [
            const Icon(
              Icons.location_off_outlined,
              size: 48,
              color: WorkerColors.textMuted,
            ),
            const SizedBox(height: 12),
            const Text(
              'No work location selected',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Choose your current work area using the map.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: WorkerColors.textSecondary,
              ),
            ),
          ],
        ),
      );
    }

    final location = LatLng(
      state.latitude!,
      state.longitude!,
    );

    return Container(
      decoration: BoxDecoration(
        color: WorkerColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: WorkerColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            height: 210,
            width: double.infinity,
            child: GoogleMap(
              initialCameraPosition: CameraPosition(
                target: location,
                zoom: 14,
              ),
              markers: {
                Marker(
                  markerId: const MarkerId('worker_work_location'),
                  position: location,
                ),
              },
              zoomControlsEnabled: false,
              mapToolbarEnabled: false,
              myLocationButtonEnabled: false,
              scrollGesturesEnabled: false,
              zoomGesturesEnabled: false,
              rotateGesturesEnabled: false,
              tiltGesturesEnabled: false,
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.location_on,
                  color: WorkerColors.primary,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Selected Work Location',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 15,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        state.address!,
                        style: const TextStyle(
                          color: WorkerColors.textSecondary,
                        ),
                      ),
                    ],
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