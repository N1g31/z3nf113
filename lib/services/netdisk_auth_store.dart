// Aggregated cloud drives (Quark / Aliyun Drive) are temporarily offline — 2026-09-30.
// Reason: opening a directory after login is still broken, so this is not shipping
// in the release. The code is kept as-is for a later pass.
// This file currently has no live references (it is not part of the build). Restore
// steps are in the header of lib/services/network_connections_service.dart.
import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Storage for aggregated cloud-drive login state.
///
/// Sensitive credentials produced by a drive login (cookie / refresh_token /
/// access_token, and so on) are written through the system encrypted store
/// (flutter_secure_storage), keyed by connection id. Each entry matches the
/// connection metadata kept by [NetworkConnectionsService]:
/// metadata (name, type) lives in SharedPreferences; login state lives in the
/// encrypted store. The two are decoupled.
class NetdiskAuthStore {
  static const _storage = FlutterSecureStorage();

  static String _keyFor(String connId) => 'netdisk_auth_$connId';

  /// Save drive login state. [auth] is a per-drive JSON shape
  /// (Quark: cookie; Aliyun Drive: refresh_token / access_token / drive_id).
  static Future<void> saveAuth(String connId, Map<String, dynamic> auth) async {
    await _storage.write(key: _keyFor(connId), value: json.encode(auth));
  }

  static Future<Map<String, dynamic>?> readAuth(String connId) async {
    final raw = await _storage.read(key: _keyFor(connId));
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = json.decode(raw);
      return decoded is Map<String, dynamic> ? decoded : null;
    } catch (_) {
      return null;
    }
  }

  static Future<void> clearAuth(String connId) async {
    await _storage.delete(key: _keyFor(connId));
  }
}
