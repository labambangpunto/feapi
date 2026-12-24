import 'package:fl_chart/fl_chart.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../controllers/pinjam_barang_controller.dart';
import '../models/pinjam_barang_model.dart';
import '../utils/app_typography.dart';
import '../utils/monthly_dashboard_summary.dart';
import 'pinjam_screen.dart';

class AnalisaPinjamScreen extends ConsumerStatefulWidget {
  const AnalisaPinjamScreen({super.key});

  @override
  ConsumerState<AnalisaPinjamScreen> createState() =>
      _AnalisaPinjamScreenState();
}

class _PihakPinjamSummary {
  final String nama;
  int jumlahCatatan = 0;
  int jumlahKembali = 0;
  int unitMeminjamkan = 0;
  int unitDipinjamkan = 0;
  int catatanAktif = 0;

  _PihakPinjamSummary(this.nama);

  int get totalUnit => unitMeminjamkan + unitDipinjamkan;
}

class _PinjamTrendPoint {
  final String label;
  final String tooltipTitle;
  final double meminjamkan;
  final double dipinjamkan;

  const _PinjamTrendPoint({
    required this.label,
    required this.tooltipTitle,
    required this.meminjamkan,
    required this.dipinjamkan,
  });
}

class _PinjamBoxMetric {
  final String label;
  final String value;
  final Color color;

  const _PinjamBoxMetric(this.label, this.value, this.color);
}

