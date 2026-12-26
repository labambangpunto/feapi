import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';

import '../controllers/utang_piutang_controller.dart';
import '../models/utang_piutang_model.dart';
import '../controllers/akun_controller.dart';
import '../models/akun_model.dart';
import '../utils/currency_format.dart';
import '../utils/dialog_controller_scope.dart';
import '../utils/monthly_freeze_guard.dart';
import '../widgets/collapsing_sliver_app_bar.dart';
import 'analisa_utang_screen.dart';
import 'capaian_bulan_lalu_screen.dart';
import 'form_utang_piutang.dart';
import 'kelola_akun_screen.dart'; // Tambahkan baris ini

final utangSelectedMonthProvider = StateProvider<DateTime>((ref) {
  final now = DateTime.now();
  return DateTime(now.year, now.month);
});
final utangIsFilterActiveProvider = StateProvider<bool>((ref) => false);
final utangFilterTipeProvider = StateProvider<TipeUtangPiutang?>((ref) => null);
final utangFilterNamaPihakProvider = StateProvider<String?>((ref) => null);
final utangFilterKataKunciProvider = StateProvider<String>((ref) => '');
final utangFilterAkunIdProvider = StateProvider<String?>((ref) => null);
final utangFilterStatusLunasProvider = StateProvider<bool?>((ref) => null);

class UtangScreen extends ConsumerStatefulWidget {
  const UtangScreen({super.key});

  @override
  ConsumerState<UtangScreen> createState() => _UtangScreenState();
}

class _UtangScreenState extends ConsumerState<UtangScreen> {
  final Set<String> _expandedLunasIds = {};

