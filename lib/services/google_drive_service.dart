import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:googleapis/drive/v3.dart' as drive;
import 'package:googleapis_auth/auth_io.dart';
import 'package:http/http.dart' as http;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class GoogleAuthClient extends http.BaseClient {
  final Map<String, String> _headers;
  final http.Client _client = http.Client();

  GoogleAuthClient(this._headers);

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) {
    return _client.send(request..headers.addAll(_headers));
  }
}

class GoogleDriveSessionStatus {
  final bool isSignedIn;
  final String? email;

  const GoogleDriveSessionStatus({required this.isSignedIn, this.email});
}

class GoogleDriveService {
  static final GoogleDriveService _instance = GoogleDriveService._internal();
  factory GoogleDriveService() => _instance;
  GoogleDriveService._internal();

  static const String _desktopClientId = String.fromEnvironment(
    'DESKTOP_CLIENT_ID',
    defaultValue: '',
  );
  static const String _desktopClientSecret = String.fromEnvironment(
    'DESKTOP_CLIENT_SECRET',
    defaultValue: '',
  );
  static const String _androidServerClientId = String.fromEnvironment(
    'GOOGLE_SERVER_CLIENT_ID',
    defaultValue: '',
  );
  static const String _backupFileName = 'feapi_app_data.enc';
  static const String _refreshTokenKey = 'drive_refresh_token';
  static const String _mobileSignedInKey = 'drive_mobile_signed_in';
  static const String _accountEmailKey = 'drive_account_email';
  static const _scopes = [drive.DriveApi.driveAppdataScope];

  final FlutterSecureStorage _secureStorage = const FlutterSecureStorage();
  Future<void>? _googleSignInInitFuture;
  GoogleSignInAccount? _currentMobileAccount;
  String? _cachedAccountEmail;

  // Penyimpanan sesi di RAM sebagai cache aktif saat runtime
  AutoRefreshingAuthClient? _desktopAuthClient;
  StreamSubscription<AccessCredentials>? _desktopCredentialSub;

  bool get _isDesktop =>
      !kIsWeb && (Platform.isWindows || Platform.isMacOS || Platform.isLinux);

  Future<void> _ensureGoogleSignInInitialized() {
    return _googleSignInInitFuture ??= GoogleSignIn.instance.initialize(
      serverClientId: _androidServerClientId.isNotEmpty
          ? _androidServerClientId
          : null,
    );
  }

  Future<String?> _readStorageValue(String key) async {
    try {
      final value = await _secureStorage.read(key: key);
      if (value == null || value.trim().isEmpty) {
        return null;
      }
      return value.trim();
    } on PlatformException catch (e) {
      debugPrint(
        'Secure storage read error (${e.code}): ${e.message ?? e.details}',
      );
      return null;
    } catch (e) {
      debugPrint('Gagal membaca $key dari secure storage: $e');
      return null;
    }
  }

  Future<void> _writeStorageValue(String key, String value) async {
    if (value.trim().isEmpty) return;
    try {
      await _secureStorage.write(key: key, value: value.trim());
    } on PlatformException catch (e) {
      debugPrint(
        'Secure storage write error (${e.code}): ${e.message ?? e.details}',
      );
    } catch (e) {
      debugPrint('Gagal menyimpan $key ke secure storage: $e');
    }
  }

  Future<void> _deleteStorageValue(String key) async {
    try {
      await _secureStorage.delete(key: key);
    } on PlatformException catch (e) {
      debugPrint(
        'Secure storage delete error (${e.code}): ${e.message ?? e.details}',
      );
    } catch (e) {
      debugPrint('Gagal menghapus $key dari secure storage: $e');
    }
  }

  Future<String?> _readDesktopRefreshToken() =>
      _readStorageValue(_refreshTokenKey);

  Future<void> _saveDesktopRefreshToken(String refreshToken) =>
      _writeStorageValue(_refreshTokenKey, refreshToken);

  Future<void> _deleteDesktopRefreshToken() =>
      _deleteStorageValue(_refreshTokenKey);

  Future<void> _saveAccountEmail(String? email) async {
    final trimmed = email?.trim();
    if (trimmed == null || trimmed.isEmpty) return;
    _cachedAccountEmail = trimmed;
    await _writeStorageValue(_accountEmailKey, trimmed);
  }

  Future<String?> _readAccountEmail() async {
    if (_cachedAccountEmail != null && _cachedAccountEmail!.isNotEmpty) {
      return _cachedAccountEmail;
    }
    final stored = await _readStorageValue(_accountEmailKey);
    _cachedAccountEmail = stored;
    return stored;
  }

