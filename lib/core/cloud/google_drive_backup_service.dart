import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:googleapis/drive/v3.dart' as drive;
import 'package:http/http.dart' as http;
import '../backup/backup_service.dart';
import '../storage/hive_storage.dart';
import 'e2ee_crypto.dart';

enum CloudSyncStatus {
  disconnected,
  idle,
  syncing,
  synced,
  error,
}

class CloudSyncState {
  final CloudSyncStatus status;
  final String? email;
  final bool autoBackupEnabled;
  final bool includeSensitiveSecrets;
  final DateTime? lastSyncedAt;
  final String? lastError;

  const CloudSyncState({
    this.status = CloudSyncStatus.disconnected,
    this.email,
    this.autoBackupEnabled = false,
    this.includeSensitiveSecrets = true,
    this.lastSyncedAt,
    this.lastError,
  });

  bool get isConnected => email != null && email!.isNotEmpty;

  CloudSyncState copyWith({
    CloudSyncStatus? status,
    String? email,
    bool clearEmail = false,
    bool? autoBackupEnabled,
    bool? includeSensitiveSecrets,
    DateTime? lastSyncedAt,
    String? lastError,
    bool clearError = false,
  }) {
    return CloudSyncState(
      status: status ?? this.status,
      email: clearEmail ? null : (email ?? this.email),
      autoBackupEnabled: autoBackupEnabled ?? this.autoBackupEnabled,
      includeSensitiveSecrets:
          includeSensitiveSecrets ?? this.includeSensitiveSecrets,
      lastSyncedAt: lastSyncedAt ?? this.lastSyncedAt,
      lastError: clearError ? null : (lastError ?? this.lastError),
    );
  }
}

class _GoogleAuthClient extends http.BaseClient {
  final Map<String, String> _headers;
  final http.Client _inner = http.Client();

  _GoogleAuthClient(this._headers);

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) {
    request.headers.addAll(_headers);
    return _inner.send(request);
  }

  @override
  void close() => _inner.close();
}

final cloudSyncProvider =
    StateNotifierProvider<CloudSyncController, CloudSyncState>((ref) {
  return CloudSyncController();
});

class CloudSyncController extends StateNotifier<CloudSyncState> {
  static const _backupFileName = 'vaultx_auto_backup.vxenc';
  static const _secureMasterPwKey = 'vaultx_cloud_master_pw';
  static const _prefAutoEnabled = 'cloud_auto_backup_enabled';
  static const _prefIncludeSecrets = 'cloud_include_sensitive_secrets';
  static const _prefLastSynced = 'cloud_last_synced_at';
  static const _prefEmail = 'cloud_connected_email';

  final FlutterSecureStorage _secureStorage = const FlutterSecureStorage();
  final GoogleSignIn _googleSignIn = GoogleSignIn(
    scopes: const [drive.DriveApi.driveAppdataScope],
  );

  Timer? _debounceTimer;
  final List<StreamSubscription<dynamic>> _boxSubscriptions = [];
  bool _initialized = false;
  bool _isUploading = false;
  bool _pendingUpload = false;

  CloudSyncController() : super(const CloudSyncState()) {
    _init();
  }

  Future<void> _init() async {
    if (_initialized) return;
    _initialized = true;

    final box = HiveStorage.settingsBox;
    final enabled = box.get(_prefAutoEnabled, defaultValue: false) as bool;
    final includeSecrets =
        box.get(_prefIncludeSecrets, defaultValue: true) as bool;
    final savedEmail = box.get(_prefEmail) as String?;
    final lastIso = box.get(_prefLastSynced) as String?;
    final lastSynced = lastIso != null ? DateTime.tryParse(lastIso) : null;

    state = CloudSyncState(
      status: savedEmail != null ? CloudSyncStatus.idle : CloudSyncStatus.disconnected,
      email: savedEmail,
      autoBackupEnabled: enabled,
      includeSensitiveSecrets: includeSecrets,
      lastSyncedAt: lastSynced,
    );

    _attachHiveListeners();

    if (savedEmail != null && enabled) {
      try {
        final account = await _googleSignIn.signInSilently();
        if (account != null) {
          state = state.copyWith(
            email: account.email,
            status: lastSynced != null
                ? CloudSyncStatus.synced
                : CloudSyncStatus.idle,
            clearError: true,
          );
          await box.put(_prefEmail, account.email);
        }
      } catch (e) {
        debugPrint('Silent Google Sign-In skipped: $e');
      }
    }
  }

