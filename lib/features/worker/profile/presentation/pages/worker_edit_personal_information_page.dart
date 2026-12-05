import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:patch_bro/core/theme/worker/worker_colors.dart';
import 'package:patch_bro/core/utils/app_snackbar.dart';
import 'package:patch_bro/core/utils/phone_utils.dart';
import 'package:patch_bro/core/validators/validators.dart';
import 'package:patch_bro/core/widgets/app_primary_button.dart';
import 'package:patch_bro/core/widgets/app_text_field.dart';
import 'package:patch_bro/features/auth/domain/entities/auth_user.dart';
import 'package:patch_bro/features/auth/presentation/models/otp_verification_args.dart';
import 'package:patch_bro/features/auth/presentation/providers/auth_providers.dart';
import 'package:patch_bro/features/profile/domain/entities/profile_data.dart';
import 'package:patch_bro/features/profile/domain/entities/profile_location.dart';
import 'package:patch_bro/features/profile/presentation/widgets/profile_location_section.dart';

import '../providers/worker_personal_information_providers.dart';

class WorkerEditPersonalInformationPage extends ConsumerStatefulWidget {
  const WorkerEditPersonalInformationPage({super.key});

  @override
  ConsumerState<WorkerEditPersonalInformationPage> createState() =>
      _WorkerEditPersonalInformationPageState();
}

