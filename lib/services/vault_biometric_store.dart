import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Password store for biometric unlock.
///
/// The vault password is stored encrypted via the Android Keystore
/// (EncryptedSharedPreferences) or the iOS Keychain. It is read only after a
/// [local_auth] biometric check succeeds, then used to fill in and unlock the
/// vault so the user does not type it every time.
///
/// Note: what is stored here is the user's own vault password, not the master
/// key. Even if the device has no biometrics, the value is protected by
/// Keystore/Keychain hardware. Biometrics are only a second identity check
/// before the read.
class VaultBiometricStore {
  static const String _kPassword = 'vault_biometric_password';

  static const FlutterSecureStorage _storage = FlutterSecureStorage();

  /// Save (called when fingerprint unlock is turned on). Overwrites any previous value.
  static Future<void> save(String password) async {
    await _storage.write(key: _kPassword, value: password);
  }

  /// Read the saved password. Returns null if none is saved.
  static Future<String?> read() async {
    return _storage.read(key: _kPassword);
  }

  /// Clear (called when fingerprint unlock is turned off).
  static Future<void> clear() async {
    await _storage.delete(key: _kPassword);
  }

  /// Whether a credential has been saved (used to decide if the fingerprint button shows).
  static Future<bool> hasCredential() async {
    final v = await _storage.read(key: _kPassword);
    return v != null && v.isNotEmpty;
  }

  // Preferred unlock method (auto-prompt next time).
  // Values: 'biometric' (fingerprint) / 'password'. Stored separately for the
  // vault and the remote guard, because the two entry points are independent
  // and the user may prefer a different method in each.

  static const String _kVaultMethod = 'vault_preferred_unlock';
  static const String _kGuardMethod = 'remote_guard_preferred_unlock';

  /// Save the vault's preferred unlock method.
  static Future<void> savePreferredUnlock(String method) async {
    await _storage.write(key: _kVaultMethod, value: method);
  }

  /// Read the vault's preferred unlock method; null if unset.
  static Future<String?> readPreferredUnlock() async {
    return _storage.read(key: _kVaultMethod);
  }

  /// Save the preferred unlock method for the remote guard / app-launch lock.
  static Future<void> saveGuardPreferredUnlock(String method) async {
    await _storage.write(key: _kGuardMethod, value: method);
  }

  /// Read the preferred unlock method for the remote guard / app-launch lock; null if unset.
  static Future<String?> readGuardPreferredUnlock() async {
    return _storage.read(key: _kGuardMethod);
  }
}