  void _toggleExpandedLunas(String id) {
    setState(() {
      if (_expandedLunasIds.contains(id)) {
        _expandedLunasIds.remove(id);
      } else {
        _expandedLunasIds.add(id);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final rootColorScheme = Theme.of(context).colorScheme;

    final state = ref.watch(utangPiutangControllerProvider);
    final akunList = ref.watch(akunControllerProvider).value ?? [];

    // Pantau state bulan & filter utang/piutang
    final selectedMonth = ref.watch(utangSelectedMonthProvider);
    final isFilterActive = ref.watch(utangIsFilterActiveProvider);
    final filterTipe = ref.watch(utangFilterTipeProvider);
    final filterNamaPihak = ref.watch(utangFilterNamaPihakProvider);
    final filterKataKunci = ref.watch(utangFilterKataKunciProvider);
    final filterAkunId = ref.watch(utangFilterAkunIdProvider);
    final filterStatusLunas = ref.watch(utangFilterStatusLunasProvider);
    const bulanMap = [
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

    final allUtang = state.value ?? [];
    final nowMonth = DateTime(DateTime.now().year, DateTime.now().month);
    final selectedMonthKey = DateTime(selectedMonth.year, selectedMonth.month);
    final isCurrentMonth = selectedMonthKey == nowMonth;
    final availableMonths = {
      nowMonth,
      selectedMonthKey,
      ...allUtang.map((e) => DateTime(e.waktu.year, e.waktu.month)),
    }.toList()..sort((a, b) => b.compareTo(a));
    final displayMonth =
        '${bulanMap[selectedMonthKey.month]} ${selectedMonthKey.year}';
    final appBarTitle = 'Utang Piutang $displayMonth';
    final hasMonthData = allUtang.any(
      (e) =>
          e.waktu.year == selectedMonthKey.year &&
          e.waktu.month == selectedMonthKey.month,
    );
    final hasActiveFilter = isFilterActive;

    final sliverAppBar = CollapsingSliverAppBar(
      title: appBarTitle,
      expandedTitle: 'Utang Piutang',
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
          if (isFilterActive) {
            if (filterTipe != null) {
              filteredList = filteredList
                  .where((e) => e.tipe == filterTipe)
                  .toList();
            }
            if (filterStatusLunas != null) {
              filteredList = filteredList
                  .where((e) => e.isLunas == filterStatusLunas)
                  .toList();
            }
            if (filterNamaPihak != null && filterNamaPihak.isNotEmpty) {
              final targetNama = filterNamaPihak.trim().toLowerCase();
              filteredList = filteredList
                  .where(
                    (e) => e.pihakTerkait.trim().toLowerCase() == targetNama,
                  )
                  .toList();
            }
            if (filterKataKunci.isNotEmpty) {
              final query = filterKataKunci.toLowerCase();
              filteredList = filteredList
                  .where((e) => e.catatan.toLowerCase().contains(query))
                  .toList();
            }
            if (filterAkunId != null) {
              filteredList = filteredList
                  .where((e) => e.akunId == filterAkunId)
                  .toList();
            }
          }

          // 3. Riwayat belum lunas dari bulan-bulan sebelumnya (terpisah dari filter 1 bulan)
          final carryOverList = (isCurrentMonth && !hasActiveFilter)
              ? (listData
                    .where(
                      (e) =>
                          !e.isLunas &&
                          DateTime(
                            e.waktu.year,
                            e.waktu.month,
                          ).isBefore(selectedMonthKey),
                    )
                    .toList()
                  ..sort((a, b) => b.waktu.compareTo(a.waktu)))
              : <UtangPiutangModel>[];

          // 4. Urutkan berdasarkan waktu (terbaru di atas)
          filteredList.sort((a, b) => b.waktu.compareTo(a.waktu));

          String formatHeadingTanggal(DateTime dt) {
            const hariMap = [
              '',
              'Senin',
              'Selasa',
              'Rabu',
              'Kamis',
              'Jumat',
              'Sabtu',
              'Minggu',
            ];
            return '${hariMap[dt.weekday]}, ${dt.day.toString().padLeft(2, '0')} ${bulanMap[dt.month]} ${dt.year}';
          }

          // 5. Bangun Layout Grid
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

              int countUtang = 0;
              int countPiutang = 0;

              for (var item in filteredList) {
                if (item.tipe == TipeUtangPiutang.utang) {
                  countUtang++;
                } else if (item.tipe == TipeUtangPiutang.piutang) {
                  countPiutang++;
                }
              }

              // Kelompokkan data bulan terpilih per tanggal
              final Map<String, List<UtangPiutangModel>> groupedData = {};
              for (var item in filteredList) {
                final dateKey =
                    '${item.waktu.year}-${item.waktu.month}-${item.waktu.day}';
                groupedData.putIfAbsent(dateKey, () => []).add(item);
              }

              Widget buildGroupCard({
                required String heading,
                required List<UtangPiutangModel> items,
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
                              _buildUtangCard(
                                context: context,
                                item: items[i],
                                akunList: akunList,
                                isBeku:
                                    items[i].isLunas &&
                                    MonthlyFreezeGuard.isFrozen(items[i].waktu),
                                bulanMap: bulanMap,
                              ),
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
                                  for (int c = 0; c < crossAxisCount; c++) ...[
                                    if (c > 0) const SizedBox(width: 8),
                                    Expanded(
                                      child:
                                          (rowIndex * crossAxisCount + c) <
                                              items.length
                                          ? _buildUtangCard(
                                              context: context,
                                              item:
                                                  items[rowIndex *
                                                          crossAxisCount +
                                                      c],
                                              akunList: akunList,
                                              isBeku:
                                                  items[rowIndex *
                                                              crossAxisCount +
                                                          c]
                                                      .isLunas &&
                                                  MonthlyFreezeGuard.isFrozen(
                                                    items[rowIndex *
                                                                crossAxisCount +
                                                            c]
                                                        .waktu,
                                                  ),
                                              bulanMap: bulanMap,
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
                                heading: 'Belum Lunas (Bulan Sebelumnya)',
                                items: carryOverList,
                              ),
                            for (final entry in groupedData.entries)
                              buildGroupCard(
                                heading: formatHeadingTanggal(
                                  entry.value.first.waktu,
                                ),
                                items: entry.value,
                              ),
                            if (filteredList.isNotEmpty)
                              Padding(
                                padding: const EdgeInsets.fromLTRB(
                                  16,
                                  24,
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
                                              const AnalisaUtangScreen(),
                                        ),
                                      );
                                    },
                                    child: Padding(
                                      padding: const EdgeInsets.all(16.0),
                                      child: Column(
                                        children: [
                                          const Text(
                                            'Ringkasan Jumlah Catatan',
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
                                                      Icons.arrow_downward,
                                                      color: Colors.orange,
                                                    ),
                                                    const SizedBox(height: 4),
                                                    Text(
                                                      '$countUtang Utang',
                                                      textAlign:
                                                          TextAlign.center,
                                                      style: const TextStyle(
                                                        fontWeight:
                                                            FontWeight.bold,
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
                                                      Icons.arrow_upward,
                                                      color: Colors.blue,
                                                    ),
                                                    const SizedBox(height: 4),
                                                    Text(
                                                      '$countPiutang Piutang',
                                                      textAlign:
                                                          TextAlign.center,
                                                      style: const TextStyle(
                                                        fontWeight:
                                                            FontWeight.bold,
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
                                  24,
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
                                          'Tidak ada data yang cocok',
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
                                  24,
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
                                            'Belum ada catatan utang & piutang di bulan ini. Ketuk kotak ini untuk melihat Capaian Bulan Lalu.',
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
                                  24,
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
                                          Icons.account_balance_wallet_outlined,
                                          size: 36,
                                          color:
                                              rootColorScheme.onSurfaceVariant,
                                        ),
                                        const SizedBox(height: 10),
                                        const Text(
                                          'Belum ada catatan utang & piutang',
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
                        ref.read(utangSelectedMonthProvider.notifier).state =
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
                  ref.read(utangSelectedMonthProvider.notifier).state =
                      DateTime(pickedMonth.year, pickedMonth.month);
                },
                itemBuilder: (context) => availableMonths.map((bulan) {
                  final label = '${bulanMap[bulan.month]} ${bulan.year}';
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
                        _tampilFormFilter(akunList);
                        break;
                      case 'hapus_semua':
                        ref.read(utangIsFilterActiveProvider.notifier).state =
                            false;
                        ref.read(utangFilterTipeProvider.notifier).state = null;
                        ref.read(utangFilterNamaPihakProvider.notifier).state =
                            null;
                        ref.read(utangFilterKataKunciProvider.notifier).state =
                            '';
                        ref.read(utangFilterAkunIdProvider.notifier).state =
                            null;
                        ref
                                .read(utangFilterStatusLunasProvider.notifier)
                                .state =
                            null;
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
                      onTap: () => _tampilFormFilter(akunList),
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
              PopupMenuButton<TipeUtangPiutang>(
                offset: const Offset(0, -120),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(23),
                ),
                onSelected: (tipe) {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => FormUtangPiutangScreen(tipe: tipe),
                    ),
                  );
                },
                itemBuilder: (context) => [
                  const PopupMenuItem(
                    value: TipeUtangPiutang.utang,
                    child: Row(
                      children: [
                        Icon(Icons.arrow_downward, color: Colors.orange),
                        SizedBox(width: 16),
                        Text('Tambah Utang'),
                      ],
                    ),
                  ),
                  const PopupMenuItem(
                    value: TipeUtangPiutang.piutang,
                    child: Row(
                      children: [
                        Icon(Icons.arrow_upward, color: Colors.blue),
                        SizedBox(width: 16),
                        Text('Tambah Piutang'),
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

  Widget _buildUtangCard({
    required BuildContext context,
    required UtangPiutangModel item,
    required List<AkunModel> akunList,
    required bool isBeku,
    required List<String> bulanMap,
  }) {
    final isUtang = item.tipe == TipeUtangPiutang.utang;
    final colorScheme = Theme.of(context).colorScheme;
    final isDarkTheme = Theme.of(context).brightness == Brightness.dark;
    final colorTipe = isUtang ? Colors.orange : Colors.blue;
    final lunasAccent = isDarkTheme
        ? Colors.green.shade300
        : Colors.green.shade700;

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final dueDate = DateTime(
      item.tenggatWaktu.year,
      item.tenggatWaktu.month,
      item.tenggatWaktu.day,
    );
    final isOverdue = !item.isLunas && dueDate.isBefore(today);
    final isDueToday = !item.isLunas && dueDate == today;

    final Color statusColor;
    final String statusLabel;
    final IconData statusIcon;
    if (item.isLunas) {
      statusColor = lunasAccent;
      statusLabel = 'Lunas';
      statusIcon = Icons.check_circle_rounded;
    } else if (isOverdue) {
      statusColor = Colors.red;
      statusLabel = 'Terlambat';
      statusIcon = Icons.warning_amber_rounded;
    } else if (isDueToday) {
      statusColor = isDarkTheme ? Colors.amber.shade300 : Colors.amber.shade800;
      statusLabel = 'Hari Ini';
      statusIcon = Icons.schedule_rounded;
    } else {
      statusColor = colorTipe;
      statusLabel = 'Aktif';
      statusIcon = Icons.hourglass_bottom_rounded;
    }

    final cardBackgroundColor = item.isLunas
        ? Color.alphaBlend(
            Colors.green.withValues(alpha: isDarkTheme ? 0.18 : 0.12),
            colorScheme.surfaceContainerHighest,
          )
        : isOverdue
        ? Color.alphaBlend(
            Colors.red.withValues(alpha: isDarkTheme ? 0.18 : 0.10),
            colorScheme.surfaceContainerHighest,
          )
        : colorScheme.surfaceContainerHigh;

    String namaAkun = '-';
    if (item.akunId != null) {
      try {
        namaAkun = akunList.firstWhere((a) => a.id == item.akunId).nama;
      } catch (_) {
        namaAkun = 'Akun terhapus';
      }
    }

    String formatTanggal(DateTime dt) =>
        '${dt.day.toString().padLeft(2, '0')} ${bulanMap[dt.month]} ${dt.year}';

    final tglBuat = formatTanggal(item.waktu);
    final formatJatuhTempo = formatTanggal(item.tenggatWaktu);
    final tglPelunasanText = item.isLunas
        ? (item.tanggalPelunasan != null
              ? formatTanggal(item.tanggalPelunasan!)
              : '-')
        : 'Belum lunas';

    final isCollapsedLunas =
        item.isLunas && !_expandedLunasIds.contains(item.id);

    Widget buildCardContent() {
      if (isCollapsedLunas) {
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
          child: Row(
            children: [
              Tooltip(
                message: isUtang ? 'Utang' : 'Piutang',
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
                    isUtang
                        ? Icons.arrow_downward_rounded
                        : Icons.arrow_upward_rounded,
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
                      item.nominal.toIdr(),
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
                      item.pihakTerkait,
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
                  color: lunasAccent.withValues(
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
                      color: lunasAccent,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      'Lunas',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: lunasAccent,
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
        padding: const EdgeInsets.fromLTRB(14, 12, 8, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header tipe + status + menu
            Row(
              children: [
                Icon(
                  isUtang
                      ? Icons.arrow_downward_rounded
                      : Icons.arrow_upward_rounded,
                  size: 16,
                  color: item.isLunas ? lunasAccent : colorTipe,
                ),
                const SizedBox(width: 5),
                Expanded(
                  child: Text(
                    isUtang ? 'Utang' : 'Piutang',
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.bold,
                      color: item.isLunas ? lunasAccent : colorTipe,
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
                    color: statusColor.withValues(
                      alpha: isDarkTheme ? 0.22 : 0.14,
                    ),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(statusIcon, color: statusColor, size: 12.5),
                      const SizedBox(width: 4),
                      Text(
                        statusLabel,
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          color: statusColor,
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(
                  width: 32,
                  height: 32,
                  child: PopupMenuButton<String>(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                    padding: EdgeInsets.zero,
                    icon: const Icon(Icons.more_vert, size: 20),
                    onSelected: (value) async {
                      if (value == 'pelunasan') {
                        _tampilFormPelunasan(context, ref, item);
                      } else if (value == 'edit') {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => FormUtangPiutangScreen(
                              tipe: item.tipe,
                              dataEdit: item,
                            ),
                          ),
                        );
                      } else if (value == 'batal_lunas') {
                        if (isBeku) {
                          final confirmed =
                              await MonthlyFreezeGuard.confirmModification(
                                context,
                                waktu: item.waktu,
                                actionLabel: 'membatalkan status lunas ini',
                                itemDescription: item.pihakTerkait,
                              );
                          if (!confirmed) return;
                          final updatedItem = UtangPiutangModel(
                            id: item.id,
                            tipe: item.tipe,
                            nominal: item.nominal,
                            pihakTerkait: item.pihakTerkait,
                            akunId: item.akunId,
                            waktu: item.waktu,
                            tenggatWaktu: item.tenggatWaktu,
                            tanggalPelunasan: null,
                            catatan: item.catatan,
                            isLunas: false,
                          );
                          _expandedLunasIds.remove(item.id);
                          ref
                              .read(utangPiutangControllerProvider.notifier)
                              .updateUtangPiutang(updatedItem);
                          return;
                        }
                        showDialog<void>(
                          context: context,
                          builder: (dialogContext) => AlertDialog(
                            title: const Text('Batalkan Pelunasan'),
                            content: const Text(
                              'Apakah Anda yakin ingin membatalkan status lunas untuk data ini?',
                            ),
                            actions: [
                              TextButton(
                                onPressed: () => Navigator.pop(dialogContext),
                                child: const Text('Kembali'),
                              ),
                              FilledButton(
                                onPressed: () {
                                  final updatedItem = UtangPiutangModel(
                                    id: item.id,
                                    tipe: item.tipe,
                                    nominal: item.nominal,
                                    pihakTerkait: item.pihakTerkait,
                                    akunId: item.akunId,
                                    waktu: item.waktu,
                                    tenggatWaktu: item.tenggatWaktu,
                                    tanggalPelunasan: null,
                                    catatan: item.catatan,
                                    isLunas: false,
                                  );
                                  _expandedLunasIds.remove(item.id);
                                  ref
                                      .read(
                                        utangPiutangControllerProvider.notifier,
                                      )
                                      .updateUtangPiutang(updatedItem);
                                  Navigator.pop(dialogContext);
                                },
                                child: const Text('Batal Lunas'),
                              ),
                            ],
                          ),
                        );
                      } else if (value == 'hapus') {
                        if (isBeku) {
                          final confirmed =
                              await MonthlyFreezeGuard.confirmModification(
                                context,
                                waktu: item.waktu,
                                actionLabel:
                                    'menghapus data ${isUtang ? "utang" : "piutang"} ini',
                                itemDescription: item.pihakTerkait,
                                isDestructive: true,
                              );
                          if (confirmed) {
                            ref
                                .read(utangPiutangControllerProvider.notifier)
                                .hapusUtangPiutang(item.id);
                          }
                          return;
                        }
                        showDialog<void>(
                          context: context,
                          builder: (dialogContext) => AlertDialog(
                            title: const Text('Konfirmasi Hapus'),
                            content: Text(
                              'Apakah Anda yakin ingin menghapus data ${isUtang ? "utang" : "piutang"} ini?',
                            ),
                            actions: [
                              TextButton(
                                onPressed: () => Navigator.pop(dialogContext),
                                child: const Text('Batal'),
                              ),
                              FilledButton(
                                onPressed: () {
                                  ref
                                      .read(
                                        utangPiutangControllerProvider.notifier,
                                      )
                                      .hapusUtangPiutang(item.id);
                                  Navigator.pop(dialogContext);
                                },
                                child: const Text('Hapus'),
                              ),
                            ],
                          ),
                        );
                      }
                    },
                    itemBuilder: (context) => [
                      if (!item.isLunas)
                        const PopupMenuItem(
                          value: 'pelunasan',
                          child: Row(
                            children: [
                              Icon(Icons.check_circle_outline, size: 18),
                              SizedBox(width: 8),
                              Text('Pelunasan'),
                            ],
                          ),
                        ),
                      if (!item.isLunas)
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
                      if (item.isLunas)
                        const PopupMenuItem(
                          value: 'batal_lunas',
                          child: Row(
                            children: [
                              Icon(Icons.undo_rounded, size: 18),
                              SizedBox(width: 8),
                              Text('Batal Lunas'),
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
                ),
                if (item.isLunas)
                  Padding(
                    padding: const EdgeInsets.only(left: 2, right: 2),
                    child: Icon(
                      Icons.keyboard_arrow_up_rounded,
                      size: 18,
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 6),
            // Nominal utama
            Padding(
              padding: const EdgeInsets.only(right: 6),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.nominal.toIdr(),
                    style: TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.bold,
                      color: item.isLunas
                          ? colorScheme.onSurfaceVariant
                          : colorTipe,
                      decoration: item.isLunas
                          ? TextDecoration.lineThrough
                          : null,
                      decorationColor: colorScheme.onSurfaceVariant,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 10),
                  _buildCardInfoRow(
                    context,
                    icon: Icons.person_outline_rounded,
                    label: isUtang ? 'Utang ke' : 'Piutang ke',
                    value: item.pihakTerkait,
                    valueWeight: FontWeight.w700,
                    valueColor: item.isLunas
                        ? colorScheme.onSurfaceVariant
                        : null,
                  ),
                  const SizedBox(height: 5),
                  _buildCardInfoRow(
                    context,
                    icon: Icons.account_balance_wallet_outlined,
                    label: item.isLunas ? 'Akun Pelunasan' : 'Akun',
                    value: namaAkun,
                    valueColor: item.isLunas
                        ? colorScheme.onSurfaceVariant
                        : null,
                  ),
                  if (item.catatan.isNotEmpty) ...[
                    const SizedBox(height: 5),
                    _buildCardInfoRow(
                      context,
                      icon: Icons.notes_rounded,
                      label: 'Catatan',
                      value: item.catatan,
                      isItalic: true,
                      maxLines: 2,
                      valueColor: colorScheme.onSurfaceVariant,
                    ),
                  ],
                  const Divider(height: 18),
                  _buildCardInfoRow(
                    context,
                    icon: Icons.calendar_today_outlined,
                    label: 'Dibuat',
                    value: tglBuat,
                    valueColor: colorScheme.onSurfaceVariant,
                  ),
                  const SizedBox(height: 4),
                  _buildCardInfoRow(
                    context,
                    icon: Icons.event_rounded,
                    label: 'Jatuh Tempo',
                    value: formatJatuhTempo,
                    valueWeight: item.isLunas
                        ? FontWeight.normal
                        : FontWeight.w700,
                    valueColor: item.isLunas
                        ? colorScheme.onSurfaceVariant
                        : (isOverdue
                              ? Colors.red
                              : (isDarkTheme
                                    ? Colors.orange.shade300
                                    : Colors.orange.shade800)),
                  ),
                  const SizedBox(height: 4),
                  _buildCardInfoRow(
                    context,
                    icon: Icons.event_available_rounded,
                    label: 'Tanggal Pelunasan',
                    value: tglPelunasanText,
                    valueWeight: item.isLunas
                        ? FontWeight.w700
                        : FontWeight.normal,
                    valueColor: item.isLunas
                        ? lunasAccent
                        : colorScheme.onSurfaceVariant,
                  ),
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
      child: item.isLunas
          ? InkWell(
              onTap: () => _toggleExpandedLunas(item.id),
              child: animatedContent,
            )
          : animatedContent,
    );
  }

  Widget _buildCardInfoRow(
    BuildContext context, {
    required IconData icon,
    required String label,
    required String value,
    Color? valueColor,
    FontWeight valueWeight = FontWeight.w500,
    bool isItalic = false,
    int maxLines = 1,
  }) {
    final secondaryColor = Theme.of(context).colorScheme.onSurfaceVariant;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 1.5),
          child: Icon(icon, size: 14, color: secondaryColor),
        ),
        const SizedBox(width: 6),
        Expanded(
          child: Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: '$label: ',
                  style: TextStyle(fontSize: 12, color: secondaryColor),
                ),
                TextSpan(
                  text: value,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: valueWeight,
                    fontStyle: isItalic ? FontStyle.italic : FontStyle.normal,
                    color: valueColor,
                  ),
                ),
              ],
            ),
            maxLines: maxLines,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }

  void _tampilFormPelunasan(
    BuildContext context,
    WidgetRef ref,
    UtangPiutangModel item,
  ) {
    String? selectedAkunId;
    DateTime? selectedDate;
    String? akunError;
    String? dateError;
    final isUtang = item.tipe == TipeUtangPiutang.utang;

    const bulanMap = [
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

    showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (dialogContext, setStateDialog) {
            final akunState = ref.watch(akunControllerProvider);
            final colorScheme = Theme.of(dialogContext).colorScheme;
            return AlertDialog(
              title: Text(isUtang ? 'Pelunasan Utang' : 'Pelunasan Piutang'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Total: ${item.nominal.toIdr()}',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 16),
                    akunState.maybeWhen(
                      data: (listAkun) => DropdownButtonFormField<String>(
                        isExpanded: true,
                        initialValue: selectedAkunId,
                        decoration: InputDecoration(
                          border: const OutlineInputBorder(),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          errorText: akunError,
                          errorMaxLines: 2,
                        ),
                        hint: Text(
                          isUtang
                              ? 'Akun untuk Membayar'
                              : 'Akun untuk Menerima',
                          overflow: TextOverflow.ellipsis,
                        ),
                        items: [
                          ...listAkun.map(
                            (a) => DropdownMenuItem(
                              value: a.id,
                              child: Text(
                                a.nama,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ),
                          const DropdownMenuItem(
                            value: 'add_new',
                            child: Text(
                              '+ Tambahkan akun',
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: Colors.blue,
                              ),
                            ),
                          ),
                        ],
                        onChanged: (val) {
                          if (val == 'add_new') {
                            setStateDialog(() => selectedAkunId = null);

                            Navigator.push(
                              dialogContext,
                              MaterialPageRoute(
                                builder: (_) => const KelolaAkunScreen(),
                              ),
                            );
                            return;
                          }

                          setStateDialog(() {
                            selectedAkunId = val;
                            akunError = null;
                          });
                        },
                      ),
                      orElse: () => const CircularProgressIndicator(),
                    ),
                    const SizedBox(height: 12),
                    InkWell(
                      borderRadius: BorderRadius.circular(4),
                      onTap: () async {
                        final minDate = DateTime(
                          item.waktu.year,
                          item.waktu.month,
                          item.waktu.day,
                        );
                        final now = DateTime.now();
                        final today = DateTime(now.year, now.month, now.day);
                        final defaultInitial = today.isBefore(minDate)
                            ? minDate
                            : today;
                        final initialDate =
                            selectedDate != null &&
                                !selectedDate!.isBefore(minDate)
                            ? selectedDate!
                            : defaultInitial;
                        final maxDate = minDate.isAfter(DateTime(2100))
                            ? minDate
                            : DateTime(2100);

                        final date = await showDatePicker(
                          context: dialogContext,
                          initialDate: initialDate,
                          firstDate: minDate,
                          lastDate: maxDate,
                        );
                        if (date != null) {
                          setStateDialog(() {
                            selectedDate = date;
                            dateError = null;
                          });
                        }
                      },
                      child: InputDecorator(
                        decoration: InputDecoration(
                          labelText: 'Tanggal Pelunasan',
                          border: const OutlineInputBorder(),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 12,
                          ),
                          suffixIcon: const Icon(Icons.calendar_month),
                          errorText: dateError,
                          errorMaxLines: 2,
                        ),
                        child: Text(
                          selectedDate == null
                              ? 'Pilih tanggal pelunasan'
                              : '${selectedDate!.day.toString().padLeft(2, '0')} ${bulanMap[selectedDate!.month]} ${selectedDate!.year}',
                          style: TextStyle(
                            fontWeight: selectedDate == null
                                ? FontWeight.normal
                                : FontWeight.bold,
                            color: selectedDate == null
                                ? colorScheme.onSurfaceVariant
                                : null,
                          ),
                        ),
                      ),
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
                  onPressed: () async {
                    final minDate = DateTime(
                      item.waktu.year,
                      item.waktu.month,
                      item.waktu.day,
                    );
                    final missingAkun = selectedAkunId == null;
                    final missingDate = selectedDate == null;
                    final isBeforeCreated =
                        selectedDate != null &&
                        DateTime(
                          selectedDate!.year,
                          selectedDate!.month,
                          selectedDate!.day,
                        ).isBefore(minDate);
                    if (missingAkun || missingDate || isBeforeCreated) {
                      setStateDialog(() {
                        akunError = missingAkun
                            ? 'Pilih akun pelunasan!'
                            : null;
                        dateError = missingDate
                            ? 'Pilih tanggal pelunasan terlebih dahulu!'
                            : (isBeforeCreated
                                  ? 'Tanggal pelunasan tidak boleh sebelum tanggal dibuat!'
                                  : null);
                      });
                      return;
                    }

                    if (item.isLunas) {
                      final confirmed =
                          await MonthlyFreezeGuard.confirmModification(
                            dialogContext,
                            waktu: item.waktu,
                            actionLabel:
                                'menandai lunas ${isUtang ? "utang" : "piutang"} ini',
                            itemDescription: item.pihakTerkait,
                          );
                      if (!confirmed || !dialogContext.mounted) return;
                    }

                    final updatedItem = UtangPiutangModel(
                      id: item.id,
                      tipe: item.tipe,
                      nominal: item.nominal,
                      pihakTerkait: item.pihakTerkait,
                      akunId: selectedAkunId,
                      waktu: item.waktu,
                      tenggatWaktu: item.tenggatWaktu,
                      tanggalPelunasan: selectedDate,
                      catatan: item.catatan,
                      isLunas: true,
                    );
                    ref
                        .read(utangPiutangControllerProvider.notifier)
                        .updateUtangPiutang(updatedItem);
                    Navigator.pop(dialogContext);
                  },
                  child: const Text('Lunas'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _tampilFormFilter(List<AkunModel> akunList) {
    final allItems = ref.read(utangPiutangControllerProvider).value ?? [];
    final namaMap = <String, String>{};
    for (final item in allItems) {
      final trimmed = item.pihakTerkait.trim();
      if (trimmed.isNotEmpty) {
        namaMap.putIfAbsent(trimmed.toLowerCase(), () => trimmed);
      }
    }
    final daftarNama = namaMap.values.toList()
      ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));

    final savedNama = ref.read(utangFilterNamaPihakProvider);
    TipeUtangPiutang? tempTipe = ref.read(utangFilterTipeProvider);
    String? tempNamaPihak = savedNama != null
        ? namaMap[savedNama.trim().toLowerCase()]
        : null;
    String tempKataKunci = ref.read(utangFilterKataKunciProvider);
    String? tempAkunId = ref.read(utangFilterAkunIdProvider);
    bool? tempStatusLunas = ref.read(utangFilterStatusLunasProvider);

    final kataCtrl = TextEditingController(text: tempKataKunci);

    final initialTipe = tempTipe;
    final initialNamaPihak = tempNamaPihak;
    final initialKataKunci = tempKataKunci;
    final initialAkunId = tempAkunId;
    final initialStatusLunas = tempStatusLunas;

    showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return DialogControllerScope(
          controllers: [kataCtrl],
          child: StatefulBuilder(
            builder: (contextState, setStateDialog) {
              bool hasInput() {
                return tempTipe != null ||
                    tempStatusLunas != null ||
                    tempNamaPihak != null ||
                    tempAkunId != null ||
                    tempKataKunci.trim().isNotEmpty;
              }

              bool hasChanged() {
                return tempTipe != initialTipe ||
                    tempStatusLunas != initialStatusLunas ||
                    tempNamaPihak != initialNamaPihak ||
                    tempAkunId != initialAkunId ||
                    tempKataKunci != initialKataKunci;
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

              final sortedAkunList = [...akunList]
                ..sort(
                  (a, b) =>
                      a.nama.toLowerCase().compareTo(b.nama.toLowerCase()),
                );
              final validTempAkunId =
                  sortedAkunList.any((a) => a.id == tempAkunId)
                  ? tempAkunId
                  : null;

              return PopScope<void>(
                canPop: !hasChanged(),
                onPopInvokedWithResult: (bool didPop, void result) async {
                  if (didPop) return;
                  await prosesBatal();
                },
                child: AlertDialog(
                  title: const Text('Filter Utang Piutang'),
                  content: SizedBox(
                    width: 400,
                    child: SingleChildScrollView(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          DropdownButtonFormField<TipeUtangPiutang>(
                            isExpanded: true,
                            initialValue: tempTipe,
                            decoration: const InputDecoration(
                              labelText: 'Jenis Transaksi',
                              border: OutlineInputBorder(),
                            ),
                            items: const [
                              DropdownMenuItem(
                                value: TipeUtangPiutang.piutang,
                                child: Text(
                                  'Piutang',
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              DropdownMenuItem(
                                value: TipeUtangPiutang.utang,
                                child: Text(
                                  'Utang',
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                            onChanged: (val) =>
                                setStateDialog(() => tempTipe = val),
                          ),
                          const SizedBox(height: 12),
                          DropdownButtonFormField<bool>(
                            isExpanded: true,
                            initialValue: tempStatusLunas,
                            decoration: const InputDecoration(
                              labelText: 'Status Pelunasan',
                              border: OutlineInputBorder(),
                            ),
                            items: const [
                              DropdownMenuItem(
                                value: false,
                                child: Text(
                                  'Belum Lunas',
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              DropdownMenuItem(
                                value: true,
                                child: Text(
                                  'Lunas',
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                            onChanged: (val) =>
                                setStateDialog(() => tempStatusLunas = val),
                          ),
                          const SizedBox(height: 12),
                          DropdownButtonFormField<String>(
                            isExpanded: true,
                            initialValue: tempNamaPihak,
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
                                setStateDialog(() => tempNamaPihak = val),
                          ),
                          const SizedBox(height: 12),
                          DropdownButtonFormField<String>(
                            isExpanded: true,
                            initialValue: validTempAkunId,
                            decoration: const InputDecoration(
                              labelText: 'Pilih Akun',
                              border: OutlineInputBorder(),
                            ),
                            items: sortedAkunList
                                .map(
                                  (a) => DropdownMenuItem(
                                    value: a.id,
                                    child: Text(
                                      a.nama,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                )
                                .toList(),
                            onChanged: (val) =>
                                setStateDialog(() => tempAkunId = val),
                          ),
                          const SizedBox(height: 12),
                          TextField(
                            controller: kataCtrl,
                            maxLength: 64,
                            decoration: const InputDecoration(
                              labelText: 'Catatan',
                              prefixIcon: Icon(Icons.search),
                              border: OutlineInputBorder(),
                            ),
                            onChanged: (val) =>
                                setStateDialog(() => tempKataKunci = val),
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
                              Navigator.pop(dialogContext);

                              ref.read(utangFilterTipeProvider.notifier).state =
                                  tempTipe;
                              ref
                                      .read(
                                        utangFilterNamaPihakProvider.notifier,
                                      )
                                      .state =
                                  tempNamaPihak;
                              ref
                                  .read(utangFilterKataKunciProvider.notifier)
                                  .state = tempKataKunci
                                  .trim();
                              ref
                                      .read(utangFilterAkunIdProvider.notifier)
                                      .state =
                                  tempAkunId;
                              ref
                                      .read(
                                        utangFilterStatusLunasProvider.notifier,
                                      )
                                      .state =
                                  tempStatusLunas;

                              ref
                                      .read(
                                        utangIsFilterActiveProvider.notifier,
                                      )
                                      .state =
                                  tempTipe != null ||
                                  tempStatusLunas != null ||
                                  tempNamaPihak != null ||
                                  tempAkunId != null ||
                                  tempKataKunci.trim().isNotEmpty;
                            }
                          : null,
                      child: const Text('Terapkan'),
                    ),
                  ],
                ),
              );
            },
          ),
        );
      },
    );
  }
}
