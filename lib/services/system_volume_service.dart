import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// System media volume (STREAM_MUSIC): read, set, and listen for changes.
///
/// * Read and write reuse the video player's raw channel `com.n1g31.z3nf113/volume`
///   (getStreamVolume / setStreamVolume, implemented with AudioManager);
/// * Change events use `com.n1g31.z3nf113/volume_events` (MainActivity registers a
///   VOLUME_CHANGED_ACTION receiver and forwards STREAM_MUSIC only). The volume
///   button on the audio player's bottom toolbar stays in **two-way sync** with
///   the system media volume: hardware keys and the system panel update the icon,
///   and dragging the button writes the real system volume.
class SystemVolumeService {
  SystemVolumeService._();
  static final SystemVolumeService instance = SystemVolumeService._();

  static const MethodChannel _channel =
      MethodChannel('com.n1g31.z3nf113/volume');
  static const EventChannel _events =
      EventChannel('com.n1g31.z3nf113/volume_events');

  /// Current media volume (0..1). UI listens with [ValueListenableBuilder].
  final ValueNotifier<double> volume = ValueNotifier<double>(0.5);

  /// Last non-zero volume (used to unmute). Starts at 0.5 so a launch that is
  /// already muted restores to halfway.
  double _lastNonZero = 0.5;
  StreamSubscription<dynamic>? _sub;

  /// Idempotent init: read the current volume and subscribe to system changes.
  /// Call when the player page or control is shown.
  Future<void> ensureInitialized() async {
    if (_sub != null) return;
    try {
      final v = await _channel.invokeMethod<double>('getStreamVolume');
      if (v != null && v >= 0) {
        volume.value = v.clamp(0.0, 1.0);
        if (volume.value > 0.001) _lastNonZero = volume.value;
      }
    } catch (_) {
      // A failed read (missing channel, and so on) does not affect anything else.
      // The UI keeps working from local state.
    }
    try {
      _sub = _events.receiveBroadcastStream().listen(
        (dynamic v) {
          final d = (v as num?)?.toDouble();
          if (d == null) return;
          volume.value = d.clamp(0.0, 1.0);
          if (volume.value > 0.001) _lastNonZero = volume.value;
        },
        onError: (Object e) {
          // The system broadcast receiver was reclaimed, and similar failures:
          // clear the subscription so the next page entry subscribes again.
          _sub = null;
        },
        cancelOnError: true,
      );
    } catch (_) {}
  }

  Future<void> dispose() async {
    await _sub?.cancel();
    _sub = null;
  }

  /// Set the system media volume (0..1). The local value updates immediately.
  /// A failed native write does not roll the UI back.
  Future<void> setVolume(double v) async {
    final nv = v.clamp(0.0, 1.0);
    volume.value = nv;
    if (nv > 0.001) _lastNonZero = nv;
    try {
      await _channel.invokeMethod('setStreamVolume', {'volume': nv});
    } catch (_) {}
  }

  /// Tap: mute, or restore the volume from before mute.
  Future<void> toggleMute() async {
    if (volume.value > 0.001) {
      await setVolume(0.0);
    } else {
      await setVolume(_lastNonZero > 0.001 ? _lastNonZero : 0.5);
    }
  }
}