  Future<void> _clearStoredSessionMetadata() async {
    _cachedAccountEmail = null;
    await _deleteStorageValue(_mobileSignedInKey);
    await _deleteStorageValue(_accountEmailKey);
  }

  void _setDesktopAuthClient(AutoRefreshingAuthClient client) {
    _desktopCredentialSub?.cancel();
    _desktopAuthClient?.close();
    _desktopAuthClient = client;
    _desktopCredentialSub = client.credentialUpdates.listen((credentials) {
      final rotatedRefreshToken = credentials.refreshToken;
      if (rotatedRefreshToken != null && rotatedRefreshToken.isNotEmpty) {
        unawaited(_saveDesktopRefreshToken(rotatedRefreshToken));
      }
    });
  }

  void _clearDesktopRamSession() {
    _desktopCredentialSub?.cancel();
    _desktopCredentialSub = null;
    _desktopAuthClient?.close();
    _desktopAuthClient = null;
  }

  bool _isInvalidGrantOrAuthError(Object error) {
    if (error is AccessDeniedException) return true;
    if (error is ServerRequestFailedException) {
      final status = error.statusCode;
      final content = error.responseContent?.toString().toLowerCase() ?? '';
      return status == 400 ||
          status == 401 ||
          content.contains('invalid_grant') ||
          content.contains('invalid_token');
    }
    return false;
  }

  /// Mengecek status sesi secara non-interaktif (tanpa memunculkan dialog login).
  Future<GoogleDriveSessionStatus> getSessionStatus() async {
    if (_isDesktop) {
      final hasActiveSession =
          _desktopAuthClient != null ||
          (await _readDesktopRefreshToken()) != null;
      if (!hasActiveSession) {
        return const GoogleDriveSessionStatus(isSignedIn: false);
      }
      final email = await _readAccountEmail();
      return GoogleDriveSessionStatus(isSignedIn: true, email: email);
    } else {
      if (_currentMobileAccount != null) {
        return GoogleDriveSessionStatus(
          isSignedIn: true,
          email: _currentMobileAccount!.email,
        );
      }
      final isSignedInMarker =
          await _readStorageValue(_mobileSignedInKey) == 'true';
      if (!isSignedInMarker) {
        return const GoogleDriveSessionStatus(isSignedIn: false);
      }
      final email = await _readAccountEmail();
      return GoogleDriveSessionStatus(isSignedIn: true, email: email);
    }
  }

  Future<bool> hasSession() async {
    final status = await getSessionStatus();
    return status.isSignedIn;
  }

  Future<void> _launchUrl(String url) async {
    try {
      if (Platform.isWindows) {
        await Process.run('cmd', ['/c', 'start', '', url]);
      } else if (Platform.isMacOS) {
        await Process.run('open', [url]);
      } else if (Platform.isLinux) {
        await Process.start(
          'xdg-open',
          [url],
          mode: ProcessStartMode.detached,
        );
      }
    } catch (e) {
      debugPrint('Gagal membuka browser: $e');
    }
  }

  Future<void> _fetchAndCacheDesktopEmail(drive.DriveApi api) async {
    try {
      final about = await api.about.get($fields: 'user(emailAddress)');
      final email = about.user?.emailAddress;
      if (email != null && email.isNotEmpty) {
        await _saveAccountEmail(email);
      }
    } catch (e) {
      debugPrint('Tidak dapat mengambil email akun Google Drive Desktop: $e');
    }
  }

  /// Login eksplisit yang dipicu tombol Sign In dari pengguna.
  /// Mengembalikan `null` jika pengguna membatalkan proses login.
  Future<GoogleDriveSessionStatus?> signIn() async {
    if (_isDesktop) {
      final api = await _getDriveApi(allowInteractiveAuth: true);
      if (api == null) return null;
      if (await _readAccountEmail() == null) {
        await _fetchAndCacheDesktopEmail(api);
      }
      return GoogleDriveSessionStatus(
        isSignedIn: true,
        email: await _readAccountEmail(),
      );
    } else {
      await _ensureGoogleSignInInitialized();

      GoogleSignInAccount? account = _currentMobileAccount;
      if (account == null) {
        if (!GoogleSignIn.instance.supportsAuthenticate()) {
          throw Exception('Perangkat ini tidak mendukung Google Sign-In');
        }
        try {
          account = await GoogleSignIn.instance.authenticate(
            scopeHint: _scopes,
          );
        } on GoogleSignInException catch (e) {
          debugPrint('Google Sign-In Error: $e');
          if (e.code == GoogleSignInExceptionCode.canceled ||
              e.code == GoogleSignInExceptionCode.interrupted) {
            return null;
          }
          if (e.code == GoogleSignInExceptionCode.clientConfigurationError) {
            throw Exception(
              'Konfigurasi Google Sign-In belum lengkap: '
              'pastikan GOOGLE_SERVER_CLIENT_ID (Web Client ID) sudah diisi.',
            );
          }
          throw Exception(
            e.description ?? 'Gagal login Google (${e.code.name})',
          );
        }
      }

      final headers = await account.authorizationClient.authorizationHeaders(
        _scopes,
        promptIfNecessary: true,
      );
      if (headers == null) {
        await GoogleSignIn.instance.signOut();
        _currentMobileAccount = null;
        await _clearStoredSessionMetadata();
        throw Exception('Izin akses Google Drive tidak diberikan');
      }

      _currentMobileAccount = account;
      await _writeStorageValue(_mobileSignedInKey, 'true');
      await _saveAccountEmail(account.email);

      return GoogleDriveSessionStatus(isSignedIn: true, email: account.email);
    }
  }

