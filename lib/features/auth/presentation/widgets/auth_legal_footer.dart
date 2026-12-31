import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_typography.dart';

/// Legal disclosure text matching Figma `5:10666`, `5:10683`, `5:10725`.
///
/// Per user decision on G12, `Terms of Service`, `Privacy Policy`, and
/// `Health Data Notice` open the legal placeholder screen until approved.
class AuthLegalFooter extends StatefulWidget {
  const AuthLegalFooter({super.key});

  @override
  State<AuthLegalFooter> createState() => _AuthLegalFooterState();
}

class _AuthLegalFooterState extends State<AuthLegalFooter> {
  late final TapGestureRecognizer _termsRecognizer;
  late final TapGestureRecognizer _privacyRecognizer;
  late final TapGestureRecognizer _healthRecognizer;

  @override
  void initState() {
    super.initState();
    _termsRecognizer = TapGestureRecognizer()
      ..onTap = () => _openLegal('Terms of Service', 'terms-of-service');
    _privacyRecognizer = TapGestureRecognizer()
      ..onTap = () => _openLegal('Privacy Policy', 'privacy-policy');
    _healthRecognizer = TapGestureRecognizer()
      ..onTap = () => _openLegal('Health Data Notice', 'health-data-notice');
  }

  void _openLegal(String title, String slug) {
    context.push('/legal/$slug', extra: title);
  }

  @override
  void dispose() {
    _termsRecognizer.dispose();
    _privacyRecognizer.dispose();
    _healthRecognizer.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: Text.rich(
        TextSpan(
          style: AppTypography.legalText,
          children: [
            const TextSpan(text: 'By continuing, you agree to our '),
            TextSpan(
              text: 'Terms of Service',
              style: AppTypography.legalLink,
              recognizer: _termsRecognizer,
            ),
            const TextSpan(text: ', '),
            TextSpan(
              text: 'Privacy Policy',
              style: AppTypography.legalLink,
              recognizer: _privacyRecognizer,
            ),
            const TextSpan(text: ' & '),
            TextSpan(
              text: 'Health Data Notice',
              style: AppTypography.legalLink,
              recognizer: _healthRecognizer,
            ),
            TextSpan(
              text: '.',
              style: AppTypography.legalLink.copyWith(
                decoration: TextDecoration.none,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
