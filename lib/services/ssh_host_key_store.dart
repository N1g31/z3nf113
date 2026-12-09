import 'dart:convert';

import 'package:crypto/crypto.dart' as crypto;
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// SSH host-key TOFU (trust on first use) store.
///
/// Both of Z3nF113's SFTP paths previously skipped host-key checks:
///  - native JSch: `StrictHostKeyChecking=no`;
///  - dartssh2 fallback: `onVerifyHostKey` unset (accept everything).
/// Either path was wide open to a man-in-the-middle (MITM).
///
/// This store implements accept-new: the first connection records the fingerprint
/// and trusts it; later connections are allowed only when the fingerprint matches,
/// and are rejected otherwise (reinstalled or hijacked server). Fingerprints live
/// in FlutterSecureStorage under `sftp_hostkey_<host>_<port>`.
abstract class SshHostKeyStore {
  static const FlutterSecureStorage _secure = FlutterSecureStorage();

  /// Test injection point: when non-null, replaces secure storage (always null in production).
  @visibleForTesting
  static Map<String, String>? overrideStore;

  static String _key(String host, int port) => 'sftp_hostkey_${host}_$port';

  static Future<String?> _read(String key) async {
    final store = overrideStore;
    if (store != null) return store[key];
    try {
      return await _secure.read(key: key);
    } catch (_) {
      // If secure storage is unavailable, do not lock the user out; treat it as no record.
      return null;
    }
  }

  static Future<void> _write(String key, String value) async {
    final store = overrideStore;
    if (store != null) {
      store[key] = value;
      return;
    }
    try {
      await _secure.write(key: key, value: value);
    } catch (_) {}
  }

  /// TOFU check: returns true when this host key is accepted.
  ///
  /// [fingerprint] is `SHA256:<base64(no padding)>`, the same format as OpenSSH.
  /// dartssh2 can pass it from its callback, or it can be computed from the public
  /// key blob with [sha256Fingerprint].
  static Future<bool> verifyTofu({
    required String host,
    required int port,
    required String keyType,
    required String fingerprint,
  }) async {
    final key = _key(host, port);
    final stored = await _read(key);
    if (stored == null || stored.isEmpty) {
      await _write(key, '$keyType $fingerprint');
      return true;
    }
    return stored == '$keyType $fingerprint';
  }

  /// `SHA256:<base64>` fingerprint matching OpenSSH `ssh-keygen -lf`
  /// (base64 with no padding).
  static String sha256Fingerprint(List<int> blob) {
    final digest = crypto.sha256.convert(blob).bytes;
    return 'SHA256:${base64.encode(digest).replaceAll('=', '')}';
  }
}
