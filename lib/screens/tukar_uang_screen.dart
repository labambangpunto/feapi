import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:material_ui/material_ui.dart';

import '../controllers/akun_controller.dart';
import '../controllers/tukar_uang_controller.dart';
import '../models/akun_model.dart';
import '../models/tukar_uang_model.dart';
import '../utils/currency_format.dart';
import '../utils/dialog_controller_scope.dart';
import '../utils/monthly_freeze_guard.dart';
import '../widgets/collapsing_sliver_app_bar.dart';
import 'analisa_tukar_screen.dart';
import 'capaian_bulan_lalu_screen.dart';
import 'form_tukar_uang.dart';

final tukarSelectedMonthProvider = StateProvider<DateTime>((ref) {
  final now = DateTime.now();
  return DateTime(now.year, now.month);
});
final tukarIsFilterActiveProvider = StateProvider<bool>((ref) => false);
final tukarFilterKataKunciProvider = StateProvider<String>((ref) => '');
final tukarFilterAkunIdProvider = StateProvider<String?>((ref) => null);
final tukarFilterNamaPihakProvider = StateProvider<String?>((ref) => null);
final tukarFilterPelakuProvider = StateProvider<PelakuTukarUang?>(
  (ref) => null,
);

class TukarUangScreen extends ConsumerStatefulWidget {
  const TukarUangScreen({super.key});

  @override
  ConsumerState<TukarUangScreen> createState() => _TukarUangScreenState();
}

class _TukarUangScreenState extends ConsumerState<TukarUangScreen> {
  final Set<String> _expandedIds = {};