  /// Memastikan sesi & izin Google Drive aktif sebelum meminta password/aksi data.
  Future<void> prepareDriveSession() async {
    final api = await _getDriveApi(allowInteractiveAuth: false);
    if (api == null) {
      throw Exception(
        'Sesi Google Drive belum aktif. Silakan login terlebih dahulu.',
      );
    }
  }

  Future<drive.DriveApi?> _getDriveApi({
    required bool allowInteractiveAuth,
  }) async {
    if (_isDesktop) {
      if (_desktopClientId.isEmpty || _desktopClientSecret.isEmpty) {
        throw Exception(
          'Konfigurasi Google Drive Desktop belum lengkap: '
          'pastikan DESKTOP_CLIENT_ID dan DESKTOP_CLIENT_SECRET sudah diisi.',
        );
      }

      // 1. Cek sesi aktif di RAM terlebih dahulu
      if (_desktopAuthClient != null) {
        return drive.DriveApi(_desktopAuthClient!);
      }

      final clientId = ClientId(_desktopClientId, _desktopClientSecret);

      // 2. Cek refresh token yang tersimpan di Secure Storage (KWallet / Secret Service di Linux)
      final savedRefreshToken = await _readDesktopRefreshToken();
      if (savedRefreshToken != null) {
        try {
          final refreshedClient = await clientViaRefreshToken(
            clientId,
            savedRefreshToken,
            _scopes,
          );
          _setDesktopAuthClient(refreshedClient);

          final updatedRefreshToken = refreshedClient.credentials.refreshToken;
          if (updatedRefreshToken != null &&
              updatedRefreshToken.isNotEmpty &&
              updatedRefreshToken != savedRefreshToken) {
            await _saveDesktopRefreshToken(updatedRefreshToken);
          }

          return drive.DriveApi(refreshedClient);
        } catch (e) {
          if (_isInvalidGrantOrAuthError(e)) {
            debugPrint(
              'Refresh token tersimpan kedaluwarsa atau dicabut: $e',
            );
            await _deleteDesktopRefreshToken();
            await _clearStoredSessionMetadata();
            if (!allowInteractiveAuth) {
              throw Exception(
                'Sesi Google Drive telah berakhir. Silakan login ulang.',
              );
            }
          } else {
            debugPrint('Gagal memperbarui sesi Google Drive Desktop: $e');
            rethrow;
          }
        }
      }

      if (!allowInteractiveAuth) {
        return null;
      }

      // 3. Login interaktif melalui browser (hanya saat dipicu dari signIn())
      AutoRefreshingAuthClient client;
      try {
        client = await clientViaUserConsent(clientId, _scopes, (String url) {
          // Paksa access_type=offline dan prompt=consent agar Google selalu
          // mengembalikan refresh_token (termasuk saat login ulang setelah logout).
          final authUri = Uri.parse(url);
          final offlineUri = authUri.replace(
            queryParameters: {
              ...authUri.queryParameters,
              'access_type': 'offline',
              'prompt': 'consent',
            },
          );
          _launchUrl(offlineUri.toString());
        });
      } catch (e) {
        debugPrint('Desktop Auth Error: $e');
        return null;
      }

      _setDesktopAuthClient(client);

      // Simpan refresh token secara terpisah agar error keyring (misal KWallet
      // dikunci/dibatalkan) tidak menggagalkan sesi login yang sudah berhasil.
      final newRefreshToken = client.credentials.refreshToken;
      if (newRefreshToken != null && newRefreshToken.isNotEmpty) {
        await _saveDesktopRefreshToken(newRefreshToken);
      } else {
        debugPrint(
          'Peringatan: Google OAuth tidak mengembalikan refresh_token; '
          'sesi hanya aktif selama aplikasi berjalan.',
        );
      }

      return drive.DriveApi(client);
    } else {
      await _ensureGoogleSignInInitialized();

      GoogleSignInAccount? account = _currentMobileAccount;
      if (account == null) {
        try {
          final attempt = GoogleSignIn.instance
              .attemptLightweightAuthentication();
          if (attempt != null) {
            account = await attempt;
          }
        } on GoogleSignInException catch (e) {
          debugPrint('Google Sign-In lightweight auth error: $e');
        }
      }

      if (account == null) {
        if (!allowInteractiveAuth) {
          await _clearStoredSessionMetadata();
          throw Exception(
            'Sesi Google Drive telah berakhir. Silakan login ulang.',
          );
        }
        if (!GoogleSignIn.instance.supportsAuthenticate()) {
          return null;
        }
        try {
          account = await GoogleSignIn.instance.authenticate(
            scopeHint: _scopes,
          );
        } on GoogleSignInException catch (e) {
          debugPrint('Google Sign-In Error: $e');
          if (e.code == GoogleSignInExceptionCode.clientConfigurationError) {
            throw Exception(
              'Konfigurasi Google Sign-In belum lengkap: '
              'pastikan GOOGLE_SERVER_CLIENT_ID (Web Client ID) sudah diisi.',
            );
          }
          return null;
        }
      }

      _currentMobileAccount = account;
      await _writeStorageValue(_mobileSignedInKey, 'true');
      await _saveAccountEmail(account.email);

      final headers = await account.authorizationClient.authorizationHeaders(
        _scopes,
        promptIfNecessary: true,
      );
      if (headers == null) {
        throw Exception(
          'Izin akses Google Drive belum diberikan. Silakan login ulang.',
        );
      }

      final client = GoogleAuthClient(headers);
      return drive.DriveApi(client);
    }
  }

