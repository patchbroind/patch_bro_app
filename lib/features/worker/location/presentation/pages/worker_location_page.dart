import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:material_ui/material_ui.dart';
import 'package:patch_bro/core/errors/app_error_message.dart';
import 'package:patch_bro/core/location/location_permission_service.dart';
import 'package:patch_bro/core/location/location_service.dart';
import 'package:patch_bro/core/theme/worker/worker_colors.dart';
import 'package:patch_bro/core/utils/app_snackbar.dart';
import 'package:patch_bro/features/profile/domain/entities/profile_location.dart';
import 'package:patch_bro/features/worker/location/presentation/providers/work_location_providers.dart';

import '../controllers/work_location_state.dart';

class WorkerLocationPage extends ConsumerStatefulWidget {
  const WorkerLocationPage({super.key});

  @override
  ConsumerState<WorkerLocationPage> createState() => _WorkerLocationPageState();
}

class _WorkerLocationPageState extends ConsumerState<WorkerLocationPage> {
  GoogleMapController? _mapController;

  ProfileLocation? _savedLocation;
  ProfileLocation? _selectedLocation;

  bool _isLoadingAddress = false;
  bool _isGettingCurrentLocation = false;
  bool _hasLoadedInitialLocation = false;

  static const LatLng _defaultLocation = LatLng(10.8505, 76.2711);

