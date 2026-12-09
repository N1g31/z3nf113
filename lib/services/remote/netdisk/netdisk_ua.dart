// Aggregated cloud drives (Quark / Aliyun Drive) are temporarily offline — 2026-09-30.
// Reason: opening a directory after login is still broken, so this is not shipping
// in the release. The code is kept as-is for a later pass.
// This file currently has no live references (it is not part of the build). Restore
// steps are in the header of lib/services/network_connections_service.dart.
/// User-Agent constants used by the cloud drives (Quark / Aliyun Drive), defined in one place.
///
/// ## Why they must live in one place
///
/// Each drive is sensitive to the User-Agent, and **the two call sites need different UAs**:
///
/// | Situation | UA to use | Why |
/// |---|---|---|
/// | Quark: login WebView **and** API requests | [quarkClient] | The official Quark PC client is a Chromium/Electron shell. Its login page and APIs share this string. Both bind the session to the UA; a mismatch returns 401 |
/// | Aliyun: login WebView | [desktop] | The web app uses the UA to choose between the login UI and an app-promo page. A mobile UA hits the promo page |
/// | Aliyun: API requests | **TBD** (decide together when P2 moves to the web stack) | The web stack wants a UA such as `aliyun-sdk-js/...` |
///
/// Historical bug: the login WebView hardcoded `Chrome/120` and the client requests
/// hardcoded `Chrome/134`, each in its own copy, so changing one and forgetting the
/// other was easy. They now live here.
/// **Hardcoding a UA string anywhere else is a bug.**
class NetdiskUserAgent {
  NetdiskUserAgent._();

  /// Desktop Chrome UA — for the **login WebView**.
  static const String desktop = 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) '
      'AppleWebKit/537.36 (KHTML, like Gecko) Chrome/134.0.0.0 Safari/537.36';

  /// Quark PC client UA — for **file API** calls (matches the reference implementation).
  static const String quarkClient =
      'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 '
      '(KHTML, like Gecko) quark-cloud-drive/2.5.20 '
      'Chrome/100.0.4896.160 Electron/18.3.5.12-a038f7b798 '
      'Safari/537.36 Channel/pckk_other_ch';
}
