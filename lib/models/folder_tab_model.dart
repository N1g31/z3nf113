import 'file_item_model.dart';
import '../services/remote/remote_client.dart';
import '../models/network_connection_model.dart';

class FolderTab {
  final String id;
  String currentPath;
  List<FileItemModel> currentFiles;

  /// Whether this tab's contents have been listed at least once.
  ///
  /// A tab can be restored from SharedPreferences ("remember the last open folder").
  /// In that case [currentFiles] is an empty constant list, but the directory was
  /// never listed — which is not the same as "this directory is empty".
  /// A restored tab uses this flag to decide whether to run `loadDirectory` once.
  /// Without that, switching to it shows a blank page until the user pulls to refresh.
  /// Set at the start of [FileManagerProvider.loadDirectory] (not assigned here),
  /// so every load path (switch, create, back/forward, manual refresh) sets it.
  /// **Not persisted**: after a restart every restored tab is false, which is when it is needed.
  bool hasLoaded;
  bool isLoading;
  bool isRestrictedMode;
  bool needsPermission;
  bool useRootMode;
  bool useShizukuMode;
  bool isRootAvailable;
  final Set<String> selectedPaths;
  double scrollOffset;
  final Map<String, double> scrollPositions;
  bool isPinned;

  // ── Remote connection state ──
  bool isRemote;
  RemoteClient? remoteClient;
  NetworkConnectionModel? remoteConnection;

  // Remote encrypted directory (cryptremote://, decrypted on the client, read and write).
  bool isCryptRemote;

  /// Whether the current path is a view inside an archive (`zip://{absolute zip path}|{inner dir}`).
  ///
  /// Archive browsing reuses FolderTab's currentPath / currentFiles / pathHistory.
  /// No extra persisted field: the `zip://` prefix is enough. After a restart a restored
  /// `zip://` path is parsed again by the provider's zip branch, so no extra state is needed.
  bool get isZipView => currentPath.startsWith('zip://');

  // ── Per-tab navigation history ──
  final List<String> pathHistory;
  int historyIndex;

  FolderTab({
    required this.id,
    required this.currentPath,
    this.currentFiles = const [],
    this.hasLoaded = false,
    this.isLoading = false,
    this.isRestrictedMode = false,
    this.needsPermission = false,
    this.useRootMode = false,
    this.useShizukuMode = false,
    this.isRootAvailable = false,
    Set<String>? selectedPaths,
    this.scrollOffset = 0.0,
    Map<String, double>? scrollPositions,
    this.isPinned = false,
    this.isRemote = false,
    this.remoteClient,
    this.remoteConnection,
    this.isCryptRemote = false,
    List<String>? pathHistory,
    this.historyIndex = -1,
  })  : selectedPaths = selectedPaths ?? {},
        scrollPositions = scrollPositions ?? {},
        pathHistory = pathHistory ?? [];
}