  bool get _hasUnsavedChanges {
    final selected = _selectedLocation;
    final saved = _savedLocation;

    if (selected == null) return false;
    if (saved == null) return true;

    return selected.latitude != saved.latitude || selected.longitude != saved.longitude;
  }

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadSavedLocation();
    });
  }

  Future<void> _loadSavedLocation() async {
    final controller = ref.read(workLocationControllerProvider.notifier);

    await controller.loadSavedLocation();

    if (!mounted) return;

    final state = ref.read(workLocationControllerProvider);

    ProfileLocation? location;

    if (state.hasLocation) {
      location = ProfileLocation(
        latitude: state.latitude!,
        longitude: state.longitude!,
        address: state.address!,
      );
    }

    setState(() {
      _savedLocation = location;
      _selectedLocation = location;
      _hasLoadedInitialLocation = true;
    });

    if (location != null) {
      await _mapController?.animateCamera(
        CameraUpdate.newLatLngZoom(LatLng(location.latitude, location.longitude), 15),
      );
    }
  }

  Future<void> _onMapTap(LatLng position) async {
    setState(() {
      _isLoadingAddress = true;
      _selectedLocation = ProfileLocation(
        latitude: position.latitude,
        longitude: position.longitude,
        address: 'Getting address...',
      );
    });

    try {
      final address = await LocationService().getAddressFromCoordinates(
        latitude: position.latitude,
        longitude: position.longitude,
      );

      if (!mounted) return;

      setState(() {
        _selectedLocation = ProfileLocation(
          latitude: position.latitude,
          longitude: position.longitude,
          address: address,
        );
        _isLoadingAddress = false;
      });
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _selectedLocation = ProfileLocation(
          latitude: position.latitude,
          longitude: position.longitude,
          address: 'Selected location',
        );
        _isLoadingAddress = false;
      });
    }
  }

  Future<void> _useCurrentLocation() async {
    if (_isGettingCurrentLocation) return;

    setState(() {
      _isGettingCurrentLocation = true;
    });

    try {
      final result = await LocationService().getCurrentLocation();

      if (!mounted) return;

      final location = ProfileLocation(
        latitude: result.latitude,
        longitude: result.longitude,
        address: result.address,
      );

      setState(() {
        _selectedLocation = location;
      });

      await _mapController?.animateCamera(
        CameraUpdate.newLatLngZoom(LatLng(result.latitude, result.longitude), 16),
      );
    } on LocationServiceDisabledException catch (error) {
      _showError(AppErrorMessage.from(error));
    } on LocationPermissionDeniedException catch (error) {
      _showError(AppErrorMessage.from(error));
    } on LocationPermissionPermanentlyDeniedException catch (error) {
      _showError(AppErrorMessage.from(error));
    } catch (error) {
      _showError('Unable to get your current location: $error');
    } finally {
      if (mounted) {
        setState(() {
          _isGettingCurrentLocation = false;
        });
      }
    }
  }

  void _cancelSelection() {
    setState(() {
      _selectedLocation = _savedLocation;
      _isLoadingAddress = false;
    });

    final saved = _savedLocation;

    if (saved != null) {
      _mapController?.animateCamera(
        CameraUpdate.newLatLngZoom(LatLng(saved.latitude, saved.longitude), 15),
      );
    }
  }

  Future<void> _saveLocation() async {
    final location = _selectedLocation;

    if (location == null || _isLoadingAddress) return;

    final controller = ref.read(workLocationControllerProvider.notifier);

    controller.selectLocation(
      latitude: location.latitude,
      longitude: location.longitude,
      address: location.address,
    );

    final success = await controller.saveLocation();

    if (!mounted) return;

    if (success) {
      setState(() {
        _savedLocation = _selectedLocation;
      });

      ref.invalidate(workLocationProvider);

      AppSnackbar.success(context, 'Work location saved successfully.');
    } else {
      final message = ref.read(workLocationControllerProvider).errorMessage;

      AppSnackbar.error(context, message ?? 'Unable to save work location.');
    }
  }

  void _showError(String message) {
    if (!mounted) return;
    AppSnackbar.error(context, message);
  }

  LatLng get _initialPosition {
    final location = _selectedLocation;

    if (location != null) {
      return LatLng(location.latitude, location.longitude);
    }

    return _defaultLocation;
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
        child: !_hasLoadedInitialLocation
            ? const Center(child: CircularProgressIndicator(color: WorkerColors.primary))
            : _buildMap(state),
      ),
    );
  }

  Widget _buildMap(WorkLocationState state) {
    final selected = _selectedLocation;

    return Stack(
      children: [
        Positioned.fill(
          child: GoogleMap(
            initialCameraPosition: CameraPosition(
              target: _initialPosition,
              zoom: selected == null ? 7 : 15,
            ),
            onMapCreated: (controller) {
              _mapController = controller;

              final location = _selectedLocation;
              if (location != null) {
                controller.animateCamera(
                  CameraUpdate.newLatLngZoom(LatLng(location.latitude, location.longitude), 15),
                );
              }
            },
            onTap: _onMapTap,
            markers: selected == null
                ? {}
                : {
                    Marker(
                      markerId: const MarkerId('worker_work_location'),
                      position: LatLng(selected.latitude, selected.longitude),
                    ),
                  },
            myLocationEnabled: true,
            myLocationButtonEnabled: false,
            zoomControlsEnabled: false,
            mapToolbarEnabled: false,
          ),
        ),

        // Current location button.
        Positioned(
          top: 16,
          right: 16,
          child: Material(
            elevation: 4,
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            child: InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: _isGettingCurrentLocation ? null : _useCurrentLocation,
              child: SizedBox(
                width: 48,
                height: 48,
                child: Center(
                  child: _isGettingCurrentLocation
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: WorkerColors.primary,
                          ),
                        )
                      : const Icon(Icons.my_location, color: WorkerColors.primary),
                ),
              ),
            ),
          ),
        ),

        // Selected location and action buttons.
        if (selected != null)
          Positioned(
            left: 16,
            right: 16,
            bottom: 16,
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                boxShadow: const [
                  BoxShadow(blurRadius: 16, offset: Offset(0, 5), color: Colors.black26),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.location_on, color: WorkerColors.primary),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Selected Work Location',
                              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              _isLoadingAddress ? 'Getting address...' : selected.address,
                              style: const TextStyle(
                                color: WorkerColors.textSecondary,
                                fontSize: 14,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),

                  if (_hasUnsavedChanges) ...[
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: state.isSaving ? null : _cancelSelection,
                            style: OutlinedButton.styleFrom(
                              foregroundColor: WorkerColors.textPrimary,
                              side: const BorderSide(color: WorkerColors.border),
                              padding: const EdgeInsets.symmetric(vertical: 14),
                            ),
                            child: const Text('Cancel'),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: ElevatedButton(
                            onPressed: state.isSaving || _isLoadingAddress ? null : _saveLocation,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: WorkerColors.primary,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 14),
                            ),
                            child: state.isSaving
                                ? const SizedBox(
                                    height: 20,
                                    width: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                : const Text('Save Work Location'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),

        if (selected == null)
          const Positioned(
            left: 24,
            right: 24,
            bottom: 32,
            child: Card(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Text(
                  'Tap anywhere on the map to select your work location.',
                  textAlign: TextAlign.center,
                ),
              ),
            ),
          ),
      ],
    );
  }

  @override
  void dispose() {
    _mapController?.dispose();
    super.dispose();
  }
}