  Future<T> _runWithDriveApi<T>(
    Future<T> Function(drive.DriveApi api) action,
  ) async {
    final hadCachedDesktopSession = _isDesktop && _desktopAuthClient != null;
    final api = await _getDriveApi(allowInteractiveAuth: false);
    if (api == null) {
      throw Exception(
        'Sesi Google Drive belum aktif. Silakan login terlebih dahulu.',
      );
    }

    try {
      return await action(api);
    } catch (e) {
      // Jika sesi desktop yang ter-cache di RAM ternyata sudah dicabut/kedaluwarsa,
      // bersihkan sesi agar pengguna bisa login ulang lewat tombol Login.
      if (hadCachedDesktopSession && _isInvalidGrantOrAuthError(e)) {
        debugPrint('Sesi desktop RAM tidak valid lagi: $e');
        _clearDesktopRamSession();
        await _deleteDesktopRefreshToken();
        await _clearStoredSessionMetadata();
        throw Exception(
          'Sesi Google Drive telah berakhir. Silakan login ulang.',
        );
      }
      rethrow;
    }
  }

  Future<void> backupDatabase(String encryptedData) async {
    await _runWithDriveApi((api) async {
      final fileList = await api.files.list(
        spaces: 'appDataFolder',
        q: "name = '$_backupFileName'",
      );

      final driveFile = drive.File()..name = _backupFileName;
      final bytes = utf8.encode(encryptedData);
      final media = drive.Media(Stream.value(bytes), bytes.length);

      if (fileList.files != null && fileList.files!.isNotEmpty) {
        final existingFileId = fileList.files!.first.id!;
        await api.files.update(driveFile, existingFileId, uploadMedia: media);
      } else {
        driveFile.parents = ['appDataFolder'];
        await api.files.create(driveFile, uploadMedia: media);
      }
    });
  }

  Future<String> restoreDatabase() async {
    return _runWithDriveApi((api) async {
      final fileList = await api.files.list(
        spaces: 'appDataFolder',
        q: "name = '$_backupFileName'",
      );

      if (fileList.files == null || fileList.files!.isEmpty) {
        throw Exception('Tidak ada file backup ditemukan di Google Drive');
      }

      final fileId = fileList.files!.first.id!;
      final media =
          await api.files.get(
                fileId,
                downloadOptions: drive.DownloadOptions.fullMedia,
              )
              as drive.Media;

      final List<int> dataStore = [];
      await for (final data in media.stream) {
        dataStore.addAll(data);
      }

      return utf8.decode(dataStore);
    });
  }

  Future<void> logout() async {
    if (_isDesktop) {
      _clearDesktopRamSession();
      await _deleteDesktopRefreshToken();
      await _clearStoredSessionMetadata();
    } else {
      await _ensureGoogleSignInInitialized();
      await GoogleSignIn.instance.signOut();
      _currentMobileAccount = null;
      await _clearStoredSessionMetadata();
    }
  }
}
