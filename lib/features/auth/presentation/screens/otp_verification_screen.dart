import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/network/api_error.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_typography.dart';
import '../../data/auth_repository.dart';
import '../providers/auth_controller.dart';
import '../widgets/auth_widgets.dart';

/// 4-digit OTP verification screen matching Figma `5:11010` (default) &
/// `5:11136` (error state with soft rose boxes + alert triangle caption).
class OtpVerificationScreen extends ConsumerStatefulWidget {
  const OtpVerificationScreen({
    super.key,
    required this.channel,
    required this.identifier,
    required this.displayContact,
    this.initialResendSeconds = 30,
    this.initialTestCode,
  });

  final AuthChannel channel;
  final String identifier;
  final String displayContact;
  final int initialResendSeconds;
  final String? initialTestCode;

  @override
  ConsumerState<OtpVerificationScreen> createState() =>
      _OtpVerificationScreenState();
}

class _OtpVerificationScreenState extends ConsumerState<OtpVerificationScreen> {
  final _hiddenController = TextEditingController();
  final _focusNode = FocusNode();

  Timer? _timer;
  late int _secondsRemaining;
  String? _testCode;
  String? _errorMessage;
  bool _isVerifying = false;
  bool _isResending = false;

  @override
  void initState() {
    super.initState();
    _secondsRemaining = widget.initialResendSeconds;
    _testCode = widget.initialTestCode;
    _startTimer(_secondsRemaining);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _focusNode.requestFocus();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _hiddenController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _startTimer(int seconds) {
    _timer?.cancel();
    setState(() => _secondsRemaining = seconds);
    if (seconds <= 0) return;
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_secondsRemaining <= 1) {
        timer.cancel();
        setState(() => _secondsRemaining = 0);
      } else {
        setState(() => _secondsRemaining -= 1);
      }
    });
  }

  void _onCodeChanged(String value) {
    final digits = value.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits != value) {
      _hiddenController.text = digits;
      _hiddenController.selection = TextSelection.collapsed(
        offset: digits.length,
      );
    }
    setState(() => _errorMessage = null);

    if (digits.length == 4 && !_isVerifying) {
      _verifyCode(digits);
    }
  }

  Future<void> _verifyCode(String code) async {
    setState(() {
      _isVerifying = true;
      _errorMessage = null;
    });

    try {
      await ref
          .read(authControllerProvider.notifier)
          .verifyOtp(
            channel: widget.channel,
            value: widget.identifier,
            code: code,
          );
      if (!mounted) return;
      context.go('/auth/setup-loading');
    } on ApiException catch (e) {
      if (!mounted) return;
      String msg = e.message;
      if (e.errorCode == ApiErrorCodes.otpInvalid) {
        msg = e.message.isNotEmpty
            ? e.message
            : 'The code didn\u2019t match. Try again or request a new code.';
      } else if (e.errorCode == ApiErrorCodes.otpExpired) {
        msg = 'This code has expired. Request a new code.';
      } else if (e.errorCode == ApiErrorCodes.otpTooManyAttempts) {
        msg = e.retryAfterSeconds != null
            ? 'Too many incorrect attempts. Try again in ${(e.retryAfterSeconds! / 60).ceil()} minutes.'
            : 'Too many incorrect attempts. Please try again later.';
      }
      setState(() {
        _isVerifying = false;
        _errorMessage = msg;
      });
    }
  }

  Future<void> _resendCode() async {
    if (_secondsRemaining > 0 || _isResending) return;
    setState(() {
      _isResending = true;
      _errorMessage = null;
    });

    try {
      final result = await ref
          .read(authControllerProvider.notifier)
          .sendOtp(channel: widget.channel, value: widget.identifier);
      if (!mounted) return;
      _hiddenController.clear();
      setState(() {
        _isResending = false;
        _testCode = result.testCode;
      });
      _startTimer(result.resendAfterSeconds);
      _focusNode.requestFocus();
    } on ApiException catch (e) {
      if (!mounted) return;
      if (e.retryAfterSeconds != null &&
          e.errorCode == ApiErrorCodes.otpResendTooSoon) {
        _startTimer(e.retryAfterSeconds!);
      }
      setState(() {
        _isResending = false;
        _errorMessage = e.message;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final digits = _hiddenController.text;
    final hasError = _errorMessage != null;

    return Scaffold(
      backgroundColor: AppColors.backgroundPrimary,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.screenHorizontal,
          ),
          child: Column(
            children: [
              // Centered header with left back button matching Figma `5:11015`
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: SizedBox(
                  height: 44,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      const Text(
                        'Verify your code',
                        style: AppTypography.screenTitle,
                      ),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: AuthBackButton(onTap: () => context.pop()),
                      ),
                    ],
                  ),
                ),
              ),

              Padding(
                padding: const EdgeInsets.symmetric(vertical: 36),
                child: Column(
                  children: [
                    const Text(
                      'We have sent a verification code to',
                      textAlign: TextAlign.center,
                      style: AppTypography.bodyRegular,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      widget.displayContact,
                      textAlign: TextAlign.center,
                      style: AppTypography.contactValue,
                    ),
                    const SizedBox(height: 36),

                    // 4 OTP digit boxes + hidden native numeric input
                    GestureDetector(
                      onTap: () => _focusNode.requestFocus(),
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          // Hidden native input capturing keyboard, paste, autofill
                          SizedBox(
                            width: 1,
                            height: 1,
                            child: Opacity(
                              opacity: 0,
                              child: TextField(
                                controller: _hiddenController,
                                focusNode: _focusNode,
                                keyboardType: TextInputType.number,
                                autofillHints: const [
                                  AutofillHints.oneTimeCode,
                                ],
                                inputFormatters: [
                                  FilteringTextInputFormatter.digitsOnly,
                                  LengthLimitingTextInputFormatter(4),
                                ],
                                onChanged: _onCodeChanged,
                              ),
                            ),
                          ),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              for (int i = 0; i < 4; i++) ...[
                                if (i > 0)
                                  const SizedBox(width: AppSpacing.otpBoxGap),
                                _OtpDigitBox(
                                  char: i < digits.length ? digits[i] : null,
                                  isActive:
                                      _focusNode.hasFocus &&
                                      i == digits.length.clamp(0, 3),
                                  hasError: hasError,
                                ),
                              ],
                            ],
                          ),
                        ],
                      ),
                    ),

                    if (_errorMessage != null) ...[
                      const SizedBox(height: 10),
                      AuthErrorBanner(message: _errorMessage!, centered: true),
                    ],

                    const SizedBox(height: 24),
                    if (_isVerifying)
                      const SizedBox(
                        width: 24,
                        height: 24,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.4,
                          color: AppColors.actionPrimary,
                        ),
                      )
                    else if (_secondsRemaining > 0)
                      Text(
                        'Resend code in $_secondsRemaining',
                        textAlign: TextAlign.center,
                        style: AppTypography.bodyRegular.copyWith(
                          color: AppColors.textSecondaryAccessible,
                        ),
                      )
                    else
                      TextButton(
                        onPressed: _isResending ? null : _resendCode,
                        style: TextButton.styleFrom(
                          minimumSize: const Size(44, 44),
                        ),
                        child: Text(
                          _isResending ? 'Sending…' : 'Resend code',
                          style: AppTypography.bodyRegular.copyWith(
                            color: AppColors.textLink,
                          ),
                        ),
                      ),

                    // Testing mode helper when backend returns `test_code`
                    if (_testCode != null && _testCode!.isNotEmpty) ...[
                      const SizedBox(height: 16),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.brandYellowBg,
                          borderRadius: BorderRadius.circular(AppRadii.pill),
                        ),
                        child: Text(
                          'Testing mode code: $_testCode',
                          style: AppTypography.errorCaption.copyWith(
                            color: AppColors.brandOliveHeading,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _OtpDigitBox extends StatelessWidget {
  const _OtpDigitBox({
    required this.char,
    required this.isActive,
    required this.hasError,
  });

  final String? char;
  final bool isActive;
  final bool hasError;

  @override
  Widget build(BuildContext context) {
    final bool isEmpty = char == null;

    final Color bgColor = hasError
        ? AppColors.errorSurface
        : AppColors.surfaceWhite;
    final Color borderColor = hasError
        ? AppColors.errorBorder
        : (isActive ? AppColors.labelPrimary : AppColors.separatorVibrant);
    final Color textColor = hasError
        ? AppColors.errorBorder
        : (isEmpty ? AppColors.gray2 : AppColors.labelPrimary);

    return Container(
      width: 52,
      height: 56,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(AppRadii.input),
        border: Border.all(color: borderColor, width: isActive ? 1.2 : 1),
      ),
      child: Text(
        isEmpty ? 'X' : char!,
        style: TextStyle(
          fontSize: 20,
          fontWeight: isEmpty ? FontWeight.w400 : FontWeight.w600,
          color: textColor,
        ),
      ),
    );
  }
}
