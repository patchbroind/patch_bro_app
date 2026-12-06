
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

  bool _phoneLocked = true;
  bool _emailLocked = true;
  bool _initialized = false;

  AuthProviderType _provider = AuthProviderType.unknown;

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

    _provider = user?.provider ?? AuthProviderType.unknown;

    _nameController.text = profile.name;
    _phoneController.text = profile.phone;

    switch (_provider) {
      case AuthProviderType.phone:
        // Phone is the Supabase Auth identity.
        // Email is the editable PatchBro contact email.
        _phoneLocked = true;
        _emailLocked = false;
        _emailController.text = profile.email;
        break;

      case AuthProviderType.google:
      case AuthProviderType.apple:
        // Email belongs to the social identity.
        // Phone can be changed only after OTP verification.
        _phoneLocked = false;
        _emailLocked = true;
        _emailController.text = user?.email ?? '';
        break;

      case AuthProviderType.unknown:
        // Do not allow changes until the provider is resolved.
        _phoneLocked = true;
        _emailLocked = true;
        _emailController.text = profile.email;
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
    if (_provider == AuthProviderType.unknown) {
      AppSnackbar.error(
        context,
        'Unable to identify your sign-in provider. Please sign in again.',
      );
      return;
    }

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

    final phone = normalizePhone(_phoneController.text);

    final isPhoneProvider = _provider == AuthProviderType.phone;

    // Only phone-based accounts can edit the PatchBro contact email.
    // For Google/Apple, keep the existing contact email unchanged.
    final contactEmail = isPhoneProvider
        ? _emailController.text.trim()
        : null;

    final profileData = ProfileData(
      name: _nameController.text.trim(),
      email: _emailController.text.trim(),
      contactEmail: contactEmail,
      phone: phone,
      address1: _address1Controller.text.trim(),
      address2: _address2Controller.text.trim(),
      pinCode: _pinCodeController.text.trim(),
      state: _stateController.text.trim(),
      location: _location!,
      isWorker: true,
    );

    // Google and Apple accounts can change their phone number,
    // but the new number must be verified before saving.
    if (!isPhoneProvider) {
      if (phone.isEmpty) {
        AppSnackbar.error(context, 'Please enter a phone number.');
        return;
      }

      final currentPhone = normalizePhone(user?.phone ?? '');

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

          AppSnackbar.error(
            context,
            'Unable to update phone: $error',
          );
        }

        return;
      }
    }

    final success = await ref
        .read(workerPersonalInformationControllerProvider.notifier)
        .saveProfile(
          name: profileData.name,
          email: profileData.contactEmail,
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