class _WorkerEditPersonalInformationPageState
    extends ConsumerState<WorkerEditPersonalInformationPage> {
  final _formKey = GlobalKey<FormState>();

  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _emailController = TextEditingController();
  final _address1Controller = TextEditingController();
  final _address2Controller = TextEditingController();
  final _pinCodeController = TextEditingController();
  final _stateController = TextEditingController();

  ProfileLocation? _location;

  bool _phoneLocked = false;
  bool _emailLocked = false;
  bool _initialized = false;

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        ref
            .read(workerPersonalInformationControllerProvider.notifier)
            .loadProfile();
      }
    });
  }

  void _populateFields() {
    if (_initialized) return;

    final profile =
        ref.read(workerPersonalInformationControllerProvider).profile;

    if (profile == null) return;

    final user = ref.read(currentUserProvider);

    _nameController.text = profile.name;
    _phoneController.text = profile.phone;
    _emailController.text = profile.email;

    switch (user?.provider ?? AuthProviderType.unknown) {
      case AuthProviderType.phone:
        _phoneLocked = true;
        _emailLocked = false;
        break;

      case AuthProviderType.google:
      case AuthProviderType.apple:
        _phoneLocked = false;
        _emailLocked = true;
        break;

      case AuthProviderType.unknown:
        _phoneLocked = false;
        _emailLocked = false;
        break;
    }

    _address1Controller.text = profile.address1;
    _address2Controller.text = profile.address2;
    _pinCodeController.text = profile.pinCode;
    _stateController.text = profile.state;
    _location = profile.location;

    _initialized = true;
  }

  String? _validateEmail(String? value) {
    final email = value?.trim() ?? '';

    if (email.isEmpty) return null;

    return Validators.email(email);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _address1Controller.dispose();
    _address2Controller.dispose();
    _pinCodeController.dispose();
    _stateController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    if (_location == null) {
      AppSnackbar.error(
        context,
        'Please select your location before saving.',
      );
      return;
    }

    FocusScope.of(context).unfocus();

    final user = ref.read(currentUserProvider);
    final config = ref.read(appConfigProvider);

    final phone = normalizePhone(_phoneController.text);

    final profileData = ProfileData(
      name: _nameController.text.trim(),
      email: _emailController.text.trim(),
      phone: phone,
      address1: _address1Controller.text.trim(),
      address2: _address2Controller.text.trim(),
      pinCode: _pinCodeController.text.trim(),
      state: _stateController.text.trim(),
      location: _location!,
      isWorker: true,
    );

    // Google and Apple accounts can update their phone number,
    // but the new number must be verified before saving the profile.
    if (!_phoneLocked) {
      final currentPhone = user?.phone?.trim() ?? '';

      if (phone.isEmpty) {
        AppSnackbar.error(context, 'Please enter a phone number.');
        return;
      }

      if (phone != currentPhone) {
        try {
          await ref
              .read(authControllerProvider.notifier)
              .updatePhone(phone: phone);

          if (!mounted) return;

          context.push(
            '/otp',
            extra: OtpVerificationArgs.phoneChange(
              phone: phone,
              profileData: profileData,
            ),
          );
        } catch (error) {
          if (!mounted) return;
          AppSnackbar.error(context, 'Unable to update phone: $error');
        }

        return;
      }
    }

    final success = await ref
        .read(workerPersonalInformationControllerProvider.notifier)
        .saveProfile(
          name: profileData.name,
          email: profileData.email,
          phone: profileData.phone,
          address1: profileData.address1,
          address2: profileData.address2,
          pinCode: profileData.pinCode,
          stateName: profileData.state,
          location: profileData.location,
        );

    if (!mounted) return;

    if (success) {
      AppSnackbar.success(
        context,
        'Personal information updated successfully.',
      );
      context.pop();
    } else {
      final error =
          ref.read(workerPersonalInformationControllerProvider).errorMessage;

      AppSnackbar.error(
        context,
        error ?? 'Unable to update personal information.',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(workerPersonalInformationControllerProvider);

    _populateFields();

    if (state.isLoading && state.profile == null) {
      return const Scaffold(
        body: Center(
          child: CircularProgressIndicator(
            color: WorkerColors.primary,
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: WorkerColors.background,
      appBar: AppBar(
        title: const Text('Edit Personal Information'),
        backgroundColor: WorkerColors.background,
        foregroundColor: WorkerColors.textPrimary,
        elevation: 0,
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 30),
            children: [
              const Text(
                'Basic Information',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: WorkerColors.textPrimary,
                ),
              ),
              const SizedBox(height: 15),
              AppTextField(
                controller: _nameController,
                hintText: 'Full Name',
                icon: Icons.person_outline,
                textInputAction: TextInputAction.next,
                validator: (value) =>
                    Validators.required(value, fieldName: 'Name'),
              ),
              const SizedBox(height: 15),
              AppTextField(
                controller: _phoneController,
                hintText: 'Phone Number',
                icon: Icons.phone_outlined,
                keyboardType: TextInputType.phone,
                textInputAction: TextInputAction.next,
                isReadOnly: _phoneLocked,
                validator: (value) =>
                    Validators.required(value, fieldName: 'Phone number'),
              ),
              const SizedBox(height: 15),
              AppTextField(
                controller: _emailController,
                hintText: 'Email Address',
                icon: Icons.email_outlined,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                isReadOnly: _emailLocked,
                validator: _validateEmail,
              ),
              const SizedBox(height: 27),
              const Text(
                'Address Information',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: WorkerColors.textPrimary,
                ),
              ),
              const SizedBox(height: 15),
              AppTextField(
                controller: _address1Controller,
                hintText: 'Address Line 1',
                icon: Icons.home_outlined,
                textInputAction: TextInputAction.next,
                validator: (value) =>
                    Validators.required(value, fieldName: 'Address'),
              ),
              const SizedBox(height: 15),
              AppTextField(
                controller: _address2Controller,
                hintText: 'Address Line 2 (Optional)',
                icon: Icons.home_work_outlined,
                textInputAction: TextInputAction.next,
              ),
              const SizedBox(height: 15),
              AppTextField(
                controller: _pinCodeController,
                hintText: 'PIN Code',
                icon: Icons.pin_drop_outlined,
                keyboardType: TextInputType.number,
                textInputAction: TextInputAction.next,
                validator: Validators.pinCode,
              ),
              const SizedBox(height: 15),
              AppTextField(
                controller: _stateController,
                hintText: 'State',
                icon: Icons.map_outlined,
                textInputAction: TextInputAction.done,
                validator: (value) =>
                    Validators.required(value, fieldName: 'State'),
              ),
              const SizedBox(height: 25),
              ProfileLocationSection(
                location: _location,
                onLocationSelected: (location) {
                  setState(() {
                    _location = location;
                  });
                },
              ),
              const SizedBox(height: 30),
              AppPrimaryButton(
                label: 'Save Changes',
                backgroundColor: WorkerColors.primary,
                isLoading: state.isSaving,
                onPressed: state.isSaving ? null : _save,
              ),
            ],
          ),
        ),
      ),
    );
  }
}