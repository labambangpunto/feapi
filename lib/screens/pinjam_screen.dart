import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:material_ui/material_ui.dart';

import '../controllers/pinjam_barang_controller.dart';
import '../models/pinjam_barang_model.dart';
import '../utils/dialog_controller_scope.dart';
import '../utils/monthly_freeze_guard.dart';
import '../widgets/collapsing_sliver_app_bar.dart';
import 'analisa_pinjam_screen.dart';
import 'capaian_bulan_lalu_screen.dart';
import 'form_pinjam_barang.dart';

final pinjamSelectedMonthProvider = StateProvider<DateTime>((ref) {
  final now = DateTime.now();
  return DateTime(now.year, now.month);
});
final pinjamIsFilterActiveProvider = StateProvider<bool>((ref) => false);
final pinjamFilterKataKunciProvider = StateProvider<String>((ref) => '');
final pinjamFilterNamaProvider = StateProvider<String?>((ref) => null);
final pinjamFilterTipeProvider = StateProvider<TipePinjamBarang?>(
  (ref) => null,
);
final pinjamFilterStatusSelesaiProvider = StateProvider<bool?>((ref) => null);

class PinjamScreen extends ConsumerStatefulWidget {
  const PinjamScreen({super.key});

  @override
  ConsumerState<PinjamScreen> createState() => _PinjamScreenState();
}

class _PinjamScreenState extends ConsumerState<PinjamScreen> {
  final Set<String> _expandedSelesaiIds = {};

  void _toggleExpandedSelesai(String id) {
    setState(() {
      if (_expandedSelesaiIds.contains(id)) {
        _expandedSelesaiIds.remove(id);
      } else {
        _expandedSelesaiIds.add(id);
      }
    });
  }

  static const _bulanMap = [
    '',
    'Januari',
    'Februari',
    'Maret',
    'April',
    'Mei',
    'Juni',
    'Juli',
    'Agustus',
    'September',
    'Oktober',
    'November',
    'Desember',
  ];

  static const _bulanShortMap = [
    '',
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'Mei',
    'Jun',
    'Jul',
    'Agt',
    'Sep',
    'Okt',
    'Nov',
    'Des',
  ];

  static const _hariMap = [
    '',
    'Senin',
    'Selasa',
    'Rabu',
    'Kamis',
    'Jumat',
    'Sabtu',
    'Minggu',
  ];

  String _formatHeadingTanggal(DateTime dt) {
    return '${_hariMap[dt.weekday]}, ${dt.day.toString().padLeft(2, '0')} ${_bulanMap[dt.month]} ${dt.year}';
  }

  String _formatShortDate(DateTime dt) {
    return '${dt.day.toString().padLeft(2, '0')}/${dt.month.toString().padLeft(2, '0')}/${dt.year}';
  }

  bool _isOverdue(DateTime tenggat, bool isSelesai) {
    if (isSelesai) return false;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final due = DateTime(tenggat.year, tenggat.month, tenggat.day);
    return due.isBefore(today);
  }

