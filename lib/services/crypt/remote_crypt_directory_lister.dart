/// List a remote encrypted directory (file names decrypted on the client).
///
/// [RemoteClient.listDirectory] returns the ciphertext names on the server.
/// [RcloneCrypt] decrypts file and directory names locally, so the list shows
/// the **decrypted** real names and downloads no file contents (no content
/// traffic, and the key never leaves the device).
///
/// Each entry's virtual path is `cryptremote://{connId}|{serverEncryptedPath}`,
/// reused by streaming decrypt ([CryptStreamServer]) and later navigation.
library;

import '../remote/remote_client.dart';
import 'crypt_mount.dart';
import 'crypt_operations.dart';
import 'rclone_crypt.dart';

class RemoteCryptDirectoryLister {
  final CryptMountPoint _mount;
  final RemoteClient _client;

  RemoteCryptDirectoryLister(this._mount, this._client);

  /// List a remote encrypted directory.
  ///
  /// [virtualDirPath] is `cryptremote://{connId}|{serverEncryptedPath}`.
  /// When [onlyEncrypted] is true, only entries whose file or directory name
  /// decrypts successfully are returned. The vault's in-place encrypt list uses
  /// this so ordinary unencrypted files on the server are not shown as encrypted.
  Future<List<CryptFileEntry>> listDirectory(
    String virtualDirPath, {
    bool showHidden = false,
    bool onlyEncrypted = false,
  }) async {
    final serverPath = _mount.virtualToRemoteServerPath(virtualDirPath);
    final items = await _client.listDirectory(serverPath);

    final entries = <CryptFileEntry>[];
    for (final item in items) {
      final physicalName = item.name;

      // Skip the rclone crypt config file.
      if (physicalName == 'rclone.conf' || physicalName == '.rclone.conf') {
        continue;
      }

      String virtualName;
      var decryptionSucceeded = false;
      try {
        virtualName = item.isDirectory
            ? _mount.crypt.decryptDirName(physicalName)
            : _mount.crypt.decryptFileName(physicalName);
        decryptionSucceeded = true;
      } catch (_) {
        // Decrypt failed. It may not be an encrypted entry; keep the original name.
        virtualName = physicalName;
      }

      if (onlyEncrypted && !decryptionSucceeded) continue;
      if (!showHidden && virtualName.startsWith('.')) continue;

      final childVirtualPath =
          'cryptremote://${_mount.remoteConnId}|${item.path}';

      var size = item.size;
      if (!item.isDirectory && decryptionSucceeded) {
        // Only ciphertext entries convert the server byte count into the
        // decrypted size. A plain file sitting next to ciphertext in a mixed
        // directory keeps the size the server reported, or it would show as 0.
        try {
          size = calculateDecryptedSize(item.size);
        } catch (_) {
          size = item.size;
        }
      }

      entries.add(CryptFileEntry(
        name: virtualName,
        virtualPath: childVirtualPath,
        physicalPath: childVirtualPath,
        isDirectory: item.isDirectory,
        size: size,
        modified: item.modified,
        isEncrypted: decryptionSucceeded,
      ));
    }

    entries.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    return entries;
  }
}
