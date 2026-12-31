import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_error.dart';
import '../../../../core/storage/secure_token_store.dart';
import '../../../app_config/data/app_config_repository.dart';
import '../../data/auth_repository.dart';
import '../../data/models/auth_models.dart';
import '../../data/models/customer_model.dart';

enum AuthStatus { initializing, unauthenticated, guest, authenticated }

/// Immutable authentication & session state managed by Riverpod.
class AuthState {
  const AuthState({
    required this.status,
    this.customer,
    this.forceUpdateError,
  });

  final AuthStatus status;
  final CustomerModel? customer;
  final ApiException? forceUpdateError;

  bool get isAuthenticated => status == AuthStatus.authenticated;
  bool get isGuest => status == AuthStatus.guest;
  bool get needsForceUpdate => forceUpdateError != null;

  AuthState copyWith({
    AuthStatus? status,
    CustomerModel? customer,
    bool clearCustomer = false,
    ApiException? forceUpdateError,
    bool clearForceUpdate = false,
  }) {
    return AuthState(
      status: status ?? this.status,
      customer: clearCustomer ? null : (customer ?? this.customer),
      forceUpdateError: clearForceUpdate
          ? null
          : (forceUpdateError ?? this.forceUpdateError),
    );
  }
}

class AuthController extends Notifier<AuthState> {
  StreamSubscription<void>? _unauthSub;
  StreamSubscription<ApiException>? _forceUpdateSub;

  @override
  AuthState build() {
    final eventBus = ref.watch(apiEventBusProvider);
    _unauthSub?.cancel();
    _forceUpdateSub?.cancel();

    _unauthSub = eventBus.onUnauthorized.listen((_) {
      _handleForcedLogout();
    });
    _forceUpdateSub = eventBus.onForceUpdate.listen((err) {
      state = state.copyWith(forceUpdateError: err);
    });

    ref.onDispose(() {
      _unauthSub?.cancel();
      _forceUpdateSub?.cancel();
    });

    return const AuthState(status: AuthStatus.initializing);
  }

  /// Called from SplashScreen (`5:10583`): fetches `/app/config`, checks token,
  /// and restores session or guest state.
  Future<void> bootstrap() async {
    final tokenStore = ref.read(secureTokenStoreProvider);
    final authRepo = ref.read(authRepositoryProvider);

    // Fetch remote config (non-blocking if offline, but surfaces 426 force update).
    try {
      await ref.read(appConfigRepositoryProvider).fetchConfig();
    } on ApiException catch (e) {
      if (e.errorCode == ApiErrorCodes.appUpdateRequired ||
          e.statusCode == 426) {
        state = state.copyWith(forceUpdateError: e);
        return;
      }
      // Continue offline or transient error; user still sees welcome screen.
    }

    final token = await tokenStore.readToken();
    if (token != null && token.isNotEmpty) {
      try {
        final customer = await authRepo.fetchMe();
        state = AuthState(status: AuthStatus.authenticated, customer: customer);
        return;
      } on ApiException catch (e) {
        if (e.statusCode == 401 ||
            e.errorCode == ApiErrorCodes.unauthenticated ||
            e.errorCode == ApiErrorCodes.accountInactive) {
          await tokenStore.clearToken();
        } else {
          // Keep user unauthenticated if server unreachable without valid profile cache.
          state = const AuthState(status: AuthStatus.unauthenticated);
          return;
        }
      }
    }

    final isGuest = await tokenStore.readGuestMode();
    state = AuthState(
      status: isGuest ? AuthStatus.guest : AuthStatus.unauthenticated,
    );
  }

  Future<void> continueAsGuest() async {
    final tokenStore = ref.read(secureTokenStoreProvider);
    await tokenStore.clearToken();
    await tokenStore.setGuestMode(true);
    state = const AuthState(status: AuthStatus.guest);
  }

  Future<AuthCheckModel> checkAccount({
    required AuthChannel channel,
    required String value,
  }) {
    return ref
        .read(authRepositoryProvider)
        .checkAccount(channel: channel, value: value);
  }

  Future<OtpSendModel> sendOtp({
    required AuthChannel channel,
    required String value,
  }) {
    return ref
        .read(authRepositoryProvider)
        .sendOtp(channel: channel, value: value);
  }

  Future<AuthResultModel> verifyOtp({
    required AuthChannel channel,
    required String value,
    required String code,
    String? name,
  }) async {
    final result = await ref
        .read(authRepositoryProvider)
        .verifyOtp(channel: channel, value: value, code: code, name: name);
    await _persistAuthResult(result);
    return result;
  }

  Future<AuthResultModel> loginWithPassword({
    required AuthChannel channel,
    required String identifier,
    required String password,
  }) async {
    final result = await ref
        .read(authRepositoryProvider)
        .loginWithPassword(
          channel: channel,
          identifier: identifier,
          password: password,
        );
    await _persistAuthResult(result);
    return result;
  }

  Future<AuthResultModel> registerWithPassword({
    required String name,
    required String email,
    required String phone,
    required String password,
  }) async {
    final result = await ref
        .read(authRepositoryProvider)
        .registerWithPassword(
          name: name,
          email: email,
          phone: phone,
          password: password,
        );
    await _persistAuthResult(result);
    return result;
  }

  Future<void> logout() async {
    final tokenStore = ref.read(secureTokenStoreProvider);
    final token = await tokenStore.readToken();
    if (token != null && token.isNotEmpty) {
      try {
        await ref.read(authRepositoryProvider).logout();
      } on ApiException {
        // Proceed with local cleanup even if token was already invalidated.
      }
    }
    await tokenStore.clearAll();
    state = const AuthState(status: AuthStatus.unauthenticated);
  }

  Future<void> _persistAuthResult(AuthResultModel result) async {
    final tokenStore = ref.read(secureTokenStoreProvider);
    if (result.token.isNotEmpty) {
      await tokenStore.saveToken(result.token);
    }
    state = AuthState(
      status: AuthStatus.authenticated,
      customer: result.customer,
    );
  }

  Future<void> _handleForcedLogout() async {
    if (state.status != AuthStatus.authenticated) return;
    await ref.read(secureTokenStoreProvider).clearAll();
    state = const AuthState(status: AuthStatus.unauthenticated);
  }
}

final authControllerProvider = NotifierProvider<AuthController, AuthState>(
  AuthController.new,
);
