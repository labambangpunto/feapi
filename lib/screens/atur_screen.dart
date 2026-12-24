import 'dart:convert';
import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:image/image.dart' as img;

import '../controllers/akun_controller.dart';
import '../controllers/label_controller.dart';
import '../controllers/transaksi_controller.dart';
import '../controllers/utang_piutang_controller.dart';
import '../controllers/pinjam_barang_controller.dart';
import '../controllers/titip_barang_controller.dart';
import '../controllers/tukar_uang_controller.dart';
import '../controllers/theme_provider.dart';
import '../repositories/database_repository.dart';
import '../utils/app_typography.dart';
import 'kelola_akun_screen.dart';
import 'kelola_data.dart';
import 'kelola_label_screen.dart';
import 'tentang_aplikasi_screen.dart';

final profilProvider = FutureProvider<Map<String, dynamic>?>((ref) async {
  return await ref.read(databaseRepositoryProvider).getProfil();
});

class AturScreen extends ConsumerStatefulWidget {
  const AturScreen({super.key});

  @override
  ConsumerState<AturScreen> createState() => _AturScreenState();
}

class _AturScreenState extends ConsumerState<AturScreen> {
  Future<void> _editProfil(Map<String, dynamic>? currentProfil) async {
    final namaController = TextEditingController(
      text: currentProfil?['nama'] ?? '',
    );
    String? base64Image = currentProfil?['fotoBase64'];

    String autoFormatNama(String input) {
      String res = input.replaceAll(RegExp(r'[\\/:*?"<>|~#%&{}$]'), '');
      res = res.replaceAll(RegExp(r'\s{2,}'), ' ');
      res = res.replaceFirst(RegExp(r'^\.+'), '');
      res = res.trim();
      if (res.isNotEmpty) {
        res = res
            .split(' ')
            .map((word) {
              if (word.isNotEmpty) {
                return word[0].toUpperCase() + word.substring(1);
              }
              return '';
            })
            .join(' ');
      }
      return res;
    }

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Edit Profil'),
        content: StatefulBuilder(
          builder: (context, setStateDialog) {
            return Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                GestureDetector(
                  onTap: () async {
                    final picker = ImagePicker();
                    final xFile = await picker.pickImage(
                      source: ImageSource.gallery,
                    );

                    if (xFile != null) {
                      final bytes = await xFile.readAsBytes();
                      img.Image? decodedImage = img.decodeImage(bytes);

                      if (decodedImage != null) {
                        img.Image resizedImage = img.copyResize(
                          decodedImage,
                          width: 200,
                        );
                        final compressedBytes = img.encodeJpg(
                          resizedImage,
                          quality: 60,
                        );

                        setStateDialog(() {
                          base64Image = base64Encode(compressedBytes);
                        });
                      }
                    }
                  },
                  child: CircleAvatar(
                    radius: 40,
                    backgroundImage: base64Image != null
                        ? MemoryImage(base64Decode(base64Image!))
                        : null,
                    child: base64Image == null
                        ? const Icon(Icons.camera_alt, size: 30)
                        : null,
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: namaController,
                  maxLength: 32,
                  decoration: const InputDecoration(labelText: 'Nama anda'),
                ),
              ],
            );
          },
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () async {
              final namaFormatted = autoFormatNama(namaController.text);
              await ref
                  .read(databaseRepositoryProvider)
                  .saveProfil(namaFormatted, base64Image);
              ref.invalidate(profilProvider);

              if (dialogContext.mounted) {
                Navigator.pop(dialogContext);
              }
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final themeMode = ref.watch(themeProvider);
    final isDark = themeMode == ThemeMode.dark;
    final profilAsync = ref.watch(profilProvider);
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Pengaturan',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppTypography.appBarHeadingStyle,
        ),
      ),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final isTwoColumns = constraints.maxWidth > 600;

