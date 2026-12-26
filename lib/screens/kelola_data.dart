import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../controllers/akun_controller.dart';
import '../controllers/label_controller.dart';
import '../controllers/transaksi_controller.dart';
import '../controllers/utang_piutang_controller.dart';
import '../controllers/pinjam_barang_controller.dart';
import '../controllers/titip_barang_controller.dart';
import '../controllers/tukar_uang_controller.dart';
import '../repositories/database_repository.dart';
import '../services/backup_service.dart';
import '../services/google_drive_service.dart';
import '../utils/app_typography.dart';
import '../utils/dialog_controller_scope.dart';
import '../widgets/collapsing_sliver_app_bar.dart';
import 'atur_screen.dart'; // Digunakan untuk memanggil profilProvider

class KelolaDataScreen extends ConsumerStatefulWidget {
  const KelolaDataScreen({super.key});

  @override
  ConsumerState<KelolaDataScreen> createState() => _KelolaDataScreenState();
}

class _KelolaDataScreenState extends ConsumerState<KelolaDataScreen> {
  bool _isDriveSignedIn = false;
  String? _driveEmail;
  bool _isAuthLoading = false;

  @override
  void initState() {
    super.initState();
    _checkDriveSession();
  }

  Future<void> _checkDriveSession() async {
    final status = await GoogleDriveService().getSessionStatus();
    if (mounted) {
      setState(() {
        _isDriveSignedIn = status.isSignedIn;
        _driveEmail = status.email;
      });
    }
  }

