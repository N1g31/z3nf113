import 'package:z3nf113/l10n/generated/app_localizations.dart';

/// What is wrong with a single path segment used as a file name.
enum FileNameProblem {
  /// Empty, or only whitespace.
  empty,

  /// Contains a path separator (`/` or `\`).
  separator,

  /// The name is `.` or `..` (a path-traversal segment).
  dotSegment,

  /// Contains a control character (U+0000–U+001F or U+007F).
  controlChar,

  /// Ends with `.` (Windows/FAT silently strips it, and it is easy to confuse with an extension).
  trailingDot,
}

/// Whether [name] is a legal single-segment file name: not blank, no path
/// separators (`/` or `\`), not `.` / `..`, no control characters, and not
/// ending in `..`.
///
/// Background: rename, batch rename, and create used to accept user input with
/// no checks. A `/` in the name made `p.join(dirname, name)` build a nested
/// path (`a.jpg` became `a.jpg/a.jpg`). `rename()` then failed because the parent
/// did not exist, and the fallback really created that parent and copied the
/// file into it — the symptom was "a same-named folder appeared and the file
/// ended up inside it". Find/replace in batch rename was another way in.
///
/// Returns null when the name is legal, otherwise the specific reason
/// (the UI maps it to localized copy).
FileNameProblem? validateFileName(String name) {
  if (name.trim().isEmpty) return FileNameProblem.empty;
  if (name.contains('/') || name.contains('\\')) {
    return FileNameProblem.separator;
  }
  if (name == '.' || name == '..') return FileNameProblem.dotSegment;
  for (final unit in name.codeUnits) {
    if (unit < 0x20 || unit == 0x7F) return FileNameProblem.controlChar;
  }
  if (name.endsWith('.')) return FileNameProblem.trailingDot;
  return null;
}

/// Clean [name] into a legal single-segment name (batch rename and other
/// "auto-fix" cases): path separators become `_`, control characters are
/// stripped, and leading/trailing whitespace plus a trailing dot are removed.
/// Returns null when the result is empty (the caller should skip that entry).
String? sanitizeFileName(String name) {
  var out = name.replaceAll('/', '_').replaceAll('\\', '_');
  out = out.replaceAll(RegExp(r'[\x00-\x1F\x7F]'), '');
  out = out.trim();
  while (out.endsWith('.')) {
    out = out.substring(0, out.length - 1).trim();
  }
  if (out.isEmpty) return null;
  return out;
}

/// Map [problem] to localized copy (shared by dialog warnings and snackbars).
String fileNameProblemText(L10n l10n, FileNameProblem problem) {
  switch (problem) {
    case FileNameProblem.empty:
      return l10n.msg_please_enter_name;
    case FileNameProblem.separator:
      return l10n.msg_name_invalid_separator;
    case FileNameProblem.dotSegment:
      return l10n.msg_name_invalid_dot;
    case FileNameProblem.controlChar:
    case FileNameProblem.trailingDot:
      return l10n.msg_name_invalid_chars;
  }
}