            // --- WIDGET BARIS ATAS: PROFIL ---
            final profilCard = Card.filled(
              margin: EdgeInsets.zero,
              color: Theme.of(context).scaffoldBackgroundColor,
              clipBehavior: Clip.antiAlias,
              child: profilAsync.when(
                data: (profil) => Stack(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 20, 16, 16),
                      child: SizedBox(
                        width: double.infinity,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            CircleAvatar(
                              radius: 40,
                              backgroundImage:
                                  profil != null && profil['fotoBase64'] != null
                                  ? MemoryImage(
                                      base64Decode(profil['fotoBase64']),
                                    )
                                  : null,
                              child:
                                  profil == null || profil['fotoBase64'] == null
                                  ? const Icon(Icons.person, size: 40)
                                  : null,
                            ),
                            const SizedBox(height: 12),
                            Text(
                              profil?['nama']?.isNotEmpty == true
                                  ? profil!['nama']
                                  : 'Pengguna',
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                                fontVariations:
                                    AppTypography.headingFontVariations,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    Positioned(
                      top: 4,
                      right: 4,
                      child: IconButton(
                        tooltip: 'Edit Profil',
                        icon: const Icon(Icons.edit_rounded),
                        onPressed: () => _editProfil(profil),
                      ),
                    ),
                  ],
                ),
                loading: () => const Padding(
                  padding: EdgeInsets.all(16),
                  child: Center(child: CircularProgressIndicator()),
                ),
                error: (_, _) => const SizedBox.shrink(),
              ),
            );

