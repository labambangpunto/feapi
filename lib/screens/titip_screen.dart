import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:material_ui/material_ui.dart';

import '../controllers/akun_controller.dart';
import '../controllers/titip_barang_controller.dart';
import '../models/akun_model.dart';
import '../models/titip_barang_model.dart';
import '../utils/currency_format.dart';
import '../utils/dialog_controller_scope.dart';
import '../utils/monthly_freeze_guard.dart';
import '../widgets/collapsing_sliver_app_bar.dart';
import 'analisa_titip_screen.dart';
import 'capaian_bulan_lalu_screen.dart';
import 'form_titip_barang.dart';
import 'kelola_akun_screen.dart';

final titipSelectedMonthProvider = StateProvider<DateTime>((ref) {
  final now = DateTime.now();
  return DateTime(now.year, now.month);
});
final titipIsFilterActiveProvider = StateProvider<bool>((ref) => false);
final titipFilterKataKunciProvider = StateProvider<String>((ref) => '');
final titipFilterNamaPihakProvider = StateProvider<String?>((ref) => null);
final titipFilterSkenarioProvider = StateProvider<SkenarioTitipBarang?>(
  (ref) => null,
);
final titipFilterTipeProvider = StateProvider<TipeTitipBarang?>((ref) => null);
final titipFilterStatusSelesaiProvider = StateProvider<bool?>((ref) => null);

class TitipScreen extends ConsumerStatefulWidget {
  const TitipScreen({super.key});

  @override
  ConsumerState<TitipScreen> createState() => _TitipScreenState();
}

class _TitipScreenState extends ConsumerState<TitipScreen> {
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

  String _namaAkun(List<AkunModel> akunList, String? id) {
    if (id == null || id.isEmpty) return '-';
    for (final a in akunList) {
      if (a.id == id) return a.nama;
    }
    return 'Akun terhapus';
  }

  String _autoFormatText(String input) {
    String res = input.replaceAll(RegExp(r'[\\/:*?"<>|~#%&{}$]'), '');
    res = res.replaceAll(RegExp(r'\s{2,}'), ' ');
    res = res.replaceFirst(RegExp(r'^\.+'), '');
    res = res.trim();
    if (res.isNotEmpty) {
      res = res[0].toUpperCase() + res.substring(1);
    }
    return res;
  }

  String _statusLabel(TitipBarangModel item, bool overdue) {
    if (item.skenario == SkenarioTitipBarang.titipBeli) {
      if (item.isSelesai) return 'Selesai';
      if (overdue) return 'Terlambat';
      if (item.tipe == TipeTitipBarang.menitipkan) return 'Belum Lunas';
      if (item.sudahDibeli && !item.sudahLunas) return 'Belum Lunas';
      if (!item.sudahDibeli && item.sudahLunas) return 'Belum Dibeli';
      return 'Belum Dibeli';
    }
    if (item.isSelesai) {
      return item.tujuanAkhir == TujuanTitipLetak.dipindahkanKePihakKetiga
          ? 'Dipindahkan'
          : 'Diambil';
    }
    return overdue ? 'Lewat Tenggat' : 'Dititip';
  }

  IconData _statusIcon(TitipBarangModel item, bool overdue) {
    if (item.isSelesai) return Icons.check_circle_rounded;
    if (overdue) return Icons.warning_amber_rounded;
    if (item.skenario == SkenarioTitipBarang.titipBeli) {
      if (item.tipe == TipeTitipBarang.menitipkan) {
        return Icons.payments_outlined;
      }
      if (item.sudahDibeli && !item.sudahLunas) {
        return Icons.payments_outlined;
      }
      return Icons.shopping_cart_outlined;
    }
    return Icons.hourglass_bottom_rounded;
  }

