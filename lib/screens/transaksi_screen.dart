import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';

import '../controllers/transaksi_controller.dart';
import '../controllers/akun_controller.dart';
import '../controllers/label_controller.dart';
import '../models/transaksi_model.dart';
import '../models/akun_model.dart';
import '../models/label_model.dart';
import '../utils/currency_format.dart';
import '../utils/dialog_controller_scope.dart';
import '../utils/monthly_freeze_guard.dart';
import '../widgets/collapsing_sliver_app_bar.dart';
import 'analisa_transaksi_screen.dart';
import 'capaian_bulan_lalu_screen.dart';
import 'form_transaksi.dart';

final showFullMonthProvider = StateProvider<bool>((ref) => true);
//
final selectedDateProvider = StateProvider<DateTime>((ref) => DateTime.now());
final isModeRentangProvider = StateProvider<bool>((ref) => false);
final rentangAwalProvider = StateProvider<DateTime?>((ref) => null);
final rentangAkhirProvider = StateProvider<DateTime?>((ref) => null);
//
final isFilterActiveProvider = StateProvider<bool>((ref) => false);
final filterCatatanProvider = StateProvider<String>((ref) => '');
final filterAkunIdProvider = StateProvider<String?>((ref) => null);
final filterLabelIdProvider = StateProvider<String?>((ref) => null);
final filterTipeProvider = StateProvider<TipeTransaksi?>((ref) => null);

//
class TransaksiScreen extends ConsumerStatefulWidget {
  const TransaksiScreen({super.key});

  @override
  ConsumerState<TransaksiScreen> createState() => _TransaksiScreenState();
}

class _TransaksiScreenState extends ConsumerState<TransaksiScreen> {
  final ScrollController _scrollController = ScrollController();

