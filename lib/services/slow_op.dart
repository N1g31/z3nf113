import 'webdav_debug_log.dart';

/// Timing for slow operations (diagnostics, added 2026-11-27).
///
/// ## Why it exists
///
/// The most important line in a device log looks like:
/// ```
/// [tap] dropped frame 1724ms (build 0ms, raster 6ms, vsync wait 1717ms, ...)
/// ```
/// `vsync wait 1717ms` means the vsync signal arrived and the UI thread then waited
/// **1.7 seconds** before it started building that frame. Build was 0ms and raster
/// was 6ms, so those 1.7 seconds were **not inside Flutter build or raster**.
/// Something else held the main thread the whole time. During that window the
/// Android main thread does not dispatch MotionEvents or IME keys, which is
/// **"every button needs two taps" and "the keyboard needs two taps"**.
///
/// Frame logs only say "the main thread was blocked for 1.7 seconds". They do
/// **not say which step blocked it**. This wraps every step on the startup and
/// resume path with a timer and logs a line when the threshold is crossed, so
/// the next log names the culprit.
///
/// ## Constraints
///
/// * [threshold] is deliberately low (200ms). Anything under that is not the problem.
/// * Writing the log is synchronous IO, so it **only writes when the threshold is crossed**.
///   The normal path costs nothing.
/// * It does not change behavior. It only measures (timed in `finally`; exceptions still propagate).
class SlowOp {
  SlowOp._();

  /// Elapsed time above this counts as slow.
  static const Duration threshold = Duration(milliseconds: 200);

  /// Minimum gap between logs of the same slow operation, so they do not flood.
  ///
  /// Rate-limited **per operation name**, not with one global timestamp.
  /// Slow steps on the startup path happen **back to back** (custom categories,
  /// then recent files, then the disk write, and so on). A global limit swallows
  /// every later line — that is how a real culprit was missed in practice.
  static const Duration reportInterval = Duration(seconds: 3);

  static final Map<String, DateTime> _lastReportAt = {};

  /// Time an async operation and log a `[slow-op]` line when it exceeds [threshold].
  ///
  /// [name] is a business label only (for example `resume-refresh.load-audio`), with no user data.
  static Future<T> run<T>(String name, Future<T> Function() body) async {
    final sw = Stopwatch()..start();
    try {
      return await body();
    } finally {
      sw.stop();
      // Do **not** `return` early here. A `return` inside `finally` swallows the
      // value from `return await body()` above (and trips return_without_value).
      // Nest the check in an if instead.
      if (sw.elapsed >= threshold) {
        final now = DateTime.now();
        final last = _lastReportAt[name];
        if (last == null || now.difference(last) >= reportInterval) {
          _lastReportAt[name] = now;
          WebdavDebugLog.logAlways('[slow-op] $name ${sw.elapsedMilliseconds}ms');
        }
      }
    }
  }
}
