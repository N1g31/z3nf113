/// Helpers for walking an encrypted directory tree.
///
/// Deliberately **pure Dart** (only `dart:io`): `CryptOperations` pulls in
/// `flutter_secure_storage`, which cannot run on the VM without Flutter. Directory
/// rename order is the easiest part of encrypt/decrypt to get wrong, and getting
/// it wrong destroys data, so it lives in its own module and can be regression-tested
/// on the native VM (see `.local/verify_tree_walker.dart` and
/// `test/crypt/crypt_parallel_batch_test.dart`).
library;

import 'dart:io';

/// Directory-tree walk helpers.
class CryptTreeWalker {
  CryptTreeWalker._();

  /// Recursively list **every file** under [dirPath] (empty list if the directory is missing).
  ///
  /// Order is not guaranteed. Callers must not depend on it.
  static Future<List<String>> listFilesRecursive(String dirPath) async {
    final files = <String>[];
    final dir = Directory(dirPath);
    if (!await dir.exists()) return files;

    final entities = await dir.list(recursive: true).toList();
    for (final entity in entities) {
      if (entity is File) files.add(entity.path);
    }
    return files;
  }

  /// Collect every **subdirectory** under [dirPath], in post-order = **deepest first**.
  ///
  /// ## Why this order is required
  ///
  /// In-place encrypt/decrypt also renames directories. Renaming a child does **not**
  /// change its parent's path; the reverse invalidates every deeper path already
  /// collected. Renames must therefore go from deepest to shallowest. The old
  /// recursive implementation got this for free. After the two-phase rewrite
  /// (process files in parallel, then rename directories together), the same order
  /// has to be explicit.
  ///
  /// [dirPath] itself is **not** included. The caller handles the top directory name
  /// separately (the mount-point root has special meaning; renaming it makes
  /// `containsPath` miss, so after a restart the decrypt layer cannot find the mount).
  static Future<List<String>> listSubDirsDeepestFirst(String dirPath) async {
    final out = <String>[];
    await _collectPostOrder(Directory(dirPath), out);
    return out;
  }

  /// Post-order walk: recurse into children, then append this directory to [out].
  static Future<void> _collectPostOrder(Directory dir, List<String> out) async {
    final entities = await dir.list().toList();
    for (final entity in entities) {
      if (entity is! Directory) continue;
      await _collectPostOrder(entity, out);
      out.add(entity.path);
    }
  }
}
