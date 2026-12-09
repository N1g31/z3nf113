import 'dart:collection';
import 'dart:typed_data';

/// In-memory cache of thumbnail **bytes** (JPEG/PNG already compressed on the native side),
/// capped by both entry count and total bytes.
///
/// ## Why this class exists (the direct cause of issue #58)
/// Video-grid thumbnails on the category page used a `static final Map<String, Uint8List>`
/// that **only grew**: every video the user scrolled past left its thumbnail bytes in memory
/// forever. A few thousand videos is hundreds of MB. The ANR reports for issues #52 / #53 / #58
/// share `RssHwmKb ≈ 1.2 GB` and a main thread blocked inside Dart — a GC storm under memory
/// pressure is the typical reason the main isolate stops handling input for a long time.
///
/// This is an LRU (a hit moves the entry to the tail; over the cap, the oldest is dropped)
/// and it **may be cleared entirely under system memory pressure** (see `MemoryPressureRelief`),
/// so usage has a hard ceiling.
///
/// Clearing only affects memory. The disk and native thumbnail caches are untouched —
/// a dropped entry is regenerated on the next request, which costs one native call and is fine.
class ThumbByteCache {
  ThumbByteCache._();

  /// Maximum number of thumbnails to keep.
  static const int maxEntries = 120;

  /// Maximum bytes (12 MB). 120 images at ~100 KB each is about this size;
  /// whichever limit is hit first wins.
  static const int maxBytes = 12 * 1024 * 1024;

  /// Insertion order is LRU order (a hit or write moves the entry to the end; the head is oldest).
  static final LinkedHashMap<String, Uint8List> _map = LinkedHashMap();
  static int _bytes = 0;

  static int get byteSize => _bytes;
  static int get length => _map.length;

  static Uint8List? get(String key) {
    if (!_map.containsKey(key)) return null;
    final value = _map.remove(key);
    if (value == null) return null;
    _map[key] = value; // a hit refreshes it as most recently used
    return value;
  }

  static bool containsKey(String key) => _map.containsKey(key);

  static void put(String key, Uint8List value) {
    if (value.isEmpty) return;
    if (_map.containsKey(key)) {
      _bytes -= _map.remove(key)?.length ?? 0;
    }
    _map[key] = value;
    _bytes += value.length;
    _evict();
  }

  static void remove(String key) {
    final old = _map.remove(key);
    if (old != null) _bytes -= old.length;
  }

  /// Clear everything (self-heal on low memory or when the UI is detected as stuck).
  static void clearAll() {
    _map.clear();
    _bytes = 0;
  }

  static void _evict() {
    while (_map.length > maxEntries || _bytes > maxBytes) {
      if (_map.isEmpty) break;
      final oldestKey = _map.keys.first;
      final oldest = _map.remove(oldestKey);
      _bytes -= oldest?.length ?? 0;
    }
  }
}
