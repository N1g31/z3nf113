import 'dart:async';

import 'package:flutter/services.dart';

/// Reads the Android system HTTP proxy (the proxy typed into Wi-Fi advanced settings).
///
/// Why this exists: Dart's `HttpClient` **does not use the Android system proxy by default**.
/// A common mistake is "just set `findProxyFromEnvironment`" — that reads **process environment
/// variables** (`http_proxy` / `https_proxy`), and an Android app process does not have them,
/// so it does nothing for users who typed a proxy into Wi-Fi settings. The real system proxy
/// has to be read from the Java `ProxySelector` (a native channel), which is this small bridge.
///
/// **VPN / system-wide proxy apps do not need this.** Those intercept traffic transparently
/// at the network layer; the app does not see them and does not need to be configured.
/// This only covers the "manually configured proxy" case.
///
/// Defensive throughout: any error, timeout, or missing implementation returns null
/// (direct connection). **Reading the proxy must never hang or break update checks.**
class NetProxyService {
  NetProxyService._();

  static const MethodChannel _channel =
      MethodChannel('com.n1g31.z3nf113/net_proxy');

  static String? _cached;
  static bool _loaded = false;

  /// Returns `host:port`, or null when there is no proxy or the read fails.
  ///
  /// The first call uses the native channel; later calls use the cache
  /// (proxy settings rarely change within one session).
  static Future<String?> getHttpProxy() async {
    if (_loaded) return _cached;
    try {
      final v = await _channel
          .invokeMethod<String>('getHttpProxy')
          .timeout(const Duration(milliseconds: 1500));
      final s = (v ?? '').trim();
      _cached = s.isEmpty ? null : s;
    } catch (_) {
      // Missing channel (tests / non-Android) or a native error means a direct connection.
      _cached = null;
    }
    _loaded = true;
    return _cached;
  }

  /// Drop the cache (call after a network change if a fresh read is needed).
  static void invalidate() {
    _loaded = false;
    _cached = null;
  }
}
