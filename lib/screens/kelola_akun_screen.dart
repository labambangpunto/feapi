import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../controllers/akun_controller.dart';
import '../controllers/transaksi_controller.dart';
import '../controllers/tukar_uang_controller.dart';
import '../controllers/utang_piutang_controller.dart';
import '../models/akun_model.dart';
import '../models/transaksi_model.dart';
import '../models/tukar_uang_model.dart';
import '../models/utang_piutang_model.dart';
import '../widgets/collapsing_sliver_app_bar.dart';

class KelolaAkunScreen extends ConsumerStatefulWidget {
  const KelolaAkunScreen({super.key});

  @override
  ConsumerState<KelolaAkunScreen> createState() => _KelolaAkunScreenState();
}

class _KelolaAkunScreenState extends ConsumerState<KelolaAkunScreen> {
  static const int _maxBatchDelete = 5;

  final Set<String> _selectedIds = {};

  bool get _isSelectionMode => _selectedIds.isNotEmpty;

  void _clearSelection() {
    if (_selectedIds.isNotEmpty) {
      setState(() => _selectedIds.clear());
    }
  }

  void _toggleSelection(AkunModel akun) {
    setState(() {
      if (_selectedIds.contains(akun.id)) {
        _selectedIds.remove(akun.id);
      } else {
        if (_selectedIds.length >= _maxBatchDelete) {
          ScaffoldMessenger.of(context).hideCurrentSnackBar();
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'Maksimal $_maxBatchDelete akun dapat dipilih sekaligus',
              ),
            ),
          );
          return;
        }
        _selectedIds.add(akun.id);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final akunState = ref.watch(akunControllerProvider);
    final allAkun = akunState.value ?? [];
    final selectedAkun = allAkun
        .where((a) => _selectedIds.contains(a.id))
        .toList();
    final isSelecting = selectedAkun.isNotEmpty;
    final colorScheme = Theme.of(context).colorScheme;
    final totalDibekukan = allAkun.where((a) => a.isDibekukan).length;

    final sliverAppBar = CollapsingSliverAppBar(
      leading: isSelecting
          ? IconButton(
              tooltip: 'Batal pilih',
              icon: const Icon(Icons.close),
              onPressed: _clearSelection,
            )
          : null,
      title: isSelecting
          ? '${selectedAkun.length}/$_maxBatchDelete dipilih'
          : 'Kelola Akun',
      subtitle: isSelecting
          ? null
          : (totalDibekukan > 0
                ? 'Total ${allAkun.length} akun • $totalDibekukan dibekukan'
                : 'Total ${allAkun.length} akun'),
      subtitleColor: colorScheme.onSurfaceVariant,
    );

    return PopScope(
      canPop: !isSelecting,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop && isSelecting) {
          _clearSelection();
        }
      },
      child: Scaffold(
        body: akunState.when(
          loading: () => CustomScrollView(
            slivers: [
              sliverAppBar,
              const SliverFillRemaining(
                hasScrollBody: false,
                child: Center(child: CircularProgressIndicator()),
              ),
            ],
          ),
          error: (err, stack) => CustomScrollView(
            slivers: [
              sliverAppBar,
              SliverFillRemaining(
                hasScrollBody: false,
                child: Center(child: Text('Error: $err')),
              ),
            ],
          ),
          data: (akunList) {
            if (akunList.isEmpty) {
              return CustomScrollView(
                physics: CollapsingSliverAppBar.physicsFor(context),
                slivers: [
                  sliverAppBar,
                  const SliverFillRemaining(
                    hasScrollBody: false,
                    child: Center(child: Text('Belum ada akun')),
                  ),
                ],
              );
            }

            return LayoutBuilder(
              builder: (context, constraints) {
                final mediaPadding = MediaQuery.paddingOf(context);
                final w = (constraints.maxWidth - mediaPadding.horizontal)
                    .clamp(0.0, double.infinity);
                final minBodyHeight = CollapsingSliverAppBar.minBodyHeightFor(
                  context,
                  viewportHeight: constraints.maxHeight,
                  mediaPadding: mediaPadding,
                );
                final crossAxisCount = w > 1000 ? 4 : (w > 700 ? 3 : 2);
                return CustomScrollView(
                  physics: CollapsingSliverAppBar.physicsFor(context),
                  slivers: [
                    sliverAppBar,
                    SliverSafeArea(
                      top: false,
                      sliver: SliverToBoxAdapter(
                        child: ConstrainedBox(
                          constraints: BoxConstraints(minHeight: minBodyHeight),
                          child: GridView.builder(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            padding: const EdgeInsets.fromLTRB(12, 10, 12, 88),
                            gridDelegate:
                                SliverGridDelegateWithFixedCrossAxisCount(
                                  crossAxisCount: crossAxisCount,
                                  mainAxisExtent: 54,
                                  crossAxisSpacing: 8,
                                  mainAxisSpacing: 8,
                                ),
                            itemCount: akunList.length,
                            itemBuilder: (context, index) {
                              final akun = akunList[index];
                              final isDibekukan = akun.isDibekukan;
                              final isSelected = _selectedIds.contains(akun.id);

                              return Card.filled(
                                margin: EdgeInsets.zero,
                                clipBehavior: Clip.antiAlias,
                                color: isSelected
                                    ? colorScheme.primaryContainer
                                    : colorScheme.surfaceContainerHighest,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  side: isSelected
                                      ? BorderSide(
                                          color: colorScheme.primary,
                                          width: 1.5,
                                        )
                                      : BorderSide.none,
                                ),
                                child: InkWell(
                                  onLongPress: () => _toggleSelection(akun),
                                  onTap: _isSelectionMode
                                      ? () => _toggleSelection(akun)
                                      : null,
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 6,
                                    ),
                                    child: Row(
                                      children: [
                                        Expanded(
                                          child: Column(
                                            mainAxisAlignment:
                                                MainAxisAlignment.center,
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                akun.nama,
                                                maxLines: 1,
                                                softWrap: false,
                                                overflow: TextOverflow.fade,
                                                style: TextStyle(
                                                  fontSize: 14,
                                                  fontWeight: FontWeight.w600,
                                                  decoration: isDibekukan
                                                      ? TextDecoration
                                                            .lineThrough
                                                      : null,
                                                  color: isSelected
                                                      ? colorScheme
                                                            .onPrimaryContainer
                                                      : (isDibekukan
                                                            ? colorScheme
                                                                  .onSurfaceVariant
                                                            : null),
                                                ),
                                              ),
                                              if (isDibekukan)
                                                Text(
                                                  'Dibekukan',
                                                  maxLines: 1,
                                                  softWrap: false,
                                                  overflow: TextOverflow.fade,
                                                  style: TextStyle(
                                                    fontSize: 10.5,
                                                    color: colorScheme.error,
                                                  ),
                                                ),
                                            ],
                                          ),
                                        ),
                                        if (isSelected) ...[
                                          const SizedBox(width: 6),
                                          Icon(
                                            Icons.check_circle_rounded,
                                            size: 18,
                                            color: colorScheme.primary,
                                          ),
                                        ],
                                      ],
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                    ),
                  ],
                );
              },
            );
          },
        ),
        floatingActionButton: SafeArea(
          top: false,
          bottom: false,
          child: isSelecting
              ? _buildSelectionFabs(context, selectedAkun, colorScheme)
              : FloatingActionButton(
                  heroTag: 'fab_tambah_akun',
                  onPressed: () => _tampilFormTambahAkun(context, ref),
                  child: const Icon(Icons.add),
                ),
        ),
      ),
    );
  }

  Widget _buildSelectionFabs(
    BuildContext context,
    List<AkunModel> selectedAkun,
    ColorScheme colorScheme,
  ) {
    final isSingle = selectedAkun.length == 1;
    final singleAkun = isSingle ? selectedAkun.first : null;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (isSingle && singleAkun != null) ...[
          if (singleAkun.isDibekukan)
            FloatingActionButton.extended(
              heroTag: 'fab_pulihkan_akun',
              onPressed: () => _pulihkanAkun(context, ref, singleAkun),
              icon: const Icon(Icons.restore_rounded),
              label: const Text('Pulihkan'),
            )
          else
            FloatingActionButton.extended(
              heroTag: 'fab_edit_akun',
              onPressed: () => _tampilFormEditAkun(context, ref, singleAkun),
              icon: const Icon(Icons.edit_outlined),
              label: const Text('Edit'),
            ),
          const SizedBox(width: 12),
        ],
        FloatingActionButton.extended(
          heroTag: 'fab_hapus_akun',
          backgroundColor: colorScheme.errorContainer,
          foregroundColor: colorScheme.onErrorContainer,
          onPressed: () =>
              _cekDanHapusAtauBekukanBanyak(context, ref, selectedAkun),
          icon: const Icon(Icons.delete_outline),
          label: Text(
            selectedAkun.length > 1
                ? 'Hapus (${selectedAkun.length})'
                : 'Hapus',
          ),
        ),
      ],
    );
  }

  bool _isAkunDigunakan(
    AkunModel akun,
    List<TransaksiModel> transaksiList,
    List<UtangPiutangModel> utangList,
    List<TukarUangModel> tukarList,
  ) {
    final inTransaksi = transaksiList.any(
      (t) => t.akunSumberId == akun.id || t.akunTujuanId == akun.id,
    );
    if (inTransaksi) return true;
    final inUtang = utangList.any((u) => u.akunId == akun.id);
    if (inUtang) return true;
    return tukarList.any(
      (tk) => tk.akunDiberikanId == akun.id || tk.akunDiterimaId == akun.id,
    );
  }

  void _cekDanHapusAtauBekukanBanyak(
    BuildContext context,
    WidgetRef ref,
    List<AkunModel> selectedAkun,
  ) {
    if (selectedAkun.isEmpty) return;
    final transaksiList = ref.read(transaksiControllerProvider).value ?? [];
    final utangList = ref.read(utangPiutangControllerProvider).value ?? [];
    final tukarList = ref.read(tukarUangControllerProvider).value ?? [];

    if (selectedAkun.length == 1) {
      final akun = selectedAkun.first;
      final isDigunakan = _isAkunDigunakan(
        akun,
        transaksiList,
        utangList,
        tukarList,
      );
      if (isDigunakan) {
        if (akun.isDibekukan) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Akun "${akun.nama}" sudah dibekukan karena masih digunakan pada catatan',
              ),
            ),
          );
          _clearSelection();
        } else {
          _tampilDialogBekukanAkun(context, ref, akun);
        }
      } else {
        _tampilDialogHapusAkun(context, ref, akun);
      }
      return;
    }

    final bisaDihapus = <AkunModel>[];
    final harusDibekukan = <AkunModel>[];
    final sudahDibekukan = <AkunModel>[];

    for (final akun in selectedAkun) {
      if (_isAkunDigunakan(akun, transaksiList, utangList, tukarList)) {
        if (akun.isDibekukan) {
          sudahDibekukan.add(akun);
        } else {
          harusDibekukan.add(akun);
        }
      } else {
        bisaDihapus.add(akun);
      }
    }

    if (bisaDihapus.isEmpty && harusDibekukan.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Semua akun terpilih sudah dibekukan karena masih digunakan pada catatan',
          ),
        ),
      );
      _clearSelection();
      return;
    }

    if (bisaDihapus.isEmpty) {
      final buffer = StringBuffer();
      buffer.writeln(
        '${harusDibekukan.length} akun tidak bisa dihapus karena terikat pada transaksi/utang/tukar uang dan akan dibekukan:',
      );
      buffer.writeln();
      for (final a in harusDibekukan) {
        buffer.writeln('• ${a.nama}');
      }
      showDialog<void>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Akun Sedang Digunakan'),
          content: SingleChildScrollView(child: Text(buffer.toString().trim())),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () async {
                await ref
                    .read(akunControllerProvider.notifier)
                    .updateBanyakAkun(
                      harusDibekukan
                          .map((a) => a.copyWith(isDibekukan: true))
                          .toList(),
                    );
                if (dialogContext.mounted) {
                  Navigator.pop(dialogContext);
                }
                if (mounted) {
                  _clearSelection();
                }
              },
              child: const Text('Bekukan'),
            ),
          ],
        ),
      );
      return;
    }

    _tampilDialogHapusBatchAkun(
      context,
      ref,
      bisaDihapus: bisaDihapus,
      harusDibekukan: harusDibekukan,
      sudahDibekukan: sudahDibekukan,
    );
  }

  void _tampilDialogHapusBatchAkun(
    BuildContext context,
    WidgetRef ref, {
    required List<AkunModel> bisaDihapus,
    required List<AkunModel> harusDibekukan,
    required List<AkunModel> sudahDibekukan,
  }) {
    bool isChecked = false;
    final textController = TextEditingController();
    final hasFreeze = harusDibekukan.isNotEmpty || sudahDibekukan.isNotEmpty;
    final title = hasFreeze
        ? 'Hapus & Bekukan Akun'
        : 'Hapus ${bisaDihapus.length} Akun';
    final buffer = StringBuffer();
    if (hasFreeze) {
      buffer.writeln('Akan dihapus permanen (${bisaDihapus.length}):');
      for (final a in bisaDihapus) {
        buffer.writeln('• ${a.nama}');
      }
      if (harusDibekukan.isNotEmpty) {
        buffer.writeln();
        buffer.writeln(
          'Sedang digunakan, akan dibekukan (${harusDibekukan.length}):',
        );
        for (final a in harusDibekukan) {
          buffer.writeln('• ${a.nama}');
        }
      }
      if (sudahDibekukan.isNotEmpty) {
        buffer.writeln();
        buffer.writeln(
          'Sudah dibekukan (${sudahDibekukan.length}): ${sudahDibekukan.map((a) => a.nama).join(', ')}',
        );
      }
    } else {
      buffer.writeln(
        'Apakah Anda yakin ingin menghapus permanen ${bisaDihapus.length} akun berikut?',
      );
      buffer.writeln();
      for (final a in bisaDihapus) {
        buffer.writeln('• ${a.nama}');
      }
    }

    showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (contextState, setStateDialog) {
          return AlertDialog(
            title: Text(title),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(buffer.toString().trim()),
                  const SizedBox(height: 12),
                  CheckboxListTile(
                    title: const Text(
                      'Saya paham akun tersebut akan dihapus permanen',
                    ),
                    value: isChecked,
                    onChanged: (val) =>
                        setStateDialog(() => isChecked = val ?? false),
                    controlAffinity: ListTileControlAffinity.leading,
                    contentPadding: EdgeInsets.zero,
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: textController,
                    maxLength: 20,
                    decoration: const InputDecoration(
                      labelText: 'Ketik "HAPUS" untuk konfirmasi',
                      counterText: '',
                    ),
                    onChanged: (val) => setStateDialog(() {}),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext),
                child: const Text('Batal'),
              ),
              FilledButton(
                onPressed: (isChecked && textController.text == 'HAPUS')
                    ? () async {
                        final notifier = ref.read(
                          akunControllerProvider.notifier,
                        );
                        await notifier.hapusBanyakAkun(
                          bisaDihapus.map((a) => a.id).toList(),
                        );
                        if (harusDibekukan.isNotEmpty) {
                          await notifier.updateBanyakAkun(
                            harusDibekukan
                                .map((a) => a.copyWith(isDibekukan: true))
                                .toList(),
                          );
                        }
                        if (dialogContext.mounted) {
                          Navigator.pop(dialogContext);
                        }
                        if (mounted) {
                          _clearSelection();
                        }
                      }
                    : null,
                child: Text(hasFreeze ? 'Lanjutkan' : 'Hapus'),
              ),
            ],
          );
        },
      ),
    );
  }

  void _tampilDialogBekukanAkun(
    BuildContext context,
    WidgetRef ref,
    AkunModel akun,
  ) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Akun Sedang Digunakan'),
        content: Text(
          'Akun "${akun.nama}" tidak bisa dihapus karena terikat pada transaksi atau utang/piutang.\n\nApakah Anda ingin membekukannya? (Akun tidak akan muncul di form input baru)',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () {
              final akunDibekukan = akun.copyWith(isDibekukan: true);
              ref
                  .read(akunControllerProvider.notifier)
                  .updateAkun(akunDibekukan);
              Navigator.pop(dialogContext);
              _clearSelection();
            },
            child: const Text('Bekukan'),
          ),
        ],
      ),
    );
  }

  void _pulihkanAkun(BuildContext context, WidgetRef ref, AkunModel akun) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Pulihkan Akun'),
        content: Text(
          'Apakah Anda yakin ingin memulihkan akun "${akun.nama}"? Akun ini akan kembali muncul di form transaksi.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () {
              final akunDipulihkan = akun.copyWith(isDibekukan: false);
              ref
                  .read(akunControllerProvider.notifier)
                  .updateAkun(akunDipulihkan);

              Navigator.pop(dialogContext);
              _clearSelection();

              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Akun berhasil dipulihkan')),
                );
              }
            },
            child: const Text('Pulihkan'),
          ),
        ],
      ),
    );
  }

  void _tampilFormTambahAkun(BuildContext context, WidgetRef ref) {
    final namaController = TextEditingController();
    showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (contextState, setStateDialog) => AlertDialog(
          title: const Text('Tambah Akun Baru'),
          content: TextField(
            controller: namaController,
            maxLength: 16,
            decoration: const InputDecoration(labelText: 'Nama akun'),
            onChanged: (val) => setStateDialog(() {}),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: (namaController.text.trim().isNotEmpty)
                  ? () {
                      final namaBaru = _autoFormatNama(namaController.text);
                      if (namaBaru.isEmpty) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Nama tidak valid')),
                        );
                        return;
                      }

                      final currentAkun =
                          ref.read(akunControllerProvider).value ?? [];
                      final isDuplicate = currentAkun.any(
                        (a) => a.nama.toLowerCase() == namaBaru.toLowerCase(),
                      );

                      if (isDuplicate) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Nama akun sudah digunakan'),
                          ),
                        );
                        return;
                      }

                      final akun = AkunModel(
                        id: DateTime.now().millisecondsSinceEpoch.toString(),
                        nama: namaBaru,
                        isDibekukan: false,
                      );
                      ref
                          .read(akunControllerProvider.notifier)
                          .tambahAkun(akun);
                      Navigator.pop(dialogContext);
                    }
                  : null,
              child: const Text('Simpan'),
            ),
          ],
        ),
      ),
    );
  }

  void _tampilFormEditAkun(
    BuildContext context,
    WidgetRef ref,
    AkunModel akunLama,
  ) {
    final namaController = TextEditingController(text: akunLama.nama);
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Edit Akun'),
        content: TextField(
          controller: namaController,
          maxLength: 16,
          decoration: const InputDecoration(labelText: 'Nama akun'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () {
              final namaEdit = _autoFormatNama(namaController.text);
              if (namaEdit.isEmpty) return;

              final currentAkun = ref.read(akunControllerProvider).value ?? [];
              final isDuplicate = currentAkun.any(
                (a) =>
                    a.id != akunLama.id &&
                    a.nama.toLowerCase() == namaEdit.toLowerCase(),
              );

              if (isDuplicate) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Nama akun sudah digunakan')),
                );
                return;
              }

              final akunUpdate = akunLama.copyWith(nama: namaEdit);
              ref.read(akunControllerProvider.notifier).updateAkun(akunUpdate);
              Navigator.pop(dialogContext);
              _clearSelection();
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
  }

  void _tampilDialogHapusAkun(
    BuildContext context,
    WidgetRef ref,
    AkunModel akun,
  ) {
    bool isChecked = false;
    final textController = TextEditingController();
    showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (contextState, setStateDialog) {
          return AlertDialog(
            title: const Text('Hapus Akun'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Apakah Anda yakin ingin menghapus permanen akun "${akun.nama}"?',
                ),
                const SizedBox(height: 16),
                CheckboxListTile(
                  title: const Text(
                    'Saya paham akun ini akan dihapus permanen',
                  ),
                  value: isChecked,
                  onChanged: (val) =>
                      setStateDialog(() => isChecked = val ?? false),
                  controlAffinity: ListTileControlAffinity.leading,
                  contentPadding: EdgeInsets.zero,
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: textController,
                  maxLength: 20,
                  decoration: const InputDecoration(
                    labelText: 'Ketik "HAPUS" untuk konfirmasi',
                    counterText: '',
                  ),
                  onChanged: (val) => setStateDialog(() {}),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext),
                child: const Text('Batal'),
              ),
              FilledButton(
                onPressed: (isChecked && textController.text == 'HAPUS')
                    ? () {
                        ref
                            .read(akunControllerProvider.notifier)
                            .hapusAkun(akun.id);
                        Navigator.pop(dialogContext);
                        _clearSelection();
                      }
                    : null,
                child: const Text('Hapus'),
              ),
            ],
          );
        },
      ),
    );
  }

  String _autoFormatNama(String input) {
    String res = input.replaceAll(RegExp(r'[\\/:*?"<>|~#%&{}$]'), '');
    res = res.replaceAll(RegExp(r'\s{2,}'), ' ');
    res = res.replaceFirst(RegExp(r'^\.+'), '');
    return res.trim();
  }
}
