/// Pure-string normalization for the numeric suffix QQ / WeChat / TIM append.
///
/// When the destination already has a file of the same name, those apps rename
/// the new upload to "original name plus a number" — typically `app.apk` becomes
/// `app.apk.1`. Then `p.extension()` and `endsWith('.apk')` both fail: icon,
/// category, thumbnail, open-with, and the install entry all miss it (`.apk.1`
/// is also treated as a zip bundle and unpacked as an install).
///
/// Rule: strip a trailing all-digit segment when there is already an extension
/// before the dot (`.1` through `.9999`).
///   - `app.apk.1` becomes `app.apk`, `movie.mp4.2` becomes `movie.mp4`
///   - **Keep** a leading zero such as `.001` (that is a real split-archive extension)
///   - **Do not strip** `README.1`: there is no extension before the dot, so it may
///     be the user's real file name. Do not guess.
///   - `archive.tar.gz` does not end in digits, so it is left alone
///
/// This file **does not depend on Flutter**, so pure-logic modules such as
/// `remote_media_playlist.dart` can reuse it and it can be unit-tested
/// (see test/core/im_suffix_extension_test.dart).
/// App code uses the same-named static methods on `FileUtils`, which delegate here.
library;

/// Last path segment (accepts both `/` and `\` separators).
String lastPathSegment(String path) {
  final slash = path.lastIndexOf('/');
  final backslash = path.lastIndexOf('\\');
  final cut = slash > backslash ? slash : backslash;
  return path.substring(cut + 1);
}

/// Whether the file name has an IM-appended numeric suffix (for example `app.apk.1`).
bool hasImAppendedSuffix(String name) {
  final dot = name.lastIndexOf('.');
  if (dot <= 0 || dot == name.length - 1) return false;
  final tail = name.substring(dot + 1);
  if (tail.isEmpty || tail.length > 4) return false;
  // A leading zero (`.001`) is never stripped: that is a real zip/rar volume extension.
  if (tail.startsWith('0')) return false;
  for (var i = 0; i < tail.length; i++) {
    final c = tail.codeUnitAt(i);
    if (c < 0x30 || c > 0x39) return false;
  }
  // Must be "name.ext.number" — there has to be an extension before the dot
  // for it to count as an IM append.
  return name.substring(0, dot).contains('.');
}

/// Remove an IM-appended numeric suffix. Returns the path unchanged when there
/// is none (full paths are accepted; only the last segment is changed).
String stripImAppendedSuffix(String path) {
  final name = lastPathSegment(path);
  if (!hasImAppendedSuffix(name)) return path;
  return path.substring(0, path.length - name.length) +
      name.substring(0, name.lastIndexOf('.'));
}

/// File extension including the dot, lowercased. Empty string if there is none.
///
/// IM numeric suffixes are ignored: `app.apk.1` becomes `.apk`.
/// A leading dot is not an extension (`.nomedia` becomes an empty string).
String effectiveExtensionWithDot(String path) {
  final name = lastPathSegment(stripImAppendedSuffix(path));
  final dot = name.lastIndexOf('.');
  if (dot <= 0 || dot == name.length - 1) return '';
  return name.substring(dot).toLowerCase();
}

/// File extension without the dot, lowercased. Empty string if there is none.
/// `app.apk.1` becomes `apk`.
String effectiveExtension(String path) {
  final ext = effectiveExtensionWithDot(path);
  return ext.isEmpty ? '' : ext.substring(1);
}