            // --- DAFTAR CARD KOLOM KIRI ---
            final listKolomKiri = <Widget>[
              Card.filled(
                color: colorScheme.surfaceContainerLow,
                clipBehavior: Clip.antiAlias,
                child: Center(
                  child: SwitchListTile(
                    secondary: Icon(
                      isDark ? Icons.dark_mode : Icons.light_mode,
                    ),
                    title: const Text('Mode Gelap'),
                    value: isDark,
                    onChanged: (value) {
                      ref.read(themeProvider.notifier).toggleTheme(value);
                    },
                  ),
                ),
              ),
              Card.filled(
                color: colorScheme.surfaceContainerLow,
                clipBehavior: Clip.antiAlias,
                child: Center(
                  child: ListTile(
                    leading: const Icon(Icons.account_balance_wallet),
                    title: const Text('Kelola Akun'),
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const KelolaAkunScreen(),
                        ),
                      );
                    },
                  ),
                ),
              ),
              Card.filled(
                color: colorScheme.surfaceContainerLow,
                clipBehavior: Clip.antiAlias,
                child: Center(
                  child: ListTile(
                    leading: const Icon(Icons.label),
                    title: const Text('Kelola Label'),
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const KelolaLabelScreen(),
                        ),
                      );
                    },
                  ),
                ),
              ),
            ];

            // --- DAFTAR CARD KOLOM KANAN ---
            final listKolomKanan = <Widget>[
              Card.filled(
                color: colorScheme.surfaceContainerLow,
                clipBehavior: Clip.antiAlias,
                child: Center(
                  child: ListTile(
                    leading: const Icon(
                      Icons.storage_rounded,
                      color: Colors.blue,
                    ),
                    title: const Text('Kelola Data'),
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const KelolaDataScreen(),
                        ),
                      );
                    },
                  ),
                ),
              ),
              Card.filled(
                color: colorScheme.surfaceContainerLow,
                clipBehavior: Clip.antiAlias,
                child: Center(
                  child: ListTile(
                    leading: const Icon(Icons.info),
                    title: const Text('Tentang Aplikasi'),
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const TentangAplikasiScreen(),
                        ),
                      );
                    },
                  ),
                ),
              ),
              Card.filled(
                color: colorScheme.surfaceContainerLow,
                clipBehavior: Clip.antiAlias,
                child: Center(
                  child: ListTile(
                    leading: const Icon(Icons.warning, color: Colors.red),
                    title: const Text(
                      'RESET SELURUH DATABASE',
                      style: TextStyle(color: Colors.red),
                    ),
                    onTap: () => _tampilDialogReset(context, ref),
                  ),
                ),
              ),
            ];

            // --- PENYUSUNAN ITEM GRID ---
            // Susun berselang-seling saat 2 kolom agar urutan kolom kiri & kanan sesuai
            final List<Widget> gridItems = [];
            if (isTwoColumns) {
              final maxLen = listKolomKiri.length > listKolomKanan.length
                  ? listKolomKiri.length
                  : listKolomKanan.length;
              for (int i = 0; i < maxLen; i++) {
                gridItems.add(
                  i < listKolomKiri.length
                      ? listKolomKiri[i]
                      : const SizedBox(),
                );
                gridItems.add(
                  i < listKolomKanan.length
                      ? listKolomKanan[i]
                      : const SizedBox(),
                );
              }
            } else {
              gridItems.addAll(listKolomKiri);
              gridItems.addAll(listKolomKanan);
            }

            final isDesktopPlatform =
                Platform.isWindows || Platform.isLinux || Platform.isMacOS;
            const double minDesktopWidth =
                650.0; // Batas lebar minimum absolut di desktop

            // Menghitung lebar konten agar tidak pernah kurang dari minDesktopWidth di desktop
            final double contentWidth = isDesktopPlatform
                ? (constraints.maxWidth < minDesktopWidth
                      ? minDesktopWidth
                      : constraints.maxWidth)
                : constraints.maxWidth;

            return SingleChildScrollView(
              scrollDirection: Axis.vertical,
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                physics: isDesktopPlatform
                    ? const AlwaysScrollableScrollPhysics()
                    : const NeverScrollableScrollPhysics(),
                child: SizedBox(
                  width: contentWidth,
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 1000),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            // Baris 1: Profil
                            profilCard,
                            const SizedBox(height: 16),

                            // Baris 2: Grid Menu dengan tinggi seragam (76px)
                            GridView.count(
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
                              crossAxisCount: isTwoColumns ? 2 : 1,
                              mainAxisExtent: 76,
                              crossAxisSpacing: 12,
                              mainAxisSpacing: 8,
                              children: gridItems,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    ); // Penutup Scaffold
  }

  void _tampilDialogReset(BuildContext context, WidgetRef ref) {
    bool step1Checked = false;
    final textController = TextEditingController();

    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('DANGER ZONE'),
        content: StatefulBuilder(
          builder: (context, setStateDialog) {
            return Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Tindakan ini akan menghapus permanen seluruh transaksi, utang, akun, dan label. Lanjutkan?',
                ),
                const SizedBox(height: 16),
                CheckboxListTile(
                  title: const Text('Saya paham risiko ini'),
                  value: step1Checked,
                  onChanged: (val) =>
                      setStateDialog(() => step1Checked = val ?? false),
                  controlAffinity: ListTileControlAffinity.leading,
                  contentPadding: EdgeInsets.zero,
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: textController,
                  maxLength: 20,
                  decoration: const InputDecoration(
                    labelText: 'Ketik "RESET" untuk konfirmasi',
                    counterText: '',
                    border: OutlineInputBorder(),
                  ),
                  onChanged: (val) => setStateDialog(() {}),
                ),
              ],
            );
          },
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () async {
              if (step1Checked && textController.text == 'RESET') {
                await ref.read(databaseRepositoryProvider).resetDatabase();

                ref.invalidate(akunControllerProvider);
                ref.invalidate(labelControllerProvider);
                ref.invalidate(transaksiControllerProvider);
                ref.invalidate(utangPiutangControllerProvider);
                ref.invalidate(pinjamBarangControllerProvider);
                ref.invalidate(titipBarangControllerProvider);
                ref.invalidate(tukarUangControllerProvider);
                ref.invalidate(profilProvider);

                if (dialogContext.mounted) {
                  Navigator.pop(dialogContext); // Tutup dialognya
                }

                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Database berhasil direset.')),
                  );
                }
              } else {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text(
                        'Pastikan kotak dicentang dan mengetik RESET',
                      ),
                    ),
                  );
                }
              }
            },
            child: const Text('HAPUS SEMUA'),
          ),
        ],
      ),
    );
  }
}
