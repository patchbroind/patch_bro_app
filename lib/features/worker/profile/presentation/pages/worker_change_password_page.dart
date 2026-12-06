
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:patch_bro/core/theme/worker/worker_colors.dart';
import 'package:patch_bro/core/utils/app_snackbar.dart';
import 'package:patch_bro/core/validators/validators.dart';
import 'package:patch_bro/core/widgets/app_primary_button.dart';
import 'package:patch_bro/core/widgets/app_text_field.dart';
import 'package:patch_bro/features/auth/presentation/providers/auth_providers.dart';

class WorkerChangePasswordPage extends ConsumerStatefulWidget {
  const WorkerChangePasswordPage({super.key});

  @override
  ConsumerState<WorkerChangePasswordPage> createState() =>
      _WorkerChangePasswordPageState();
}

class _WorkerChangePasswordPageState
    extends ConsumerState<WorkerChangePasswordPage> {
  final _formKey = GlobalKey<FormState>();

  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  bool _obscurePassword = true;
  final bool _obscureConfirmPassword = true;

  @override
  void dispose() {
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _changePassword() async {
    if (!_formKey.currentState!.validate()) return;

    FocusScope.of(context).unfocus();

    try {
      await ref.read(authControllerProvider.notifier).updatePassword(
        password: _passwordController.text,
      );

      if (!mounted) return;

      AppSnackbar.success(
        context,
        'Password updated successfully.',
      );

      context.pop();
    } catch (error) {
      if (!mounted) return;

      AppSnackbar.error(
        context,
        'Unable to update password. Please try again.',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authControllerProvider);

    return Scaffold(
      backgroundColor: WorkerColors.background,
      appBar: AppBar(
        title: const Text('Change Password'),
        backgroundColor: WorkerColors.background,
        foregroundColor: WorkerColors.textPrimary,
        elevation: 0,
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Container(
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  color: WorkerColors.primaryLight,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Column(
                  children: [
                    Icon(
                      Icons.lock_reset_rounded,
                      color: WorkerColors.primary,
                      size: 45,
                    ),
                    SizedBox(height: 12),
                    Text(
                      'Secure Your Account',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: WorkerColors.textPrimary,
                      ),
                    ),
                    SizedBox(height: 7),
                    Text(
                      'Choose a strong password that you do not use for other accounts.',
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
              const SizedBox(height: 30),

              const Text(
                'New Password',
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                ),
              ),
              const SizedBox(height: 10),

              AppTextField(
                controller: _passwordController,
                hintText: 'Enter new password',
                icon: Icons.lock_outline,
                obscureText: _obscurePassword,
                validator: Validators.password,
                textInputAction: TextInputAction.next,
                suffixIcon: IconButton(
                  onPressed: () {
                    setState(() {
                      _obscurePassword = !_obscurePassword;
                    });
                  },
                  icon: Icon(
                    _obscurePassword
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                  ),
                ),
              ),

              const SizedBox(height: 22),

              const Text(
                'Confirm Password',
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                ),
              ),
              const SizedBox(height: 10),

              AppTextField(
                controller: _confirmPasswordController,
                hintText: 'Confirm new password',
                icon: Icons.lock_outline,
                obscureText: _obscureConfirmPassword,
                textInputAction: TextInputAction.done,
                validator: (value) {
                  return Validators.confirmPassword(
                    value,
                    _passwordController.text,
                  );
                },
              ),

              const SizedBox(height: 32),

              AppPrimaryButton(
                label: 'Update Password',
                backgroundColor: WorkerColors.primary,
                isLoading: authState.isLoading,
                onPressed: authState.isLoading
                    ? null
                    : _changePassword,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
