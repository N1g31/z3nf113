/// rclone-crypt compatible encryption library plus the CryptVFS encrypted virtual filesystem.
///
/// Matches the rclone crypt backend format exactly, so encrypted folders created
/// by rclone or OpenList interoperate 100%.
///
/// ## Core features
/// - File and directory name encryption (standard / obfuscate / off)
/// - Streaming file content encryption and decryption (NaCl SecretBox, XSalsa20-Poly1305)
/// - Random access (seek)
/// - Scrypt key derivation
/// - CryptVFS encrypted virtual filesystem (mount points, path mapping, automatic encrypt/decrypt)
/// - In-place encrypt and decrypt
///
/// ## Quick start
///
/// ```dart
/// import 'package:z3nf113/services/crypt/crypt.dart';
///
/// // Basic encryption
/// final crypt = RcloneCrypt(
///   config: RcloneCryptConfig(
///     password: 'mypassword',
///     filenameEncryption: FilenameEncryption.standard,
///     filenameEncoding: FilenameEncoding.base32,
///     encryptedSuffix: '.bin',
///   ),
/// );
///
/// final encrypted = crypt.encryptFileName('video.mp4');
/// final decrypted = crypt.decryptFileName(encrypted);
///
/// // CryptVFS encrypted virtual filesystem
/// final vfs = CryptVFS();
/// vfs.mount(CryptMountPoint(
///   physicalPath: '/path/to/encrypted/folder',
///   config: crypt.config,
/// ));
///
/// final entries = await vfs.listDirectory('/path/to/encrypted/folder');
/// ```
library;

export 'crypt_config.dart';
export 'scrypt.dart';
export 'filename_cipher.dart';
export 'stream_cipher.dart';
export 'rclone_crypt.dart';
export 'crypt_mount.dart';
export 'crypt_mount_service.dart';
export 'crypt_file.dart';
export 'crypt_operations.dart';
export 'remote_crypt_file.dart';
export 'remote_crypt_directory_lister.dart';
export 'crypt_vfs.dart';
export 'crypt_stream_server.dart';
export 'vault_crypt_service.dart';
export 'vault_import_store.dart';
export 'crypt_profile.dart';
export 'crypt_profile_service.dart';
export 'remote_crypt_auto_assoc.dart';