  void _toggleExpanded(String id) {
    setState(() {
      if (_expandedIds.contains(id)) {
        _expandedIds.remove(id);
      } else {
        _expandedIds.add(id);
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

  String _namaAkun(List<AkunModel> akunList, String? id) {
    if (id == null || id.isEmpty) return '-';
    for (final a in akunList) {
      if (a.id == id) return a.nama;
    }
    return 'Akun terhapus';
  }

  @override
  Widget build(BuildContext context) {
    final rootColorScheme = Theme.of(context).colorScheme;

    final state = ref.watch(tukarUangControllerProvider);
    final akunList = ref.watch(akunControllerProvider).value ?? [];
    final selectedMonth = ref.watch(tukarSelectedMonthProvider);
    final isFilterActive = ref.watch(tukarIsFilterActiveProvider);
    final filterKataKunci = ref.watch(tukarFilterKataKunciProvider);
    final filterAkunId = ref.watch(tukarFilterAkunIdProvider);
    final filterNamaPihak = ref.watch(tukarFilterNamaPihakProvider);
    final filterPelaku = ref.watch(tukarFilterPelakuProvider);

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
    final appBarTitle = 'Tukar Uang $displayMonth';
    final hasMonthData = allItems.any(
      (e) =>
          e.waktu.year == selectedMonthKey.year &&
          e.waktu.month == selectedMonthKey.month,
    );
    final hasActiveFilter = isFilterActive;

    final sliverAppBar = CollapsingSliverAppBar(
      title: appBarTitle,
      expandedTitle: 'Tukar Uang',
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
          var filteredList = listData
              .where(
                (e) =>
                    e.waktu.year == selectedMonthKey.year &&
                    e.waktu.month == selectedMonthKey.month,
              )
              .toList();

          if (isFilterActive) {
            if (filterPelaku != null) {
              filteredList = filteredList
                  .where((e) => e.pelaku == filterPelaku)
                  .toList();
            }
            if (filterAkunId != null) {
              filteredList = filteredList
                  .where(
                    (e) =>
                        e.akunDiberikanId == filterAkunId ||
                        e.akunDiterimaId == filterAkunId,
                  )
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
          }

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

              int countSaya = 0;
              double totalSaya = 0;
              int countOrangLain = 0;
              double totalOrangLain = 0;

              for (final item in filteredList) {
                if (item.pelaku == PelakuTukarUang.sayaMenukar) {
                  countSaya++;
                  totalSaya += item.nominal;
                } else {
                  countOrangLain++;
                  totalOrangLain += item.nominal;
                }
              }

              final Map<String, List<TukarUangModel>> groupedData = {};
              for (final item in filteredList) {
                final dateKey =
                    '${item.waktu.year}-${item.waktu.month}-${item.waktu.day}';
                groupedData.putIfAbsent(dateKey, () => []).add(item);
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
                            for (final entry in groupedData.entries)
                              // Card Pembungkus Catatan Tukar Uang dalam Satu Hari
                              Padding(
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
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Padding(
                                          padding: const EdgeInsets.fromLTRB(
                                            4,
                                            2,
                                            4,
                                            8,
                                          ),
                                          child: Text(
                                            _formatHeadingTanggal(
                                              entry.value.first.waktu,
                                            ),
                                            style: TextStyle(
                                              fontWeight: FontWeight.bold,
                                              fontSize: 13,
                                              color: rootColorScheme
                                                  .onSurfaceVariant,
                                            ),
                                          ),
                                        ),
                                        for (
                                          int rowIndex = 0;
                                          rowIndex <
                                              (entry.value.length +
                                                      crossAxisCount -
                                                      1) ~/
                                                  crossAxisCount;
                                          rowIndex++
                                        ) ...[
                                          if (rowIndex > 0)
                                            const SizedBox(height: 8),
                                          Row(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              for (
                                                int c = 0;
                                                c < crossAxisCount;
                                                c++
                                              ) ...[
                                                if (c > 0)
                                                  const SizedBox(width: 8),
                                                Expanded(
                                                  child:
                                                      (rowIndex * crossAxisCount +
                                                              c) <
                                                          entry.value.length
                                                      ? _buildItemCard(
                                                          context,
                                                          entry.value[rowIndex *
                                                                  crossAxisCount +
                                                              c],
                                                          akunList,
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
                                              const AnalisaTukarScreen(),
                                        ),
                                      );
                                    },
                                    child: Padding(
                                      padding: const EdgeInsets.all(16.0),
                                      child: Column(
                                        children: [
                                          const Text(
                                            'Ringkasan Tukar Uang',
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
                                                      Icons.swap_horiz_rounded,
                                                      color: Colors.indigo,
                                                    ),
                                                    const SizedBox(height: 4),
                                                    Text(
                                                      '$countSaya Saya Menukar',
                                                      textAlign:
                                                          TextAlign.center,
                                                      style: const TextStyle(
                                                        fontWeight:
                                                            FontWeight.bold,
                                                      ),
                                                    ),
                                                    Text(
                                                      totalSaya.toIdr(),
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
                                                      Icons
                                                          .currency_exchange_rounded,
                                                      color: Colors.green,
                                                    ),
                                                    const SizedBox(height: 4),
                                                    Text(
                                                      '$countOrangLain Orang Lain',
                                                      textAlign:
                                                          TextAlign.center,
                                                      style: const TextStyle(
                                                        fontWeight:
                                                            FontWeight.bold,
                                                      ),
                                                    ),
                                                    Text(
                                                      totalOrangLain.toIdr(),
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
                                            'Belum ada catatan tukar uang di bulan ini. Ketuk kotak ini untuk melihat Capaian Bulan Lalu.',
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
                                          Icons.currency_exchange_rounded,
                                          size: 36,
                                          color:
                                              rootColorScheme.onSurfaceVariant,
                                        ),
                                        const SizedBox(height: 10),
                                        const Text(
                                          'Belum ada catatan tukar uang',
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
        padding: const EdgeInsets.only(bottom: 12),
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
                        ref.read(tukarSelectedMonthProvider.notifier).state =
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
                  ref.read(tukarSelectedMonthProvider.notifier).state =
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
                        ref.read(tukarIsFilterActiveProvider.notifier).state =
                            false;
                        ref.read(tukarFilterKataKunciProvider.notifier).state =
                            '';
                        ref.read(tukarFilterAkunIdProvider.notifier).state =
                            null;
                        ref.read(tukarFilterNamaPihakProvider.notifier).state =
                            null;
                        ref.read(tukarFilterPelakuProvider.notifier).state =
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
              PopupMenuButton<PelakuTukarUang>(
                offset: const Offset(0, -120),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(23),
                ),
                onSelected: (pelaku) {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => FormTukarUangScreen(pelaku: pelaku),
                    ),
                  );
                },
                itemBuilder: (context) => const [
                  PopupMenuItem(
                    value: PelakuTukarUang.sayaMenukar,
                    child: Row(
                      children: [
                        Icon(Icons.swap_horiz_rounded, color: Colors.indigo),
                        SizedBox(width: 16),
                        Text('Saya Menukar Uang'),
                      ],
                    ),
                  ),
                  PopupMenuItem(
                    value: PelakuTukarUang.orangLainMenukar,
                    child: Row(
                      children: [
                        Icon(
                          Icons.currency_exchange_rounded,
                          color: Colors.green,
                        ),
                        SizedBox(width: 16),
                        Text('Orang Lain Menukar ke Saya'),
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

  Widget _buildItemCard(
    BuildContext context,
    TukarUangModel item,
    List<AkunModel> akunList,
  ) {
    final isSayaMenukar = item.pelaku == PelakuTukarUang.sayaMenukar;
    final colorScheme = Theme.of(context).colorScheme;
    final isDarkTheme = Theme.of(context).brightness == Brightness.dark;
    final colorTipe = isSayaMenukar ? Colors.indigo : Colors.green.shade700;
    final akunDiberikan = _namaAkun(akunList, item.akunDiberikanId);
    final akunDiterima = _namaAkun(akunList, item.akunDiterimaId);
    final isBeku = MonthlyFreezeGuard.isFrozen(item.waktu);
    final isCollapsed = !_expandedIds.contains(item.id);
    final tipeIcon = isSayaMenukar
        ? Icons.swap_horiz_rounded
        : Icons.currency_exchange_rounded;
    final tipeLabel = isSayaMenukar
        ? 'Saya Menukar'
        : 'Orang Lain Menukar ke Saya';

    Widget buildCardContent() {
      if (isCollapsed) {
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
          child: Row(
            children: [
              Tooltip(
                message: tipeLabel,
                child: Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: colorTipe.withValues(
                      alpha: isDarkTheme ? 0.22 : 0.14,
                    ),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(tipeIcon, size: 18, color: colorTipe),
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
                        color: colorTipe,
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
                Icon(tipeIcon, size: 16, color: colorTipe),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    tipeLabel,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: colorTipe,
                    ),
                  ),
                ),
                if (isBeku)
                  const Padding(
                    padding: EdgeInsets.only(right: 4),
                    child: Tooltip(
                      message: 'Catatan bulan lalu (beku)',
                      child: Icon(
                        Icons.ac_unit_rounded,
                        size: 15,
                        color: Colors.blueGrey,
                      ),
                    ),
                  ),
                PopupMenuButton<String>(
                  padding: EdgeInsets.zero,
                  iconSize: 20,
                  onSelected: (value) {
                    if (value == 'edit') {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => FormTukarUangScreen(
                            pelaku: item.pelaku,
                            dataEdit: item,
                          ),
                        ),
                      );
                    } else if (value == 'hapus') {
                      _konfirmasiHapus(context, item);
                    }
                  },
                  itemBuilder: (context) => const [
                    PopupMenuItem(
                      value: 'edit',
                      child: Row(
                        children: [
                          Icon(Icons.edit_outlined, size: 18),
                          SizedBox(width: 8),
                          Text('Edit'),
                        ],
                      ),
                    ),
                    PopupMenuItem(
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
                  Text(
                    item.nominal.toIdr(),
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                      color: colorTipe,
                    ),
                  ),
                  const SizedBox(height: 8),
                  _buildDetailRow(
                    context,
                    icon: Icons.person_outline,
                    label: isSayaMenukar ? 'Menukar dengan' : 'Penukar',
                    value: item.pihakTerkait,
                    valueWeight: FontWeight.w600,
                  ),
                  const SizedBox(height: 4),
                  _buildDetailRow(
                    context,
                    icon: Icons.call_made_rounded,
                    label: 'Diberikan dari',
                    value: akunDiberikan,
                  ),
                  const SizedBox(height: 4),
                  _buildDetailRow(
                    context,
                    icon: Icons.call_received_rounded,
                    label: 'Diterima ke',
                    value: akunDiterima,
                  ),
                  const Divider(height: 16),
                  _buildDetailRow(
                    context,
                    icon: Icons.calendar_today_outlined,
                    label: 'Dicatat',
                    value: _formatShortDate(item.waktu),
                  ),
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
      color: colorScheme.surfaceContainerHigh,
      child: InkWell(
        onTap: () => _toggleExpanded(item.id),
        child: animatedContent,
      ),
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

  Future<void> _konfirmasiHapus(
    BuildContext context,
    TukarUangModel item,
  ) async {
    if (MonthlyFreezeGuard.isFrozen(item.waktu)) {
      final confirmed = await MonthlyFreezeGuard.confirmModification(
        context,
        waktu: item.waktu,
        actionLabel: 'menghapus catatan tukar uang ini',
        itemDescription: '${item.nominal.toIdr()} • ${item.pihakTerkait}',
        isDestructive: true,
      );
      if (confirmed) {
        ref.read(tukarUangControllerProvider.notifier).hapusTukarUang(item.id);
      }
      return;
    }
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus Catatan?'),
        content: Text(
          'Catatan tukar uang sebesar ${item.nominal.toIdr()} dengan ${item.pihakTerkait} akan dihapus permanen.',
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
                  .read(tukarUangControllerProvider.notifier)
                  .hapusTukarUang(item.id);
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
      text: ref.read(tukarFilterKataKunciProvider),
    );
    final allItems = ref.read(tukarUangControllerProvider).value ?? [];
    final akunList = ref.read(akunControllerProvider).value ?? [];
    final sortedAkunList = [...akunList]
      ..sort((a, b) => a.nama.toLowerCase().compareTo(b.nama.toLowerCase()));

    final namaMap = <String, String>{};
    for (final item in allItems) {
      final pihak = item.pihakTerkait.trim();
      if (pihak.isNotEmpty) {
        namaMap.putIfAbsent(pihak.toLowerCase(), () => pihak);
      }
    }
    final daftarNama = namaMap.values.toList()
      ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));

    final savedNama = ref.read(tukarFilterNamaPihakProvider);
    PelakuTukarUang? selectedPelaku = ref.read(tukarFilterPelakuProvider);
    String? selectedAkunId = ref.read(tukarFilterAkunIdProvider);
    String? selectedNama = savedNama != null
        ? namaMap[savedNama.trim().toLowerCase()]
        : null;

    final initialKeyword = keywordCtrl.text;
    final initialPelaku = selectedPelaku;
    final initialAkunId = selectedAkunId;
    final initialNama = selectedNama;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => DialogControllerScope(
        controllers: [keywordCtrl],
        child: StatefulBuilder(
          builder: (context, setStateDialog) {
            bool hasInput() {
              return selectedPelaku != null ||
                  selectedAkunId != null ||
                  selectedNama != null ||
                  keywordCtrl.text.trim().isNotEmpty;
            }

            bool hasChanged() {
              return selectedPelaku != initialPelaku ||
                  selectedAkunId != initialAkunId ||
                  selectedNama != initialNama ||
                  keywordCtrl.text != initialKeyword;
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

            final validAkunId =
                sortedAkunList.any((a) => a.id == selectedAkunId)
                ? selectedAkunId
                : null;

            return PopScope<void>(
              canPop: !hasChanged(),
              onPopInvokedWithResult: (bool didPop, void result) async {
                if (didPop) return;
                await prosesBatal();
              },
              child: AlertDialog(
                title: const Text('Filter Tukar Uang'),
                content: SizedBox(
                  width: 400,
                  child: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        DropdownButtonFormField<PelakuTukarUang>(
                          isExpanded: true,
                          initialValue: selectedPelaku,
                          decoration: const InputDecoration(
                            labelText: 'Pelaku Penukaran',
                            border: OutlineInputBorder(),
                          ),
                          items: const [
                            DropdownMenuItem(
                              value: PelakuTukarUang.orangLainMenukar,
                              child: Text('Orang Lain Menukar'),
                            ),
                            DropdownMenuItem(
                              value: PelakuTukarUang.sayaMenukar,
                              child: Text('Saya Menukar'),
                            ),
                          ],
                          onChanged: (val) =>
                              setStateDialog(() => selectedPelaku = val),
                        ),
                        const SizedBox(height: 12),
                        DropdownButtonFormField<String>(
                          isExpanded: true,
                          initialValue: validAkunId,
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
                              setStateDialog(() => selectedAkunId = val),
                        ),
                        const SizedBox(height: 12),
                        DropdownButtonFormField<String>(
                          isExpanded: true,
                          initialValue: selectedNama,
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
                            labelText: 'Catatan',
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
                                    .read(tukarFilterKataKunciProvider.notifier)
                                    .state =
                                keyword;
                            ref.read(tukarFilterAkunIdProvider.notifier).state =
                                selectedAkunId;
                            ref
                                    .read(tukarFilterNamaPihakProvider.notifier)
                                    .state =
                                selectedNama;
                            ref.read(tukarFilterPelakuProvider.notifier).state =
                                selectedPelaku;
                            ref
                                    .read(tukarIsFilterActiveProvider.notifier)
                                    .state =
                                keyword.isNotEmpty ||
                                selectedAkunId != null ||
                                selectedNama != null ||
                                selectedPelaku != null;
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
