import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Persists the Sanctum Bearer token securely in platform keychain/keystore.
/// Never log the returned token value.
class SecureTokenStore {
  SecureTokenStore(this._storage);

  final FlutterSecureStorage _storage;

  static const String _tokenKey = 'sw_auth_bearer_token';
  static const String _guestModeKey = 'sw_guest_mode';

  Future<String?> readToken() async {
    return _storage.read(key: _tokenKey);
  }

  Future<void> saveToken(String token) async {
    await _storage.write(key: _tokenKey, value: token);
    await _storage.write(key: _guestModeKey, value: 'false');
  }

  Future<void> clearToken() async {
    await _storage.delete(key: _tokenKey);
  }

  Future<bool> readGuestMode() async {
    final value = await _storage.read(key: _guestModeKey);
    return value == 'true';
  }

  Future<void> setGuestMode(bool enabled) async {
    await _storage.write(key: _guestModeKey, value: enabled ? 'true' : 'false');
  }

  Future<void> clearAll() async {
    await _storage.delete(key: _tokenKey);
    await _storage.delete(key: _guestModeKey);
  }
}

final flutterSecureStorageProvider = Provider<FlutterSecureStorage>((ref) {
  return const FlutterSecureStorage();
});

final secureTokenStoreProvider = Provider<SecureTokenStore>((ref) {
  return SecureTokenStore(ref.watch(flutterSecureStorageProvider));
});
