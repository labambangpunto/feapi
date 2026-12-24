import 'package:fl_chart/fl_chart.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../controllers/akun_controller.dart';
import '../controllers/label_controller.dart';
import '../controllers/transaksi_controller.dart';
import '../models/transaksi_model.dart';
import '../utils/app_typography.dart';
import '../utils/currency_format.dart';
import '../utils/monthly_dashboard_summary.dart';
import 'transaksi_screen.dart';

class AnalisaTransaksiScreen extends ConsumerStatefulWidget {
  const AnalisaTransaksiScreen({super.key});

  @override
  ConsumerState<AnalisaTransaksiScreen> createState() =>
      _AnalisaTransaksiScreenState();
}

class _AnalisaTransaksiScreenState
    extends ConsumerState<AnalisaTransaksiScreen> {
  DateTime? _filterTanggalSpesifik;
  DateTime? _filterRentangAwal;
  DateTime? _filterRentangAkhir;
  String _sortAkun = 'largest';
  String _sortLabelPengeluaran = 'largest';
  String _sortLabelPemasukan = 'largest';

  bool get _hasDateFilter =>
      _filterTanggalSpesifik != null ||
      (_filterRentangAwal != null && _filterRentangAkhir != null);

  String _formatShortDate(DateTime dt) {
    return '${dt.day.toString().padLeft(2, '0')}/${dt.month.toString().padLeft(2, '0')}/${dt.year}';
  }

  (DateTime, DateTime) _activeDateBounds(DateTime now) {
    if (_filterTanggalSpesifik != null) {
      final d = _filterTanggalSpesifik!;
      return (
        DateTime(d.year, d.month, d.day),
        DateTime(d.year, d.month, d.day, 23, 59, 59, 999),
      );
    }
    if (_filterRentangAwal != null && _filterRentangAkhir != null) {
      final s = _filterRentangAwal!;
      final e = _filterRentangAkhir!;
      return (
        DateTime(s.year, s.month, s.day),
        DateTime(e.year, e.month, e.day, 23, 59, 59, 999),
      );
    }
    // Default: bulan ini (tanggal 1 hingga hari ini)
    return (
      DateTime(now.year, now.month, 1),
      DateTime(now.year, now.month, now.day, 23, 59, 59, 999),
    );
  }

  List<AkunPeriodSummary> _sortedAkun(List<AkunPeriodSummary> source) {
    final list = List<AkunPeriodSummary>.of(source);
    switch (_sortAkun) {
      case 'smallest':
        list.sort((a, b) => a.totalPerputaran.compareTo(b.totalPerputaran));
        break;
      case 'count':
        list.sort((a, b) => b.jumlahTransaksi.compareTo(a.jumlahTransaksi));
        break;
      case 'az':
        list.sort(
          (a, b) => a.nama.toLowerCase().compareTo(b.nama.toLowerCase()),
        );
        break;
      default:
        list.sort((a, b) => b.totalPerputaran.compareTo(a.totalPerputaran));
    }
    return list;
  }

  List<LabelPeriodSummary> _sortedLabel(
    List<LabelPeriodSummary> source,
    String sortKey,
  ) {
    final list = List<LabelPeriodSummary>.of(source);
    switch (sortKey) {
      case 'smallest':
        list.sort((a, b) => a.totalPerputaran.compareTo(b.totalPerputaran));
        break;
      case 'count':
        list.sort((a, b) => b.jumlahTransaksi.compareTo(a.jumlahTransaksi));
        break;
      case 'az':
        list.sort(
          (a, b) => a.nama.toLowerCase().compareTo(b.nama.toLowerCase()),
        );
        break;
      default:
        list.sort((a, b) => b.totalPerputaran.compareTo(a.totalPerputaran));
    }
    return list;
  }

  String _formatAxisValue(double value) {
    if (value >= 1000000000) {
      return '${(value / 1000000000).toStringAsFixed(1)}B';
    }
    if (value >= 1000000) {
      return '${(value / 1000000).toStringAsFixed(1)}M';
    }
    if (value >= 1000) {
      return '${(value / 1000).toStringAsFixed(0)}K';
    }
    return value.toStringAsFixed(0);
  }

  List<CashflowChartBucket> _buildDailyChartBuckets(
    List<TransaksiModel> inScopeTx,
    DateTime rangeStart,
    DateTime rangeEnd,
  ) {
    final isSingleDay =
        rangeStart.year == rangeEnd.year &&
        rangeStart.month == rangeEnd.month &&
        rangeStart.day == rangeEnd.day;

    if (isSingleDay) {
      final masuk = List<double>.filled(4, 0);
      final keluar = List<double>.filled(4, 0);
      final transfer = List<double>.filled(4, 0);

      for (final t in inScopeTx) {
        final idx = (t.waktu.hour ~/ 6).clamp(0, 3);
        final nominal = t.tipe == TipeTransaksi.transfer
            ? (t.nominal * t.kuantitas)
            : (t.nominal * t.kuantitas) + (t.biayaTambahan ?? 0);

        if (t.tipe == TipeTransaksi.pemasukan) {
          masuk[idx] += nominal;
        } else if (t.tipe == TipeTransaksi.pengeluaran) {
          keluar[idx] += nominal;
        } else if (t.tipe == TipeTransaksi.transfer) {
          transfer[idx] += nominal;
          if (t.biayaTambahan != null && t.biayaTambahan! > 0) {
            keluar[idx] += t.biayaTambahan!;
          }
        }
      }

      const labels = ['00–05', '06–11', '12–17', '18–23'];
      const tooltips = [
        'Dini Hari (00–05)',
        'Pagi (06–11)',
        'Siang (12–17)',
        'Malam (18–23)',
      ];
      return List.generate(
        4,
        (i) => CashflowChartBucket(
          label: labels[i],
          tooltipTitle: tooltips[i],
          pemasukan: masuk[i],
          pengeluaran: keluar[i],
          transfer: transfer[i],
        ),
      );
    }

    final startDay = rangeStart.day;
    final endDay = rangeEnd.day;
    final count = (endDay - startDay + 1).clamp(1, 31);
    final masuk = List<double>.filled(count, 0);
    final keluar = List<double>.filled(count, 0);
    final transfer = List<double>.filled(count, 0);

    for (final t in inScopeTx) {
      final idx = (t.waktu.day - startDay).clamp(0, count - 1);
      final nominal = t.tipe == TipeTransaksi.transfer
          ? (t.nominal * t.kuantitas)
          : (t.nominal * t.kuantitas) + (t.biayaTambahan ?? 0);

      if (t.tipe == TipeTransaksi.pemasukan) {
        masuk[idx] += nominal;
      } else if (t.tipe == TipeTransaksi.pengeluaran) {
        keluar[idx] += nominal;
      } else if (t.tipe == TipeTransaksi.transfer) {
        transfer[idx] += nominal;
        if (t.biayaTambahan != null && t.biayaTambahan! > 0) {
          keluar[idx] += t.biayaTambahan!;
        }
      }
    }

    final bulanNama = MonthlyDashboardSummary.bulanNames[rangeStart.month];
    return List.generate(
      count,
      (i) => CashflowChartBucket(
        label: '${startDay + i}',
        tooltipTitle: 'Tanggal ${startDay + i} $bulanNama',
        pemasukan: masuk[i],
        pengeluaran: keluar[i],
        transfer: transfer[i],
      ),
    );
  }

  String _describeActiveRange(DateTime rangeStart, DateTime rangeEnd) {
    final bulanNama = MonthlyDashboardSummary.bulanNames[rangeStart.month];
    final isSingleDay =
        rangeStart.year == rangeEnd.year &&
        rangeStart.month == rangeEnd.month &&
        rangeStart.day == rangeEnd.day;
    if (isSingleDay) {
      return MonthlyDashboardSummary.formatTanggalLengkap(rangeStart);
    }
    return '${rangeStart.day} – ${rangeEnd.day} $bulanNama ${rangeStart.year}';
  }

  String _chartSubtitle(DateTime rangeStart, DateTime rangeEnd) {
    final bulanNama = MonthlyDashboardSummary.bulanNames[rangeStart.month];
    final isSingleDay =
        rangeStart.year == rangeEnd.year &&
        rangeStart.month == rangeEnd.month &&
        rangeStart.day == rangeEnd.day;
    if (isSingleDay) {
      return 'Tanggal ${rangeStart.day} $bulanNama (per Waktu)';
    }
    return 'per Hari (${rangeStart.day} – ${rangeEnd.day} $bulanNama)';
  }

  Future<void> _tampilFormFilterTanggal(DateTime now) async {
    final daysInMonth = DateTime(now.year, now.month + 1, 0).day;
    final monthStart = DateTime(now.year, now.month, 1);
    final monthEnd = DateTime(now.year, now.month, daysInMonth);
    final bulanLabel =
        '${MonthlyDashboardSummary.bulanNames[now.month]} ${now.year}';

    int modeTanggal =
        (_filterRentangAwal != null && _filterRentangAkhir != null) ? 1 : 0;
    DateTime? selectedSpesifik = _filterTanggalSpesifik;
    DateTime? selectedAwal = _filterRentangAwal;
    DateTime? selectedAkhir = _filterRentangAkhir;
    String? errorMessage;

    DateTime clampInMonth(DateTime dt) {
      if (dt.isBefore(monthStart)) return monthStart;
      if (dt.isAfter(monthEnd)) return monthEnd;
      return dt;
    }

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setStateDialog) => AlertDialog(
          title: const Text('Filter Tanggal'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Hanya tanggal di bulan $bulanLabel',
                  style: TextStyle(
                    fontSize: 12,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 8),
                RadioGroup<int>(
                  groupValue: modeTanggal,
                  onChanged: (val) {
                    if (val == null) return;
                    setStateDialog(() {
                      modeTanggal = val;
                      errorMessage = null;
                    });
                  },
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      InkWell(
                        onTap: () => setStateDialog(() {
                          modeTanggal = 0;
                          errorMessage = null;
                        }),
                        child: const Row(
                          children: [
                            Radio<int>(value: 0),
                            Flexible(child: Text('Tanggal Spesifik')),
                          ],
                        ),
                      ),
                      InkWell(
                        onTap: () => setStateDialog(() {
                          modeTanggal = 1;
                          errorMessage = null;
                        }),
                        child: const Row(
                          children: [
                            Radio<int>(value: 1),
                            Flexible(child: Text('Rentang Tanggal')),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 6),
                if (modeTanggal == 0)
                  ListTile(
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 2,
                    ),
                    title: const Text('Pilih Tanggal'),
                    subtitle: Text(
                      selectedSpesifik != null
                          ? _formatShortDate(selectedSpesifik!)
                          : 'Semua hari di $bulanLabel',
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (selectedSpesifik != null)
                          IconButton(
                            tooltip: 'Hapus Tanggal',
                            icon: const Icon(Icons.clear, size: 18),
                            onPressed: () => setStateDialog(() {
                              selectedSpesifik = null;
                              errorMessage = null;
                            }),
                          ),
                        const Icon(Icons.calendar_month),
                      ],
                    ),
                    shape: RoundedRectangleBorder(
                      side: BorderSide(
                        color: Theme.of(context).colorScheme.outline,
                      ),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    onTap: () async {
                      final picked = await showDatePicker(
                        context: context,
                        initialDate: clampInMonth(selectedSpesifik ?? now),
                        firstDate: monthStart,
                        lastDate: monthEnd,
                      );
                      if (picked != null) {
                        setStateDialog(() {
                          selectedSpesifik = picked;
                          errorMessage = null;
                        });
                      }
                    },
                  )
                else ...[
                  ListTile(
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 2,
                    ),
                    title: const Text('Tanggal Mulai'),
                    subtitle: Text(
                      selectedAwal != null
                          ? _formatShortDate(selectedAwal!)
                          : 'Pilih tanggal mulai',
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (selectedAwal != null)
                          IconButton(
                            tooltip: 'Hapus Tanggal Mulai',
                            icon: const Icon(Icons.clear, size: 18),
                            onPressed: () => setStateDialog(() {
                              selectedAwal = null;
                              errorMessage = null;
                            }),
                          ),
                        const Icon(Icons.calendar_today),
                      ],
                    ),
                    shape: RoundedRectangleBorder(
                      side: BorderSide(
                        color: Theme.of(context).colorScheme.outline,
                      ),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    onTap: () async {
                      final picked = await showDatePicker(
                        context: context,
                        initialDate: clampInMonth(selectedAwal ?? now),
                        firstDate: monthStart,
                        lastDate: monthEnd,
                      );
                      if (picked != null) {
                        setStateDialog(() {
                          selectedAwal = picked;
                          errorMessage = null;
                        });
                      }
                    },
                  ),
                  const SizedBox(height: 8),
                  ListTile(
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 2,
                    ),
                    title: const Text('Tanggal Akhir'),
                    subtitle: Text(
                      selectedAkhir != null
                          ? _formatShortDate(selectedAkhir!)
                          : 'Pilih tanggal akhir',
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (selectedAkhir != null)
                          IconButton(
                            tooltip: 'Hapus Tanggal Akhir',
                            icon: const Icon(Icons.clear, size: 18),
                            onPressed: () => setStateDialog(() {
                              selectedAkhir = null;
                              errorMessage = null;
                            }),
                          ),
                        const Icon(Icons.calendar_today),
                      ],
                    ),
                    shape: RoundedRectangleBorder(
                      side: BorderSide(
                        color: Theme.of(context).colorScheme.outline,
                      ),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    onTap: () async {
                      final picked = await showDatePicker(
                        context: context,
                        initialDate: clampInMonth(
                          selectedAkhir ?? selectedAwal ?? now,
                        ),
                        firstDate: monthStart,
                        lastDate: monthEnd,
                      );
                      if (picked != null) {
                        setStateDialog(() {
                          selectedAkhir = picked;
                          errorMessage = null;
                        });
                      }
                    },
                  ),
                ],
                if (errorMessage != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    errorMessage!,
                    style: TextStyle(
                      fontSize: 12,
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                setState(() {
                  _filterTanggalSpesifik = null;
                  _filterRentangAwal = null;
                  _filterRentangAkhir = null;
                });
                Navigator.pop(dialogContext);
              },
              child: const Text('Reset'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () {
                if (modeTanggal == 0) {
                  setState(() {
                    _filterTanggalSpesifik = selectedSpesifik;
                    _filterRentangAwal = null;
                    _filterRentangAkhir = null;
                  });
                  Navigator.pop(dialogContext);
                  return;
                }

                if ((selectedAwal == null) != (selectedAkhir == null)) {
                  setStateDialog(
                    () =>
                        errorMessage = 'Pilih tanggal mulai dan tanggal akhir',
                  );
                  return;
                }
                if (selectedAwal != null && selectedAkhir != null) {
                  final startDay = DateTime(
                    selectedAwal!.year,
                    selectedAwal!.month,
                    selectedAwal!.day,
                  );
                  final endDay = DateTime(
                    selectedAkhir!.year,
                    selectedAkhir!.month,
                    selectedAkhir!.day,
                  );
                  if (endDay.isBefore(startDay)) {
                    setStateDialog(
                      () => errorMessage =
                          'Tanggal akhir tidak boleh lebih awal dari tanggal mulai',
                    );
                    return;
                  }
                  if (startDay.isBefore(monthStart) ||
                      endDay.isAfter(monthEnd)) {
                    setStateDialog(
                      () => errorMessage =
                          'Tanggal harus berada di bulan $bulanLabel',
                    );
                    return;
                  }
                  setState(() {
                    _filterTanggalSpesifik = null;
                    _filterRentangAwal = startDay;
                    _filterRentangAkhir = endDay;
                  });
                } else {
                  setState(() {
                    _filterTanggalSpesifik = null;
                    _filterRentangAwal = null;
                    _filterRentangAkhir = null;
                  });
                }
                Navigator.pop(dialogContext);
              },
              child: const Text('Terapkan'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final transaksiList = ref.watch(transaksiControllerProvider).value ?? [];
    final akunList = ref.watch(akunControllerProvider).value ?? [];
    final labelList = ref.watch(labelControllerProvider).value ?? [];

    final (rangeStart, rangeEnd) = _activeDateBounds(now);
    final summary = MonthlyDashboardSummary.forDateRange(
      rangeStart: rangeStart,
      rangeEnd: rangeEnd,
      referenceNow: now,
      transaksiList: transaksiList,
      akunList: akunList,
      labelList: labelList,
    );

    final inScopeTx = transaksiList
        .where(
          (t) => !t.waktu.isBefore(rangeStart) && !t.waktu.isAfter(rangeEnd),
        )
        .toList();

    double maxPengeluaran = 0;
    String maxPengeluaranNote = '-';
    double maxPemasukan = 0;
    String maxPemasukanNote = '-';

    for (final t in inScopeTx) {
      final total = t.tipe == TipeTransaksi.transfer
          ? (t.nominal * t.kuantitas)
          : (t.nominal * t.kuantitas) + (t.biayaTambahan ?? 0);
      if (t.tipe == TipeTransaksi.pengeluaran && total > maxPengeluaran) {
        maxPengeluaran = total;
        maxPengeluaranNote = t.catatan.isNotEmpty ? t.catatan : 'Pengeluaran';
      } else if (t.tipe == TipeTransaksi.pemasukan && total > maxPemasukan) {
        maxPemasukan = total;
        maxPemasukanNote = t.catatan.isNotEmpty ? t.catatan : 'Pemasukan';
      }
    }

    final rataRataKeluarHarian = summary.hariAktifTransaksi > 0
        ? summary.totalPengeluaran / summary.hariAktifTransaksi
        : 0.0;
    final savingRate = summary.totalPemasukan > 0
        ? ((summary.totalPemasukan - summary.totalPengeluaran) /
              summary.totalPemasukan *
              100)
        : null;

    final scopeLabel = _hasDateFilter ? 'periode terpilih' : 'bulan ini';
    final scopeRangeText = _describeActiveRange(rangeStart, rangeEnd);
    final sortedAkunList = _sortedAkun(summary.akunSummaries);
    final sortedLabelPengeluaranList = _sortedLabel(
      summary.labelPengeluaranSummaries,
      _sortLabelPengeluaran,
    );
    final sortedLabelPemasukanList = _sortedLabel(
      summary.labelPemasukanSummaries,
      _sortLabelPemasukan,
    );
    final dailyBuckets = _buildDailyChartBuckets(
      inScopeTx,
      rangeStart,
      rangeEnd,
    );
    final chartSub = _chartSubtitle(rangeStart, rangeEnd);
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Analisa Transaksi',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.appBarHeadingStyle,
            ),
            Text(
              'Cakupan: $scopeRangeText',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: _hasDateFilter
                    ? Colors.orange.shade700
                    : colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(0, 0, 0, 104),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1000),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final sectionCard in [
                    // 1. Ringkasan Arus Kas & Indikator Kunci
                    _buildOverviewCard(
                      context,
                      summary: summary,
                      savingRate: savingRate,
                      rataRataKeluarHarian: rataRataKeluarHarian,
                      maxPengeluaran: maxPengeluaran,
                      maxPengeluaranNote: maxPengeluaranNote,
                      maxPemasukan: maxPemasukan,
                      maxPemasukanNote: maxPemasukanNote,
                    ),

                    // 2. Komposisi Arus Kas (PieChart)
                    _buildCompositionCard(context, summary: summary),

                    // 3. Tiga Grafik Garis Terpisah (Masuk, Keluar, Transfer) per Hari
                    _buildSingleLineChartCard(
                      context,
                      title: 'Arus Kas Masuk',
                      subtitle: chartSub,
                      totalText: summary.totalPemasukan.toIdr(),
                      color: Colors.green,
                      buckets: dailyBuckets,
                      valueOf: (b) => b.pemasukan,
                      emptyMessage:
                          'Belum ada pemasukan pada ${scopeLabel.toLowerCase()}.',
                    ),
                    _buildSingleLineChartCard(
                      context,
                      title: 'Arus Kas Keluar',
                      subtitle: chartSub,
                      totalText: summary.totalPengeluaran.toIdr(),
                      color: Colors.red,
                      buckets: dailyBuckets,
                      valueOf: (b) => b.pengeluaran,
                      emptyMessage:
                          'Belum ada pengeluaran pada ${scopeLabel.toLowerCase()}.',
                    ),
                    _buildSingleLineChartCard(
                      context,
                      title: 'Transfer Antarakun',
                      subtitle: chartSub,
                      totalText: summary.totalTransfer.toIdr(),
                      color: Colors.blue,
                      buckets: dailyBuckets,
                      valueOf: (b) => b.transfer,
                      emptyMessage:
                          'Belum ada transfer antarakun pada ${scopeLabel.toLowerCase()}.',
                    ),

                    // 4. Analisa Lengkap Semua Akun
                    _buildFullAkunCard(
                      context,
                      items: sortedAkunList,
                      scopeLabel: scopeLabel,
                    ),

                    // 5. Analisa Lengkap Label Pengeluaran
                    _buildFullLabelCard(
                      context,
                      title: 'Label Pengeluaran',
                      items: sortedLabelPengeluaranList,
                      totalReference: summary.totalPengeluaran,
                      isPemasukan: false,
                      scopeLabel: scopeLabel,
                      sortValue: _sortLabelPengeluaran,
                      onSortChanged: (v) =>
                          setState(() => _sortLabelPengeluaran = v),
                    ),

                    // 6. Analisa Lengkap Label Pemasukan
                    _buildFullLabelCard(
                      context,
                      title: 'Label Pemasukan',
                      items: sortedLabelPemasukanList,
                      totalReference: summary.totalPemasukan,
                      isPemasukan: true,
                      scopeLabel: scopeLabel,
                      sortValue: _sortLabelPemasukan,
                      onSortChanged: (v) =>
                          setState(() => _sortLabelPemasukan = v),
                    ),
                  ])
                    Padding(
                      padding: const EdgeInsets.fromLTRB(8, 15, 8, 2),
                      child: sectionCard,
                    ),
                ],
              ),
            ),
          ),
        ),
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
              if (_hasDateFilter)
                PopupMenuButton<String>(
                  tooltip: 'Filter Tanggal',
                  offset: const Offset(0, -120),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(23),
                  ),
                  onSelected: (value) {
                    if (value == 'modifikasi') {
                      _tampilFormFilterTanggal(now);
                    } else if (value == 'hapus') {
                      setState(() {
                        _filterTanggalSpesifik = null;
                        _filterRentangAwal = null;
                        _filterRentangAkhir = null;
                      });
                    }
                  },
                  itemBuilder: (context) => const [
                    PopupMenuItem(
                      value: 'modifikasi',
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
                      value: 'hapus',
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
                              'Hapus Filter',
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  child: Material(
                    color: colorScheme.tertiaryContainer,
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
                            color: colorScheme.onTertiaryContainer,
                          ),
                        ),
                      ),
                    ),
                  ),
                )
              else
                Tooltip(
                  message: 'Filter Tanggal',
                  child: Material(
                    color: colorScheme.secondaryContainer,
                    elevation: 6,
                    clipBehavior: Clip.antiAlias,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: InkWell(
                      onTap: () => _tampilFormFilterTanggal(now),
                      child: SizedBox(
                        width: 56,
                        height: 56,
                        child: Icon(
                          Icons.filter_alt_rounded,
                          color: colorScheme.onSecondaryContainer,
                        ),
                      ),
                    ),
                  ),
                ),
              const SizedBox(width: 12),
              Tooltip(
                message: 'Daftar Transaksi',
                child: Material(
                  color: colorScheme.primaryContainer,
                  elevation: 6,
                  clipBehavior: Clip.antiAlias,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: InkWell(
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const TransaksiScreen(),
                        ),
                      );
                    },
                    child: SizedBox(
                      width: 56,
                      height: 56,
                      child: Icon(
                        Icons.list_alt_rounded,
                        color: colorScheme.onPrimaryContainer,
                      ),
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

  Widget _buildOverviewCard(
    BuildContext context, {
    required MonthlyDashboardSummary summary,
    required double? savingRate,
    required double rataRataKeluarHarian,
    required double maxPengeluaran,
    required String maxPengeluaranNote,
    required double maxPemasukan,
    required String maxPemasukanNote,
  }) {
    final isSurplus = summary.selisihArusKas >= 0;
    final savingRateStr = savingRate == null
        ? '-'
        : '${savingRate >= 0 ? '+' : ''}${savingRate.toStringAsFixed(1)}%';
    final savingRateColor = savingRate == null
        ? Theme.of(context).colorScheme.onSurfaceVariant
        : (savingRate >= 0 ? Colors.green : Colors.red);

    return Card.filled(
      margin: EdgeInsets.zero,
      color: Theme.of(context).colorScheme.surfaceContainerLow,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.all(7),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Ringkasan Arus Kas',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                fontVariations: AppTypography.headingFontVariations,
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _buildMetricBox(
                    context,
                    label: 'Pemasukan (${summary.jumlahPemasukan})',
                    value: summary.totalPemasukan.toIdr(),
                    color: Colors.green,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _buildMetricBox(
                    context,
                    label: 'Pengeluaran (${summary.jumlahPengeluaran})',
                    value: summary.totalPengeluaran.toIdr(),
                    color: Colors.red,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: _buildMetricBox(
                    context,
                    label: isSurplus ? 'Selisih (Surplus)' : 'Selisih (Defisit)',
                    value:
                        '${isSurplus ? '+' : '-'}${summary.selisihArusKas.abs().toIdr()}',
                    color: isSurplus ? Colors.green : Colors.red,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _buildMetricBox(
                    context,
                    label: 'Transfer (${summary.jumlahTransfer})',
                    value: summary.totalTransfer > 0
                        ? summary.totalTransfer.toIdr()
                        : '-',
                    color: Colors.blue,
                  ),
                ),
              ],
            ),
            const Divider(height: 22),
            Row(
              children: [
                Expanded(
                  child: _buildMetricBox(
                    context,
                    label: 'Rasio Tersimpan',
                    value: savingRateStr,
                    color: savingRateColor,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _buildMetricBox(
                    context,
                    label: 'Rata-rata Keluar/Hari',
                    value: rataRataKeluarHarian > 0
                        ? rataRataKeluarHarian.toIdr()
                        : '-',
                    color: Colors.red,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: _buildMetricBox(
                    context,
                    label: 'Keluar Terbesar',
                    value: maxPengeluaran > 0 ? maxPengeluaran.toIdr() : '-',
                    subtitle: maxPengeluaran > 0 ? maxPengeluaranNote : null,
                    color: Colors.red,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _buildMetricBox(
                    context,
                    label: 'Masuk Terbesar',
                    value: maxPemasukan > 0 ? maxPemasukan.toIdr() : '-',
                    subtitle: maxPemasukan > 0 ? maxPemasukanNote : null,
                    color: Colors.green,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCompositionCard(
    BuildContext context, {
    required MonthlyDashboardSummary summary,
  }) {
    final total =
        summary.totalPemasukan +
        summary.totalPengeluaran +
        summary.totalTransfer;
    final colorScheme = Theme.of(context).colorScheme;

    String pct(double v) =>
        total <= 0 ? '0%' : '${(v / total * 100).toStringAsFixed(1)}%';

    return Card.filled(
      margin: EdgeInsets.zero,
      color: Theme.of(context).colorScheme.surfaceContainerLow,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.all(7),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Komposisi Arus Kas',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                fontVariations: AppTypography.headingFontVariations,
              ),
            ),
            const SizedBox(height: 12),
            if (total <= 0)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 16),
                child: Text(
                  'Belum ada data transaksi pada periode ini.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12.5,
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              )
            else ...[
              SizedBox(
                height: 170,
                child: PieChart(
                  PieChartData(
                    sectionsSpace: 2,
                    centerSpaceRadius: 36,
                    sections: [
                      if (summary.totalPemasukan > 0)
                        PieChartSectionData(
                          color: Colors.green,
                          value: summary.totalPemasukan,
                          title: pct(summary.totalPemasukan),
                          radius: 52,
                          titleStyle: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                      if (summary.totalPengeluaran > 0)
                        PieChartSectionData(
                          color: Colors.red,
                          value: summary.totalPengeluaran,
                          title: pct(summary.totalPengeluaran),
                          radius: 52,
                          titleStyle: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                      if (summary.totalTransfer > 0)
                        PieChartSectionData(
                          color: Colors.blue,
                          value: summary.totalTransfer,
                          title: pct(summary.totalTransfer),
                          radius: 52,
                          titleStyle: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              _buildLegendRow(
                context,
                color: Colors.green,
                label: 'Pemasukan',
                pct: pct(summary.totalPemasukan),
                amount: summary.totalPemasukan.toIdr(),
              ),
              const SizedBox(height: 6),
              _buildLegendRow(
                context,
                color: Colors.red,
                label: 'Pengeluaran',
                pct: pct(summary.totalPengeluaran),
                amount: summary.totalPengeluaran.toIdr(),
              ),
              const SizedBox(height: 6),
              _buildLegendRow(
                context,
                color: Colors.blue,
                label: 'Transfer',
                pct: pct(summary.totalTransfer),
                amount: summary.totalTransfer.toIdr(),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildLegendRow(
    BuildContext context, {
    required Color color,
    required String label,
    required String pct,
    required String amount,
  }) {
    return Row(
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            '$label ($pct)',
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
          ),
        ),
        Text(
          amount,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
      ],
    );
  }

  Widget _buildSingleLineChartCard(
    BuildContext context, {
    required String title,
    required String subtitle,
    required String totalText,
    required Color color,
    required List<CashflowChartBucket> buckets,
    required double Function(CashflowChartBucket) valueOf,
    required String emptyMessage,
  }) {
    final colorScheme = Theme.of(context).colorScheme;

    double maxY = 0;
    for (final b in buckets) {
      final v = valueOf(b);
      if (v > maxY) maxY = v;
    }

    final spots = List<FlSpot>.generate(
      buckets.length,
      (i) => FlSpot(i.toDouble(), valueOf(buckets[i])),
    );

    final showAllBottomLabels = buckets.length <= 7;
    final lastIdx = buckets.length - 1;
    final step = buckets.length <= 15 ? 3 : 5;

    return Card.filled(
      margin: EdgeInsets.zero,
      color: Theme.of(context).colorScheme.surfaceContainerLow,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.all(7),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(
                    color: color,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.bold,
                          fontVariations: AppTypography.headingFontVariations,
                        ),
                      ),
                      Text(
                        subtitle,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11.5,
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  totalText,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.bold,
                    color: color,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            if (maxY == 0 || buckets.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 18),
                child: Text(
                  emptyMessage,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12.5,
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              )
            else
              SizedBox(
                height: 185,
                child: Padding(
                  padding: const EdgeInsets.only(right: 12),
                  child: LineChart(
                    LineChartData(
                      minX: 0,
                      maxX: lastIdx > 0 ? lastIdx.toDouble() : 1,
                      minY: 0,
                      maxY: maxY * 1.2,
                      lineTouchData: LineTouchData(
                        handleBuiltInTouches: true,
                        touchTooltipData: LineTouchTooltipData(
                          getTooltipColor: (_) => colorScheme.inverseSurface,
                          tooltipMargin: 8,
                          getTooltipItems: (touchedSpots) {
                            return touchedSpots.map((spot) {
                              final idx = spot.x.round().clamp(0, lastIdx);
                              final b = buckets[idx];
                              return LineTooltipItem(
                                '${b.tooltipTitle}\n${spot.y.toIdr()}',
                                TextStyle(
                                  color: colorScheme.onInverseSurface,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 11.5,
                                ),
                              );
                            }).toList();
                          },
                        ),
                      ),
                      gridData: FlGridData(
                        show: true,
                        drawVerticalLine: false,
                        horizontalInterval: (maxY * 1.2) / 3,
                        getDrawingHorizontalLine: (_) => FlLine(
                          color: Colors.grey.withValues(alpha: 0.2),
                          strokeWidth: 1,
                        ),
                      ),
                      titlesData: FlTitlesData(
                        topTitles: const AxisTitles(
                          sideTitles: SideTitles(showTitles: false),
                        ),
                        rightTitles: const AxisTitles(
                          sideTitles: SideTitles(showTitles: false),
                        ),
                        bottomTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            reservedSize: 28,
                            interval: 1,
                            getTitlesWidget: (val, meta) {
                              final idx = val.toInt();
                              if (val != idx.toDouble() ||
                                  idx < 0 ||
                                  idx > lastIdx) {
                                return const SizedBox.shrink();
                              }
                              final shouldShow =
                                  showAllBottomLabels ||
                                  idx == 0 ||
                                  idx == lastIdx ||
                                  ((idx + 1) % step == 0 &&
                                      (lastIdx - idx) >= 2);
                              if (!shouldShow) return const SizedBox.shrink();
                              return SideTitleWidget(
                                meta: meta,
                                space: 8,
                                child: Text(
                                  buckets[idx].label,
                                  style: const TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                        leftTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            reservedSize: 40,
                            interval: (maxY * 1.2) / 3,
                            getTitlesWidget: (val, meta) {
                              if (val == meta.max) {
                                return const SizedBox.shrink();
                              }
                              return SideTitleWidget(
                                meta: meta,
                                space: 6,
                                child: Text(
                                  _formatAxisValue(val),
                                  style: const TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                      borderData: FlBorderData(
                        show: true,
                        border: Border(
                          bottom: BorderSide(
                            color: colorScheme.outlineVariant,
                            width: 1.5,
                          ),
                          left: const BorderSide(color: Colors.transparent),
                          right: const BorderSide(color: Colors.transparent),
                          top: const BorderSide(color: Colors.transparent),
                        ),
                      ),
                      lineBarsData: [
                        LineChartBarData(
                          spots: spots,
                          isCurved: true,
                          preventCurveOverShooting: true,
                          color: color,
                          barWidth: 3.5,
                          isStrokeCapRound: true,
                          dotData: FlDotData(show: spots.length <= 1),
                          belowBarData: BarAreaData(
                            show: true,
                            gradient: LinearGradient(
                              colors: [
                                color.withValues(alpha: 0.22),
                                color.withValues(alpha: 0.0),
                              ],
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                            ),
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
    );
  }

  Widget _buildFullAkunCard(
    BuildContext context, {
    required List<AkunPeriodSummary> items,
    required String scopeLabel,
  }) {
    final colorScheme = Theme.of(context).colorScheme;
    final maxTotal = items.isEmpty
        ? 0.0
        : items
              .map((e) => e.totalPerputaran)
              .reduce((a, b) => a > b ? a : b);

    return Card.filled(
      margin: EdgeInsets.zero,
      color: Theme.of(context).colorScheme.surfaceContainerLow,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.all(7),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Semua Akun (${items.length})',
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      fontVariations: AppTypography.headingFontVariations,
                    ),
                  ),
                ),
                DropdownButton<String>(
                  value: _sortAkun,
                  underline: const SizedBox(),
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: colorScheme.primary,
                  ),
                  items: const [
                    DropdownMenuItem(value: 'largest', child: Text('Terbesar')),
                    DropdownMenuItem(
                      value: 'smallest',
                      child: Text('Terkecil'),
                    ),
                    DropdownMenuItem(value: 'count', child: Text('Terbanyak')),
                    DropdownMenuItem(value: 'az', child: Text('A - Z')),
                  ],
                  onChanged: (v) {
                    if (v != null) setState(() => _sortAkun = v);
                  },
                ),
              ],
            ),
            const SizedBox(height: 10),
            if (items.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Text(
                  'Belum ada pergerakan akun pada ${scopeLabel.toLowerCase()}.',
                  style: TextStyle(
                    fontSize: 12.5,
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              )
            else
              _buildResponsiveBoxGrid(
                boxes: [
                  for (final item in items)
                    _buildAkunItem(
                      context,
                      item: item,
                      maxTotal: maxTotal,
                    ),
                ],
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildAkunItem(
    BuildContext context, {
    required AkunPeriodSummary item,
    required double maxTotal,
  }) {
    final ratio = maxTotal <= 0
        ? 0.0
        : (item.totalPerputaran / maxTotal).clamp(0.0, 1.0);
    final metrics = <_AnalisaBoxMetric>[
      if (item.pemasukan > 0)
        _AnalisaBoxMetric('Masuk', item.pemasukan.toIdr(), Colors.green),
      if (item.pengeluaran > 0)
        _AnalisaBoxMetric('Keluar', item.pengeluaran.toIdr(), Colors.red),
      if (item.transferKeluar > 0)
        _AnalisaBoxMetric(
          'Trf Keluar',
          item.transferKeluar.toIdr(),
          Colors.blue,
        ),
      if (item.transferMasuk > 0)
        _AnalisaBoxMetric(
          'Trf Masuk',
          item.transferMasuk.toIdr(),
          Colors.blue,
        ),
    ];

    return _buildSummaryBoxCard(
      context,
      title: item.nama,
      count: item.jumlahTransaksi,
      ratio: ratio,
      metrics: metrics,
    );
  }

  Widget _buildFullLabelCard(
    BuildContext context, {
    required String title,
    required List<LabelPeriodSummary> items,
    required double totalReference,
    required bool isPemasukan,
    required String scopeLabel,
    required String sortValue,
    required ValueChanged<String> onSortChanged,
  }) {
    final colorScheme = Theme.of(context).colorScheme;
    final maxTotal = items.isEmpty
        ? 0.0
        : items
              .map((e) => e.totalPerputaran)
              .reduce((a, b) => a > b ? a : b);

    return Card.filled(
      margin: EdgeInsets.zero,
      color: Theme.of(context).colorScheme.surfaceContainerLow,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.all(7),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    '$title (${items.length})',
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      fontVariations: AppTypography.headingFontVariations,
                    ),
                  ),
                ),
                DropdownButton<String>(
                  value: sortValue,
                  underline: const SizedBox(),
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: colorScheme.primary,
                  ),
                  items: const [
                    DropdownMenuItem(value: 'largest', child: Text('Terbesar')),
                    DropdownMenuItem(
                      value: 'smallest',
                      child: Text('Terkecil'),
                    ),
                    DropdownMenuItem(value: 'count', child: Text('Terbanyak')),
                    DropdownMenuItem(value: 'az', child: Text('A - Z')),
                  ],
                  onChanged: (v) {
                    if (v != null) onSortChanged(v);
                  },
                ),
              ],
            ),
            const SizedBox(height: 10),
            if (items.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Text(
                  'Belum ada pergerakan ${title.toLowerCase()} pada ${scopeLabel.toLowerCase()}.',
                  style: TextStyle(
                    fontSize: 12.5,
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              )
            else
              _buildResponsiveBoxGrid(
                boxes: [
                  for (final item in items)
                    _buildLabelItem(
                      context,
                      item: item,
                      maxTotal: maxTotal,
                      totalReference: totalReference,
                      isPemasukan: isPemasukan,
                    ),
                ],
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildLabelItem(
    BuildContext context, {
    required LabelPeriodSummary item,
    required double maxTotal,
    required double totalReference,
    required bool isPemasukan,
  }) {
    final ratio = maxTotal <= 0
        ? 0.0
        : (item.totalPerputaran / maxTotal).clamp(0.0, 1.0);
    final shareText = isPemasukan
        ? ((totalReference > 0 && item.pemasukan > 0)
              ? '${(item.pemasukan / totalReference * 100).toStringAsFixed(1)}% dari total masuk'
              : null)
        : ((totalReference > 0 && item.pengeluaran > 0)
              ? '${(item.pengeluaran / totalReference * 100).toStringAsFixed(1)}% dari total keluar'
              : null);
    final metrics = <_AnalisaBoxMetric>[
      if (item.pengeluaran > 0)
        _AnalisaBoxMetric('Keluar', item.pengeluaran.toIdr(), Colors.red),
      if (item.pemasukan > 0)
        _AnalisaBoxMetric('Masuk', item.pemasukan.toIdr(), Colors.green),
    ];

    return _buildSummaryBoxCard(
      context,
      title: item.nama,
      count: item.jumlahTransaksi,
      subtitle: shareText,
      ratio: ratio,
      metrics: metrics,
    );
  }

  Widget _buildResponsiveBoxGrid({required List<Widget> boxes}) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final w = constraints.maxWidth;
        final columns = w >= 560 ? 4 : (w >= 260 ? 2 : 1);
        final rowCount = (boxes.length + columns - 1) ~/ columns;

        return Column(
          children: [
            for (int r = 0; r < rowCount; r++) ...[
              if (r > 0) const SizedBox(height: 8),
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (int c = 0; c < columns; c++) ...[
                      if (c > 0) const SizedBox(width: 8),
                      Expanded(
                        child: (r * columns + c) < boxes.length
                            ? boxes[r * columns + c]
                            : const SizedBox.shrink(),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ],
        );
      },
    );
  }

  Widget _buildSummaryBoxCard(
    BuildContext context, {
    required String title,
    required int count,
    String? subtitle,
    required double ratio,
    required List<_AnalisaBoxMetric> metrics,
  }) {
    final colorScheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: colorScheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  '${count}x',
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
          if (subtitle != null) ...[
            const SizedBox(height: 2),
            Text(
              subtitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 10.5,
                color: colorScheme.onSurfaceVariant,
              ),
            ),
          ],
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: ratio,
              minHeight: 4,
              backgroundColor: colorScheme.surfaceContainerHighest,
            ),
          ),
          if (metrics.isNotEmpty) ...[
            const SizedBox(height: 8),
            for (int i = 0; i < metrics.length; i++) ...[
              if (i > 0) const SizedBox(height: 6),
              Text(
                metrics[i].label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 10.5,
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  metrics[i].value,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: metrics[i].color,
                  ),
                ),
              ),
            ],
          ],
        ],
      ),
    );
  }

  Widget _buildMetricBox(
    BuildContext context, {
    required String label,
    required String value,
    String? subtitle,
    required Color color,
  }) {
    final colorScheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 11, color: colorScheme.onSurfaceVariant),
          ),
          const SizedBox(height: 3),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
          ),
          if (subtitle != null) ...[
            const SizedBox(height: 2),
            Text(
              subtitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 10.5,
                color: colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _AnalisaBoxMetric {
  final String label;
  final String value;
  final Color color;

  const _AnalisaBoxMetric(this.label, this.value, this.color);
}
