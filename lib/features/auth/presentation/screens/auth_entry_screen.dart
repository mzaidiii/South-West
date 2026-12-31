import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_assets.dart';
import '../../../../core/network/api_error.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_typography.dart';
import '../../data/auth_repository.dart';
import '../providers/auth_controller.dart';
import '../widgets/auth_legal_footer.dart';
import '../widgets/auth_widgets.dart';

enum AuthEntryMode { signup, login }

/// Email & Phone entry screen matching Figma `5:10668` (Email) & `5:10704` (Phone).
///
/// Per user decision on G1, Apple / Google / Facebook OAuth buttons and the
/// `"or"` divider above them are omitted until backend OAuth endpoints exist.
class AuthEntryScreen extends ConsumerStatefulWidget {
  const AuthEntryScreen({super.key, this.mode = AuthEntryMode.signup});

  final AuthEntryMode mode;

  @override
  ConsumerState<AuthEntryScreen> createState() => _AuthEntryScreenState();
}

class _AuthEntryScreenState extends ConsumerState<AuthEntryScreen> {
  AuthChannel _channel = AuthChannel.email;
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();

  bool _isSubmitting = false;
  String? _errorMessage;

  static final _emailRegex = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  @override
  void dispose() {
    _emailController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  String get _normalizedPhoneDigits =>
      _phoneController.text.replaceAll(RegExp(r'[^0-9]'), '');

  bool get _canContinue {
    if (_channel == AuthChannel.email) {
      return _emailController.text.trim().isNotEmpty;
    }
    return _normalizedPhoneDigits.isNotEmpty;
  }

  String get _formattedContact {
    if (_channel == AuthChannel.email) {
      return _emailController.text.trim();
    }
    return '+1 $_normalizedPhoneDigits';
  }

  Future<void> _onContinue() async {
    FocusScope.of(context).unfocus();
    setState(() => _errorMessage = null);

    if (_channel == AuthChannel.email) {
      final email = _emailController.text.trim();
      if (!_emailRegex.hasMatch(email)) {
        setState(() => _errorMessage = 'Please enter a valid email address.');
        return;
      }
    } else {
      final digits = _normalizedPhoneDigits;
      if (digits.length != 10) {
        setState(
          () => _errorMessage = 'Please enter a valid 10-digit US phone number.',
        );
        return;
      }
    }

    final identifier = _channel == AuthChannel.email
        ? _emailController.text.trim()
        : '+1$_normalizedPhoneDigits';

    setState(() => _isSubmitting = true);
    try {
      final authCtrl = ref.read(authControllerProvider.notifier);

      if (widget.mode == AuthEntryMode.login) {
        // Check account existence first so UX can steer users appropriately.
        try {
          final check = await authCtrl.checkAccount(
            channel: _channel,
            value: identifier,
          );
          if (!mounted) return;
          if (!check.accountExists) {
            setState(() {
              _isSubmitting = false;
              _errorMessage =
                  'No account found for this ${_channel == AuthChannel.email ? 'email' : 'number'}. Sign up instead.';
            });
            return;
          }
        } on ApiException catch (e) {
          // If auth/check hits rate limit, still allow continuing to password login.
          if (!e.isRateLimited) rethrow;
        }

        if (!mounted) return;
        setState(() => _isSubmitting = false);
        context.push(
          '/auth/password',
          extra: {
            'channel': _channel,
            'identifier': identifier,
            'displayContact': _formattedContact,
            'isRegister': false,
          },
        );
        return;
      }

      // Signup flow: check account -> send OTP -> verify OTP screen.
      final check = await authCtrl.checkAccount(
        channel: _channel,
        value: identifier,
      );

      if (check.accountExists) {
        if (!mounted) return;
        setState(() {
          _isSubmitting = false;
          _errorMessage =
              'An account already exists with this ${_channel == AuthChannel.email ? 'email' : 'phone number'}. Please log in.';
        });
        return;
      }

      final otp = await authCtrl.sendOtp(channel: _channel, value: identifier);
      if (!mounted) return;
      setState(() => _isSubmitting = false);
      context.push(
        '/auth/otp',
        extra: {
          'channel': _channel,
          'identifier': identifier,
          'displayContact': _formattedContact,
          'resendAfterSeconds': otp.resendAfterSeconds,
          'testCode': otp.testCode,
        },
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      String message = e.message;
      if (e.errorCode == ApiErrorCodes.phoneVerificationUnavailable) {
        message =
            'Phone verification is temporarily unavailable. Try email instead.';
      } else if (e.errorCode == ApiErrorCodes.phoneCountryUnsupported) {
        message =
            "We don't support this country code yet. Try email instead.";
      } else if (e.errorCode == ApiErrorCodes.otpResendTooSoon &&
          e.retryAfterSeconds != null) {
        message =
            'Please wait ${e.retryAfterSeconds}s before requesting a new code.';
      }
      setState(() {
        _isSubmitting = false;
        _errorMessage = message;
      });
    }
  }

  Future<void> _onContinueAsGuest() async {
    await ref.read(authControllerProvider.notifier).continueAsGuest();
    if (!mounted) return;
    context.go('/home');
  }

  @override
  Widget build(BuildContext context) {
    final title = widget.mode == AuthEntryMode.signup ? 'Sign up' : 'Log in';

    return Scaffold(
      backgroundColor: AppColors.backgroundPrimary,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.screenHorizontal,
          ),
          child: Column(
            children: [
              // Header matching Figma `5:10672`
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Row(
                  children: [
                    AuthBackButton(onTap: () => context.pop()),
                    const SizedBox(width: 4),
                    Text(title, style: AppTypography.screenTitle),
                  ],
                ),
              ),

              // Email / Phone Tabs matching Figma `5:10677`
              Row(
                children: [
                  Expanded(
                    child: _ChannelTab(
                      label: 'Email',
                      selected: _channel == AuthChannel.email,
                      onTap: () => setState(() {
                        _channel = AuthChannel.email;
                        _errorMessage = null;
                      }),
                    ),
                  ),
                  Expanded(
                    child: _ChannelTab(
                      label: 'Phone number',
                      selected: _channel == AuthChannel.phone,
                      onTap: () => setState(() {
                        _channel = AuthChannel.phone;
                        _errorMessage = null;
                      }),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sectionGap),

              // Input Field
              if (_channel == AuthChannel.email)
                AuthTextField(
                  controller: _emailController,
                  hintText: 'Email',
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.done,
                  hasError: _errorMessage != null,
                  onChanged: (_) => setState(() => _errorMessage = null),
                  onSubmitted: (_) {
                    if (_canContinue) _onContinue();
                  },
                )
              else
                Row(
                  children: [
                    // US +1 Country Code Chip matching Figma `5:10719`
                    Container(
                      height: 52,
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceWhite,
                        borderRadius: BorderRadius.circular(AppRadii.input),
                        border: Border.all(
                          color: AppColors.separatorVibrant,
                          width: 1,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          SvgPicture.asset(
                            AppAssets.iconFlagUs,
                            width: 21,
                            height: 15,
                          ),
                          const SizedBox(width: 8),
                          const Text(
                            '+1',
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w500,
                              letterSpacing: -0.43,
                              color: AppColors.labelPrimary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: AppSpacing.inlineGap),
                    Expanded(
                      child: AuthTextField(
                        controller: _phoneController,
                        hintText: 'Enter your mobile number',
                        keyboardType: TextInputType.phone,
                        textInputAction: TextInputAction.done,
                        hasError: _errorMessage != null,
                        onChanged: (_) => setState(() => _errorMessage = null),
                        onSubmitted: (_) {
                          if (_canContinue) _onContinue();
                        },
                      ),
                    ),
                  ],
                ),

              if (_errorMessage != null) ...[
                const SizedBox(height: 8),
                AuthErrorBanner(message: _errorMessage!),
              ],

              const SizedBox(height: AppSpacing.sectionGap),
              const AuthLegalFooter(),
              const SizedBox(height: AppSpacing.sectionGap),

              AuthPrimaryButton(
                label: 'Continue',
                isLoading: _isSubmitting,
                onPressed: _canContinue ? _onContinue : null,
              ),

              const SizedBox(height: AppSpacing.sectionGap),
              TextButton(
                onPressed: _onContinueAsGuest,
                style: TextButton.styleFrom(
                  minimumSize: const Size(44, 44),
                  foregroundColor: AppColors.textLink,
                ),
                child: const Text(
                  'Continue as Guest',
                  style: AppTypography.guestAction,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ChannelTab extends StatelessWidget {
  const _ChannelTab({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(
              color: selected ? AppColors.labelPrimary : Colors.transparent,
              width: 1,
            ),
          ),
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: AppTypography.tabLabel.copyWith(
            color: selected
                ? AppColors.labelPrimary
                : AppColors.textSecondaryAccessible,
          ),
        ),
      ),
    );
  }
}