  void _showLoadingDialog() {
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(child: CircularProgressIndicator()),
    );
  }

  void _closeLoadingDialog() {
    if (mounted) {
      Navigator.of(context, rootNavigator: true).pop();
    }
  }

  Future<void> _handleDriveSignIn() async {
    if (_isAuthLoading) return;
    setState(() => _isAuthLoading = true);

    try {
      final status = await GoogleDriveService().signIn();
      if (!mounted) return;
      if (status == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Login Google Drive dibatalkan')),
        );
      } else {
        setState(() {
          _isDriveSignedIn = status.isSignedIn;
          _driveEmail = status.email;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Berhasil terhubung ke Google Drive')),
        );
      }
    } catch (e) {
      await _checkDriveSession();
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Gagal login Google Drive: $e')));
      }
    } finally {
      if (mounted) {
        setState(() => _isAuthLoading = false);
      }
    }
  }

  void _handleDriveLogout() {
    if (!_isDriveSignedIn || _isAuthLoading) return;

    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Konfirmasi Logout'),
        content: const Text(
          'Apakah Anda yakin ingin memutuskan akses dari Google Drive?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () async {
              Navigator.pop(dialogContext);
              await GoogleDriveService().logout();
              await _checkDriveSession();

              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Sesi Google Drive diakhiri')),
                );
              }
            },
            child: const Text('Logout'),
          ),
        ],
      ),
    );
  }

  Future<void> _handleDriveBackup() async {
    if (!_isDriveSignedIn || _isAuthLoading) return;

    final driveService = GoogleDriveService();

    // 1. Prasyarat: pastikan sesi Google Drive aktif terlebih dahulu
    _showLoadingDialog();
    try {
      await driveService.prepareDriveSession();
      await _checkDriveSession();
    } catch (e) {
      _closeLoadingDialog();
      await _checkDriveSession();
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Gagal backup: $e')));
      }
      return;
    }
    _closeLoadingDialog();
    if (!mounted) return;

    // 2. Baru minta password enkripsi setelah koneksi Drive terverifikasi
    final password = await _tampilDialogPassword(
      context,
      'Buat Password Backup Drive',
    );
    if (password == null || !mounted) return;

    // 3. Enkripsi dan unggah ke Google Drive
    _showLoadingDialog();
    try {
      final backupService = BackupService(ref.read(databaseRepositoryProvider));
      final encryptedData = await backupService.generateEncryptedJson(password);
      await driveService.backupDatabase(encryptedData);
      await _checkDriveSession();

      _closeLoadingDialog();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Backup ke Google Drive berhasil')),
        );
      }
    } catch (e) {
      _closeLoadingDialog();
      await _checkDriveSession();
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Gagal backup: $e')));
      }
    }
  }

  void _invalidateAllDataProviders() {
    ref.invalidate(akunControllerProvider);
    ref.invalidate(labelControllerProvider);
    ref.invalidate(transaksiControllerProvider);
    ref.invalidate(utangPiutangControllerProvider);
    ref.invalidate(pinjamBarangControllerProvider);
    ref.invalidate(titipBarangControllerProvider);
    ref.invalidate(tukarUangControllerProvider);
    ref.invalidate(profilProvider);
  }

  Future<void> _handleDriveRestore() async {
    if (!_isDriveSignedIn || _isAuthLoading) return;

    final driveService = GoogleDriveService();

    // 1. Prasyarat: pastikan sesi aktif & unduh file backup dari Drive lebih dulu
    _showLoadingDialog();
    final String encryptedData;
    try {
      encryptedData = await driveService.restoreDatabase();
      await _checkDriveSession();
    } catch (e) {
      _closeLoadingDialog();
      await _checkDriveSession();
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Gagal restore: $e')));
      }
      return;
    }
    _closeLoadingDialog();
    if (!mounted) return;

    // 2. Baru minta password dekripsi setelah file backup benar-benar ditemukan & diunduh
    final password = await _tampilDialogPassword(
      context,
      'Masukkan Password Restore Drive',
    );
    if (password == null || !mounted) return;

    // 3. Dekripsi dan pulihkan database lokal
    _showLoadingDialog();
    try {
      final backupService = BackupService(ref.read(databaseRepositoryProvider));
      await backupService.restoreFromEncryptedString(encryptedData, password);
      _invalidateAllDataProviders();

      _closeLoadingDialog();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Restore dari Google Drive berhasil')),
        );
      }
    } catch (e) {
      _closeLoadingDialog();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Gagal restore: Password salah atau file korup'),
          ),
        );
      }
    }
  }

  Future<void> _handleLocalRestore() async {
    final backupService = BackupService(ref.read(databaseRepositoryProvider));

    // 1. Prasyarat: pilih dan validasi format file backup lokal terlebih dahulu
    final String? encryptedData;
    try {
      encryptedData = await backupService.bacaFileBackupLokal();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Gagal membaca file: Format berkas tidak valid'),
          ),
        );
      }
      return;
    }

    if (encryptedData == null || !mounted) return;

    // 2. Baru minta password dekripsi setelah file berhasil dipilih
    final password = await _tampilDialogPassword(
      context,
      'Masukkan Password restore lokal',
    );
    if (password == null || !mounted) return;

    // 3. Dekripsi dan pulihkan database lokal
    _showLoadingDialog();
    try {
      await backupService.restoreFromEncryptedString(encryptedData, password);
      _invalidateAllDataProviders();

      _closeLoadingDialog();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Data berhasil dipulihkan.')),
        );
      }
    } catch (e) {
      _closeLoadingDialog();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Gagal memulihkan: Password salah atau file korup'),
          ),
        );
      }
    }
  }

  Future<String?> _tampilDialogPassword(BuildContext context, String judul) {
    final passController = TextEditingController();

    return showDialog<String>(
      context: context,
      builder: (dialogContext) => DialogControllerScope(
        controllers: [passController],
        child: AlertDialog(
          title: Text(judul),
          content: TextField(
            controller: passController,
            obscureText: true,
            maxLength: 32,
            decoration: const InputDecoration(
              labelText: 'Password Enkripsi',
              counterText: '',
              helperText: 'Minimal 6 karakter',
              border: OutlineInputBorder(),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () {
                if (passController.text.length >= 6) {
                  Navigator.pop(dialogContext, passController.text);
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Password terlalu pendek')),
                  );
                }
              },
              child: const Text('Lanjut'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionCard({
    required ColorScheme colorScheme,
    required Widget header,
    required List<Widget> items,
  }) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 15, 8, 2),
      child: Card.filled(
        margin: EdgeInsets.zero,
        color: colorScheme.surfaceContainerLow,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        clipBehavior: Clip.antiAlias,
        child: Padding(
          padding: const EdgeInsets.all(7),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(6, 4, 6, 8),
                child: header,
              ),
              for (int i = 0; i < items.length; i++) ...[
                if (i > 0) const SizedBox(height: 8),
                items[i],
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildActionItem({
    required ColorScheme colorScheme,
    required Widget leading,
    required String title,
    String? subtitle,
    Widget? trailing,
    bool enabled = true,
    VoidCallback? onTap,
  }) {
    return Card.filled(
      margin: EdgeInsets.zero,
      color: colorScheme.surfaceContainerHigh,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        enabled: enabled,
        leading: leading,
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: subtitle != null ? Text(subtitle) : null,
        trailing: trailing,
        onTap: enabled ? onTap : null,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final canUseDriveActions = _isDriveSignedIn && !_isAuthLoading;
    final driveEmail = _driveEmail;

    // 1. KELOMPOKKAN MENU CLOUD
    final cloudSection = _buildSectionCard(
      colorScheme: colorScheme,
      header: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          const Text(
            'Sinkronisasi Cloud',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: Colors.blue,
              fontSize: 15.5,
              fontVariations: AppTypography.headingFontVariations,
            ),
          ),
          if (_isAuthLoading)
            const Text(
              'Menghubungkan...',
              style: TextStyle(
                color: Colors.blue,
                fontSize: 12,
                fontWeight: FontWeight.bold,
              ),
            )
          else if (_isDriveSignedIn)
            Text(
              'Terhubung',
              style: TextStyle(
                color: Colors.green.shade700,
                fontSize: 12,
                fontWeight: FontWeight.bold,
              ),
            )
          else
            const Text(
              'Belum login',
              style: TextStyle(
                color: Colors.red,
                fontSize: 12,
                fontWeight: FontWeight.bold,
              ),
            ),
        ],
      ),
      items: [
        if (!_isDriveSignedIn)
          _buildActionItem(
            colorScheme: colorScheme,
            leading: const Icon(Icons.login, color: Colors.blue),
            title: 'Login Google Drive',
            subtitle: _isAuthLoading
                ? 'Menunggu proses login...'
                : 'Hubungkan akun untuk backup & restore cloud',
            trailing: _isAuthLoading
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : null,
            enabled: !_isAuthLoading,
            onTap: _handleDriveSignIn,
          )
        else
          _buildActionItem(
            colorScheme: colorScheme,
            leading: const Icon(Icons.logout, color: Colors.red),
            title: 'Logout Google Drive',
            subtitle: driveEmail != null && driveEmail.isNotEmpty
                ? 'Terhubung: $driveEmail'
                : 'Akun Google Drive terhubung',
            enabled: !_isAuthLoading,
            onTap: _handleDriveLogout,
          ),
        _buildActionItem(
          colorScheme: colorScheme,
          leading: Icon(
            Icons.cloud_upload,
            color: canUseDriveActions ? Colors.blue : colorScheme.outline,
          ),
          title: 'Backup ke Google Drive',
          subtitle: _isDriveSignedIn
              ? 'Timpa data terenkripsi di cloud'
              : 'Login Google Drive terlebih dahulu',
          enabled: canUseDriveActions,
          onTap: _handleDriveBackup,
        ),
        _buildActionItem(
          colorScheme: colorScheme,
          leading: Icon(
            Icons.cloud_download,
            color: canUseDriveActions ? Colors.blue : colorScheme.outline,
          ),
          title: 'Restore dari Google Drive',
          subtitle: _isDriveSignedIn
              ? 'Timpa data lokal dengan data cloud'
              : 'Login Google Drive terlebih dahulu',
          enabled: canUseDriveActions,
          onTap: _handleDriveRestore,
        ),
      ],
    );

    // 2. KELOMPOKKAN MENU LOKAL
    final localSection = _buildSectionCard(
      colorScheme: colorScheme,
      header: const Text(
        'Backup Data Lokal (.enc)',
        style: TextStyle(
          fontWeight: FontWeight.bold,
          color: Colors.blue,
          fontSize: 15.5,
          fontVariations: AppTypography.headingFontVariations,
        ),
      ),
      items: [
        _buildActionItem(
          colorScheme: colorScheme,
          leading: const Icon(Icons.save_alt),
          title: 'Backup lokal',
          subtitle: 'Simpan berkas .enc di perangkat',
          onTap: () async {
            final password = await _tampilDialogPassword(
              context,
              'Buat Password backup lokal',
            );
            if (password != null) {
              try {
                final backupService = BackupService(
                  ref.read(databaseRepositoryProvider),
                );
                await backupService.simpanBackupKeFolder(password);
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Berhasil tersimpan')),
                  );
                }
              } catch (e) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Gagal menyimpan: $e')),
                  );
                }
              }
            }
          },
        ),

        // Sembunyikan "Bagikan Backup" saat bukan Android
        if (Platform.isAndroid)
          _buildActionItem(
            colorScheme: colorScheme,
            leading: const Icon(Icons.share),
            title: 'Bagikan Backup',
            subtitle: 'Bagikan berkas .enc',
            onTap: () async {
              final password = await _tampilDialogPassword(
                context,
                'Buat Password Backup',
              );
              if (password != null) {
                final backupService = BackupService(
                  ref.read(databaseRepositoryProvider),
                );
                await backupService.bagikanBackupLangsung(password);
              }
            },
          ),
        _buildActionItem(
          colorScheme: colorScheme,
          leading: const Icon(Icons.settings_backup_restore),
          title: 'Restore Lokal',
          subtitle: 'Cari berkas .enc',
          onTap: _handleLocalRestore,
        ),
      ],
    );

    // 3. KELOMPOKKAN MENU EKSPOR CSV
    final csvSection = _buildSectionCard(
      colorScheme: colorScheme,
      header: const Text(
        'Ekspor Data (.csv)',
        style: TextStyle(
          fontWeight: FontWeight.bold,
          color: Colors.blue,
          fontSize: 15.5,
          fontVariations: AppTypography.headingFontVariations,
        ),
      ),
      items: [
        _buildActionItem(
          colorScheme: colorScheme,
          leading: const Icon(Icons.folder),
          title: 'Simpan CSV',
          subtitle: 'Simpan berkas .csv di perangkat',
          onTap: () async {
            try {
              final backupService = BackupService(
                ref.read(databaseRepositoryProvider),
              );
              final path = await backupService.simpanCsvKeFolder();

              if (context.mounted && path != null) {
                ScaffoldMessenger.of(
                  context,
                ).showSnackBar(const SnackBar(content: Text('CSV tersimpan')));
              }
            } catch (e) {
              if (context.mounted) {
                ScaffoldMessenger.of(
                  context,
                ).showSnackBar(SnackBar(content: Text('Gagal menyimpan: $e')));
              }
            }
          },
        ),
        if (Platform.isAndroid)
          _buildActionItem(
            colorScheme: colorScheme,
            leading: const Icon(Icons.share),
            title: 'Bagikan CSV',
            subtitle: 'Bagikan berkas .csv',
            onTap: () async {
              final backupService = BackupService(
                ref.read(databaseRepositoryProvider),
              );
              await backupService.bagikanCsvLangsung();
            },
          ),
      ],
    );

    // 4. SUSUN GRID RESPONSIF
    return Scaffold(
      body: LayoutBuilder(
        builder: (context, outerConstraints) {
          final mediaPadding = MediaQuery.paddingOf(context);
          final availableWidth =
              (outerConstraints.maxWidth - mediaPadding.horizontal).clamp(
                0.0,
                double.infinity,
              );
          final contentWidth = availableWidth < 320 ? 320.0 : availableWidth;
          final isDesktopLayout = contentWidth > 700;
          final minBodyHeight = CollapsingSliverAppBar.minBodyHeightFor(
            context,
            viewportHeight: outerConstraints.maxHeight,
            mediaPadding: mediaPadding,
          );

          return CustomScrollView(
            physics: CollapsingSliverAppBar.physicsFor(context),
            slivers: [
              const CollapsingSliverAppBar(title: 'Kelola Data'),
              SliverSafeArea(
                top: false,
                sliver: SliverToBoxAdapter(
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        minWidth: contentWidth,
                        maxWidth: contentWidth,
                        minHeight: minBodyHeight,
                      ),
                      child: isDesktopLayout
                          // Tampilan Grid 2 Kolom rata atas (topCenter) dengan batas lebar maksimal
                          ? Align(
                              alignment: Alignment.topCenter,
                              child: ConstrainedBox(
                                constraints: const BoxConstraints(
                                  maxWidth: 1200,
                                ),
                                child: Padding(
                                  padding: const EdgeInsets.fromLTRB(
                                    8,
                                    0,
                                    8,
                                    16,
                                  ),
                                  child: Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Expanded(child: cloudSection),
                                      Expanded(
                                        child: Column(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [localSection, csvSection],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            )
                          // Tampilan 1 Kolom untuk Layar Sempit (Ponsel/Android)
                          : Padding(
                              padding: const EdgeInsets.fromLTRB(0, 0, 0, 16),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  cloudSection,
                                  localSection,
                                  csvSection,
                                ],
                              ),
                            ),
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
