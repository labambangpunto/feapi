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
import 'atur_screen.dart'; // Digunakan untuk memanggil profilProvider

class KelolaDataScreen extends ConsumerStatefulWidget {
  const KelolaDataScreen({super.key});

  @override
  ConsumerState<KelolaDataScreen> createState() => _KelolaDataScreenState();
}

class _KelolaDataScreenState extends ConsumerState<KelolaDataScreen> {
  bool _isDriveSignedIn = false;

  @override
  void initState() {
    super.initState();
    _checkDriveSession();
  }

  Future<void> _checkDriveSession() async {
    final signedIn = await GoogleDriveService().hasSession();
    if (mounted) {
      setState(() => _isDriveSignedIn = signedIn);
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
    required VoidCallback onTap,
  }) {
    return Card.filled(
      margin: EdgeInsets.zero,
      color: colorScheme.surfaceContainerHigh,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        leading: leading,
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: subtitle != null ? Text(subtitle) : null,
        onTap: onTap,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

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
          if (!_isDriveSignedIn)
            const Text(
              'Tidak ada sesi aktif',
              style: TextStyle(
                color: Colors.red,
                fontSize: 12,
                fontWeight: FontWeight.bold,
              ),
            ),
        ],
      ),
      items: [
        _buildActionItem(
          colorScheme: colorScheme,
          leading: const Icon(Icons.cloud_upload, color: Colors.blue),
          title: 'Backup ke Google Drive',
          subtitle: 'Timpa data terenkripsi di cloud',
          onTap: () async {
            final password = await _tampilDialogPassword(
              context,
              'Buat Password Backup Drive',
            );
            if (password == null) return;
            if (!context.mounted) return;

            showDialog(
              context: context,
              barrierDismissible: false,
              builder: (_) => const Center(child: CircularProgressIndicator()),
            );

            try {
              final backupService = BackupService(
                ref.read(databaseRepositoryProvider),
              );
              final driveService = GoogleDriveService();

              final encryptedData = await backupService.generateEncryptedJson(
                password,
              );
              await driveService.backupDatabase(encryptedData);

              await _checkDriveSession();

              if (context.mounted) {
                Navigator.pop(context); // Tutup loading
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Backup ke Google Drive berhasil'),
                  ),
                );
              }
            } catch (e) {
              await _checkDriveSession();
              if (context.mounted) {
                Navigator.pop(context); // Tutup loading
                ScaffoldMessenger.of(
                  context,
                ).showSnackBar(SnackBar(content: Text('Gagal backup: $e')));
              }
            }
          },
        ),
        _buildActionItem(
          colorScheme: colorScheme,
          leading: const Icon(Icons.cloud_download, color: Colors.blue),
          title: 'Restore dari Google Drive',
          subtitle: 'Timpa data lokal dengan data cloud',
          onTap: () async {
            final password = await _tampilDialogPassword(
              context,
              'Masukkan Password Restore Drive',
            );
            if (password == null) return;
            if (!context.mounted) return;

            showDialog(
              context: context,
              barrierDismissible: false,
              builder: (_) => const Center(child: CircularProgressIndicator()),
            );

            try {
              final backupService = BackupService(
                ref.read(databaseRepositoryProvider),
              );
              final driveService = GoogleDriveService();

              final encryptedData = await driveService.restoreDatabase();
              await backupService.restoreFromEncryptedString(
                encryptedData,
                password,
              );

              ref.invalidate(akunControllerProvider);
              ref.invalidate(labelControllerProvider);
              ref.invalidate(transaksiControllerProvider);
              ref.invalidate(utangPiutangControllerProvider);
              ref.invalidate(pinjamBarangControllerProvider);
              ref.invalidate(titipBarangControllerProvider);
              ref.invalidate(tukarUangControllerProvider);
              ref.invalidate(profilProvider);

              await _checkDriveSession();

              if (context.mounted) {
                Navigator.pop(context); // Tutup loading
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Restore dari Google Drive berhasil'),
                  ),
                );
              }
            } catch (e) {
              await _checkDriveSession();
              if (context.mounted) {
                Navigator.pop(context); // Tutup loading
                ScaffoldMessenger.of(
                  context,
                ).showSnackBar(SnackBar(content: Text('Gagal restore: $e')));
              }
            }
          },
        ),
        _buildActionItem(
          colorScheme: colorScheme,
          leading: const Icon(Icons.logout, color: Colors.grey),
          title: 'Logout Google Drive',
          onTap: () async {
            if (!_isDriveSignedIn) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Tidak ada sesi untuk logout')),
              );
              return;
            }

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
                      Navigator.pop(dialogContext); // Tutup dialog
                      await GoogleDriveService().logout();
                      await _checkDriveSession();

                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Sesi Google Drive diakhiri'),
                          ),
                        );
                      }
                    },
                    child: const Text('Logout'),
                  ),
                ],
              ),
            );
          },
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
          onTap: () async {
            final password = await _tampilDialogPassword(
              context,
              'Masukkan Password restore lokal',
            );
            if (password != null) {
              try {
                final backupService = BackupService(
                  ref.read(databaseRepositoryProvider),
                );
                await backupService.restoreJsonLokal(password);

                ref.invalidate(akunControllerProvider);
                ref.invalidate(labelControllerProvider);
                ref.invalidate(transaksiControllerProvider);
                ref.invalidate(utangPiutangControllerProvider);
                ref.invalidate(pinjamBarangControllerProvider);
                ref.invalidate(titipBarangControllerProvider);
                ref.invalidate(tukarUangControllerProvider);
                ref.invalidate(profilProvider);

                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Data berhasil dipulihkan.')),
                  );
                }
              } catch (e) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text(
                        'Gagal memulihkan: Password salah atau file korup',
                      ),
                    ),
                  );
                }
              }
            }
          },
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
      appBar: AppBar(
        title: const Text(
          'Kelola Data',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppTypography.appBarHeadingStyle,
        ),
      ),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, outerConstraints) {
            final contentWidth = outerConstraints.maxWidth < 320
                ? 320.0
                : outerConstraints.maxWidth;
            return Center(
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: SizedBox(
                  width: contentWidth,
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final isDesktop = constraints.maxWidth > 700;

                      if (isDesktop) {
                        // Tampilan Grid 2 Kolom rata atas (topCenter) dengan batas lebar maksimal
                        return Align(
                          alignment: Alignment.topCenter,
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 1200),
                            child: SingleChildScrollView(
                              padding: const EdgeInsets.fromLTRB(8, 0, 8, 16),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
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
                        );
                      } else {
                        // Tampilan 1 Kolom untuk Layar Sempit (Ponsel/Android)
                        return ListView(
                          padding: const EdgeInsets.fromLTRB(0, 0, 0, 16),
                          children: [cloudSection, localSection, csvSection],
                        );
                      }
                    },
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