  @override
  Widget build(BuildContext context) {
    final rootColorScheme = Theme.of(context).colorScheme;

    final state = ref.watch(titipBarangControllerProvider);
    final akunList = ref.watch(akunControllerProvider).value ?? [];
    final selectedMonth = ref.watch(titipSelectedMonthProvider);
    final isFilterActive = ref.watch(titipIsFilterActiveProvider);
    final filterKataKunci = ref.watch(titipFilterKataKunciProvider);
    final filterNamaPihak = ref.watch(titipFilterNamaPihakProvider);
    final filterSkenario = ref.watch(titipFilterSkenarioProvider);
    final filterTipe = ref.watch(titipFilterTipeProvider);
    final filterStatusSelesai = ref.watch(titipFilterStatusSelesaiProvider);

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
    final appBarTitle = 'Titip Barang $displayMonth';
    final hasMonthData = allItems.any(
      (e) =>
          e.waktu.year == selectedMonthKey.year &&
          e.waktu.month == selectedMonthKey.month,
    );
    final hasActiveFilter = isFilterActive;

    final sliverAppBar = CollapsingSliverAppBar(
      title: appBarTitle,
      expandedTitle: 'Titip Barang',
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
            if (filterStatusSelesai != null) {
              filteredList = filteredList
                  .where((e) => e.isSelesai == filterStatusSelesai)
                  .toList();
            }
            if (filterSkenario != null) {
              filteredList = filteredList
                  .where((e) => e.skenario == filterSkenario)
                  .toList();
            }
            if (filterTipe != null) {
              filteredList = filteredList
                  .where((e) => e.tipe == filterTipe)
                  .toList();
            }
            if (filterNamaPihak != null && filterNamaPihak.isNotEmpty) {
              final targetNama = filterNamaPihak.trim().toLowerCase();
              filteredList = filteredList
                  .where(
                    (e) =>
                        e.pihakTerkait.trim().toLowerCase() == targetNama ||
                        (e.pihakKetiga?.trim().toLowerCase() == targetNama),
                  )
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
          }

          // 3. Riwayat belum selesai dari bulan-bulan sebelumnya (terpisah dari filter 1 bulan)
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
              : <TitipBarangModel>[];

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

              int countTitipBeli = 0;
              double totalNominalBeli = 0;
              int countBelumLunas = 0;
              int countTitipLetak = 0;
              int unitTitipLetak = 0;

              for (final item in filteredList) {
                if (item.skenario == SkenarioTitipBarang.titipBeli) {
                  countTitipBeli++;
                  totalNominalBeli += item.nominal ?? 0;
                  if (!item.sudahLunas) countBelumLunas++;
                } else {
                  countTitipLetak++;
                  unitTitipLetak += item.kuantitas;
                }
              }

              final Map<String, List<TitipBarangModel>> groupedData = {};
              for (final item in filteredList) {
                final dateKey =
                    '${item.waktu.year}-${item.waktu.month}-${item.waktu.day}';
                groupedData.putIfAbsent(dateKey, () => []).add(item);
              }

              Widget buildGroupCard({
                required String heading,
                required List<TitipBarangModel> items,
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
                              _buildItemCard(context, items[i], akunList),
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
                                heading: 'Belum Selesai (Bulan Sebelumnya)',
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
                                              const AnalisaTitipScreen(),
                                        ),
                                      );
                                    },
                                    child: Padding(
                                      padding: const EdgeInsets.all(16.0),
                                      child: Column(
                                        children: [
                                          const Text(
                                            'Ringkasan Titip Barang',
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
                                                      Icons
                                                          .shopping_bag_outlined,
                                                      color: Colors.deepOrange,
                                                    ),
                                                    const SizedBox(height: 4),
                                                    Text(
                                                      '$countTitipBeli Titip Beli',
                                                      textAlign:
                                                          TextAlign.center,
                                                      style: const TextStyle(
                                                        fontWeight:
                                                            FontWeight.bold,
                                                      ),
                                                    ),
                                                    Text(
                                                      totalNominalBeli.toIdr(),
                                                      textAlign:
                                                          TextAlign.center,
                                                      style: const TextStyle(
                                                        fontSize: 12,
                                                        color: Colors.grey,
                                                      ),
                                                    ),
                                                    Text(
                                                      '$countBelumLunas belum lunas',
                                                      textAlign:
                                                          TextAlign.center,
                                                      style: const TextStyle(
                                                        fontSize: 11,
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
                                                          .inventory_2_outlined,
                                                      color: Colors.deepPurple,
                                                    ),
                                                    const SizedBox(height: 4),
                                                    Text(
                                                      '$countTitipLetak Titip Letak',
                                                      textAlign:
                                                          TextAlign.center,
                                                      style: const TextStyle(
                                                        fontWeight:
                                                            FontWeight.bold,
                                                      ),
                                                    ),
                                                    Text(
                                                      '$unitTitipLetak barang',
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
                                            'Belum ada catatan titip barang di bulan ini. Ketuk kotak ini untuk melihat Capaian Bulan Lalu.',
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
                                          Icons.inventory_2_outlined,
                                          size: 36,
                                          color:
                                              rootColorScheme.onSurfaceVariant,
                                        ),
                                        const SizedBox(height: 10),
                                        const Text(
                                          'Belum ada catatan titip barang',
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
                        ref.read(titipSelectedMonthProvider.notifier).state =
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
                  ref.read(titipSelectedMonthProvider.notifier).state =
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
                        ref.read(titipIsFilterActiveProvider.notifier).state =
                            false;
                        ref.read(titipFilterKataKunciProvider.notifier).state =
                            '';
                        ref.read(titipFilterNamaPihakProvider.notifier).state =
                            null;
                        ref.read(titipFilterSkenarioProvider.notifier).state =
                            null;
                        ref.read(titipFilterTipeProvider.notifier).state = null;
                        ref
                                .read(titipFilterStatusSelesaiProvider.notifier)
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
              PopupMenuButton<String>(
                offset: const Offset(0, -232),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(23),
                ),
                onSelected: (value) {
                  final (skenario, tipe) = switch (value) {
                    'beli_menitipkan' => (
                      SkenarioTitipBarang.titipBeli,
                      TipeTitipBarang.menitipkan,
                    ),
                    'beli_dititipkan' => (
                      SkenarioTitipBarang.titipBeli,
                      TipeTitipBarang.dititipkan,
                    ),
                    'letak_menitipkan' => (
                      SkenarioTitipBarang.titipLetak,
                      TipeTitipBarang.menitipkan,
                    ),
                    _ => (
                      SkenarioTitipBarang.titipLetak,
                      TipeTitipBarang.dititipkan,
                    ),
                  };
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) =>
                          FormTitipBarangScreen(skenario: skenario, tipe: tipe),
                    ),
                  );
                },
                itemBuilder: (context) => const [
                  PopupMenuItem(
                    value: 'beli_menitipkan',
                    child: Row(
                      children: [
                        Icon(
                          Icons.shopping_bag_outlined,
                          color: Colors.deepOrange,
                        ),
                        SizedBox(width: 12),
                        Text('Titip Beli — Saya Menitipkan'),
                      ],
                    ),
                  ),
                  PopupMenuItem(
                    value: 'beli_dititipkan',
                    child: Row(
                      children: [
                        Icon(
                          Icons.shopping_cart_checkout_rounded,
                          color: Colors.amber,
                        ),
                        SizedBox(width: 12),
                        Text('Titip Beli — Saya Dititipkan'),
                      ],
                    ),
                  ),
                  PopupMenuDivider(),
                  PopupMenuItem(
                    value: 'letak_menitipkan',
                    child: Row(
                      children: [
                        Icon(Icons.outbox_rounded, color: Colors.deepPurple),
                        SizedBox(width: 12),
                        Text('Titip Letak — Saya Menitipkan'),
                      ],
                    ),
                  ),
                  PopupMenuItem(
                    value: 'letak_dititipkan',
                    child: Row(
                      children: [
                        Icon(Icons.move_to_inbox_rounded, color: Colors.teal),
                        SizedBox(width: 12),
                        Text('Titip Letak — Saya Dititipkan'),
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
    TitipBarangModel item,
    List<AkunModel> akunList,
  ) {
    final isTitipBeli = item.skenario == SkenarioTitipBarang.titipBeli;
    final isMenitipkan = item.tipe == TipeTitipBarang.menitipkan;
    final colorScheme = Theme.of(context).colorScheme;
    final isDarkTheme = Theme.of(context).brightness == Brightness.dark;
    final colorTipe = isTitipBeli
        ? (isMenitipkan ? Colors.deepOrange : Colors.amber.shade800)
        : (isMenitipkan ? Colors.deepPurple : Colors.teal);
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
    final tipeIcon = isTitipBeli
        ? Icons.shopping_bag_outlined
        : (isMenitipkan ? Icons.outbox_rounded : Icons.move_to_inbox_rounded);
    final tipeLabel =
        '${isTitipBeli ? 'Titip Beli' : 'Titip Letak'} • ${isMenitipkan ? 'Menitipkan' : 'Dititipkan'}';

    Widget buildCardContent() {
      if (isCollapsedSelesai) {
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
                      isTitipBeli && item.nominal != null
                          ? '${item.pihakTerkait} • ${item.nominal!.toIdr()}'
                          : '${item.pihakTerkait} • x${item.kuantitas}',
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
                      _statusLabel(item, overdue),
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
                  tipeIcon,
                  size: 16,
                  color: item.isSelesai ? selesaiAccent : colorTipe,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    tipeLabel,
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
                        _statusIcon(item, overdue),
                        size: 12.5,
                        color: item.isSelesai
                            ? selesaiAccent
                            : (overdue ? Colors.red : colorTipe),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        _statusLabel(item, overdue),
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
                    if (value == 'toggle_beli') {
                      _toggleDibeli(item);
                    } else if (value == 'toggle_lunas') {
                      _toggleLunas(item);
                    } else if (value == 'toggle_selesai') {
                      _toggleSelesaiLetak(item);
                    } else if (value == 'edit') {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => FormTitipBarangScreen(
                            skenario: item.skenario,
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
                    if (isTitipBeli) ...[
                      if (!isMenitipkan)
                        PopupMenuItem(
                          value: 'toggle_beli',
                          child: Row(
                            children: [
                              Icon(
                                item.sudahDibeli
                                    ? Icons.undo_rounded
                                    : Icons.shopping_cart_outlined,
                                size: 18,
                              ),
                              const SizedBox(width: 8),
                              Flexible(
                                child: Text(
                                  item.sudahDibeli
                                      ? 'Tandai Belum Dibeli'
                                      : 'Tandai Sudah Dibeli',
                                ),
                              ),
                            ],
                          ),
                        ),
                      if (isMenitipkan || item.sudahDibeli)
                        PopupMenuItem(
                          value: 'toggle_lunas',
                          child: Row(
                            children: [
                              Icon(
                                item.sudahLunas
                                    ? Icons.undo_rounded
                                    : Icons.payments_outlined,
                                size: 18,
                              ),
                              const SizedBox(width: 8),
                              Flexible(
                                child: Text(
                                  item.sudahLunas
                                      ? 'Tandai Belum Lunas'
                                      : 'Tandai Sudah Lunas',
                                ),
                              ),
                            ],
                          ),
                        ),
                    ] else
                      PopupMenuItem(
                        value: 'toggle_selesai',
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
                                    ? 'Tandai Masih Dititip'
                                    : 'Tandai Sudah Diambil',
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
                  if (isTitipBeli) ...[
                    const SizedBox(height: 4),
                    Text(
                      (item.nominal ?? 0).toIdr(),
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: item.isSelesai ? selesaiAccent : colorTipe,
                      ),
                    ),
                  ],
                  const SizedBox(height: 8),
                  _buildDetailRow(
                    context,
                    icon: Icons.person_outline,
                    label: isTitipBeli
                        ? (isMenitipkan
                              ? 'Titip beli ke'
                              : 'Dititipi beli oleh')
                        : (isMenitipkan ? 'Diletakkan di' : 'Pemilik barang'),
                    value: item.pihakTerkait,
                  ),
                  if (isTitipBeli) ...[
                    if (!isMenitipkan) ...[
                      const SizedBox(height: 4),
                      _buildDetailRow(
                        context,
                        icon: Icons.shopping_cart_outlined,
                        label: 'Pembelian',
                        value: item.sudahDibeli
                            ? 'Sudah dibelikan'
                            : 'Belum dibelikan',
                        valueColor: item.sudahDibeli ? selesaiAccent : null,
                        valueWeight: item.sudahDibeli
                            ? FontWeight.w600
                            : FontWeight.normal,
                      ),
                      if (item.akunBeliId != null) ...[
                        const SizedBox(height: 4),
                        _buildDetailRow(
                          context,
                          icon: Icons.account_balance_wallet_outlined,
                          label: 'Akun Pembelian',
                          value: _namaAkun(akunList, item.akunBeliId),
                        ),
                      ],
                    ],
                    const SizedBox(height: 4),
                    _buildDetailRow(
                      context,
                      icon: Icons.payments_outlined,
                      label: 'Pelunasan',
                      value: item.sudahLunas ? 'Sudah lunas' : 'Belum lunas',
                      valueColor: item.sudahLunas ? selesaiAccent : null,
                      valueWeight: item.sudahLunas
                          ? FontWeight.w600
                          : FontWeight.normal,
                    ),
                    if (item.akunLunasId != null) ...[
                      const SizedBox(height: 4),
                      _buildDetailRow(
                        context,
                        icon: Icons.account_balance_wallet_outlined,
                        label: isMenitipkan
                            ? 'Akun Pembayaran'
                            : 'Akun Pelunasan',
                        value: _namaAkun(akunList, item.akunLunasId),
                      ),
                    ],
                  ] else ...[
                    if (item.tujuanAkhir != null) ...[
                      const SizedBox(height: 4),
                      _buildDetailRow(
                        context,
                        icon:
                            item.tujuanAkhir ==
                                TujuanTitipLetak.dipindahkanKePihakKetiga
                            ? Icons.forward_to_inbox_outlined
                            : Icons.assignment_return_outlined,
                        label: 'Tujuan',
                        value:
                            item.tujuanAkhir ==
                                TujuanTitipLetak.dipindahkanKePihakKetiga
                            ? 'Dipindahkan ke ${item.pihakKetiga ?? '-'}'
                            : 'Diambil Kembali',
                      ),
                    ],
                    const SizedBox(height: 4),
                    _buildDetailRow(
                      context,
                      icon: Icons.info_outline,
                      label: 'Status',
                      value: item.isSelesai
                          ? (item.tujuanAkhir ==
                                    TujuanTitipLetak.dipindahkanKePihakKetiga
                                ? 'Sudah Dipindahkan'
                                : 'Sudah Diambil')
                          : 'Masih Dititip',
                      valueColor: item.isSelesai ? selesaiAccent : null,
                      valueWeight: item.isSelesai
                          ? FontWeight.w600
                          : FontWeight.normal,
                    ),
                  ],
                  const Divider(height: 16),
                  _buildDetailRow(
                    context,
                    icon: Icons.calendar_today_outlined,
                    label: 'Tanggal Titip',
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
                  if (isTitipBeli &&
                      !isMenitipkan &&
                      item.sudahDibeli &&
                      item.tanggalBeli != null) ...[
                    const SizedBox(height: 4),
                    _buildDetailRow(
                      context,
                      icon: Icons.event_available_outlined,
                      label: 'Tanggal Pembelian',
                      value: _formatShortDate(item.tanggalBeli!),
                      valueColor: selesaiAccent,
                      valueWeight: FontWeight.w600,
                    ),
                  ],
                  if (isTitipBeli &&
                      item.sudahLunas &&
                      item.tanggalLunas != null) ...[
                    const SizedBox(height: 4),
                    _buildDetailRow(
                      context,
                      icon: Icons.event_available_rounded,
                      label: 'Tanggal Pelunasan',
                      value: _formatShortDate(item.tanggalLunas!),
                      valueColor: selesaiAccent,
                      valueWeight: FontWeight.w600,
                    ),
                  ],
                  if (!isTitipBeli &&
                      item.isSelesai &&
                      item.tanggalAmbil != null) ...[
                    const SizedBox(height: 4),
                    _buildDetailRow(
                      context,
                      icon: Icons.event_available_rounded,
                      label: 'Tanggal Pengambilan',
                      value: _formatShortDate(item.tanggalAmbil!),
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

  Widget _buildDialogDatePickerField({
    required BuildContext dialogContext,
    required DateTime minDate,
    required DateTime? selectedDate,
    required String labelText,
    required String placeholderText,
    required String? errorText,
    required ValueChanged<DateTime> onPicked,
  }) {
    final colorScheme = Theme.of(dialogContext).colorScheme;
    return InkWell(
      borderRadius: BorderRadius.circular(4),
      onTap: () async {
        final now = DateTime.now();
        final today = DateTime(now.year, now.month, now.day);
        final defaultInitial = today.isBefore(minDate) ? minDate : today;
        final initialDate =
            selectedDate != null && !selectedDate.isBefore(minDate)
            ? selectedDate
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
          onPicked(date);
        }
      },
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: labelText,
          border: const OutlineInputBorder(),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 12,
            vertical: 12,
          ),
          suffixIcon: const Icon(Icons.calendar_month),
          errorText: errorText,
          errorMaxLines: 2,
        ),
        child: Text(
          selectedDate == null
              ? placeholderText
              : '${selectedDate.day.toString().padLeft(2, '0')} ${_bulanShortMap[selectedDate.month]} ${selectedDate.year}',
          style: TextStyle(
            fontWeight: selectedDate == null
                ? FontWeight.normal
                : FontWeight.bold,
            color: selectedDate == null ? colorScheme.onSurfaceVariant : null,
          ),
        ),
      ),
    );
  }

  Future<({String akunId, DateTime tanggal})?> _pilihAkunDanTanggalDialog({
    required String title,
    required String description,
    required String hintText,
    required double? nominal,
    required DateTime tanggalTitip,
    required String dateLabel,
    required String datePlaceholder,
    String? initialAkunId,
    DateTime? initialDate,
  }) async {
    final minDate = DateTime(
      tanggalTitip.year,
      tanggalTitip.month,
      tanggalTitip.day,
    );
    String? selectedAkunId = initialAkunId;
    DateTime? selectedDate = initialDate;
    String? akunError;
    String? dateError;

    return showDialog<({String akunId, DateTime tanggal})>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (contextState, setStateDialog) => Consumer(
          builder: (contextConsumer, refConsumer, _) {
            final akunState = refConsumer.watch(akunControllerProvider);
            return AlertDialog(
              title: Text(title),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (nominal != null && nominal > 0) ...[
                      Text(
                        'Nominal: ${nominal.toIdr()}',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 6),
                    ],
                    Text(
                      description,
                      style: TextStyle(
                        fontSize: 13,
                        color: Theme.of(dialogContext)
                            .colorScheme
                            .onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 16),
                    akunState.maybeWhen(
                      data: (listAkun) {
                        final availableAkun = listAkun
                            .where(
                              (a) => !a.isDibekukan || a.id == selectedAkunId,
                            )
                            .toList();
                        final safeValue =
                            availableAkun.any((a) => a.id == selectedAkunId)
                            ? selectedAkunId
                            : null;
                        return DropdownButtonFormField<String>(
                          isExpanded: true,
                          initialValue: safeValue,
                          decoration: InputDecoration(
                            border: const OutlineInputBorder(),
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                            errorText: akunError,
                            errorMaxLines: 2,
                          ),
                          hint: Text(hintText, overflow: TextOverflow.ellipsis),
                          items: [
                            ...availableAkun.map(
                              (a) => DropdownMenuItem<String>(
                                value: a.id,
                                child: Text(
                                  a.nama,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ),
                            const DropdownMenuItem<String>(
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
                        );
                      },
                      orElse: () =>
                          const Center(child: CircularProgressIndicator()),
                    ),
                    const SizedBox(height: 12),
                    _buildDialogDatePickerField(
                      dialogContext: dialogContext,
                      minDate: minDate,
                      selectedDate: selectedDate,
                      labelText: dateLabel,
                      placeholderText: datePlaceholder,
                      errorText: dateError,
                      onPicked: (date) {
                        setStateDialog(() {
                          selectedDate = date;
                          dateError = null;
                        });
                      },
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
                  onPressed: () {
                    final missingAkun = selectedAkunId == null;
                    final missingDate = selectedDate == null;
                    final isBeforeTitip =
                        selectedDate != null &&
                        DateTime(
                          selectedDate!.year,
                          selectedDate!.month,
                          selectedDate!.day,
                        ).isBefore(minDate);
                    if (missingAkun || missingDate || isBeforeTitip) {
                      setStateDialog(() {
                        akunError = missingAkun
                            ? 'Pilih akun terlebih dahulu'
                            : null;
                        dateError = missingDate
                            ? 'Pilih ${dateLabel.toLowerCase()} terlebih dahulu'
                            : (isBeforeTitip
                                  ? '$dateLabel tidak boleh sebelum tanggal titip'
                                  : null);
                      });
                      return;
                    }
                    Navigator.pop(dialogContext, (
                      akunId: selectedAkunId!,
                      tanggal: selectedDate!,
                    ));
                  },
                  child: const Text('Simpan'),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Future<bool> _konfirmasiBatalkanStatus({
    required String title,
    required String message,
  }) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Ya, Tandai'),
          ),
        ],
      ),
    );
    return result == true;
  }

  Future<void> _toggleDibeli(TitipBarangModel item) async {
    final nextDibeli = !item.sudahDibeli;
    String? selectedAkunBeliId;
    DateTime? selectedTanggalBeli;

    if (nextDibeli) {
      final result = await _pilihAkunDanTanggalDialog(
        title: 'Tandai Sudah Dibeli',
        description:
            'Pilih akun yang digunakan untuk membayar ke penjual barang.',
        hintText: 'Akun untuk Membayar Penjual',
        nominal: item.nominal,
        tanggalTitip: item.waktu,
        dateLabel: 'Tanggal Pembelian',
        datePlaceholder: 'Pilih tanggal pembelian',
        initialAkunId: item.akunBeliId,
        initialDate: item.tanggalBeli,
      );
      if (result == null || !mounted) return;
      selectedAkunBeliId = result.akunId;
      selectedTanggalBeli = result.tanggal;
    } else {
      final confirmUndo = await _konfirmasiBatalkanStatus(
        title: 'Tandai Belum Dibeli',
        message: item.sudahLunas
            ? 'Apakah Anda yakin ingin menandai "${item.namaBarang}" sebagai belum dibeli? Data akun pembelian dan status pelunasan akan dibatalkan.'
            : 'Apakah Anda yakin ingin menandai "${item.namaBarang}" sebagai belum dibeli? Data akun pembelian akan dihapus.',
      );
      if (!confirmUndo || !mounted) return;
    }

    if (item.isSelesai) {
      final confirmed = await MonthlyFreezeGuard.confirmModification(
        context,
        waktu: item.waktu,
        actionLabel: nextDibeli
            ? 'menandai barang sudah dibeli'
            : 'menandai barang belum dibeli',
        itemDescription: item.namaBarang,
      );
      if (!confirmed || !mounted) return;
    }

    if (!nextDibeli) {
      _expandedSelesaiIds.remove(item.id);
    }

    final nextLunas = nextDibeli ? item.sudahLunas : false;
    final updated = item.copyWith(
      sudahDibeli: nextDibeli,
      sudahLunas: nextLunas,
      akunBeliId: nextDibeli ? selectedAkunBeliId : null,
      clearAkunBeliId: !nextDibeli,
      clearAkunLunasId: !nextDibeli,
      tanggalBeli: nextDibeli ? selectedTanggalBeli : null,
      clearTanggalBeli: !nextDibeli,
      clearTanggalLunas: !nextDibeli,
      isSelesai: nextDibeli && nextLunas,
    );
    ref.read(titipBarangControllerProvider.notifier).updateTitipBarang(updated);
  }

  Future<void> _toggleLunas(TitipBarangModel item) async {
    final isMenitipkan = item.tipe == TipeTitipBarang.menitipkan;
    final nextLunas = !item.sudahLunas;
    String? selectedAkunLunasId;
    DateTime? selectedTanggalLunas;

    if (nextLunas) {
      final result = await _pilihAkunDanTanggalDialog(
        title: 'Tandai Sudah Lunas',
        description: isMenitipkan
            ? 'Pilih akun yang digunakan untuk membayar ke ${item.pihakTerkait}.'
            : 'Pilih akun yang digunakan untuk menerima pelunasan.',
        hintText: isMenitipkan
            ? 'Akun untuk Membayar'
            : 'Akun Penerima Pelunasan',
        nominal: item.nominal,
        tanggalTitip: item.waktu,
        dateLabel: 'Tanggal Pelunasan',
        datePlaceholder: 'Pilih tanggal pelunasan',
        initialAkunId: item.akunLunasId,
        initialDate: item.tanggalLunas,
      );
      if (result == null || !mounted) return;
      selectedAkunLunasId = result.akunId;
      selectedTanggalLunas = result.tanggal;
    } else {
      final confirmUndo = await _konfirmasiBatalkanStatus(
        title: 'Tandai Belum Lunas',
        message:
            'Apakah Anda yakin ingin menandai "${item.namaBarang}" sebagai belum lunas? Data akun pelunasan akan dihapus.',
      );
      if (!confirmUndo || !mounted) return;
    }

    if (item.isSelesai) {
      final confirmed = await MonthlyFreezeGuard.confirmModification(
        context,
        waktu: item.waktu,
        actionLabel: nextLunas
            ? 'menandai titip beli sudah lunas'
            : 'menandai titip beli belum lunas',
        itemDescription: item.namaBarang,
      );
      if (!confirmed || !mounted) return;
    }

    if (!nextLunas) {
      _expandedSelesaiIds.remove(item.id);
    }

    final updated = item.copyWith(
      sudahDibeli: isMenitipkan ? nextLunas : item.sudahDibeli,
      sudahLunas: nextLunas,
      akunLunasId: nextLunas ? selectedAkunLunasId : null,
      clearAkunLunasId: !nextLunas,
      tanggalLunas: nextLunas ? selectedTanggalLunas : null,
      clearTanggalLunas: !nextLunas,
      isSelesai: isMenitipkan ? nextLunas : (item.sudahDibeli && nextLunas),
    );
    ref.read(titipBarangControllerProvider.notifier).updateTitipBarang(updated);
  }

  Future<void> _toggleSelesaiLetak(TitipBarangModel item) async {
    final nextSelesai = !item.isSelesai;
    if (!nextSelesai) {
      final confirmUndo = await _konfirmasiBatalkanStatus(
        title: 'Tandai Masih Dititip',
        message:
            'Apakah Anda yakin ingin menandai "${item.namaBarang}" sebagai masih dititip? Data tujuan akhir barang akan dihapus.',
      );
      if (!confirmUndo || !mounted) return;

      final confirmed = await MonthlyFreezeGuard.confirmModification(
        context,
        waktu: item.waktu,
        actionLabel: 'menandai titip letak masih dititip',
        itemDescription: item.namaBarang,
      );
      if (!confirmed || !mounted) return;

      _expandedSelesaiIds.remove(item.id);

      final updated = item.copyWith(
        isSelesai: false,
        clearTujuanAkhir: true,
        clearPihakKetiga: true,
        clearTanggalAmbil: true,
      );
      ref
          .read(titipBarangControllerProvider.notifier)
          .updateTitipBarang(updated);
      return;
    }

    final minDate = DateTime(item.waktu.year, item.waktu.month, item.waktu.day);
    TujuanTitipLetak selectedTujuan =
        item.tujuanAkhir ?? TujuanTitipLetak.diambilKembali;
    DateTime? selectedTanggalAmbil = item.tanggalAmbil;
    final pihakKetigaCtrl = TextEditingController(text: item.pihakKetiga ?? '');
    String? pihakKetigaError;
    String? dateError;

    final result =
        await showDialog<
          ({TujuanTitipLetak tujuan, String? pihak, DateTime tanggal})
        >(
          context: context,
          builder: (dialogContext) => DialogControllerScope(
            controllers: [pihakKetigaCtrl],
            child: StatefulBuilder(
              builder: (contextState, setStateDialog) => AlertDialog(
                title: const Text('Tandai Sudah Diambil'),
                content: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Pilih tujuan akhir untuk ${item.namaBarang}:',
                        style: TextStyle(
                          fontSize: 13,
                          color: Theme.of(dialogContext)
                              .colorScheme
                              .onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 12),
                      SegmentedButton<TujuanTitipLetak>(
                        segments: const [
                          ButtonSegment(
                            value: TujuanTitipLetak.diambilKembali,
                            label: Text('Diambil Kembali'),
                            icon: Icon(Icons.assignment_return_outlined),
                          ),
                          ButtonSegment(
                            value: TujuanTitipLetak.dipindahkanKePihakKetiga,
                            label: Text('Ke Pihak Ketiga'),
                            icon: Icon(Icons.forward_to_inbox_outlined),
                          ),
                        ],
                        selected: {selectedTujuan},
                        onSelectionChanged: (selection) {
                          setStateDialog(() {
                            selectedTujuan = selection.first;
                            pihakKetigaError = null;
                          });
                        },
                      ),
                      if (selectedTujuan ==
                          TujuanTitipLetak.dipindahkanKePihakKetiga) ...[
                        const SizedBox(height: 12),
                        TextField(
                          controller: pihakKetigaCtrl,
                          maxLength: 32,
                          decoration: InputDecoration(
                            labelText: 'Nama Pihak Ketiga',
                            hintText: 'Masukkan nama penerima',
                            border: const OutlineInputBorder(),
                            errorText: pihakKetigaError,
                          ),
                          onChanged: (_) {
                            if (pihakKetigaError != null) {
                              setStateDialog(() => pihakKetigaError = null);
                            }
                          },
                        ),
                      ],
                      const SizedBox(height: 12),
                      _buildDialogDatePickerField(
                        dialogContext: dialogContext,
                        minDate: minDate,
                        selectedDate: selectedTanggalAmbil,
                        labelText: 'Tanggal Pengambilan',
                        placeholderText: 'Pilih tanggal pengambilan',
                        errorText: dateError,
                        onPicked: (date) {
                          setStateDialog(() {
                            selectedTanggalAmbil = date;
                            dateError = null;
                          });
                        },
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
                    onPressed: () {
                      String? namaPihakKetiga;
                      bool hasError = false;
                      if (selectedTujuan ==
                          TujuanTitipLetak.dipindahkanKePihakKetiga) {
                        namaPihakKetiga = _autoFormatText(pihakKetigaCtrl.text);
                        if (namaPihakKetiga.isEmpty) {
                          hasError = true;
                          setStateDialog(() {
                            pihakKetigaError =
                                'Isi nama pihak ketiga terlebih dahulu';
                          });
                        }
                      }
                      final missingDate = selectedTanggalAmbil == null;
                      final isBeforeTitip =
                          selectedTanggalAmbil != null &&
                          DateTime(
                            selectedTanggalAmbil!.year,
                            selectedTanggalAmbil!.month,
                            selectedTanggalAmbil!.day,
                          ).isBefore(minDate);
                      if (missingDate || isBeforeTitip) {
                        hasError = true;
                        setStateDialog(() {
                          dateError = missingDate
                              ? 'Pilih tanggal pengambilan terlebih dahulu'
                              : 'Tanggal pengambilan tidak boleh sebelum tanggal titip';
                        });
                      }
                      if (hasError) return;

                      Navigator.pop(dialogContext, (
                        tujuan: selectedTujuan,
                        pihak: namaPihakKetiga,
                        tanggal: selectedTanggalAmbil!,
                      ));
                    },
                    child: const Text('Simpan'),
                  ),
                ],
              ),
            ),
          ),
        );

    if (result == null || !mounted) return;

    final updated = item.copyWith(
      isSelesai: true,
      tujuanAkhir: result.tujuan,
      pihakKetiga: result.pihak,
      clearPihakKetiga:
          result.tujuan != TujuanTitipLetak.dipindahkanKePihakKetiga,
      tanggalAmbil: result.tanggal,
    );
    ref.read(titipBarangControllerProvider.notifier).updateTitipBarang(updated);
  }

  Future<void> _konfirmasiHapus(
    BuildContext context,
    TitipBarangModel item,
  ) async {
    if (item.isSelesai && MonthlyFreezeGuard.isFrozen(item.waktu)) {
      final confirmed = await MonthlyFreezeGuard.confirmModification(
        context,
        waktu: item.waktu,
        actionLabel: 'menghapus catatan titip barang ini',
        itemDescription: item.namaBarang,
        isDestructive: true,
      );
      if (confirmed) {
        ref
            .read(titipBarangControllerProvider.notifier)
            .hapusTitipBarang(item.id);
      }
      return;
    }
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus Catatan?'),
        content: Text(
          'Catatan titip barang "${item.namaBarang}" akan dihapus permanen.',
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
                  .read(titipBarangControllerProvider.notifier)
                  .hapusTitipBarang(item.id);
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
      text: ref.read(titipFilterKataKunciProvider),
    );
    final allItems = ref.read(titipBarangControllerProvider).value ?? [];
    final namaMap = <String, String>{};
    for (final item in allItems) {
      final pihak = item.pihakTerkait.trim();
      if (pihak.isNotEmpty) {
        namaMap.putIfAbsent(pihak.toLowerCase(), () => pihak);
      }
      final pihakKetiga = item.pihakKetiga?.trim();
      if (pihakKetiga != null && pihakKetiga.isNotEmpty) {
        namaMap.putIfAbsent(pihakKetiga.toLowerCase(), () => pihakKetiga);
      }
    }
    final daftarNama = namaMap.values.toList()
      ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));

    final savedNama = ref.read(titipFilterNamaPihakProvider);
    String? selectedNama = savedNama != null
        ? namaMap[savedNama.trim().toLowerCase()]
        : null;
    SkenarioTitipBarang? selectedSkenario = ref.read(
      titipFilterSkenarioProvider,
    );
    TipeTitipBarang? selectedTipe = ref.read(titipFilterTipeProvider);
    bool? selectedStatus = ref.read(titipFilterStatusSelesaiProvider);

    final initialKeyword = keywordCtrl.text;
    final initialNama = selectedNama;
    final initialSkenario = selectedSkenario;
    final initialTipe = selectedTipe;
    final initialStatus = selectedStatus;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => DialogControllerScope(
        controllers: [keywordCtrl],
        child: StatefulBuilder(
          builder: (context, setStateDialog) {
            bool hasInput() {
              return selectedSkenario != null ||
                  selectedTipe != null ||
                  selectedStatus != null ||
                  selectedNama != null ||
                  keywordCtrl.text.trim().isNotEmpty;
            }

            bool hasChanged() {
              return selectedSkenario != initialSkenario ||
                  selectedTipe != initialTipe ||
                  selectedStatus != initialStatus ||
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

            return PopScope<void>(
              canPop: !hasChanged(),
              onPopInvokedWithResult: (bool didPop, void result) async {
                if (didPop) return;
                await prosesBatal();
              },
              child: AlertDialog(
                title: const Text('Filter Titip Barang'),
                content: SizedBox(
                  width: 400,
                  child: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        DropdownButtonFormField<SkenarioTitipBarang>(
                          isExpanded: true,
                          initialValue: selectedSkenario,
                          decoration: const InputDecoration(
                            labelText: 'Skenario Penitipan',
                            border: OutlineInputBorder(),
                          ),
                          items: const [
                            DropdownMenuItem(
                              value: SkenarioTitipBarang.titipBeli,
                              child: Text(
                                'Titip Beli Barang',
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            DropdownMenuItem(
                              value: SkenarioTitipBarang.titipLetak,
                              child: Text(
                                'Titip Letak Barang',
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                          onChanged: (val) =>
                              setStateDialog(() => selectedSkenario = val),
                        ),
                        const SizedBox(height: 12),
                        DropdownButtonFormField<TipeTitipBarang>(
                          isExpanded: true,
                          initialValue: selectedTipe,
                          decoration: const InputDecoration(
                            labelText: 'Posisi Anda',
                            border: OutlineInputBorder(),
                          ),
                          items: const [
                            DropdownMenuItem(
                              value: TipeTitipBarang.dititipkan,
                              child: Text(
                                'Saya Dititipkan',
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            DropdownMenuItem(
                              value: TipeTitipBarang.menitipkan,
                              child: Text(
                                'Saya Menitipkan',
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                          onChanged: (val) =>
                              setStateDialog(() => selectedTipe = val),
                        ),
                        const SizedBox(height: 12),
                        DropdownButtonFormField<bool>(
                          isExpanded: true,
                          initialValue: selectedStatus,
                          decoration: const InputDecoration(
                            labelText: 'Status Penitipan',
                            border: OutlineInputBorder(),
                          ),
                          items: const [
                            DropdownMenuItem(
                              value: false,
                              child: Text(
                                'Belum Selesai / Aktif',
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            DropdownMenuItem(
                              value: true,
                              child: Text(
                                'Selesai',
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                          onChanged: (val) =>
                              setStateDialog(() => selectedStatus = val),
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
                                    .read(titipFilterKataKunciProvider.notifier)
                                    .state =
                                keyword;
                            ref
                                    .read(titipFilterNamaPihakProvider.notifier)
                                    .state =
                                selectedNama;
                            ref
                                    .read(titipFilterSkenarioProvider.notifier)
                                    .state =
                                selectedSkenario;
                            ref.read(titipFilterTipeProvider.notifier).state =
                                selectedTipe;
                            ref
                                    .read(
                                      titipFilterStatusSelesaiProvider.notifier,
                                    )
                                    .state =
                                selectedStatus;
                            ref
                                    .read(titipIsFilterActiveProvider.notifier)
                                    .state =
                                keyword.isNotEmpty ||
                                selectedNama != null ||
                                selectedSkenario != null ||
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
