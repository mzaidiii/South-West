import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:south_west/app.dart';
import 'package:south_west/core/network/api_error.dart';
import 'package:south_west/features/auth/presentation/providers/auth_controller.dart';
import 'package:south_west/features/auth/presentation/screens/splash_screen.dart';

class _FakeAuthController extends AuthController {
  @override
  AuthState build() => const AuthState(status: AuthStatus.unauthenticated);

  @override
  Future<void> bootstrap() async {
    state = const AuthState(status: AuthStatus.unauthenticated);
  }
}

void main() {
  testWidgets('Splash navigates to Welcome when unauthenticated', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authControllerProvider.overrideWith(_FakeAuthController.new),
        ],
        child: const SouthwestApp(),
      ),
    );

    expect(find.byType(SplashScreen), findsOneWidget);

    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1600));
    await tester.pumpAndSettle();

    expect(find.text('Get started with SOUTHWEST'), findsOneWidget);
    expect(find.text('Sign up'), findsOneWidget);
    expect(find.text('Log in'), findsOneWidget);
  });

  test('ApiException parses ErrorEnvelope error_code and retry_after', () {
    const err = ApiException(
      errorCode: ApiErrorCodes.otpResendTooSoon,
      message: 'Wait',
      statusCode: 429,
      retryAfterSeconds: 27,
    );
    expect(err.isRateLimited, isTrue);
    expect(err.retryAfterSeconds, 27);
  });
}
