import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/network/api_error.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_typography.dart';
import '../../data/auth_repository.dart';
import '../providers/auth_controller.dart';
import '../widgets/auth_widgets.dart';

/// Password Sign-in screen (for existing accounts checked via `POST /auth/check`).
/// Uses the exact same visual language and tokens as `5:10668` / `5:10704`.
class PasswordLoginScreen extends ConsumerStatefulWidget {
  const PasswordLoginScreen({
    super.key,
    required this.channel,
    required this.identifier,
    required this.displayContact,
  });

  final AuthChannel channel;
  final String identifier;
  final String displayContact;

  @override
  ConsumerState<PasswordLoginScreen> createState() =>
      _PasswordLoginScreenState();
}

class _PasswordLoginScreenState extends ConsumerState<PasswordLoginScreen> {
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;
  bool _isSubmitting = false;
  bool _isSendingOtp = false;
  String? _errorMessage;

  @override
  void dispose() {
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _onLogin() async {
    FocusScope.of(context).unfocus();
    final password = _passwordController.text;
    if (password.isEmpty) {
      setState(() => _errorMessage = 'Please enter your password.');
      return;
    }

    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });

    try {
      await ref
          .read(authControllerProvider.notifier)
          .loginWithPassword(
            channel: widget.channel,
            identifier: widget.identifier,
            password: password,
          );
      if (!mounted) return;
      context.go('/auth/setup-loading');
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _isSubmitting = false;
        _errorMessage = e.message;
      });
    }
  }

  Future<void> _onUseOtpInstead() async {
    setState(() {
      _isSendingOtp = true;
      _errorMessage = null;
    });
    try {
      final otp = await ref
          .read(authControllerProvider.notifier)
          .sendOtp(channel: widget.channel, value: widget.identifier);
      if (!mounted) return;
      setState(() => _isSendingOtp = false);
      context.push(
        '/auth/otp',
        extra: {
          'channel': widget.channel,
          'identifier': widget.identifier,
          'displayContact': widget.displayContact,
          'resendAfterSeconds': otp.resendAfterSeconds,
          'testCode': otp.testCode,
        },
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _isSendingOtp = false;
        _errorMessage = e.message;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final canSubmit = _passwordController.text.isNotEmpty;

    return Scaffold(
      backgroundColor: AppColors.backgroundPrimary,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.screenHorizontal,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Row(
                  children: [
                    AuthBackButton(onTap: () => context.pop()),
                    const SizedBox(width: 4),
                    const Text(
                      'Enter password',
                      style: AppTypography.screenTitle,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              Text(
                widget.displayContact,
                style: AppTypography.contactValue,
              ),
              const SizedBox(height: AppSpacing.sectionGap),
              AuthTextField(
                controller: _passwordController,
                hintText: 'Password',
                obscureText: _obscurePassword,
                autofocus: true,
                textInputAction: TextInputAction.done,
                hasError: _errorMessage != null,
                onChanged: (_) => setState(() => _errorMessage = null),
                onSubmitted: (_) {
                  if (canSubmit) _onLogin();
                },
                suffixIcon: IconButton(
                  icon: Icon(
                    _obscurePassword
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                    color: AppColors.labelVibrantSecondary,
                    size: 20,
                  ),
                  onPressed: () =>
                      setState(() => _obscurePassword = !_obscurePassword),
                ),
              ),
              if (_errorMessage != null) ...[
                const SizedBox(height: 8),
                AuthErrorBanner(message: _errorMessage!),
              ],
              const SizedBox(height: AppSpacing.sectionGap),
              AuthPrimaryButton(
                label: 'Log in',
                isLoading: _isSubmitting,
                onPressed: canSubmit ? _onLogin : null,
              ),
              const SizedBox(height: 12),
              Center(
                child: TextButton(
                  onPressed: _isSendingOtp ? null : _onUseOtpInstead,
                  style: TextButton.styleFrom(
                    minimumSize: const Size(44, 44),
                    foregroundColor: AppColors.textLink,
                  ),
                  child: Text(
                    _isSendingOtp
                        ? 'Sending code…'
                        : 'Use verification code instead',
                    style: AppTypography.guestAction.copyWith(fontSize: 13),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