  @override
  Widget build(BuildContext context) {
    final showFullMonth = ref.watch(showFullMonthProvider);
    //
    final selectedDate = ref.watch(selectedDateProvider);
    final isModeRentang = ref.watch(isModeRentangProvider);
    final rentangAwal = ref.watch(rentangAwalProvider);
    final rentangAkhir = ref.watch(rentangAkhirProvider);

    //
    final isFilterActive = ref.watch(isFilterActiveProvider);
    final filterCatatan = ref.watch(filterCatatanProvider);
    final filterAkunId = ref.watch(filterAkunIdProvider);
    final filterLabelId = ref.watch(filterLabelIdProvider);
    final filterTipe = ref.watch(filterTipeProvider);
    //
    final transaksiState = ref.watch(transaksiControllerProvider);
    final akunList = ref.watch(akunControllerProvider).value ?? [];
    final labelList = ref.watch(labelControllerProvider).value ?? [];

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
    final displayMonth = '${bulanMap[selectedDate.month]} ${selectedDate.year}';
    final appBarTitle = 'Transaksi $displayMonth';

    // Daftar bulan unik yang memiliki transaksi + bulan berjalan (diurutkan dari yang terbaru)
    final allTransaksi = transaksiState.value ?? [];
    final nowMonth = DateTime(DateTime.now().year, DateTime.now().month);
    final selectedMonthKey = DateTime(selectedDate.year, selectedDate.month);
    final isCurrentMonth = selectedMonthKey == nowMonth;
    final availableMonths = {
      nowMonth,
      selectedMonthKey,
      ...allTransaksi.map((t) => DateTime(t.waktu.year, t.waktu.month)),
    }.toList()..sort((a, b) => b.compareTo(a));

    final hasMonthData = allTransaksi.any(
      (t) =>
          t.waktu.year == selectedMonthKey.year &&
          t.waktu.month == selectedMonthKey.month,
    );
    final hasActiveFilter = isFilterActive;

    final sliverAppBar = CollapsingSliverAppBar(
      title: appBarTitle,
      expandedTitle: 'Transaksi',
      subtitle: hasActiveFilter ? 'Filter aktif' : null,
    );

    return Scaffold(
      body: transaksiState.when(
        loading: () => CustomScrollView(
          controller: _scrollController,
          slivers: [
            sliverAppBar,
            const SliverFillRemaining(
              hasScrollBody: false,
              child: Center(child: CircularProgressIndicator()),
            ),
          ],
        ),
        error: (err, stack) => CustomScrollView(
          controller: _scrollController,
          slivers: [
            sliverAppBar,
            SliverFillRemaining(
              hasScrollBody: false,
              child: Center(child: Text('Error: $err')),
            ),
          ],
        ),
        data: (transaksiList) {
          String getAkunName(String? id) {
            if (id == null) return '-';
            try {
              return akunList.firstWhere((a) => a.id == id).nama;
            } catch (_) {
              return 'Akun terhapus';
            }
          }

          List<String> getLabelNames(String? ids) {
            if (ids == null || ids.isEmpty) return [];
            return ids.split(',').map((id) {
              try {
                return labelList.firstWhere((l) => l.id == id).nama;
              } catch (_) {
                return 'Label terhapus';
              }
            }).toList();
          }

          var filteredList = transaksiList;

          // 1. Filter Waktu (Rentang vs Tanggal/Bulan Spesifik)
          if (isModeRentang && rentangAwal != null && rentangAkhir != null) {
            filteredList = filteredList.where((t) {
              final date = DateTime(t.waktu.year, t.waktu.month, t.waktu.day);
              final start = DateTime(
                rentangAwal.year,
                rentangAwal.month,
                rentangAwal.day,
              );
              final end = DateTime(
                rentangAkhir.year,
                rentangAkhir.month,
                rentangAkhir.day,
              );
              return date.isAfter(start.subtract(const Duration(days: 1))) &&
                  date.isBefore(end.add(const Duration(days: 1)));
            }).toList();
          } else {
            // Logika baru yang lebih sederhana untuk mematuhi kriteria filter
            if (showFullMonth) {
              // Cakupan satu bulan penuh
              filteredList = filteredList
                  .where(
                    (t) =>
                        t.waktu.year == selectedDate.year &&
                        t.waktu.month == selectedDate.month,
                  )
                  .toList();
            } else {
              // Cakupan satu hari (tanggal spesifik)
              filteredList = filteredList
                  .where(
                    (t) =>
                        t.waktu.year == selectedDate.year &&
                        t.waktu.month == selectedDate.month &&
                        t.waktu.day == selectedDate.day,
                  )
                  .toList();
            }
          }

          // 2. Filter Kriteria (Jika aktif)
          if (isFilterActive) {
            if (filterTipe != null) {
              filteredList = filteredList
                  .where((t) => t.tipe == filterTipe)
                  .toList();
            }
            if (filterCatatan.isNotEmpty) {
              final query = filterCatatan.toLowerCase();
              filteredList = filteredList
                  .where((t) => t.catatan.toLowerCase().contains(query))
                  .toList();
            }
            if (filterAkunId != null) {
              filteredList = filteredList
                  .where(
                    (t) =>
                        t.akunSumberId == filterAkunId ||
                        t.akunTujuanId == filterAkunId,
                  )
                  .toList();
            }
            if (filterLabelId != null) {
              filteredList = filteredList.where((t) {
                if (t.tipe == TipeTransaksi.transfer) return false;
                if (t.labelId == null || t.labelId!.isEmpty) return false;
                final labels = t.labelId!.split(',');
                return labels.contains(filterLabelId);
              }).toList();
            }
          }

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

          return LayoutBuilder(
            builder: (context, constraints) {
              final mediaPadding = MediaQuery.paddingOf(context);
              final double lebarLayar =
                  (constraints.maxWidth - mediaPadding.horizontal).clamp(
                    0.0,
                    double.infinity,
                  );
              final double minBodyHeight =
                  CollapsingSliverAppBar.minBodyHeightFor(
                    context,
                    viewportHeight: constraints.maxHeight,
                    mediaPadding: mediaPadding,
                  );
              final int crossAxisCount;

              if (lebarLayar >= 840) {
                crossAxisCount = 4;
              } else if (lebarLayar >= 600) {
                crossAxisCount = 3;
              } else if (lebarLayar >= 400) {
                crossAxisCount = 2;
              } else {
                crossAxisCount = 1;
              }

              final double textScale = MediaQuery.textScalerOf(context)
                  .scale(1.0);
              final double effectiveScale = textScale > 1.0 ? textScale : 1.0;
              final double cardMainAxisExtent = crossAxisCount == 1
                  ? 18.0 + (48.0 * effectiveScale)
                  : 19.0 + (71.0 * effectiveScale);

              // Hitung summary jumlah transaksi yang tampil
              int countPemasukan = 0;
              int countPengeluaran = 0;
              int countTransfer = 0;

              for (var t in filteredList) {
                if (t.tipe == TipeTransaksi.pemasukan) {
                  countPemasukan++;
                } else if (t.tipe == TipeTransaksi.pengeluaran) {
                  countPengeluaran++;
                } else if (t.tipe == TipeTransaksi.transfer) {
                  countTransfer++;
                }
              }

              final Map<String, List<TransaksiModel>> groupedTransactions = {};
              for (var t in filteredList) {
                final dateKey =
                    '${t.waktu.year}-${t.waktu.month}-${t.waktu.day}';
                groupedTransactions.putIfAbsent(dateKey, () => []).add(t);
              }

              final colorScheme = Theme.of(context).colorScheme;
              final isDarkTheme =
                  Theme.of(context).brightness == Brightness.dark;

              return CustomScrollView(
                controller: _scrollController,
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
                            for (final entry in groupedTransactions.entries)
                              // Card Pembungkus Transaksi dalam Satu Hari
                              Padding(
                                padding: const EdgeInsets.fromLTRB(8, 15, 8, 2),
                                child: Card.filled(
                                  margin: EdgeInsets.zero,
                                  color: colorScheme.surfaceContainerLow,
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
                                            formatHeadingTanggal(
                                              entry.value.first.waktu,
                                            ),
                                            style: TextStyle(
                                              fontWeight: FontWeight.bold,
                                              fontSize: 13,
                                              color:
                                                  colorScheme.onSurfaceVariant,
                                            ),
                                          ),
                                        ),
                                        GridView.builder(
                                          shrinkWrap: true,
                                          physics:
                                              const NeverScrollableScrollPhysics(),
                                          padding: EdgeInsets.zero,
                                          gridDelegate:
                                              SliverGridDelegateWithFixedCrossAxisCount(
                                                crossAxisCount: crossAxisCount,
                                                mainAxisExtent:
                                                    cardMainAxisExtent,
                                                crossAxisSpacing: 8,
                                                mainAxisSpacing: 6,
                                              ),
                                          itemCount: entry.value.length,
                                          itemBuilder: (context, index) {
                                            final t = entry.value[index];

                                            final double totalNominal =
                                                t.tipe == TipeTransaksi.transfer
                                                ? (t.nominal * t.kuantitas)
                                                : (t.nominal * t.kuantitas) +
                                                      (t.biayaTambahan ?? 0);

                                            String namaSumber = getAkunName(
                                              t.akunSumberId,
                                            );
                                            String namaTujuan = getAkunName(
                                              t.akunTujuanId,
                                            );
                                            List<String> namaLabels =
                                                t.tipe == TipeTransaksi.transfer
                                                ? const []
                                                : getLabelNames(t.labelId);

                                            Color colorTipe;
                                            String textAkun;

                                            if (t.tipe ==
                                                TipeTransaksi.pemasukan) {
                                              colorTipe = Colors.green;
                                              textAkun = 'Ke $namaTujuan';
                                            } else if (t.tipe ==
                                                TipeTransaksi.pengeluaran) {
                                              colorTipe = Colors.red;
                                              textAkun = 'Dari $namaSumber';
                                            } else {
                                              colorTipe = Colors.blue;
                                              textAkun =
                                                  '$namaSumber ➔ $namaTujuan';
                                            }

                                            final bool isBeku =
                                                MonthlyFreezeGuard.isFrozen(
                                                  t.waktu,
                                                );

                                            final Color filledCardColor = isBeku
                                                ? Color.alphaBlend(
                                                    colorTipe.withValues(
                                                      alpha: isDarkTheme
                                                          ? 0.12
                                                          : 0.06,
                                                    ),
                                                    colorScheme
                                                        .surfaceContainerHighest,
                                                  )
                                                : Color.alphaBlend(
                                                    colorTipe.withValues(
                                                      alpha: isDarkTheme
                                                          ? 0.22
                                                          : 0.12,
                                                    ),
                                                    colorScheme
                                                        .surfaceContainerHigh,
                                                  );

                                            return Card.filled(
                                              margin: EdgeInsets.zero,
                                              color: filledCardColor,
                                              shape: RoundedRectangleBorder(
                                                borderRadius:
                                                    BorderRadius.circular(12),
                                              ),
                                              clipBehavior: Clip.antiAlias,
                                              child: InkWell(
                                                onTap: () =>
                                                    _tampilSummaryTransaksi(
                                                      context,
                                                      t,
                                                      namaSumber,
                                                      namaTujuan,
                                                      namaLabels,
                                                      isBeku,
                                                    ),
                                                child: Padding(
                                                  padding:
                                                      const EdgeInsets.symmetric(
                                                        horizontal: 12,
                                                        vertical: 8,
                                                      ),
                                                  child: crossAxisCount == 1
                                                      ? Row(
                                                          crossAxisAlignment:
                                                              CrossAxisAlignment
                                                                  .center,
                                                          children: [
                                                            Expanded(
                                                              flex: 4,
                                                              child: Row(
                                                                mainAxisSize:
                                                                    MainAxisSize
                                                                        .min,
                                                                children: [
                                                                  Flexible(
                                                                    child: Text(
                                                                      totalNominal
                                                                          .toIdr(),
                                                                      style: TextStyle(
                                                                        fontSize:
                                                                            15,
                                                                        color:
                                                                            colorTipe,
                                                                        fontWeight:
                                                                            FontWeight.bold,
                                                                      ),
                                                                      maxLines:
                                                                          1,
                                                                      overflow:
                                                                          TextOverflow
                                                                              .ellipsis,
                                                                    ),
                                                                  ),
                                                                  if (isBeku) ...[
                                                                    const SizedBox(
                                                                      width: 4,
                                                                    ),
                                                                    const Tooltip(
                                                                      message: 'Catatan bulan lalu (beku)',
                                                                      child: Icon(
                                                                        Icons
                                                                            .ac_unit_rounded,
                                                                        size:
                                                                            14,
                                                                        color: Colors
                                                                            .blueGrey,
                                                                      ),
                                                                    ),
                                                                  ],
                                                                ],
                                                              ),
                                                            ),
                                                            const SizedBox(
                                                              width: 12,
                                                            ),
                                                            Expanded(
                                                              flex: 5,
                                                              child: Column(
                                                                mainAxisAlignment:
                                                                    MainAxisAlignment
                                                                        .center,
                                                                crossAxisAlignment:
                                                                    CrossAxisAlignment
                                                                        .end,
                                                                children: [
                                                                  Text(
                                                                    t.catatan,
                                                                    textAlign:
                                                                        TextAlign
                                                                            .end,
                                                                    style: const TextStyle(
                                                                      fontSize:
                                                                          13,
                                                                      fontWeight:
                                                                          FontWeight
                                                                              .w500,
                                                                    ),
                                                                    maxLines: 1,
                                                                    overflow:
                                                                        TextOverflow
                                                                            .ellipsis,
                                                                  ),
                                                                  const SizedBox(
                                                                    height: 1,
                                                                  ),
                                                                  Text(
                                                                    textAkun,
                                                                    textAlign:
                                                                        TextAlign
                                                                            .end,
                                                                    style: TextStyle(
                                                                      fontSize:
                                                                          11,
                                                                      color: colorScheme
                                                                          .onSurfaceVariant,
                                                                    ),
                                                                    maxLines: 1,
                                                                    overflow:
                                                                        TextOverflow
                                                                            .ellipsis,
                                                                  ),
                                                                ],
                                                              ),
                                                            ),
                                                          ],
                                                        )
                                                      : Column(
                                                          mainAxisAlignment:
                                                              MainAxisAlignment
                                                                  .center,
                                                          crossAxisAlignment:
                                                              CrossAxisAlignment
                                                                  .start,
                                                          children: [
                                                            Row(
                                                              children: [
                                                                Expanded(
                                                                  child: Text(
                                                                    totalNominal
                                                                        .toIdr(),
                                                                    style: TextStyle(
                                                                      fontSize:
                                                                          15,
                                                                      color:
                                                                          colorTipe,
                                                                      fontWeight:
                                                                          FontWeight
                                                                              .bold,
                                                                    ),
                                                                    maxLines: 1,
                                                                    overflow:
                                                                        TextOverflow
                                                                            .ellipsis,
                                                                  ),
                                                                ),
                                                                if (isBeku) ...[
                                                                  const SizedBox(
                                                                    width: 4,
                                                                  ),
                                                                  const Tooltip(
                                                                    message: 'Catatan bulan lalu (beku)',
                                                                    child: Icon(
                                                                      Icons
                                                                          .ac_unit_rounded,
                                                                      size: 14,
                                                                      color: Colors
                                                                          .blueGrey,
                                                                    ),
                                                                  ),
                                                                ],
                                                              ],
                                                            ),
                                                            const SizedBox(
                                                              height: 2,
                                                            ),
                                                            Text(
                                                              t.catatan,
                                                              style: const TextStyle(
                                                                fontSize: 13,
                                                                fontWeight:
                                                                    FontWeight
                                                                        .w500,
                                                              ),
                                                              maxLines: 1,
                                                              overflow:
                                                                  TextOverflow
                                                                      .ellipsis,
                                                            ),
                                                            const SizedBox(
                                                              height: 1,
                                                            ),
                                                            Text(
                                                              textAkun,
                                                              style: TextStyle(
                                                                fontSize: 11,
                                                                color: colorScheme
                                                                    .onSurfaceVariant,
                                                              ),
                                                              maxLines: 1,
                                                              overflow:
                                                                  TextOverflow
                                                                      .ellipsis,
                                                            ),
                                                          ],
                                                        ),
                                                ),
                                              ),
                                            );
                                          },
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            // Kotak Informasi / Ringkasan Paling Bawah (selalu tampil)
                            if (filteredList.isNotEmpty)
                              Padding(
                                padding: const EdgeInsets.fromLTRB(
                                  16,
                                  24,
                                  16,
                                  104,
                                ),
                                child: Card(
                                  elevation: 0,
                                  clipBehavior: Clip.antiAlias,
                                  color: Theme.of(context)
                                      .colorScheme
                                      .surfaceContainerHighest,
                                  child: InkWell(
                                    onTap: () {
                                      Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (_) =>
                                              const AnalisaTransaksiScreen(),
                                        ),
                                      );
                                    },
                                    child: Padding(
                                      padding: const EdgeInsets.all(16.0),
                                      child: Column(
                                        children: [
                                          const Text(
                                            'Ringkasan Jumlah Transaksi',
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
                                                      color: Colors.red,
                                                    ),
                                                    const SizedBox(height: 4),
                                                    Text(
                                                      '$countPengeluaran Keluar',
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
                                              const SizedBox(width: 6),
                                              Expanded(
                                                child: Column(
                                                  children: [
                                                    const Icon(
                                                      Icons.arrow_downward,
                                                      color: Colors.green,
                                                    ),
                                                    const SizedBox(height: 4),
                                                    Text(
                                                      '$countPemasukan Masuk',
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
                                              const SizedBox(width: 6),
                                              Expanded(
                                                child: Column(
                                                  children: [
                                                    const Icon(
                                                      Icons.swap_horiz,
                                                      color: Colors.blue,
                                                    ),
                                                    const SizedBox(height: 4),
                                                    Text(
                                                      '$countTransfer Transfer',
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
                            else if (isFilterActive)
                              Padding(
                                padding: const EdgeInsets.fromLTRB(
                                  16,
                                  24,
                                  16,
                                  104,
                                ),
                                child: Card.filled(
                                  color: colorScheme.surfaceContainerHighest,
                                  child: Padding(
                                    padding: const EdgeInsets.all(20.0),
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          Icons.search_off_rounded,
                                          size: 36,
                                          color: colorScheme.onSurfaceVariant,
                                        ),
                                        const SizedBox(height: 10),
                                        const Text(
                                          'Tidak ada transaksi yang cocok',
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
                                            color: colorScheme.onSurfaceVariant,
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
                                  color: colorScheme.surfaceContainerHighest,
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
                                            color: colorScheme.primary,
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
                                            'Belum ada catatan transaksi di bulan ini. Ketuk kotak ini untuk melihat Capaian Bulan Lalu.',
                                            textAlign: TextAlign.center,
                                            style: TextStyle(
                                              fontSize: 12.5,
                                              color:
                                                  colorScheme.onSurfaceVariant,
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
                                                  color: colorScheme.primary,
                                                ),
                                              ),
                                              const SizedBox(width: 4),
                                              Icon(
                                                Icons.arrow_forward_rounded,
                                                size: 16,
                                                color: colorScheme.primary,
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
                                  color: colorScheme.surfaceContainerHighest,
                                  child: Padding(
                                    padding: const EdgeInsets.all(20.0),
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          Icons.receipt_long_rounded,
                                          size: 36,
                                          color: colorScheme.onSurfaceVariant,
                                        ),
                                        const SizedBox(height: 10),
                                        Text(
                                          showFullMonth
                                              ? 'Belum ada transaksi bulan ini'
                                              : 'Belum ada transaksi pada tanggal ini',
                                          textAlign: TextAlign.center,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          'Tambahkan catatan baru melalui tombol + di bawah.',
                                          textAlign: TextAlign.center,
                                          style: TextStyle(
                                            fontSize: 12.5,
                                            color: colorScheme.onSurfaceVariant,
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
                        ref.read(isModeRentangProvider.notifier).state = false;
                        ref.read(rentangAwalProvider.notifier).state = null;
                        ref.read(rentangAkhirProvider.notifier).state = null;
                        ref.read(selectedDateProvider.notifier).state =
                            DateTime.now();
                        ref.read(showFullMonthProvider.notifier).state = true;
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
                  final now = DateTime.now();
                  final targetDate =
                      (pickedMonth.year == now.year &&
                          pickedMonth.month == now.month)
                      ? now
                      : DateTime(pickedMonth.year, pickedMonth.month);

                  ref.read(isModeRentangProvider.notifier).state = false;
                  ref.read(rentangAwalProvider.notifier).state = null;
                  ref.read(rentangAkhirProvider.notifier).state = null;
                  ref.read(selectedDateProvider.notifier).state = targetDate;
                  ref.read(showFullMonthProvider.notifier).state = true;
                },
                itemBuilder: (context) => availableMonths.map((bulan) {
                  final label = '${bulanMap[bulan.month]} ${bulan.year}';
                  final isSelected =
                      bulan == selectedMonthKey &&
                      showFullMonth &&
                      !isModeRentang;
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
                      case 'filter_terpadu':
                        _tampilFormFilter(akunList, labelList, ref);
                        break;
                      case 'hapus_semua':
                        ref.read(isFilterActiveProvider.notifier).state = false;
                        ref.read(filterCatatanProvider.notifier).state = '';
                        ref.read(filterAkunIdProvider.notifier).state = null;
                        ref.read(filterLabelIdProvider.notifier).state = null;
                        ref.read(filterTipeProvider.notifier).state = null;
                        break;
                    }
                  },
                  itemBuilder: (context) => const [
                    PopupMenuItem(
                      value: 'filter_terpadu',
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
                      onTap: () => _tampilFormFilter(akunList, labelList, ref),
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
              PopupMenuButton<TipeTransaksi>(
                offset: const Offset(
                  0,
                  -170,
                ), // Menempatkan menu melayang di atas FAB
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(23),
                ),
                onSelected: (tipe) {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => FormTransaksiScreen(tipeTransaksi: tipe),
                    ),
                  );
                },
                itemBuilder: (context) => [
                  const PopupMenuItem(
                    value: TipeTransaksi.pengeluaran,
                    child: Row(
                      children: [
                        Icon(Icons.arrow_upward, color: Colors.red),
                        SizedBox(width: 16),
                        Text('Pengeluaran'),
                      ],
                    ),
                  ),
                  const PopupMenuItem(
                    value: TipeTransaksi.pemasukan,
                    child: Row(
                      children: [
                        Icon(Icons.arrow_downward, color: Colors.green),
                        SizedBox(width: 16),
                        Text('Pemasukan'),
                      ],
                    ),
                  ),
                  const PopupMenuItem(
                    value: TipeTransaksi.transfer,
                    child: Row(
                      children: [
                        Icon(Icons.swap_horiz, color: Colors.blue),
                        SizedBox(width: 16),
                        Text('Transfer Antarakun'),
                      ],
                    ),
                  ),
                ],
                // Mereplika tampilan default FloatingActionButton agar efek klik berfungsi pada PopupMenu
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

  void _tampilSummaryTransaksi(
    BuildContext context,
    TransaksiModel t,
    String namaSumber,
    String namaTujuan,
    List<String> namaLabels,
    bool isBeku,
  ) {
    final double totalNominal = t.tipe == TipeTransaksi.transfer
        ? (t.nominal * t.kuantitas)
        : (t.nominal * t.kuantitas) + (t.biayaTambahan ?? 0);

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
    final tglStr =
        '${t.waktu.day.toString().padLeft(2, '0')} ${bulanMap[t.waktu.month]} ${t.waktu.year}';

    final isPengeluaran = t.tipe == TipeTransaksi.pengeluaran;
    final isPemasukan = t.tipe == TipeTransaksi.pemasukan;
    final isTransfer = t.tipe == TipeTransaksi.transfer;
    final bool hasBiayaTambahan =
        t.biayaTambahan != null && t.biayaTambahan! > 0;
    final bool hasKuantitasLebih = t.kuantitas > 1;
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Row(
          children: [
            const Expanded(child: Text('Detail Transaksi')),
            if (isBeku)
              const Tooltip(
                message: 'Membeku otomatis (perlu 2x konfirmasi untuk ubah)',
                child: Icon(
                  Icons.ac_unit_rounded,
                  size: 18,
                  color: Colors.blueGrey,
                ),
              ),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              // 1. Logika Tampilan Nominal Baru

              if (((isPengeluaran || isTransfer) && hasBiayaTambahan) ||
                  (isPengeluaran && hasKuantitasLebih)) ...[
                Text(
                  isTransfer || !hasKuantitasLebih
                      ? 'Nominal: ${t.nominal.toIdr()}'
                      : 'Nominal: ${t.nominal.toIdr()} x ${t.kuantitas}',
                  style: const TextStyle(fontSize: 14, color: Colors.grey),
                ),

                if (hasBiayaTambahan)
                  Text(
                    'Biaya Tambahan: ${t.biayaTambahan!.toIdr()}',
                    style: const TextStyle(fontSize: 14, color: Colors.grey),
                  ),

                const Divider(),
                Text(
                  'Total: ${totalNominal.toIdr()}',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: isPengeluaran ? Colors.red : Colors.blue,
                  ),
                ),
              ] else ...[
                Text(
                  totalNominal.toIdr(),
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: isPemasukan
                        ? Colors.green
                        : (isPengeluaran ? Colors.red : Colors.blue),
                  ),
                ),
              ],

              const SizedBox(height: 12),
              Text(
                t.catatan,
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 16,
                ),
              ),
              const SizedBox(height: 12),

              // 2. Tampilan Info Tambahan (Biaya Tambahan Dihapus dari Sini)
              if (isPengeluaran) ...[
                Text('Kuantitas: ${t.kuantitas}'),
                const SizedBox(height: 4),
                Text('Sumber dana: $namaSumber'),
              ] else if (isPemasukan) ...[
                Text('Tujuan dana: $namaTujuan'),
              ] else if (isTransfer) ...[
                const SizedBox(height: 4),
                Text('Dari: $namaSumber'),
                Text('Ke: $namaTujuan'),
              ],
              const SizedBox(height: 12),
              const Divider(),
              Row(
                children: [
                  const Icon(Icons.calendar_today, size: 16),
                  const SizedBox(width: 6),
                  Text(tglStr, style: const TextStyle(fontSize: 16)),
                ],
              ),
              if (!isTransfer && namaLabels.isNotEmpty) ...[
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  children: namaLabels
                      .map(
                        (nl) => Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: Colors.grey, // warna border
                              width: 1, // ketebalan border
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.label_outline,
                                size: 12,
                                color: Colors.grey,
                              ),
                              const SizedBox(width: 4),
                              Text(nl, style: const TextStyle(fontSize: 12)),
                            ],
                          ),
                        ),
                      )
                      .toList(),
                ),
              ],
            ],
          ),
        ),
        actions: [
          FilledButton(
            onPressed: () async {
              Navigator.pop(dialogContext); // Tutup dialog detail
              if (isBeku) {
                final confirmed = await MonthlyFreezeGuard.confirmModification(
                  context,
                  waktu: t.waktu,
                  actionLabel: 'menghapus transaksi ini',
                  itemDescription: t.catatan,
                  isDestructive: true,
                );
                if (confirmed) {
                  ref
                      .read(transaksiControllerProvider.notifier)
                      .hapusTransaksi(t.id);
                }
                return;
              }
              showDialog<void>(
                context: context,
                builder: (confirmContext) => AlertDialog(
                  title: const Text('Konfirmasi Hapus'),
                  content: const Text(
                    'Apakah Anda yakin ingin menghapus transaksi ini?',
                  ),
                  actions: [
                    FilledButton(
                      onPressed: () => Navigator.pop(confirmContext),
                      child: const Text('Batal'),
                    ),
                    FilledButton(
                      onPressed: () {
                        ref
                            .read(transaksiControllerProvider.notifier)
                            .hapusTransaksi(t.id);
                        Navigator.pop(confirmContext);
                      },
                      child: const Text('Hapus'),
                    ),
                  ],
                ),
              );
            },
            style: FilledButton.styleFrom(
              backgroundColor: const Color.fromARGB(255, 191, 71, 71),
            ),
            child: const Text('Hapus'),
          ),
          const SizedBox(width: 8),
          FilledButton(
            onPressed: () async {
              Navigator.pop(dialogContext); // Tutup dialog detail
              if (isBeku) {
                final confirmed = await MonthlyFreezeGuard.confirmModification(
                  context,
                  waktu: t.waktu,
                  actionLabel: 'mengedit transaksi ini',
                  itemDescription: t.catatan,
                  confirmLabel: 'Ya, Edit',
                );
                if (!confirmed || !context.mounted) return;
              }
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) =>
                      FormTransaksiScreen(tipeTransaksi: t.tipe, dataEdit: t),
                ),
              );
            },
            child: const Text('Edit'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Tutup'),
          ),
        ],
      ),
    );
  }

  void _tampilFormFilter(
    List<AkunModel> akunList,
    List<LabelModel> labelList,
    WidgetRef ref,
  ) {
    String tempCatatan = ref.read(filterCatatanProvider);
    String? tempAkunId = ref.read(filterAkunIdProvider);
    String? tempLabelId = ref.read(filterLabelIdProvider);
    TipeTransaksi? tempTipe = ref.read(filterTipeProvider);

    final catatanCtrl = TextEditingController(text: tempCatatan);

    final initialCatatan = tempCatatan;
    final initialAkunId = tempAkunId;
    final initialLabelId = tempLabelId;
    final initialTipe = tempTipe;

    showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return DialogControllerScope(
          controllers: [catatanCtrl],
          child: StatefulBuilder(
            builder: (contextState, setStateDialog) {
              bool hasInput() {
                return tempCatatan.trim().isNotEmpty ||
                    tempAkunId != null ||
                    tempLabelId != null ||
                    tempTipe != null;
              }

              bool hasChanged() {
                return tempCatatan != initialCatatan ||
                    tempAkunId != initialAkunId ||
                    tempLabelId != initialLabelId ||
                    tempTipe != initialTipe;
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
              final filteredLabels =
                  (tempTipe == null
                        ? [...labelList]
                        : labelList.where((l) {
                            final targetTipe =
                                tempTipe == TipeTransaksi.pemasukan
                                ? TipeLabel.pemasukan
                                : TipeLabel.pengeluaran;
                            return l.tipe == targetTipe;
                          }).toList())
                    ..sort((a, b) {
                      final cmp = a.nama.toLowerCase().compareTo(
                        b.nama.toLowerCase(),
                      );
                      if (cmp != 0) return cmp;
                      return a.tipe.name.compareTo(b.tipe.name);
                    });
              final validTempAkunId =
                  sortedAkunList.any((a) => a.id == tempAkunId)
                  ? tempAkunId
                  : null;
              final validTempLabelId =
                  filteredLabels.any((l) => l.id == tempLabelId)
                  ? tempLabelId
                  : null;

              return PopScope<void>(
                canPop: !hasChanged(),
                onPopInvokedWithResult: (bool didPop, void result) async {
                  if (didPop) return;
                  await prosesBatal();
                },
                child: AlertDialog(
                  title: const Text('Filter Transaksi'),
                  content: SizedBox(
                    width: 400,
                    child: SingleChildScrollView(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          DropdownButtonFormField<TipeTransaksi>(
                            isExpanded: true,
                            initialValue: tempTipe,
                            decoration: const InputDecoration(
                              labelText: 'Jenis Transaksi',
                              border: OutlineInputBorder(),
                            ),
                            items: const [
                              DropdownMenuItem(
                                value: TipeTransaksi.pemasukan,
                                child: Text(
                                  'Pemasukan',
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              DropdownMenuItem(
                                value: TipeTransaksi.pengeluaran,
                                child: Text(
                                  'Pengeluaran',
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              DropdownMenuItem(
                                value: TipeTransaksi.transfer,
                                child: Text(
                                  'Transfer Antarakun',
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                            onChanged: (val) => setStateDialog(() {
                              tempTipe = val;
                              if (val == TipeTransaksi.transfer) {
                                tempLabelId = null;
                              } else if (val != null && tempLabelId != null) {
                                final targetTipe =
                                    val == TipeTransaksi.pemasukan
                                    ? TipeLabel.pemasukan
                                    : TipeLabel.pengeluaran;
                                final stillValid = labelList.any(
                                  (l) =>
                                      l.id == tempLabelId &&
                                      l.tipe == targetTipe,
                                );
                                if (!stillValid) {
                                  tempLabelId = null;
                                }
                              }
                            }),
                          ),
                          const SizedBox(height: 12),
                          DropdownButtonFormField<String>(
                            isExpanded: true,
                            initialValue: validTempAkunId,
                            decoration: const InputDecoration(
                              labelText: 'Akun',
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
                            onChanged: (val) => setStateDialog(() {
                              tempAkunId = val;
                            }),
                          ),
                          if (tempTipe != TipeTransaksi.transfer) ...[
                            const SizedBox(height: 12),
                            DropdownButtonFormField<String>(
                              key: ValueKey(
                                'filter_label_${tempTipe?.name ?? 'all'}_${validTempLabelId ?? ''}',
                              ),
                              isExpanded: true,
                              initialValue: validTempLabelId,
                              decoration: InputDecoration(
                                labelText: tempTipe == TipeTransaksi.pemasukan
                                    ? 'Label Pemasukan'
                                    : (tempTipe == TipeTransaksi.pengeluaran
                                          ? 'Label Pengeluaran'
                                          : 'Label'),
                                border: const OutlineInputBorder(),
                              ),
                              items: filteredLabels
                                  .map(
                                    (l) => DropdownMenuItem(
                                      value: l.id,
                                      child: Text(
                                        tempTipe == null
                                            ? '${l.nama} (${l.tipe == TipeLabel.pemasukan ? 'Pemasukan' : 'Pengeluaran'})'
                                            : l.nama,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  )
                                  .toList(),
                              onChanged: (val) => setStateDialog(() {
                                tempLabelId = val;
                              }),
                            ),
                          ],
                          const SizedBox(height: 12),
                          TextField(
                            controller: catatanCtrl,
                            maxLength: 64,
                            decoration: const InputDecoration(
                              labelText: 'Catatan',
                              prefixIcon: Icon(Icons.search),
                              border: OutlineInputBorder(),
                            ),
                            onChanged: (val) {
                              tempCatatan = val;
                              setStateDialog(() {});
                            },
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

                              ref.read(filterCatatanProvider.notifier).state =
                                  tempCatatan.trim();
                              ref.read(filterAkunIdProvider.notifier).state =
                                  tempAkunId;
                              ref.read(filterLabelIdProvider.notifier).state =
                                  tempLabelId;
                              ref.read(filterTipeProvider.notifier).state =
                                  tempTipe;

                              ref.read(isFilterActiveProvider.notifier).state =
                                  tempCatatan.trim().isNotEmpty ||
                                  tempAkunId != null ||
                                  tempLabelId != null ||
                                  tempTipe != null;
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