  void _attachHiveListeners() {
    for (final sub in _boxSubscriptions) {
      sub.cancel();
    }
    _boxSubscriptions
      ..clear()
      ..add(HiveStorage.cardBox.watch().listen((_) => _onLocalDataChanged()))
      ..add(
        HiveStorage.transactionBox.watch().listen((_) => _onLocalDataChanged()),
      )
      ..add(
        HiveStorage.bankAccountBox.watch().listen((_) => _onLocalDataChanged()),
      )
      ..add(
        HiveStorage.ledgerCustomerBox
            .watch()
            .listen((_) => _onLocalDataChanged()),
      )
      ..add(
        HiveStorage.ledgerTransactionBox
            .watch()
            .listen((_) => _onLocalDataChanged()),
      );
  }

  void _onLocalDataChanged() {
    if (!state.autoBackupEnabled || !state.isConnected) return;
    _debounceTimer?.cancel();
    _debounceTimer = Timer(const Duration(seconds: 8), () {
      backupNow(silent: true);
    });
  }

  Future<bool> hasMasterPassword() async {
    final pw = await _secureStorage.read(key: _secureMasterPwKey);
    return pw != null && pw.isNotEmpty;
  }

  Future<void> setMasterPassword(String password) async {
    await _secureStorage.write(key: _secureMasterPwKey, value: password);
  }

  Future<void> connectAndEnable({
    required String masterPassword,
    bool backupImmediately = true,
  }) async {
    state = state.copyWith(status: CloudSyncStatus.syncing, clearError: true);
    try {
      final account = await _googleSignIn.signIn();
      if (account == null) {
        state = state.copyWith(
          status: state.isConnected
              ? CloudSyncStatus.idle
              : CloudSyncStatus.disconnected,
          clearError: true,
        );
        return;
      }

      await _secureStorage.write(
        key: _secureMasterPwKey,
        value: masterPassword,
      );
      await HiveStorage.settingsBox.put(_prefEmail, account.email);
      await HiveStorage.settingsBox.put(_prefAutoEnabled, true);

      state = state.copyWith(
        status: CloudSyncStatus.idle,
        email: account.email,
        autoBackupEnabled: true,
        clearError: true,
      );

      if (backupImmediately) {
        await backupNow(silent: false);
      }
    } catch (e) {
      state = state.copyWith(
        status: CloudSyncStatus.error,
        lastError: _friendlySignInError(e),
      );
    }
  }

  Future<void> setAutoBackupEnabled(bool enabled) async {
    await HiveStorage.settingsBox.put(_prefAutoEnabled, enabled);
    state = state.copyWith(autoBackupEnabled: enabled);
    if (enabled && state.isConnected) {
      await backupNow(silent: true);
    }
  }

  Future<void> setIncludeSensitiveSecrets(bool include) async {
    await HiveStorage.settingsBox.put(_prefIncludeSecrets, include);
    state = state.copyWith(includeSensitiveSecrets: include);
    if (state.autoBackupEnabled && state.isConnected) {
      _onLocalDataChanged();
    }
  }

  Future<drive.DriveApi> _getDriveApi() async {
    GoogleSignInAccount? account = _googleSignIn.currentUser;
    account ??= await _googleSignIn.signInSilently();
    account ??= await _googleSignIn.signIn();
    if (account == null) {
      throw StateError('Google sign-in cancelled.');
    }
    final headers = await account.authHeaders;
    return drive.DriveApi(_GoogleAuthClient(headers));
  }

  Future<String?> _findBackupFileId(drive.DriveApi api) async {
    final result = await api.files.list(
      spaces: 'appDataFolder',
      q: "name = '$_backupFileName' and trashed = false",
      $fields: 'files(id, name, modifiedTime)',
    );
    final files = result.files;
    if (files == null || files.isEmpty) return null;
    return files.first.id;
  }