class _AnalisaPinjamScreenState extends ConsumerState<AnalisaPinjamScreen> {
  DateTime? _filterTanggalSpesifik;
  DateTime? _filterRentangAwal;
  DateTime? _filterRentangAkhir;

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
    return (
      DateTime(now.year, now.month, 1),
      DateTime(now.year, now.month, now.day, 23, 59, 59, 999),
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

  List<_PinjamTrendPoint> _buildDailyPoints(
    List<PinjamBarangModel> items,
    DateTime rangeStart,
    DateTime rangeEnd,
  ) {
    final isSingleDay =
        rangeStart.year == rangeEnd.year &&
        rangeStart.month == rangeEnd.month &&
        rangeStart.day == rangeEnd.day;

    if (isSingleDay) {
      final meminjamkan = List<double>.filled(4, 0);
      final dipinjamkan = List<double>.filled(4, 0);
      for (final item in items) {
        final idx = (item.waktu.hour ~/ 6).clamp(0, 3);
        if (item.tipe == TipePinjamBarang.meminjamkan) {
          meminjamkan[idx] += item.kuantitas;
        } else {
          dipinjamkan[idx] += item.kuantitas;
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
        (i) => _PinjamTrendPoint(
          label: labels[i],
          tooltipTitle: tooltips[i],
          meminjamkan: meminjamkan[i],
          dipinjamkan: dipinjamkan[i],
        ),
      );
    }

    final startDay = rangeStart.day;
    final endDay = rangeEnd.day;
    final count = (endDay - startDay + 1).clamp(1, 31);
    final meminjamkan = List<double>.filled(count, 0);
    final dipinjamkan = List<double>.filled(count, 0);

    for (final item in items) {
      final idx = (item.waktu.day - startDay).clamp(0, count - 1);
      if (item.tipe == TipePinjamBarang.meminjamkan) {
        meminjamkan[idx] += item.kuantitas;
      } else {
        dipinjamkan[idx] += item.kuantitas;
      }
    }

    final bulanNama = MonthlyDashboardSummary.bulanNames[rangeStart.month];
    return List.generate(
      count,
      (i) => _PinjamTrendPoint(
        label: '${startDay + i}',
        tooltipTitle: 'Tanggal ${startDay + i} $bulanNama',
        meminjamkan: meminjamkan[i],
        dipinjamkan: dipinjamkan[i],
      ),
    );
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
    final today = DateTime(now.year, now.month, now.day);
    final allPinjam = ref.watch(pinjamBarangControllerProvider).value ?? [];
    final (rangeStart, rangeEnd) = _activeDateBounds(now);
    final filtered = allPinjam
        .where(
          (p) => !p.waktu.isBefore(rangeStart) && !p.waktu.isAfter(rangeEnd),
        )
        .toList();

    int countMeminjamkan = 0;
    int unitMeminjamkan = 0;
    int countDipinjamkan = 0;
    int unitDipinjamkan = 0;
    int kembaliCount = 0;
    int terlambatCount = 0;

    final pihakMap = <String, _PihakPinjamSummary>{};
    final aktifList = <PinjamBarangModel>[];

    for (final item in filtered) {
      final pihakRaw = item.pihakTerkait.trim();
      final pihakKey = pihakRaw.isEmpty ? '-' : pihakRaw.toLowerCase();
      final pihakStat = pihakMap.putIfAbsent(
        pihakKey,
        () => _PihakPinjamSummary(pihakRaw.isEmpty ? 'Tanpa Nama' : pihakRaw),
      );
      pihakStat.jumlahCatatan++;

      if (item.tipe == TipePinjamBarang.meminjamkan) {
        countMeminjamkan++;
        unitMeminjamkan += item.kuantitas;
        pihakStat.unitMeminjamkan += item.kuantitas;
      } else {
        countDipinjamkan++;
        unitDipinjamkan += item.kuantitas;
        pihakStat.unitDipinjamkan += item.kuantitas;
      }

      if (item.isSelesai) {
        kembaliCount++;
        pihakStat.jumlahKembali++;
      } else {
        aktifList.add(item);
        pihakStat.catatanAktif++;
        final due = DateTime(
          item.tenggatWaktu.year,
          item.tenggatWaktu.month,
          item.tenggatWaktu.day,
        );
        if (due.isBefore(today)) {
          terlambatCount++;
        }
      }
    }

    aktifList.sort((a, b) => a.tenggatWaktu.compareTo(b.tenggatWaktu));
    final pihakList = pihakMap.values.toList()
      ..sort((a, b) => b.totalUnit.compareTo(a.totalUnit));

    final totalCount = filtered.length;
    final completionRatio = totalCount == 0 ? 0.0 : kembaliCount / totalCount;
    final scopeLabel = _hasDateFilter ? 'periode terpilih' : 'bulan ini';
    final scopeRangeText = _describeActiveRange(rangeStart, rangeEnd);
    final chartSub = _chartSubtitle(rangeStart, rangeEnd);
    final dailyPoints = _buildDailyPoints(filtered, rangeStart, rangeEnd);

    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Analisa Pinjam Barang',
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
                    // 1. Ringkasan Pinjam Barang
                    _buildOverviewCard(
                      context,
                      countMeminjamkan: countMeminjamkan,
                      unitMeminjamkan: unitMeminjamkan,
                      countDipinjamkan: countDipinjamkan,
                      unitDipinjamkan: unitDipinjamkan,
                      aktifCount: aktifList.length,
                      kembaliCount: kembaliCount,
                      totalCount: totalCount,
                      terlambatCount: terlambatCount,
                      completionRatio: completionRatio,
                    ),

                    // 2. Dua Grafik Garis Terpisah per Hari
                    _buildSingleLineChartCard(
                      context,
                      title: 'Tren Meminjamkan',
                      subtitle: chartSub,
                      totalText: '$unitMeminjamkan unit',
                      color: Colors.orange,
                      points: dailyPoints,
                      valueOf: (p) => p.meminjamkan,
                      emptyMessage:
                          'Belum ada catatan meminjamkan pada $scopeLabel.',
                    ),
                    _buildSingleLineChartCard(
                      context,
                      title: 'Tren Dipinjamkan',
                      subtitle: chartSub,
                      totalText: '$unitDipinjamkan unit',
                      color: Colors.blue,
                      points: dailyPoints,
                      valueOf: (p) => p.dipinjamkan,
                      emptyMessage:
                          'Belum ada catatan dipinjamkan pada $scopeLabel.',
                    ),

                    // 3. Belum Dikembalikan & Tenggat
                    _buildDueWatchCard(
                      context,
                      aktifList: aktifList,
                      today: today,
                    ),

                    // 4. Ringkasan per Pihak (Kotak Responsif)
                    _buildPihakBreakdownCard(
                      context,
                      pihakList: pihakList,
                      scopeLabel: scopeLabel,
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
                message: 'Daftar Pinjam Barang',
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
                        MaterialPageRoute(builder: (_) => const PinjamScreen()),
                      );
                    },
                    child: SizedBox(
                      width: 56,
                      height: 56,
                      child: Icon(
                        Icons.handshake_outlined,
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
    required int countMeminjamkan,
    required int unitMeminjamkan,
    required int countDipinjamkan,
    required int unitDipinjamkan,
    required int aktifCount,
    required int kembaliCount,
    required int totalCount,
    required int terlambatCount,
    required double completionRatio,
  }) {
    final colorScheme = Theme.of(context).colorScheme;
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
              'Ringkasan Pinjam Barang',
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
                    label: 'Meminjamkan ($countMeminjamkan)',
                    value: '$unitMeminjamkan unit',
                    color: Colors.orange,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _buildMetricBox(
                    context,
                    label: 'Dipinjamkan ($countDipinjamkan)',
                    value: '$unitDipinjamkan unit',
                    color: Colors.blue,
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
                    label: 'Masih Dipinjam',
                    value: '$aktifCount catatan',
                    color: Colors.deepOrange,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _buildMetricBox(
                    context,
                    label: 'Sudah Kembali',
                    value: '$kembaliCount catatan',
                    color: Colors.green,
                  ),
                ),
              ],
            ),
            if (totalCount > 0) ...[
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Pengembalian: $kembaliCount/$totalCount kembali (${(completionRatio * 100).round()}%)',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                  if (terlambatCount > 0)
                    Text(
                      '$terlambatCount terlambat',
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.bold,
                        color: Colors.red,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 6),
              ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: LinearProgressIndicator(
                  value: completionRatio.clamp(0.0, 1.0),
                  minHeight: 7,
                  color: Colors.green,
                  backgroundColor: colorScheme.surfaceContainerHighest,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildSingleLineChartCard(
    BuildContext context, {
    required String title,
    required String subtitle,
    required String totalText,
    required Color color,
    required List<_PinjamTrendPoint> points,
    required double Function(_PinjamTrendPoint) valueOf,
    required String emptyMessage,
  }) {
    final colorScheme = Theme.of(context).colorScheme;
    double maxVal = 0;
    for (final p in points) {
      final v = valueOf(p);
      if (v > maxVal) maxVal = v;
    }

    final spots = List<FlSpot>.generate(
      points.length,
      (i) => FlSpot(i.toDouble(), valueOf(points[i])),
    );
    final lastIdx = points.length - 1;
    final showAllBottomLabels = points.length <= 7;
    final step = points.length <= 15 ? 3 : 5;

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
            if (maxVal <= 0 || points.isEmpty)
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
                      maxY: (maxVal * 1.25).clamp(2.0, double.infinity),
                      lineTouchData: LineTouchData(
                        handleBuiltInTouches: true,
                        touchTooltipData: LineTouchTooltipData(
                          getTooltipColor: (_) => colorScheme.inverseSurface,
                          tooltipMargin: 8,
                          getTooltipItems: (touchedSpots) {
                            return touchedSpots.map((spot) {
                              final idx = spot.x.round().clamp(0, lastIdx);
                              final p = points[idx];
                              return LineTooltipItem(
                                '${p.tooltipTitle}\n${spot.y.round()} unit',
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
                                  points[idx].label,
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
                            reservedSize: 34,
                            interval: ((maxVal * 1.25) / 3).clamp(
                              1.0,
                              double.infinity,
                            ),
                            getTitlesWidget: (val, meta) {
                              if (val == meta.max) {
                                return const SizedBox.shrink();
                              }
                              return SideTitleWidget(
                                meta: meta,
                                space: 6,
                                child: Text(
                                  val.round().toString(),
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
                      gridData: FlGridData(
                        show: true,
                        drawVerticalLine: false,
                        horizontalInterval: ((maxVal * 1.25) / 3).clamp(
                          1.0,
                          double.infinity,
                        ),
                        getDrawingHorizontalLine: (_) => FlLine(
                          color: colorScheme.outlineVariant.withValues(
                            alpha: 0.45,
                          ),
                          strokeWidth: 1,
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
                          barWidth: 3,
                          isStrokeCapRound: true,
                          dotData: FlDotData(
                            show: true,
                            checkToShowDot: (spot, _) =>
                                spot.y > 0 || points.length <= 7,
                            getDotPainter: (spot, _, _, _) =>
                                FlDotCirclePainter(
                                  radius: 3.5,
                                  color: color,
                                  strokeWidth: 1.5,
                                  strokeColor: colorScheme.surface,
                                ),
                          ),
                          belowBarData: BarAreaData(
                            show: true,
                            color: color.withValues(alpha: 0.14),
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

  Widget _buildDueWatchCard(
    BuildContext context, {
    required List<PinjamBarangModel> aktifList,
    required DateTime today,
  }) {
    final colorScheme = Theme.of(context).colorScheme;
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
                const Icon(
                  Icons.event_note_rounded,
                  size: 18,
                  color: Colors.deepOrange,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Belum Dikembalikan (${aktifList.length})',
                    style: const TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.bold,
                      fontVariations: AppTypography.headingFontVariations,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (aktifList.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Text(
                  'Semua barang pinjaman pada periode ini sudah dikembalikan.',
                  style: TextStyle(
                    fontSize: 12.5,
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              )
            else
              for (int i = 0; i < aktifList.length; i++) ...[
                if (i > 0) const Divider(height: 16),
                _buildActivePinjamRow(context, item: aktifList[i], today: today),
              ],
          ],
        ),
      ),
    );
  }

  Widget _buildActivePinjamRow(
    BuildContext context, {
    required PinjamBarangModel item,
    required DateTime today,
  }) {
    final colorScheme = Theme.of(context).colorScheme;
    final isMeminjamkan = item.tipe == TipePinjamBarang.meminjamkan;
    final due = DateTime(
      item.tenggatWaktu.year,
      item.tenggatWaktu.month,
      item.tenggatWaktu.day,
    );
    final diffDays = due.difference(today).inDays;
    final isOverdue = diffDays < 0;
    final dueText = isOverdue
        ? 'Terlambat ${diffDays.abs()} hari'
        : (diffDays == 0 ? 'Tenggat hari ini' : '$diffDays hari lagi');
    final accent = isMeminjamkan ? Colors.orange : Colors.blue;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: accent.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(
            isMeminjamkan
                ? Icons.arrow_upward_rounded
                : Icons.arrow_downward_rounded,
            size: 16,
            color: accent,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${item.namaBarang} (x${item.kuantitas})',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                '${isMeminjamkan ? 'Dipinjam oleh' : 'Meminjam dari'}: ${item.pihakTerkait}',
                maxLines: 1,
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
        Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              _formatShortDate(item.tenggatWaktu),
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: isOverdue ? Colors.red : accent,
              ),
            ),
            Text(
              dueText,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: isOverdue ? Colors.red : colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildPihakBreakdownCard(
    BuildContext context, {
    required List<_PihakPinjamSummary> pihakList,
    required String scopeLabel,
  }) {
    final colorScheme = Theme.of(context).colorScheme;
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
                Icon(Icons.people_outline_rounded, size: 18, color: colorScheme.primary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Ringkasan per Pihak (${pihakList.length})',
                    style: const TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.bold,
                      fontVariations: AppTypography.headingFontVariations,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (pihakList.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Text(
                  'Belum ada pihak terkait pinjam barang pada $scopeLabel.',
                  style: TextStyle(
                    fontSize: 12.5,
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              )
            else
              _buildResponsiveBoxGrid(
                boxes: [
                  for (final p in pihakList) _buildPihakBox(context, item: p),
                ],
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildResponsiveBoxGrid({required List<Widget> boxes}) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final w = constraints.maxWidth;
        final columns = w >= 600 ? 4 : (w >= 260 ? 2 : 1);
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

  Widget _buildPihakBox(
    BuildContext context, {
    required _PihakPinjamSummary item,
  }) {
    final colorScheme = Theme.of(context).colorScheme;
    final metrics = <_PinjamBoxMetric>[
      if (item.unitMeminjamkan > 0)
        _PinjamBoxMetric(
          'Meminjamkan',
          '${item.unitMeminjamkan} unit',
          Colors.orange,
        ),
      if (item.unitDipinjamkan > 0)
        _PinjamBoxMetric(
          'Dipinjamkan',
          '${item.unitDipinjamkan} unit',
          Colors.blue,
        ),
      if (item.catatanAktif > 0)
        _PinjamBoxMetric(
          'Aktif',
          '${item.catatanAktif} catatan',
          Colors.deepOrange,
        ),
      _PinjamBoxMetric(
        'Kembali',
        '${item.jumlahKembali}/${item.jumlahCatatan}',
        Colors.green,
      ),
    ];

    return Container(
      padding: const EdgeInsets.all(11),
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
                  item.nama,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(width: 4),
              Text(
                '${item.jumlahCatatan}×',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          for (int i = 0; i < metrics.length; i++) ...[
            if (i > 0) const SizedBox(height: 5),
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
      ),
    );
  }

  Widget _buildMetricBox(
    BuildContext context, {
    required String label,
    required String value,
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
        ],
      ),
    );
  }
}