  @override
  Widget build(BuildContext context) {
    final rootColorScheme = Theme.of(context).colorScheme;

    final state = ref.watch(pinjamBarangControllerProvider);
    final selectedMonth = ref.watch(pinjamSelectedMonthProvider);
    final isFilterActive = ref.watch(pinjamIsFilterActiveProvider);
    final filterKataKunci = ref.watch(pinjamFilterKataKunciProvider);
    final filterNama = ref.watch(pinjamFilterNamaProvider);
    final filterTipe = ref.watch(pinjamFilterTipeProvider);
    final filterStatusSelesai = ref.watch(pinjamFilterStatusSelesaiProvider);

    final allItems = state.value ?? [];
    final nowMonth = DateTime(DateTime.now().year, DateTime.now().month);
    final selectedMonthKey = DateTime(selectedMonth.year, selectedMonth.month);
    final isCurrentMonth = selectedMonthKey == nowMonth;
    final availableMonths = {
      nowMonth,
      selectedMonthKey,
      ...allItems.map((e) => DateTime(e.waktu.year, e.waktu.month)),
    }.toList()..sort((a, b) => b.compareTo(a));
    final displayMonth =
        '${_bulanShortMap[selectedMonthKey.month]} ${selectedMonthKey.year}';
    final appBarTitle = 'Pinjam Barang $displayMonth';

    final hasMonthData = allItems.any(
      (e) =>
          e.waktu.year == selectedMonthKey.year &&
          e.waktu.month == selectedMonthKey.month,
    );
    final hasActiveFilter =
        isFilterActive ||
        filterKataKunci.isNotEmpty ||
        filterNama != null ||
        filterTipe != null ||
        filterStatusSelesai != null;

    final sliverAppBar = CollapsingSliverAppBar(
      title: appBarTitle,
      expandedTitle: 'Pinjam Barang',
      subtitle: hasActiveFilter ? 'Filter aktif' : null,
      subtitleColor: rootColorScheme.primary,
    );

    return Scaffold(
      body: state.when(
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
        data: (listData) {
          // 1. Terapkan Cakupan Murni 1 Bulan (identik dengan Transaksi & Tukar Uang)
          var filteredList = listData
              .where(
                (e) =>
                    e.waktu.year == selectedMonthKey.year &&
                    e.waktu.month == selectedMonthKey.month,
              )
              .toList();

          // 2. Terapkan Filter Kriteria (hanya pada cakupan murni 1 bulan)
          if (filterNama != null && filterNama.isNotEmpty) {
            final targetNama = filterNama.trim().toLowerCase();
            filteredList = filteredList
                .where((e) => e.pihakTerkait.trim().toLowerCase() == targetNama)
                .toList();
          }

          if (filterStatusSelesai != null) {
            filteredList = filteredList
                .where((e) => e.isSelesai == filterStatusSelesai)
                .toList();
          }
          if (filterTipe != null) {
            filteredList = filteredList
                .where((e) => e.tipe == filterTipe)
                .toList();
          }
          if (filterKataKunci.isNotEmpty) {
            final query = filterKataKunci.toLowerCase();
            filteredList = filteredList
                .where(
                  (e) =>
                      e.namaBarang.toLowerCase().contains(query) ||
                      e.catatan.toLowerCase().contains(query),
                )
                .toList();
          }

          // 3. Riwayat belum dikembalikan dari bulan-bulan sebelumnya (terpisah dari filter 1 bulan)
          final carryOverList = (isCurrentMonth && !hasActiveFilter)
              ? (listData
                    .where(
                      (e) =>
                          !e.isSelesai &&
                          DateTime(
                            e.waktu.year,
                            e.waktu.month,
                          ).isBefore(selectedMonthKey),
                    )
                    .toList()
                  ..sort((a, b) => b.waktu.compareTo(a.waktu)))
              : <PinjamBarangModel>[];

          filteredList.sort((a, b) => b.waktu.compareTo(a.waktu));

          return LayoutBuilder(
            builder: (context, constraints) {
              final mediaPadding = MediaQuery.paddingOf(context);
              final w = (constraints.maxWidth - mediaPadding.horizontal).clamp(
                0.0,
                double.infinity,
              );
              final minBodyHeight = CollapsingSliverAppBar.minBodyHeightFor(
                context,
                viewportHeight: constraints.maxHeight,
                mediaPadding: mediaPadding,
              );
              final isDesktop = w > 1000;
              final isTablet = w > 600 && w <= 1000;
              final crossAxisCount = isDesktop ? 4 : (isTablet ? 2 : 1);

              int countMeminjamkan = 0;
              int unitMeminjamkan = 0;
              int countDipinjamkan = 0;
              int unitDipinjamkan = 0;

              for (final item in filteredList) {
                if (item.tipe == TipePinjamBarang.meminjamkan) {
                  countMeminjamkan++;
                  unitMeminjamkan += item.kuantitas;
                } else {
                  countDipinjamkan++;
                  unitDipinjamkan += item.kuantitas;
                }
              }

              final Map<String, List<PinjamBarangModel>> groupedData = {};
              for (final item in filteredList) {
                final dateKey =
                    '${item.waktu.year}-${item.waktu.month}-${item.waktu.day}';
                groupedData.putIfAbsent(dateKey, () => []).add(item);
              }

              Widget buildGroupCard({
                required String heading,
                required List<PinjamBarangModel> items,
              }) {
                return Padding(
                  padding: const EdgeInsets.fromLTRB(8, 15, 8, 2),
                  child: Card.filled(
                    margin: EdgeInsets.zero,
                    color: rootColorScheme.surfaceContainerLow,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: Padding(
                      padding: const EdgeInsets.all(7),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Padding(
                            padding: const EdgeInsets.fromLTRB(4, 2, 4, 8),
                            child: Text(
                              heading,
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                                color: rootColorScheme.onSurfaceVariant,
                              ),
                            ),
                          ),
                          if (crossAxisCount == 1)
                            for (int i = 0; i < items.length; i++) ...[
                              if (i > 0) const SizedBox(height: 8),
                              _buildItemCard(context, items[i]),
                            ]
                          else
                            for (
                              int rowIndex = 0;
                              rowIndex <
                                  (items.length + crossAxisCount - 1) ~/
                                      crossAxisCount;
                              rowIndex++
                            ) ...[
                              if (rowIndex > 0) const SizedBox(height: 8),
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  for (
                                    int col = 0;
                                    col < crossAxisCount;
                                    col++
                                  ) ...[
                                    if (col > 0) const SizedBox(width: 8),
                                    Expanded(
                                      child:
                                          (rowIndex * crossAxisCount + col) <
                                              items.length
                                          ? _buildItemCard(
                                              context,
                                              items[rowIndex * crossAxisCount +
                                                  col],
                                            )
                                          : const SizedBox.shrink(),
                                    ),
                                  ],
                                ],
                              ),
                            ],
                        ],
                      ),
                    ),
                  ),
                );
              }

              return CustomScrollView(
                physics: CollapsingSliverAppBar.physicsFor(context),
                slivers: [
                  sliverAppBar,
                  SliverSafeArea(
                    top: false,
                    sliver: SliverToBoxAdapter(
                      child: ConstrainedBox(
                        constraints: BoxConstraints(minHeight: minBodyHeight),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            if (carryOverList.isNotEmpty)
                              buildGroupCard(
                                heading:
                                    'Belum Dikembalikan (Bulan Sebelumnya)',
                                items: carryOverList,
                              ),
                            for (final entry in groupedData.entries)
                              buildGroupCard(
                                heading: _formatHeadingTanggal(
                                  entry.value.first.waktu,
                                ),
                                items: entry.value,
                              ),
                            if (filteredList.isNotEmpty)
                              Padding(
                                padding: const EdgeInsets.fromLTRB(
                                  16,
                                  16,
                                  16,
                                  104,
                                ),
                                child: Card(
                                  clipBehavior: Clip.antiAlias,
                                  color:
                                      rootColorScheme.surfaceContainerHighest,
                                  child: InkWell(
                                    onTap: () {
                                      Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (_) =>
                                              const AnalisaPinjamScreen(),
                                        ),
                                      );
                                    },
                                    child: Padding(
                                      padding: const EdgeInsets.all(16.0),
                                      child: Column(
                                        children: [
                                          const Text(
                                            'Ringkasan Pinjam Barang',
                                            style: TextStyle(
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                          const SizedBox(height: 16),
                                          Row(
                                            mainAxisAlignment:
                                                MainAxisAlignment.spaceEvenly,
                                            children: [
                                              Expanded(
                                                child: Column(
                                                  children: [
                                                    const Icon(
                                                      Icons.arrow_upward,
                                                      color: Colors.orange,
                                                    ),
                                                    const SizedBox(height: 4),
                                                    Text(
                                                      '$countMeminjamkan Meminjamkan',
                                                      textAlign:
                                                          TextAlign.center,
                                                      style: const TextStyle(
                                                        fontWeight:
                                                            FontWeight.bold,
                                                      ),
                                                    ),
                                                    Text(
                                                      '$unitMeminjamkan barang',
                                                      textAlign:
                                                          TextAlign.center,
                                                      style: const TextStyle(
                                                        fontSize: 12,
                                                        color: Colors.grey,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                              const SizedBox(width: 8),
                                              Expanded(
                                                child: Column(
                                                  children: [
                                                    const Icon(
                                                      Icons.arrow_downward,
                                                      color: Colors.blue,
                                                    ),
                                                    const SizedBox(height: 4),
                                                    Text(
                                                      '$countDipinjamkan Dipinjamkan',
                                                      textAlign:
                                                          TextAlign.center,
                                                      style: const TextStyle(
                                                        fontWeight:
                                                            FontWeight.bold,
                                                      ),
                                                    ),
                                                    Text(
                                                      '$unitDipinjamkan barang',
                                                      textAlign:
                                                          TextAlign.center,
                                                      style: const TextStyle(
                                                        fontSize: 12,
                                                        color: Colors.grey,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              )
                            else if (hasActiveFilter)
                              Padding(
                                padding: const EdgeInsets.fromLTRB(
                                  16,
                                  16,
                                  16,
                                  104,
                                ),
                                child: Card.filled(
                                  color:
                                      rootColorScheme.surfaceContainerHighest,
                                  child: Padding(
                                    padding: const EdgeInsets.all(20.0),
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          Icons.search_off_rounded,
                                          size: 36,
                                          color:
                                              rootColorScheme.onSurfaceVariant,
                                        ),
                                        const SizedBox(height: 10),
                                        const Text(
                                          'Tidak ada catatan yang cocok',
                                          textAlign: TextAlign.center,
                                          style: TextStyle(
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          'Coba ubah atau hapus filter yang sedang aktif.',
                                          textAlign: TextAlign.center,
                                          style: TextStyle(
                                            fontSize: 12.5,
                                            color: rootColorScheme
                                                .onSurfaceVariant,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              )
                            else if (isCurrentMonth && DateTime.now().day == 1)
                              Padding(
                                padding: const EdgeInsets.fromLTRB(
                                  16,
                                  16,
                                  16,
                                  104,
                                ),
                                child: Card.filled(
                                  clipBehavior: Clip.antiAlias,
                                  color:
                                      rootColorScheme.surfaceContainerHighest,
                                  child: InkWell(
                                    onTap: () {
                                      Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (_) =>
                                              const CapaianBulanLaluScreen(),
                                        ),
                                      );
                                    },
                                    child: Padding(
                                      padding: const EdgeInsets.all(20.0),
                                      child: Column(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(
                                            Icons.celebration_rounded,
                                            size: 36,
                                            color: rootColorScheme.primary,
                                          ),
                                          const SizedBox(height: 10),
                                          const Text(
                                            'Telah Masuk Bulan Baru',
                                            textAlign: TextAlign.center,
                                            style: TextStyle(
                                              fontSize: 15,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                          const SizedBox(height: 6),
                                          Text(
                                            'Belum ada catatan pinjam barang di bulan ini. Ketuk kotak ini untuk melihat Capaian Bulan Lalu.',
                                            textAlign: TextAlign.center,
                                            style: TextStyle(
                                              fontSize: 12.5,
                                              color: rootColorScheme
                                                  .onSurfaceVariant,
                                            ),
                                          ),
                                          const SizedBox(height: 12),
                                          Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Text(
                                                'Lihat Capaian Bulan Lalu',
                                                style: TextStyle(
                                                  fontSize: 12.5,
                                                  fontWeight: FontWeight.w700,
                                                  color:
                                                      rootColorScheme.primary,
                                                ),
                                              ),
                                              const SizedBox(width: 4),
                                              Icon(
                                                Icons.arrow_forward_rounded,
                                                size: 16,
                                                color: rootColorScheme.primary,
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              )
                            else
                              Padding(
                                padding: const EdgeInsets.fromLTRB(
                                  16,
                                  16,
                                  16,
                                  104,
                                ),
                                child: Card.filled(
                                  color:
                                      rootColorScheme.surfaceContainerHighest,
                                  child: Padding(
                                    padding: const EdgeInsets.all(20.0),
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          Icons.handshake_outlined,
                                          size: 36,
                                          color:
                                              rootColorScheme.onSurfaceVariant,
                                        ),
                                        const SizedBox(height: 10),
                                        const Text(
                                          'Belum ada catatan pinjam barang',
                                          textAlign: TextAlign.center,
                                          style: TextStyle(
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          'Tambahkan catatan baru melalui tombol + di bawah.',
                                          textAlign: TextAlign.center,
                                          style: TextStyle(
                                            fontSize: 12.5,
                                            color: rootColorScheme
                                                .onSurfaceVariant,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                          ],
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
      floatingActionButton: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.paddingOf(context).bottom + 12,
        ),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerRight,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              if (!isCurrentMonth) ...[
                Tooltip(
                  message: 'Kembali ke bulan ini',
                  child: Material(
                    color: Theme.of(context).colorScheme.secondaryContainer,
                    elevation: 6,
                    clipBehavior: Clip.antiAlias,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: InkWell(
                      onTap: () {
                        final now = DateTime.now();
                        ref.read(pinjamSelectedMonthProvider.notifier).state =
                            DateTime(now.year, now.month);
                      },
                      child: SizedBox(
                        width: 56,
                        height: 56,
                        child: Icon(
                          Icons.arrow_back_rounded,
                          color: Theme.of(context)
                              .colorScheme
                              .onSecondaryContainer,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
              ],
              PopupMenuButton<DateTime>(
                tooltip: 'Pilih bulan',
                offset: Offset(
                  0,
                  -((availableMonths.length * 48.0 + 16.0).clamp(64.0, 288.0) +
                      8),
                ),
                constraints: const BoxConstraints(maxHeight: 288),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(23),
                ),
                onSelected: (pickedMonth) {
                  ref.read(pinjamSelectedMonthProvider.notifier).state =
                      DateTime(pickedMonth.year, pickedMonth.month);
                },
                itemBuilder: (context) => availableMonths.map((bulan) {
                  final label = '${_bulanShortMap[bulan.month]} ${bulan.year}';
                  final isSelected = bulan == selectedMonthKey;
                  final isBulanBeku = MonthlyFreezeGuard.isFrozen(bulan);
                  return PopupMenuItem<DateTime>(
                    value: bulan,
                    child: Row(
                      children: [
                        Icon(
                          isSelected
                              ? Icons.check_rounded
                              : (isBulanBeku
                                    ? Icons.ac_unit_rounded
                                    : Icons.calendar_month_rounded),
                          size: 18,
                          color: isSelected
                              ? Theme.of(context).colorScheme.primary
                              : (isBulanBeku
                                    ? Colors.blueGrey
                                    : Theme.of(context)
                                          .colorScheme
                                          .onSurfaceVariant),
                        ),
                        const SizedBox(width: 12),
                        Text(
                          label,
                          style: TextStyle(
                            fontWeight: isSelected
                                ? FontWeight.bold
                                : FontWeight.w500,
                            color: isSelected
                                ? Theme.of(context).colorScheme.primary
                                : null,
                          ),
                        ),
                      ],
                    ),
                  );
                }).toList(),
                child: Material(
                  color: Theme.of(context).colorScheme.secondaryContainer,
                  elevation: 6,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: SizedBox(
                    height: 56,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.calendar_month_rounded,
                            size: 20,
                            color: Theme.of(context)
                                .colorScheme
                                .onSecondaryContainer,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            displayMonth,
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSecondaryContainer,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              if (!hasMonthData)
                Tooltip(
                  message: 'Filter',
                  child: Material(
                    color: Theme.of(context).colorScheme.onSurface
                        .withValues(alpha: 0.12),
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: SizedBox(
                      width: 56,
                      height: 56,
                      child: Icon(
                        Icons.filter_alt_rounded,
                        color: Theme.of(context).colorScheme.onSurface
                            .withValues(alpha: 0.38),
                      ),
                    ),
                  ),
                )
              else if (hasActiveFilter)
                PopupMenuButton<String>(
                  tooltip: 'Filter',
                  offset: const Offset(0, -120),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(23),
                  ),
                  onSelected: (value) {
                    switch (value) {
                      case 'filter':
                        _tampilFormFilter();
                        break;
                      case 'hapus_semua':
                        ref.read(pinjamFilterKataKunciProvider.notifier).state =
                            '';
                        ref.read(pinjamFilterNamaProvider.notifier).state =
                            null;
                        ref.read(pinjamFilterTipeProvider.notifier).state =
                            null;
                        ref
                                .read(
                                  pinjamFilterStatusSelesaiProvider.notifier,
                                )
                                .state =
                            null;
                        ref.read(pinjamIsFilterActiveProvider.notifier).state =
                            false;
                        break;
                    }
                  },
                  itemBuilder: (context) => const [
                    PopupMenuItem(
                      value: 'filter',
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.edit_note_rounded, color: Colors.grey),
                          SizedBox(width: 12),
                          Flexible(
                            child: Text(
                              'Modifikasi Filter',
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                    PopupMenuItem(
                      value: 'hapus_semua',
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.filter_alt_off_rounded,
                            color: Colors.grey,
                          ),
                          SizedBox(width: 12),
                          Flexible(
                            child: Text(
                              'Hapus Semua Filter',
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  child: Material(
                    color: Theme.of(context).colorScheme.tertiaryContainer,
                    elevation: 6,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: SizedBox(
                      width: 56,
                      height: 56,
                      child: Center(
                        child: Badge(
                          backgroundColor: Colors.orange.shade700,
                          child: Icon(
                            Icons.filter_alt_rounded,
                            color: Theme.of(context)
                                .colorScheme
                                .onTertiaryContainer,
                          ),
                        ),
                      ),
                    ),
                  ),
                )
              else
                Tooltip(
                  message: 'Filter',
                  child: Material(
                    color: Theme.of(context).colorScheme.secondaryContainer,
                    elevation: 6,
                    clipBehavior: Clip.antiAlias,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: InkWell(
                      onTap: _tampilFormFilter,
                      child: SizedBox(
                        width: 56,
                        height: 56,
                        child: Icon(
                          Icons.filter_alt_rounded,
                          color: Theme.of(context)
                              .colorScheme
                              .onSecondaryContainer,
                        ),
                      ),
                    ),
                  ),
                ),
              const SizedBox(width: 12),
              PopupMenuButton<TipePinjamBarang>(
                offset: const Offset(0, -120),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(23),
                ),
                onSelected: (tipe) {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => FormPinjamBarangScreen(tipe: tipe),
                    ),
                  );
                },
                itemBuilder: (context) => const [
                  PopupMenuItem(
                    value: TipePinjamBarang.meminjamkan,
                    child: Row(
                      children: [
                        Icon(Icons.arrow_upward, color: Colors.orange),
                        SizedBox(width: 16),
                        Text('Saya Meminjamkan'),
                      ],
                    ),
                  ),
                  PopupMenuItem(
                    value: TipePinjamBarang.dipinjamkan,
                    child: Row(
                      children: [
                        Icon(Icons.arrow_downward, color: Colors.blue),
                        SizedBox(width: 16),
                        Text('Saya Dipinjamkan'),
                      ],
                    ),
                  ),
                ],
                child: Material(
                  color: Theme.of(context).colorScheme.primaryContainer,
                  elevation: 6,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: SizedBox(
                    width: 56,
                    height: 56,
                    child: Icon(
                      Icons.add_rounded,
                      color: Theme.of(context).colorScheme.onPrimaryContainer,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildItemCard(BuildContext context, PinjamBarangModel item) {
    final isMeminjamkan = item.tipe == TipePinjamBarang.meminjamkan;
    final colorScheme = Theme.of(context).colorScheme;
    final isDarkTheme = Theme.of(context).brightness == Brightness.dark;
    final colorTipe = isMeminjamkan ? Colors.orange : Colors.blue;
    final selesaiAccent = isDarkTheme
        ? Colors.green.shade300
        : Colors.green.shade700;
    final overdue = _isOverdue(item.tenggatWaktu, item.isSelesai);
    final isBeku = item.isSelesai && MonthlyFreezeGuard.isFrozen(item.waktu);
    final isCollapsedSelesai =
        item.isSelesai && !_expandedSelesaiIds.contains(item.id);
    final cardBackgroundColor = item.isSelesai
        ? Color.alphaBlend(
            Colors.green.withValues(alpha: isDarkTheme ? 0.14 : 0.08),
            colorScheme.surfaceContainerHigh,
          )
        : overdue
        ? Color.alphaBlend(
            Colors.red.withValues(alpha: isDarkTheme ? 0.18 : 0.10),
            colorScheme.surfaceContainerHighest,
          )
        : colorScheme.surfaceContainerHigh;

    Widget buildCardContent() {
      if (isCollapsedSelesai) {
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
          child: Row(
            children: [
              Tooltip(
                message: isMeminjamkan
                    ? 'Saya Meminjamkan'
                    : 'Saya Dipinjamkan',
                child: Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: colorTipe.withValues(
                      alpha: isDarkTheme ? 0.22 : 0.14,
                    ),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    isMeminjamkan
                        ? Icons.arrow_upward_rounded
                        : Icons.arrow_downward_rounded,
                    size: 18,
                    color: colorTipe,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.namaBarang,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: colorScheme.onSurfaceVariant,
                        decoration: TextDecoration.lineThrough,
                        decorationColor: colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${item.pihakTerkait} • x${item.kuantitas}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              if (isBeku)
                const Padding(
                  padding: EdgeInsets.only(right: 6),
                  child: Tooltip(
                    message: 'Catatan bulan lalu (beku)',
                    child: Icon(
                      Icons.ac_unit_rounded,
                      size: 15,
                      color: Colors.blueGrey,
                    ),
                  ),
                ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: selesaiAccent.withValues(
                    alpha: isDarkTheme ? 0.22 : 0.14,
                  ),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.check_circle_rounded,
                      size: 12,
                      color: selesaiAccent,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      'Dikembalikan',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: selesaiAccent,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 4),
              Icon(
                Icons.keyboard_arrow_down_rounded,
                size: 18,
                color: colorScheme.onSurfaceVariant,
              ),
            ],
          ),
        );
      }

      return Padding(
        padding: const EdgeInsets.fromLTRB(12, 10, 6, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  isMeminjamkan
                      ? Icons.arrow_upward_rounded
                      : Icons.arrow_downward_rounded,
                  size: 16,
                  color: item.isSelesai ? selesaiAccent : colorTipe,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    isMeminjamkan ? 'Saya Meminjamkan' : 'Saya Dipinjamkan',
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: item.isSelesai ? selesaiAccent : colorTipe,
                    ),
                  ),
                ),
                if (isBeku)
                  const Padding(
                    padding: EdgeInsets.only(right: 6),
                    child: Tooltip(
                      message: 'Catatan bulan lalu (beku)',
                      child: Icon(
                        Icons.ac_unit_rounded,
                        size: 15,
                        color: Colors.blueGrey,
                      ),
                    ),
                  ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color:
                        (item.isSelesai
                                ? selesaiAccent
                                : (overdue ? Colors.red : colorTipe))
                            .withValues(alpha: isDarkTheme ? 0.22 : 0.14),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        item.isSelesai
                            ? Icons.check_circle_rounded
                            : (overdue
                                  ? Icons.warning_amber_rounded
                                  : Icons.hourglass_bottom_rounded),
                        size: 12.5,
                        color: item.isSelesai
                            ? selesaiAccent
                            : (overdue ? Colors.red : colorTipe),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        item.isSelesai
                            ? 'Dikembalikan'
                            : (overdue ? 'Terlambat' : 'Dipinjam'),
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          color: item.isSelesai
                              ? selesaiAccent
                              : (overdue ? Colors.red : colorTipe),
                        ),
                      ),
                    ],
                  ),
                ),
                PopupMenuButton<String>(
                  padding: EdgeInsets.zero,
                  iconSize: 20,
                  onSelected: (value) {
                    if (value == 'toggle') {
                      if (item.isSelesai) {
                        _expandedSelesaiIds.remove(item.id);
                      }
                      _toggleStatus(item);
                    } else if (value == 'edit') {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => FormPinjamBarangScreen(
                            tipe: item.tipe,
                            dataEdit: item,
                          ),
                        ),
                      );
                    } else if (value == 'hapus') {
                      _konfirmasiHapus(context, item);
                    }
                  },
                  itemBuilder: (context) => [
                    PopupMenuItem(
                      value: 'toggle',
                      child: Row(
                        children: [
                          Icon(
                            item.isSelesai
                                ? Icons.undo_rounded
                                : Icons.check_circle_outline,
                            size: 18,
                          ),
                          const SizedBox(width: 8),
                          Flexible(
                            child: Text(
                              item.isSelesai
                                  ? 'Tandai Belum Kembali'
                                  : 'Tandai Sudah Kembali',
                            ),
                          ),
                        ],
                      ),
                    ),
                    const PopupMenuItem(
                      value: 'edit',
                      child: Row(
                        children: [
                          Icon(Icons.edit_outlined, size: 18),
                          SizedBox(width: 8),
                          Text('Edit'),
                        ],
                      ),
                    ),
                    const PopupMenuItem(
                      value: 'hapus',
                      child: Row(
                        children: [
                          Icon(
                            Icons.delete_outline,
                            size: 18,
                            color: Colors.red,
                          ),
                          SizedBox(width: 8),
                          Text('Hapus', style: TextStyle(color: Colors.red)),
                        ],
                      ),
                    ),
                  ],
                ),
                if (item.isSelesai)
                  Padding(
                    padding: const EdgeInsets.only(right: 4),
                    child: Icon(
                      Icons.keyboard_arrow_up_rounded,
                      size: 18,
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 6),
            Padding(
              padding: const EdgeInsets.only(right: 6),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          item.namaBarang,
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: item.isSelesai
                                ? colorScheme.onSurfaceVariant
                                : null,
                            decoration: item.isSelesai
                                ? TextDecoration.lineThrough
                                : null,
                            decorationColor: colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: colorScheme.secondaryContainer,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          'x${item.kuantitas}',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: colorScheme.onSecondaryContainer,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  _buildDetailRow(
                    context,
                    icon: Icons.person_outline,
                    label: isMeminjamkan ? 'Dipinjam oleh' : 'Meminjam dari',
                    value: item.pihakTerkait,
                  ),
                  const Divider(height: 16),
                  _buildDetailRow(
                    context,
                    icon: Icons.calendar_today_outlined,
                    label: 'Tanggal Pinjam',
                    value: _formatShortDate(item.waktu),
                  ),
                  const SizedBox(height: 4),
                  _buildDetailRow(
                    context,
                    icon: Icons.event_busy_outlined,
                    label: 'Tenggat',
                    value: _formatShortDate(item.tenggatWaktu),
                    valueColor: overdue ? Colors.red : null,
                    valueWeight: overdue ? FontWeight.w600 : FontWeight.normal,
                  ),
                  if (item.isSelesai) ...[
                    const SizedBox(height: 4),
                    _buildDetailRow(
                      context,
                      icon: Icons.event_available_outlined,
                      label: 'Tanggal Kembali',
                      value: item.tanggalKembali != null
                          ? _formatShortDate(item.tanggalKembali!)
                          : '-',
                      valueColor: selesaiAccent,
                      valueWeight: FontWeight.w600,
                    ),
                  ],
                  if (item.catatan.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    _buildDetailRow(
                      context,
                      icon: Icons.notes_rounded,
                      label: 'Catatan',
                      value: item.catatan,
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      );
    }

    final animatedContent = AnimatedSize(
      duration: const Duration(milliseconds: 200),
      curve: Curves.easeOutCubic,
      alignment: Alignment.topCenter,
      child: buildCardContent(),
    );

    return Card.filled(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      color: cardBackgroundColor,
      child: item.isSelesai
          ? InkWell(
              onTap: () => _toggleExpandedSelesai(item.id),
              child: animatedContent,
            )
          : animatedContent,
    );
  }

  Widget _buildDetailRow(
    BuildContext context, {
    required IconData icon,
    required String label,
    required String value,
    Color? valueColor,
    FontWeight valueWeight = FontWeight.normal,
  }) {
    final secondaryColor = Theme.of(context).colorScheme.onSurfaceVariant;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 1),
          child: Icon(icon, size: 15, color: valueColor ?? secondaryColor),
        ),
        const SizedBox(width: 6),
        Expanded(
          child: Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: '$label: ',
                  style: TextStyle(fontSize: 12.5, color: secondaryColor),
                ),
                TextSpan(
                  text: value,
                  style: TextStyle(
                    fontSize: 12.5,
                    color: valueColor,
                    fontWeight: valueWeight,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _toggleStatus(PinjamBarangModel item) async {
    if (item.isSelesai) {
      final confirmed = await MonthlyFreezeGuard.confirmModification(
        context,
        waktu: item.waktu,
        actionLabel: 'menandai barang belum kembali',
        itemDescription: item.namaBarang,
      );
      if (!confirmed || !mounted) return;
      final updated = item.copyWith(
        isSelesai: false,
        clearTanggalKembali: true,
      );
      await ref
          .read(pinjamBarangControllerProvider.notifier)
          .updatePinjamBarang(updated);
      return;
    }

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final minDate = DateTime(item.waktu.year, item.waktu.month, item.waktu.day);
    final maxDate = minDate.isAfter(DateTime(2100)) ? minDate : DateTime(2100);
    final initialDate = today.isBefore(minDate)
        ? minDate
        : (today.isAfter(maxDate) ? maxDate : today);

    final tanggalKembali = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: minDate,
      lastDate: maxDate,
      helpText: 'Pilih Tanggal Pengembalian',
      confirmText: 'Simpan',
      cancelText: 'Batal',
    );

    if (tanggalKembali == null || !mounted) return;

    final updated = item.copyWith(
      isSelesai: true,
      tanggalKembali: tanggalKembali,
    );
    await ref
        .read(pinjamBarangControllerProvider.notifier)
        .updatePinjamBarang(updated);
  }

  Future<void> _konfirmasiHapus(
    BuildContext context,
    PinjamBarangModel item,
  ) async {
    if (item.isSelesai && MonthlyFreezeGuard.isFrozen(item.waktu)) {
      final confirmed = await MonthlyFreezeGuard.confirmModification(
        context,
        waktu: item.waktu,
        actionLabel: 'menghapus catatan peminjaman ini',
        itemDescription: item.namaBarang,
        isDestructive: true,
      );
      if (confirmed) {
        ref
            .read(pinjamBarangControllerProvider.notifier)
            .hapusPinjamBarang(item.id);
      }
      return;
    }
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus Catatan?'),
        content: Text(
          'Catatan peminjaman "${item.namaBarang}" akan dihapus permanen.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () {
              ref
                  .read(pinjamBarangControllerProvider.notifier)
                  .hapusPinjamBarang(item.id);
              Navigator.pop(dialogContext);
            },
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
  }

  Future<void> _tampilFormFilter() async {
    final keywordCtrl = TextEditingController(
      text: ref.read(pinjamFilterKataKunciProvider),
    );
    final allItems = ref.read(pinjamBarangControllerProvider).value ?? [];
    final namaMap = <String, String>{};
    for (final item in allItems) {
      final trimmed = item.pihakTerkait.trim();
      if (trimmed.isNotEmpty) {
        namaMap.putIfAbsent(trimmed.toLowerCase(), () => trimmed);
      }
    }
    final daftarNama = namaMap.values.toList()
      ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));

    final savedNama = ref.read(pinjamFilterNamaProvider);
    String? selectedNama = savedNama != null
        ? namaMap[savedNama.trim().toLowerCase()]
        : null;
    TipePinjamBarang? selectedTipe = ref.read(pinjamFilterTipeProvider);
    bool? selectedStatus = ref.read(pinjamFilterStatusSelesaiProvider);

    final initialKeyword = keywordCtrl.text;
    final initialNama = selectedNama;
    final initialTipe = selectedTipe;
    final initialStatus = selectedStatus;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => DialogControllerScope(
        controllers: [keywordCtrl],
        child: StatefulBuilder(
          builder: (context, setStateDialog) {
            bool hasInput() {
              return keywordCtrl.text.trim().isNotEmpty ||
                  selectedNama != null ||
                  selectedTipe != null ||
                  selectedStatus != null;
            }

            bool hasChanged() {
              return keywordCtrl.text != initialKeyword ||
                  selectedNama != initialNama ||
                  selectedTipe != initialTipe ||
                  selectedStatus != initialStatus;
            }

            Future<void> prosesBatal() async {
              if (hasChanged()) {
                final confirm = await showDialog<bool>(
                  context: dialogContext,
                  builder: (ctx) => AlertDialog(
                    title: const Text('Batalkan Perubahan?'),
                    content: const Text(
                      'Anda memiliki perubahan filter yang belum diterapkan. Buang perubahan?',
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(ctx, false),
                        child: const Text('Lanjut Edit'),
                      ),
                      FilledButton(
                        onPressed: () => Navigator.pop(ctx, true),
                        child: const Text('Buang'),
                      ),
                    ],
                  ),
                );
                if (confirm == true && dialogContext.mounted) {
                  Navigator.pop(dialogContext);
                }
              } else {
                Navigator.pop(dialogContext);
              }
            }

            return PopScope<void>(
              canPop: !hasChanged(),
              onPopInvokedWithResult: (bool didPop, void result) async {
                if (didPop) return;
                await prosesBatal();
              },
              child: AlertDialog(
                title: const Text('Filter Pinjam Barang'),
                content: SizedBox(
                  width: 400,
                  child: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        DropdownButtonFormField<TipePinjamBarang>(
                          initialValue: selectedTipe,
                          isExpanded: true,
                          decoration: const InputDecoration(
                            labelText: 'Jenis Peminjaman',
                            border: OutlineInputBorder(),
                          ),
                          items: const [
                            DropdownMenuItem(
                              value: TipePinjamBarang.dipinjamkan,
                              child: Text('Saya Dipinjamkan'),
                            ),
                            DropdownMenuItem(
                              value: TipePinjamBarang.meminjamkan,
                              child: Text('Saya Meminjamkan'),
                            ),
                          ],
                          onChanged: (val) =>
                              setStateDialog(() => selectedTipe = val),
                        ),
                        const SizedBox(height: 12),
                        DropdownButtonFormField<bool>(
                          initialValue: selectedStatus,
                          isExpanded: true,
                          decoration: const InputDecoration(
                            labelText: 'Status Pengembalian',
                            border: OutlineInputBorder(),
                          ),
                          items: const [
                            DropdownMenuItem(
                              value: false,
                              child: Text('Belum Dikembalikan'),
                            ),
                            DropdownMenuItem(
                              value: true,
                              child: Text('Sudah Dikembalikan'),
                            ),
                          ],
                          onChanged: (val) =>
                              setStateDialog(() => selectedStatus = val),
                        ),
                        const SizedBox(height: 12),
                        DropdownButtonFormField<String>(
                          initialValue: selectedNama,
                          isExpanded: true,
                          decoration: const InputDecoration(
                            labelText: 'Nama Pihak',
                            border: OutlineInputBorder(),
                          ),
                          items: daftarNama
                              .map(
                                (nama) => DropdownMenuItem<String>(
                                  value: nama,
                                  child: Text(
                                    nama,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              )
                              .toList(),
                          onChanged: (val) =>
                              setStateDialog(() => selectedNama = val),
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: keywordCtrl,
                          maxLength: 64,
                          decoration: const InputDecoration(
                            labelText: 'Barang/catatan',
                            prefixIcon: Icon(Icons.search),
                            border: OutlineInputBorder(),
                          ),
                          onChanged: (_) => setStateDialog(() {}),
                        ),
                      ],
                    ),
                  ),
                ),
                actions: [
                  TextButton(
                    onPressed: prosesBatal,
                    child: const Text('Batal'),
                  ),
                  FilledButton(
                    onPressed: hasInput()
                        ? () {
                            final keyword = keywordCtrl.text.trim();
                            ref
                                    .read(
                                      pinjamFilterKataKunciProvider.notifier,
                                    )
                                    .state =
                                keyword;
                            ref.read(pinjamFilterNamaProvider.notifier).state =
                                selectedNama;
                            ref.read(pinjamFilterTipeProvider.notifier).state =
                                selectedTipe;
                            ref
                                    .read(
                                      pinjamFilterStatusSelesaiProvider
                                          .notifier,
                                    )
                                    .state =
                                selectedStatus;
                            ref
                                    .read(pinjamIsFilterActiveProvider.notifier)
                                    .state =
                                keyword.isNotEmpty ||
                                selectedNama != null ||
                                selectedTipe != null ||
                                selectedStatus != null;
                            Navigator.pop(dialogContext);
                          }
                        : null,
                    child: const Text('Terapkan'),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