  Future<bool> backupNow({bool silent = false}) async {
    if (_isUploading) {
      _pendingUpload = true;
      return false;
    }

    final masterPassword = await _secureStorage.read(key: _secureMasterPwKey);
    if (masterPassword == null || masterPassword.isEmpty) {
      if (!silent) {
        state = state.copyWith(
          status: CloudSyncStatus.error,
          lastError: 'Master password not set. Reconnect Google Drive.',
        );
      }
      return false;
    }

    _isUploading = true;
    state = state.copyWith(status: CloudSyncStatus.syncing, clearError: true);

    try {
      final api = await _getDriveApi();
      final payloadMap = BackupService.buildBackupPayload(
        includeSensitiveSecrets: state.includeSensitiveSecrets,
      );
      final plainJson = jsonEncode(payloadMap);
      final encryptedEnvelope = await E2eeCrypto.encryptJsonAsync(
        plainJson,
        masterPassword,
      );
      final bytes = utf8.encode(encryptedEnvelope);
      final media = drive.Media(
        Stream<List<int>>.value(bytes),
        bytes.length,
        contentType: 'application/octet-stream',
      );

      final existingId = await _findBackupFileId(api);
      if (existingId != null) {
        await api.files.update(
          drive.File(name: _backupFileName),
          existingId,
          uploadMedia: media,
        );
      } else {
        await api.files.create(
          drive.File(
            name: _backupFileName,
            parents: const ['appDataFolder'],
          ),
          uploadMedia: media,
        );
      }

      final now = DateTime.now();
      await HiveStorage.settingsBox.put(_prefLastSynced, now.toIso8601String());
      state = state.copyWith(
        status: CloudSyncStatus.synced,
        lastSyncedAt: now,
        clearError: true,
      );
      return true;
    } catch (e) {
      state = state.copyWith(
        status: CloudSyncStatus.error,
        lastError: _friendlySignInError(e),
      );
      return false;
    } finally {
      _isUploading = false;
      if (_pendingUpload) {
        _pendingUpload = false;
        _onLocalDataChanged();
      }
    }
  }

  /// Downloads and decrypts the backup from Google Drive's hidden appDataFolder.
  /// Returns the restored backup version (e.g., 3) on success, or throws.
  Future<int> restoreFromDrive(String masterPassword) async {
    state = state.copyWith(status: CloudSyncStatus.syncing, clearError: true);
    try {
      final api = await _getDriveApi();
      final email = _googleSignIn.currentUser?.email;
      final fileId = await _findBackupFileId(api);
      if (fileId == null) {
        throw StateError('No VaultX backup found in this Google Drive account.');
      }

      final downloaded = await api.files.get(
        fileId,
        downloadOptions: drive.DownloadOptions.fullMedia,
      );
      if (downloaded is! drive.Media) {
        throw StateError('Unable to read backup file from Google Drive.');
      }

      final chunks = <int>[];
      await for (final chunk in downloaded.stream) {
        chunks.addAll(chunk);
      }
      final envelopeJson = utf8.decode(chunks);
      final plainJson =
          await E2eeCrypto.decryptJsonAsync(envelopeJson, masterPassword);
      final data = jsonDecode(plainJson) as Map<String, dynamic>;

      final version = await BackupService.restoreFromMap(data);

      // Save working password locally and remember connected email
      await _secureStorage.write(
        key: _secureMasterPwKey,
        value: masterPassword,
      );
      if (email != null) {
        await HiveStorage.settingsBox.put(_prefEmail, email);
      }
      final now = DateTime.now();
      await HiveStorage.settingsBox.put(_prefLastSynced, now.toIso8601String());

      state = state.copyWith(
        status: CloudSyncStatus.synced,
        email: email ?? state.email,
        lastSyncedAt: now,
        clearError: true,
      );
      return version;
    } catch (e) {
      final msg = e is FormatException
          ? e.message
          : (e is StateError ? e.message : _friendlySignInError(e));
      state = state.copyWith(
        status: CloudSyncStatus.error,
        lastError: msg,
      );
      rethrow;
    }
  }

  Future<void> disconnect() async {
    _debounceTimer?.cancel();
    try {
      await _googleSignIn.signOut();
    } catch (_) {}
    await _secureStorage.delete(key: _secureMasterPwKey);
    await HiveStorage.settingsBox.delete(_prefEmail);
    await HiveStorage.settingsBox.put(_prefAutoEnabled, false);
    state = const CloudSyncState(status: CloudSyncStatus.disconnected);
  }

  String _friendlySignInError(Object e) {
    final text = e.toString();
    if (text.contains('ApiException: 10') ||
        text.contains('DEVELOPER_ERROR') ||
        text.contains(': 10:') ||
        text.contains('sign_in_failed, ') && text.contains(' 10:')) {
      return 'Google Sign-In not configured yet. Add Android OAuth Client ID (com.example.card_vault + SHA-1) & enable Google Drive API in Google Cloud Console.';
    }
    if (text.contains('ApiException: 7') ||
        text.contains('SocketException') ||
        text.contains('Failed host lookup')) {
      return 'No internet connection. Will retry automatically when online.';
    }
    if (text.contains('accessNotConfigured') ||
        text.contains('Drive API has not been used')) {
      return 'Enable "Google Drive API" in your Google Cloud Console project.';
    }
    return text;
  }

  @override
  void dispose() {
    _debounceTimer?.cancel();
    for (final sub in _boxSubscriptions) {
      sub.cancel();
    }
    super.dispose();
  }
}
