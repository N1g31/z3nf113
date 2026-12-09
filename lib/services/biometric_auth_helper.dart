import 'package:flutter/material.dart';
// ignore: depend_on_referenced_packages
import 'package:local_auth/local_auth.dart';
// ignore: depend_on_referenced_packages
import 'package:local_auth_android/local_auth_android.dart';

import '../l10n/generated/app_localizations.dart';

/// Biometric (fingerprint / face) prompt context.
///
/// Picks the title and description shown on the system dialog. All three
/// original scenarios share one credential ([VaultBiometricStore]), but the
/// wording the user sees differs, so each case has its own copy. An app-lock
/// dialog must not say "remote guard".
enum BiometricScenario {
  /// Vault unlock.
  vault,

  /// Remote guard: confirm before opening a remote server.
  remoteGuard,

  /// App lock: confirm before entering the app on a cold start.
  appLock,

  /// Security settings: confirm before opening the security settings page.
  securitySettings,
}

/// Single entry point for biometric prompts.
///
/// Localizes the system dialog copy:
/// - Android `BiometricPrompt` title, subtitle, and cancel button come from
///   [AndroidAuthMessages] (if omitted, the plugin's built-in English strings are used);
/// - `localizedReason` (the Android description) changes with the scenario.
///
/// Callers only pass a [BiometricScenario]. They do not assemble the strings themselves.
class BiometricAuthHelper {
  BiometricAuthHelper._();

  static final LocalAuthentication _auth = LocalAuthentication();

  /// Shared instance for capability checks (`getAvailableBiometrics` and similar).
  static LocalAuthentication get auth => _auth;

  /// Show the system biometric prompt and return whether it succeeded.
  ///
  /// Cancel and failure throw `PlatformException`. The caller decides whether to tell the user.
  static Future<bool> authenticate(
    BuildContext context, {
    required BiometricScenario scenario,
  }) async {
    final l10n = L10n.of(context);

    final String title;
    final String reason;
    switch (scenario) {
      case BiometricScenario.vault:
        title = l10n.cat_vault;
        reason = l10n.biometric_reason_vault;
        break;
      case BiometricScenario.remoteGuard:
        title = l10n.ui_remote_guard;
        reason = l10n.biometric_reason_remote_guard;
        break;
      case BiometricScenario.appLock:
        title = l10n.ui_app_lock;
        reason = l10n.biometric_reason_app_lock;
        break;
      case BiometricScenario.securitySettings:
        title = l10n.ui_security_settings;
        reason = l10n.biometric_reason_security_settings;
        break;
    }

    return _auth.authenticate(
      localizedReason: reason,
      biometricOnly: true,
      authMessages: <AuthMessages>[
        AndroidAuthMessages(
          signInTitle: title,
          signInHint: l10n.biometric_verify_hint,
          cancelButton: l10n.ui_cancel,
        ),
      ],
    );
  }
}
