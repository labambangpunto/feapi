import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../controllers/label_controller.dart';
import '../controllers/transaksi_controller.dart';
import '../models/label_model.dart';
import '../models/transaksi_model.dart';
import '../utils/app_typography.dart';

class KelolaLabelScreen extends ConsumerStatefulWidget {
  final TipeLabel? initialTipe;

  const KelolaLabelScreen({super.key, this.initialTipe});

  @override
  ConsumerState<KelolaLabelScreen> createState() => _KelolaLabelScreenState();
}

class _KelolaLabelScreenState extends ConsumerState<KelolaLabelScreen>
    with SingleTickerProviderStateMixin {
  static const int _maxBatchDelete = 5;

  late final TabController _tabController;
  final Set<String> _selectedIds = {};

  TipeLabel get _activeTipe =>
      _tabController.index == 1 ? TipeLabel.pemasukan : TipeLabel.pengeluaran;

  bool get _isSelectionMode => _selectedIds.isNotEmpty;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(
      length: 2,
      initialIndex: widget.initialTipe == TipeLabel.pemasukan ? 1 : 0,
      vsync: this,
    );
    _tabController.addListener(_onTabChanged);
  }

  void _onTabChanged() {
    if (_selectedIds.isNotEmpty) {
      setState(() => _selectedIds.clear());
    }
  }

  @override
  void dispose() {
    _tabController.removeListener(_onTabChanged);
    _tabController.dispose();
    super.dispose();
  }

  void _clearSelection() {
    if (_selectedIds.isNotEmpty) {
      setState(() => _selectedIds.clear());
    }
  }

  void _toggleSelection(LabelModel label) {
    setState(() {
      if (_selectedIds.contains(label.id)) {
        _selectedIds.remove(label.id);
      } else {
        if (_selectedIds.length >= _maxBatchDelete) {
          ScaffoldMessenger.of(context).hideCurrentSnackBar();
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'Maksimal $_maxBatchDelete label dapat dipilih sekaligus',
              ),
            ),
          );
          return;
        }
        _selectedIds.add(label.id);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final labelState = ref.watch(labelControllerProvider);
    final allLabels = labelState.value ?? [];
    final selectedLabels = allLabels
        .where((l) => _selectedIds.contains(l.id) && l.tipe == _activeTipe)
        .toList();
    final isSelecting = selectedLabels.isNotEmpty;
    final colorScheme = Theme.of(context).colorScheme;
    final totalDibekukan = allLabels.where((l) => l.isDibekukan).length;

    return PopScope(
      canPop: !isSelecting,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop && isSelecting) {
          _clearSelection();
        }
      },
      child: Scaffold(
        appBar: AppBar(
          leading: isSelecting
              ? IconButton(
                  tooltip: 'Batal pilih',
                  icon: const Icon(Icons.close),
                  onPressed: _clearSelection,
                )
              : null,
          title: isSelecting
              ? Text('${selectedLabels.length}/$_maxBatchDelete dipilih')
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      'Kelola Label',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.appBarHeadingStyle,
                    ),
                    Text(
                      totalDibekukan > 0
                          ? 'Total ${allLabels.length} label • $totalDibekukan dibekukan'
                          : 'Total ${allLabels.length} label',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
          bottom: TabBar(
            controller: _tabController,
            tabs: const [
              Tab(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.arrow_upward, size: 18, color: Colors.red),
                    SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        'Pengeluaran',
                        maxLines: 1,
                        softWrap: false,
                        overflow: TextOverflow.fade,
                      ),
                    ),
                  ],
                ),
              ),
              Tab(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.arrow_downward, size: 18, color: Colors.green),
                    SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        'Pemasukan',
                        maxLines: 1,
                        softWrap: false,
                        overflow: TextOverflow.fade,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        body: SafeArea(
          child: labelState.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (err, stack) => Center(child: Text('Error: $err')),
            data: (labelList) {
              final pengeluaranLabels = labelList
                  .where((l) => l.tipe == TipeLabel.pengeluaran)
                  .toList();
              final pemasukanLabels = labelList
                  .where((l) => l.tipe == TipeLabel.pemasukan)
                  .toList();

              return TabBarView(
                controller: _tabController,
                children: [
                  _buildLabelListView(
                    context,
                    pengeluaranLabels,
                    TipeLabel.pengeluaran,
                  ),
                  _buildLabelListView(
                    context,
                    pemasukanLabels,
                    TipeLabel.pemasukan,
                  ),
                ],
              );
            },
          ),
        ),
        floatingActionButton: SafeArea(
          top: false,
          bottom: false,
          child: isSelecting
              ? _buildSelectionFabs(context, selectedLabels, colorScheme)
              : FloatingActionButton(
                  heroTag: 'fab_tambah_label',
                  onPressed: () =>
                      _tampilFormFormLabel(context, ref, tipe: _activeTipe),
                  child: const Icon(Icons.add),
                ),
        ),
      ),
    );
  }

  Widget _buildSelectionFabs(
    BuildContext context,
    List<LabelModel> selectedLabels,
    ColorScheme colorScheme,
  ) {
    final isSingle = selectedLabels.length == 1;
    final singleLabel = isSingle ? selectedLabels.first : null;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (isSingle && singleLabel != null) ...[
          if (singleLabel.isDibekukan)
            FloatingActionButton.extended(
              heroTag: 'fab_pulihkan_label',
              onPressed: () => _pulihkanLabel(context, ref, singleLabel),
              icon: const Icon(Icons.restore_rounded),
              label: const Text('Pulihkan'),
            )
          else
            FloatingActionButton.extended(
              heroTag: 'fab_edit_label',
              onPressed: () => _tampilFormFormLabel(
                context,
                ref,
                tipe: singleLabel.tipe,
                dataEdit: singleLabel,
              ),
              icon: const Icon(Icons.edit_outlined),
              label: const Text('Edit'),
            ),
          const SizedBox(width: 12),
        ],
        FloatingActionButton.extended(
          heroTag: 'fab_hapus_label',
          backgroundColor: colorScheme.errorContainer,
          foregroundColor: colorScheme.onErrorContainer,
          onPressed: () => _cekDanHapusAtauBekukanBanyak(
            context,
            ref,
            selectedLabels,
          ),
          icon: const Icon(Icons.delete_outline),
          label: Text(
            selectedLabels.length > 1
                ? 'Hapus (${selectedLabels.length})'
                : 'Hapus',
          ),
        ),
      ],
    );
  }

  Widget _buildLabelListView(
    BuildContext context,
    List<LabelModel> labelList,
    TipeLabel tipe,
  ) {
    if (labelList.isEmpty) {
      return Center(
        child: Text(
          tipe == TipeLabel.pengeluaran
              ? 'Belum ada label pengeluaran'
              : 'Belum ada label pemasukan',
        ),
      );
    }

    final colorScheme = Theme.of(context).colorScheme;
    final tipeText = tipe == TipeLabel.pengeluaran
        ? 'pengeluaran'
        : 'pemasukan';
    final dibekukanCount = labelList.where((l) => l.isDibekukan).length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
          child: Text(
            dibekukanCount > 0
                ? '${labelList.length} label $tipeText • $dibekukanCount dibekukan'
                : '${labelList.length} label $tipeText',
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: colorScheme.onSurfaceVariant,
            ),
          ),
        ),
        Expanded(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final w = constraints.maxWidth;
              final crossAxisCount = w > 1000 ? 4 : (w > 700 ? 3 : 2);
              return GridView.builder(
                padding: const EdgeInsets.fromLTRB(12, 6, 12, 88),
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: crossAxisCount,
                  mainAxisExtent: 54,
                  crossAxisSpacing: 8,
                  mainAxisSpacing: 8,
                ),
                itemCount: labelList.length,
                itemBuilder: (context, index) {
                  final label = labelList[index];
                  final isDibekukan = label.isDibekukan;
                  final isSelected = _selectedIds.contains(label.id);

                  return Card.filled(
                    margin: EdgeInsets.zero,
                    clipBehavior: Clip.antiAlias,
                    color: isSelected
                        ? colorScheme.primaryContainer
                        : colorScheme.surfaceContainerHighest,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                      side: isSelected
                          ? BorderSide(color: colorScheme.primary, width: 1.5)
                          : BorderSide.none,
                    ),
                    child: InkWell(
                      onLongPress: () => _toggleSelection(label),
                      onTap: _isSelectionMode
                          ? () => _toggleSelection(label)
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
                                mainAxisAlignment: MainAxisAlignment.center,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    label.nama,
                                    maxLines: 1,
                                    softWrap: false,
                                    overflow: TextOverflow.fade,
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: isSelected
                                          ? FontWeight.w600
                                          : FontWeight.w500,
                                      decoration: isDibekukan
                                          ? TextDecoration.lineThrough
                                          : null,
                                      color: isSelected
                                          ? colorScheme.onPrimaryContainer
                                          : (isDibekukan
                                                ? colorScheme.onSurfaceVariant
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
              );
            },
          ),
        ),
      ],
    );
  }

  bool _isLabelUsedInTransaksi(
    LabelModel label,
    List<TransaksiModel> transaksiList,
  ) {
    return transaksiList.any((t) {
      if (t.tipe == TipeTransaksi.transfer) return false;
      if (t.labelId == null || t.labelId!.isEmpty) return false;
      final labels = t.labelId!.split(',');
      return labels.contains(label.id);
    });
  }

  void _cekDanHapusAtauBekukanBanyak(
    BuildContext context,
    WidgetRef ref,
    List<LabelModel> selectedLabels,
  ) {
    if (selectedLabels.isEmpty) return;
    final transaksiList = ref.read(transaksiControllerProvider).value ?? [];

    if (selectedLabels.length == 1) {
      final label = selectedLabels.first;
      final isDigunakan = _isLabelUsedInTransaksi(label, transaksiList);
      if (isDigunakan) {
        if (label.isDibekukan) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Label "${label.nama}" sudah dibekukan karena masih digunakan pada transaksi',
              ),
            ),
          );
          _clearSelection();
        } else {
          _tampilDialogBekukanLabel(context, ref, label);
        }
      } else {
        _tampilDialogHapusLabel(context, ref, label);
      }
      return;
    }

    final bisaDihapus = <LabelModel>[];
    final harusDibekukan = <LabelModel>[];
    final sudahDibekukan = <LabelModel>[];

    for (final label in selectedLabels) {
      if (_isLabelUsedInTransaksi(label, transaksiList)) {
        if (label.isDibekukan) {
          sudahDibekukan.add(label);
        } else {
          harusDibekukan.add(label);
        }
      } else {
        bisaDihapus.add(label);
      }
    }

    if (bisaDihapus.isEmpty && harusDibekukan.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Semua label terpilih sudah dibekukan karena masih digunakan pada transaksi',
          ),
        ),
      );
      _clearSelection();
      return;
    }

    final String title;
    final String actionText;
    final buffer = StringBuffer();

    if (harusDibekukan.isEmpty && sudahDibekukan.isEmpty) {
      title = 'Hapus ${bisaDihapus.length} Label';
      actionText = 'Hapus';
      buffer.writeln(
        'Apakah Anda yakin ingin menghapus ${bisaDihapus.length} label berikut?',
      );
      buffer.writeln();
      for (final l in bisaDihapus) {
        buffer.writeln('• ${l.nama}');
      }
    } else if (bisaDihapus.isEmpty) {
      title = 'Label Sedang Digunakan';
      actionText = 'Bekukan';
      buffer.writeln(
        '${harusDibekukan.length} label tidak bisa dihapus karena terikat pada transaksi dan akan dibekukan:',
      );
      buffer.writeln();
      for (final l in harusDibekukan) {
        buffer.writeln('• ${l.nama}');
      }
    } else {
      title = 'Hapus & Bekukan Label';
      actionText = 'Lanjutkan';
      buffer.writeln('Akan dihapus (${bisaDihapus.length}):');
      for (final l in bisaDihapus) {
        buffer.writeln('• ${l.nama}');
      }
      if (harusDibekukan.isNotEmpty) {
        buffer.writeln();
        buffer.writeln(
          'Sedang digunakan, akan dibekukan (${harusDibekukan.length}):',
        );
        for (final l in harusDibekukan) {
          buffer.writeln('• ${l.nama}');
        }
      }
      if (sudahDibekukan.isNotEmpty) {
        buffer.writeln();
        buffer.writeln(
          'Sudah dibekukan (${sudahDibekukan.length}): ${sudahDibekukan.map((l) => l.nama).join(', ')}',
        );
      }
    }

    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(title),
        content: SingleChildScrollView(child: Text(buffer.toString().trim())),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () async {
              final notifier = ref.read(labelControllerProvider.notifier);
              if (bisaDihapus.isNotEmpty) {
                await notifier.hapusBanyakLabel(
                  bisaDihapus.map((l) => l.id).toList(),
                );
              }
              if (harusDibekukan.isNotEmpty) {
                await notifier.updateBanyakLabel(
                  harusDibekukan
                      .map((l) => l.copyWith(isDibekukan: true))
                      .toList(),
                );
              }
              if (dialogContext.mounted) {
                Navigator.pop(dialogContext);
              }
              if (mounted) {
                _clearSelection();
              }
            },
            child: Text(actionText),
          ),
        ],
      ),
    );
  }

  void _tampilDialogBekukanLabel(
    BuildContext context,
    WidgetRef ref,
    LabelModel label,
  ) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Label Sedang Digunakan'),
        content: Text(
          'Label "${label.nama}" tidak bisa dihapus karena terikat pada transaksi.\n\nApakah Anda ingin membekukannya? (Label tidak akan muncul di form input baru)',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () {
              final labelDibekukan = label.copyWith(isDibekukan: true);
              ref
                  .read(labelControllerProvider.notifier)
                  .updateLabel(labelDibekukan);
              Navigator.pop(dialogContext);
              _clearSelection();
            },
            child: const Text('Bekukan'),
          ),
        ],
      ),
    );
  }

  void _pulihkanLabel(BuildContext context, WidgetRef ref, LabelModel label) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Pulihkan Label'),
        content: Text(
          'Apakah Anda yakin ingin memulihkan label "${label.nama}"? Label ini akan kembali muncul di form transaksi.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () {
              final labelDipulihkan = label.copyWith(isDibekukan: false);
              ref
                  .read(labelControllerProvider.notifier)
                  .updateLabel(labelDipulihkan);

              Navigator.pop(dialogContext);
              _clearSelection();

              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Label berhasil dipulihkan')),
                );
              }
            },
            child: const Text('Pulihkan'),
          ),
        ],
      ),
    );
  }

  void _tampilFormFormLabel(
    BuildContext context,
    WidgetRef ref, {
    required TipeLabel tipe,
    LabelModel? dataEdit,
  }) {
    final namaController = TextEditingController(text: dataEdit?.nama ?? '');
    final targetTipe = dataEdit?.tipe ?? tipe;
    final tipeText = targetTipe == TipeLabel.pengeluaran
        ? 'Pengeluaran'
        : 'Pemasukan';

    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(
          dataEdit == null
              ? 'Tambah Label $tipeText'
              : 'Edit Label $tipeText',
        ),
        content: TextField(
          controller: namaController,
          maxLength: 16,
          decoration: InputDecoration(labelText: 'Nama label $tipeText'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () {
              final namaLabel = _autoFormatNama(namaController.text);
              if (namaLabel.isEmpty) return;

              final currentLabel =
                  ref.read(labelControllerProvider).value ?? [];
              final isDuplicate = currentLabel.any(
                (l) =>
                    l.tipe == targetTipe &&
                    l.id != dataEdit?.id &&
                    l.nama.toLowerCase() == namaLabel.toLowerCase(),
              );

              if (isDuplicate) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      'Nama label sudah digunakan di label $tipeText',
                    ),
                  ),
                );
                return;
              }

              final label = LabelModel(
                id:
                    dataEdit?.id ??
                    DateTime.now().millisecondsSinceEpoch.toString(),
                nama: namaLabel,
                tipe: targetTipe,
                isDibekukan: dataEdit?.isDibekukan ?? false,
              );

              if (dataEdit != null) {
                ref.read(labelControllerProvider.notifier).updateLabel(label);
                _clearSelection();
              } else {
                ref.read(labelControllerProvider.notifier).tambahLabel(label);
              }
              Navigator.pop(dialogContext);
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
  }

  void _tampilDialogHapusLabel(
    BuildContext context,
    WidgetRef ref,
    LabelModel label,
  ) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus Label'),
        content: Text(
          'Apakah Anda yakin ingin menghapus label "${label.nama}"?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () {
              ref.read(labelControllerProvider.notifier).hapusLabel(label.id);
              Navigator.pop(dialogContext);
              _clearSelection();
            },
            child: const Text('Hapus'),
          ),
        ],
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
