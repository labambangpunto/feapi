import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../controllers/akun_controller.dart';
import '../controllers/label_controller.dart';
import '../controllers/pinjam_barang_controller.dart';
import '../controllers/titip_barang_controller.dart';
import '../controllers/transaksi_controller.dart';
import '../controllers/tukar_uang_controller.dart';
import '../controllers/utang_piutang_controller.dart';
import '../models/pinjam_barang_model.dart';
import '../models/titip_barang_model.dart';
import '../models/transaksi_model.dart';
import '../models/tukar_uang_model.dart';
import '../models/utang_piutang_model.dart';
import '../utils/app_typography.dart';
import '../utils/currency_format.dart';
import '../utils/monthly_dashboard_summary.dart';
import 'analisa_pinjam_screen.dart';
import 'analisa_titip_screen.dart';
import 'analisa_transaksi_screen.dart';
import 'analisa_tukar_screen.dart';
import 'analisa_utang_screen.dart';
import 'capaian_bulan_lalu_screen.dart';
import 'pinjam_screen.dart';
import 'titip_screen.dart';
import 'utang_screen.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final currentPeriod = MonthlyYearMonth(now.year, now.month);

    final transaksiList = ref.watch(transaksiControllerProvider).value ?? [];
    final akunList = ref.watch(akunControllerProvider).value ?? [];
    final labelList = ref.watch(labelControllerProvider).value ?? [];
    final utangList = ref.watch(utangPiutangControllerProvider).value ?? [];
    final pinjamList = ref.watch(pinjamBarangControllerProvider).value ?? [];
    final titipList = ref.watch(titipBarangControllerProvider).value ?? [];
    final tukarList = ref.watch(tukarUangControllerProvider).value ?? [];

    final summary = MonthlyDashboardSummary.forScope(
      scope: HomeTimeScope.bulanIni,
      referenceNow: now,
      transaksiList: transaksiList,
      akunList: akunList,
      labelList: labelList,
      utangList: utangList,
      pinjamList: pinjamList,
      titipList: titipList,
      tukarList: tukarList,
    );
    final todaySummary = MonthlyDashboardSummary.forScope(
      scope: HomeTimeScope.hariIni,
      referenceNow: now,
      transaksiList: transaksiList,
      akunList: akunList,
      labelList: labelList,
      utangList: const [],
      pinjamList: const [],
      titipList: const [],
      tukarList: const [],
    );

    final overdueItems = _collectOverdueItems(
      now: now,
      utangList: utangList,
      pinjamList: pinjamList,
      titipList: titipList,
    );

    final namaHari = MonthlyDashboardSummary.hariNames[now.weekday];
    final monthProgress = (now.day / currentPeriod.daysInMonth).clamp(0.0, 1.0);
    const scopeLabel = 'Bulan Ini';

    final rangeStart = DateTime(now.year, now.month, 1);
    final rangeEnd = DateTime(now.year, now.month, now.day, 23, 59, 59, 999);

    // 11 seri grafik garis harian (bulan ini: tgl 1 s.d. hari ini)
    final txMasukPoints = _buildTrendPoints<TransaksiModel>(
      items: transaksiList,
      rangeStart: rangeStart,
      rangeEnd: rangeEnd,
      waktuOf: (t) => t.waktu,
      valueOf: (t) => t.tipe == TipeTransaksi.pemasukan
          ? (t.nominal * t.kuantitas) + (t.biayaTambahan ?? 0)
          : 0,
    );
    final txKeluarPoints = _buildTrendPoints<TransaksiModel>(
      items: transaksiList,
      rangeStart: rangeStart,
      rangeEnd: rangeEnd,
      waktuOf: (t) => t.waktu,
      valueOf: (t) {
        if (t.tipe == TipeTransaksi.pengeluaran) {
          return (t.nominal * t.kuantitas) + (t.biayaTambahan ?? 0);
        }
        if (t.tipe == TipeTransaksi.transfer &&
            t.biayaTambahan != null &&
            t.biayaTambahan! > 0) {
          return t.biayaTambahan!;
        }
        return 0;
      },
    );
    final txTransferPoints = _buildTrendPoints<TransaksiModel>(
      items: transaksiList,
      rangeStart: rangeStart,
      rangeEnd: rangeEnd,
      waktuOf: (t) => t.waktu,
      valueOf: (t) =>
          t.tipe == TipeTransaksi.transfer ? (t.nominal * t.kuantitas) : 0,
    );

    final utangPoints = _buildTrendPoints<UtangPiutangModel>(
      items: utangList,
      rangeStart: rangeStart,
      rangeEnd: rangeEnd,
      waktuOf: (u) => u.waktu,
      valueOf: (u) => u.tipe == TipeUtangPiutang.utang ? u.nominal : 0,
    );
    final piutangPoints = _buildTrendPoints<UtangPiutangModel>(
      items: utangList,
      rangeStart: rangeStart,
      rangeEnd: rangeEnd,
      waktuOf: (u) => u.waktu,
      valueOf: (u) => u.tipe == TipeUtangPiutang.piutang ? u.nominal : 0,
    );

    final pinjamMeminjamkanPoints = _buildTrendPoints<PinjamBarangModel>(
      items: pinjamList,
      rangeStart: rangeStart,
      rangeEnd: rangeEnd,
      waktuOf: (p) => p.waktu,
      valueOf: (p) =>
          p.tipe == TipePinjamBarang.meminjamkan ? p.kuantitas.toDouble() : 0,
    );
    final pinjamDipinjamkanPoints = _buildTrendPoints<PinjamBarangModel>(
      items: pinjamList,
      rangeStart: rangeStart,
      rangeEnd: rangeEnd,
      waktuOf: (p) => p.waktu,
      valueOf: (p) =>
          p.tipe == TipePinjamBarang.dipinjamkan ? p.kuantitas.toDouble() : 0,
    );

    final titipBeliPoints = _buildTrendPoints<TitipBarangModel>(
      items: titipList,
      rangeStart: rangeStart,
      rangeEnd: rangeEnd,
      waktuOf: (tb) => tb.waktu,
      valueOf: (tb) =>
          tb.skenario == SkenarioTitipBarang.titipBeli ? (tb.nominal ?? 0) : 0,
    );
    final titipLetakPoints = _buildTrendPoints<TitipBarangModel>(
      items: titipList,
      rangeStart: rangeStart,
      rangeEnd: rangeEnd,
      waktuOf: (tb) => tb.waktu,
      valueOf: (tb) => tb.skenario == SkenarioTitipBarang.titipLetak
          ? tb.kuantitas.toDouble()
          : 0,
    );

    final tukarSayaPoints = _buildTrendPoints<TukarUangModel>(
      items: tukarList,
      rangeStart: rangeStart,
      rangeEnd: rangeEnd,
      waktuOf: (tu) => tu.waktu,
      valueOf: (tu) =>
          tu.pelaku == PelakuTukarUang.sayaMenukar ? tu.nominal : 0,
    );
    final tukarOrangLainPoints = _buildTrendPoints<TukarUangModel>(
      items: tukarList,
      rangeStart: rangeStart,
      rangeEnd: rangeEnd,
      waktuOf: (tu) => tu.waktu,
      valueOf: (tu) =>
          tu.pelaku == PelakuTukarUang.orangLainMenukar ? tu.nominal : 0,
    );

    final colorScheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    void bukaCapaianBulanLalu() {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const CapaianBulanLaluScreen()),
      );
    }

    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final isWide = constraints.maxWidth >= 820;

            final transaksiCard = _buildTransaksiAnalysisCard(
              context,
              summary,
              todaySummary: todaySummary,
              scopeLabel: scopeLabel,
              masukPoints: txMasukPoints,
              keluarPoints: txKeluarPoints,
              transferPoints: txTransferPoints,
            );
            final utangCard = _buildUtangAnalysisCard(
              context,
              summary,
              scopeLabel: scopeLabel,
              utangPoints: utangPoints,
              piutangPoints: piutangPoints,
            );
            final pinjamCard = _buildPinjamAnalysisCard(
              context,
              summary,
              scopeLabel: scopeLabel,
              meminjamkanPoints: pinjamMeminjamkanPoints,
              dipinjamkanPoints: pinjamDipinjamkanPoints,
            );
            final titipCard = _buildTitipAnalysisCard(
              context,
              summary,
              scopeLabel: scopeLabel,
              titipBeliPoints: titipBeliPoints,
              titipLetakPoints: titipLetakPoints,
            );
            final tukarCard = _buildTukarAnalysisCard(
              context,
              summary,
              scopeLabel: scopeLabel,
              sayaMenukarPoints: tukarSayaPoints,
              orangLainPoints: tukarOrangLainPoints,
            );

            return SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(0, 15, 0, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // 1. KARTU WAKTU HERO (HARI, TANGGAL, BULAN, TAHUN)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    child: _buildDateHeroCard(
                      context: context,
                      namaHari: namaHari,
                      currentDay: now.day,
                      currentPeriod: currentPeriod,
                      monthProgress: monthProgress,
                      onOpenPastAchievements: bukaCapaianBulanLalu,
                      colorScheme: colorScheme,
                      isDark: isDark,
                    ),
                  ),
                  if (overdueItems.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      child: _buildOverdueAlertBanner(context, overdueItems),
                    ),
                  ],

                  // 2. CARD TERPADU TRANSAKSI + RINGKASAN AKUN & LABEL
                  transaksiCard,

                  // 5. ANALISIS 4 KATEGORI LAINNYA
                  if (isWide) ...[
                    IntrinsicHeight(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(child: utangCard),
                          Expanded(child: pinjamCard),
                        ],
                      ),
                    ),
                    IntrinsicHeight(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(child: titipCard),
                          Expanded(child: tukarCard),
                        ],
                      ),
                    ),
                  ] else ...[
                    utangCard,
                    pinjamCard,
                    titipCard,
                    tukarCard,
                  ],
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildDateHeroCard({
    required BuildContext context,
    required String namaHari,
    required int currentDay,
    required MonthlyYearMonth currentPeriod,
    required double monthProgress,
    required VoidCallback onOpenPastAchievements,
    required ColorScheme colorScheme,
    required bool isDark,
  }) {
    final baseColor = isDark
        ? colorScheme.surfaceContainerLow
        : colorScheme.surfaceContainerLowest;
    final backWaveColor = isDark
        ? colorScheme.primaryContainer.withValues(alpha: 0.34)
        : colorScheme.primaryContainer.withValues(alpha: 0.45);
    final frontWaveTopColor = isDark
        ? colorScheme.primaryContainer.withValues(alpha: 0.62)
        : colorScheme.primaryContainer.withValues(alpha: 0.78);
    final frontWaveBottomColor = isDark
        ? colorScheme.primary.withValues(alpha: 0.30)
        : colorScheme.primary.withValues(alpha: 0.22);
    final crestColor = colorScheme.primary.withValues(
      alpha: isDark ? 0.38 : 0.28,
    );

    final sisaHari = (currentPeriod.daysInMonth - currentDay).clamp(
      0,
      currentPeriod.daysInMonth,
    );
    final remainingLabel = sisaHari == 0
        ? 'Hari terakhir bulan ini'
        : '$sisaHari hari lagi ke akhir bulan';

    return Container(
      decoration: BoxDecoration(
        color: baseColor,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: colorScheme.primary.withValues(alpha: isDark ? 0.35 : 0.22),
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(21),
        child: Stack(
          children: [
            Positioned.fill(
              child: CustomPaint(
                key: const ValueKey('month_wave_progress_paint'),
                painter: _MonthWaveProgressPainter(
                  progress: monthProgress,
                  backWaveColor: backWaveColor,
                  frontWaveTopColor: frontWaveTopColor,
                  frontWaveBottomColor: frontWaveBottomColor,
                  crestColor: crestColor,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              namaHari,
                              textAlign: TextAlign.left,
                              style: TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w700,
                                color: colorScheme.onSurfaceVariant,
                                fontVariations: const [
                                  FontVariation('wght', 700),
                                  FontVariation('wdth', 118),
                                  FontVariation('ROND', 50),
                                ],
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '$currentDay',
                              textAlign: TextAlign.left,
                              style: TextStyle(
                                fontSize: 64,
                                height: 1.0,
                                fontWeight: FontWeight.w800,
                                color: colorScheme.primary,
                                fontVariations: const [
                                  FontVariation('wght', 800),
                                  FontVariation('wdth', 120),
                                  FontVariation('ROND', 50),
                                ],
                              ),
                            ),
                            const SizedBox(height: 4),
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: Text(
                                currentPeriod.namaBulan,
                                textAlign: TextAlign.left,
                                style: const TextStyle(
                                  fontSize: 26,
                                  height: 1.15,
                                  fontWeight: FontWeight.bold,
                                  fontVariations:
                                      AppTypography.headingFontVariations,
                                ),
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${currentPeriod.year}',
                              textAlign: TextAlign.left,
                              style: TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w700,
                                color: colorScheme.onSurfaceVariant,
                                fontVariations: const [
                                  FontVariation('wght', 700),
                                  FontVariation('wdth', 118),
                                  FontVariation('ROND', 50),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      ConstrainedBox(
                        constraints: const BoxConstraints(
                          minWidth: 108,
                          maxWidth: 132,
                        ),
                        child: FilledButton.tonal(
                          onPressed: onOpenPastAchievements,
                          style: FilledButton.styleFrom(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 14,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(18),
                            ),
                          ),
                          child: const Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.emoji_events_rounded, size: 32),
                              SizedBox(height: 6),
                              Text(
                                'Capaian bulan lalu',
                                textAlign: TextAlign.center,
                                maxLines: 2,
                                style: TextStyle(
                                  fontSize: 12,
                                  height: 1.2,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          remainingLabel,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '${(monthProgress * 100).round()}%',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: colorScheme.primary,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<_OverdueAlertItem> _collectOverdueItems({
    required DateTime now,
    required List<UtangPiutangModel> utangList,
    required List<PinjamBarangModel> pinjamList,
    required List<TitipBarangModel> titipList,
  }) {
    final today = DateTime(now.year, now.month, now.day);
    final items = <_OverdueAlertItem>[];

    for (final u in utangList) {
      if (u.isLunas) continue;
      final due = DateTime(
        u.tenggatWaktu.year,
        u.tenggatWaktu.month,
        u.tenggatWaktu.day,
      );
      if (!due.isBefore(today)) continue;
      final daysLate = today.difference(due).inDays;
      final isUtang = u.tipe == TipeUtangPiutang.utang;
      items.add(
        _OverdueAlertItem(
          title: '${isUtang ? 'Utang' : 'Piutang'} • ${u.pihakTerkait}',
          subtitle: '${u.nominal.toIdr()} • Terlambat $daysLate hari',
          icon: Icons.account_balance_wallet_rounded,
          daysLate: daysLate,
          destinationBuilder: (_) => const UtangScreen(),
        ),
      );
    }

    for (final p in pinjamList) {
      if (p.isSelesai) continue;
      final due = DateTime(
        p.tenggatWaktu.year,
        p.tenggatWaktu.month,
        p.tenggatWaktu.day,
      );
      if (!due.isBefore(today)) continue;
      final daysLate = today.difference(due).inDays;
      items.add(
        _OverdueAlertItem(
          title: 'Pinjam • ${p.namaBarang} (${p.pihakTerkait})',
          subtitle: 'x${p.kuantitas} • Terlambat $daysLate hari',
          icon: Icons.handshake_rounded,
          daysLate: daysLate,
          destinationBuilder: (_) => const PinjamScreen(),
        ),
      );
    }

    for (final t in titipList) {
      if (t.isSelesai) continue;
      final due = DateTime(
        t.tenggatWaktu.year,
        t.tenggatWaktu.month,
        t.tenggatWaktu.day,
      );
      if (!due.isBefore(today)) continue;
      final daysLate = today.difference(due).inDays;
      final isBeli = t.skenario == SkenarioTitipBarang.titipBeli;
      final prefix = isBeli ? 'Titip Beli' : 'Titip Letak';
      final info = isBeli && t.nominal != null
          ? t.nominal!.toIdr()
          : 'x${t.kuantitas}';
      items.add(
        _OverdueAlertItem(
          title: '$prefix • ${t.namaBarang} (${t.pihakTerkait})',
          subtitle: '$info • Terlambat $daysLate hari',
          icon: Icons.inventory_2_rounded,
          daysLate: daysLate,
          destinationBuilder: (_) => const TitipScreen(),
        ),
      );
    }

    items.sort((a, b) => b.daysLate.compareTo(a.daysLate));
    return items;
  }

  Widget _buildOverdueAlertBanner(
    BuildContext context,
    List<_OverdueAlertItem> items,
  ) {
    final colorScheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final platform = Theme.of(context).platform;
    final isDesktop =
        !kIsWeb &&
        (platform == TargetPlatform.windows ||
            platform == TargetPlatform.macOS ||
            platform == TargetPlatform.linux);

    Widget buildItemTile(_OverdueAlertItem item) {
      return Material(
        color: colorScheme.surface.withValues(alpha: isDark ? 0.45 : 0.72),
        borderRadius: BorderRadius.circular(10),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: item.destinationBuilder),
            );
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
            child: Row(
              children: [
                Icon(item.icon, size: 16, color: Colors.red.shade600),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        item.subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11.5,
                          color: Colors.red.shade700,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 6),
                Icon(
                  Icons.chevron_right_rounded,
                  size: 18,
                  color: colorScheme.onSurfaceVariant,
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.red.withValues(alpha: isDark ? 0.14 : 0.08),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(
                Icons.warning_amber_rounded,
                color: Colors.red,
                size: 20,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  '${items.length} catatan melewati tenggat waktu:',
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: Colors.red,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          if (!isDesktop)
            for (int i = 0; i < items.length; i++) ...[
              if (i > 0) const SizedBox(height: 4),
              buildItemTile(items[i]),
            ]
          else
            LayoutBuilder(
              builder: (context, constraints) {
                final w = constraints.maxWidth;
                final int columns;
                if (w >= 840) {
                  columns = 4;
                } else if (w >= 600) {
                  columns = 3;
                } else if (w >= 400) {
                  columns = 2;
                } else {
                  columns = 1;
                }

                if (columns == 1) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (int i = 0; i < items.length; i++) ...[
                        if (i > 0) const SizedBox(height: 4),
                        buildItemTile(items[i]),
                      ],
                    ],
                  );
                }

                final rowCount = (items.length + columns - 1) ~/ columns;
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (int r = 0; r < rowCount; r++) ...[
                      if (r > 0) const SizedBox(height: 6),
                      IntrinsicHeight(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            for (int c = 0; c < columns; c++) ...[
                              if (c > 0) const SizedBox(width: 6),
                              Expanded(
                                child: (r * columns + c) < items.length
                                    ? buildItemTile(items[r * columns + c])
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
            ),
        ],
      ),
    );
  }

  Widget _buildTransaksiAnalysisCard(
    BuildContext context,
    MonthlyDashboardSummary summary, {
    required MonthlyDashboardSummary todaySummary,
    required String scopeLabel,
    required List<_SingleTrendPoint> masukPoints,
    required List<_SingleTrendPoint> keluarPoints,
    required List<_SingleTrendPoint> transferPoints,
  }) {
    const maxVisibleItems = 4;
    final akunItems = todaySummary.akunSummaries;
    final labelItems = todaySummary.labelSummaries;
    final visibleAkun = akunItems.take(maxVisibleItems).toList();
    final visibleLabel = labelItems.take(maxVisibleItems).toList();

    final metricBoxes = [
      _buildMetricBox(
        context,
        label: 'Pemasukan',
        value: summary.totalPemasukan.toIdr(),
        color: Colors.green,
      ),
      _buildMetricBox(
        context,
        label: 'Pengeluaran',
        value: summary.totalPengeluaran.toIdr(),
        color: Colors.red,
      ),
      _buildMetricBox(
        context,
        label: 'Transfer Antar Akun',
        value: summary.totalTransfer.toIdr(),
        color: Colors.blue,
      ),
    ];

    final colorScheme = Theme.of(context).colorScheme;
    final totalMasuk = masukPoints.fold<double>(0, (s, p) => s + p.value);
    final totalKeluar = keluarPoints.fold<double>(0, (s, p) => s + p.value);
    final totalTransfer = transferPoints.fold<double>(0, (s, p) => s + p.value);

    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 15, 8, 2),
      child: Card.filled(
        margin: EdgeInsets.zero,
        color: colorScheme.surfaceContainerLow,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        clipBehavior: Clip.antiAlias,
        child: Padding(
          padding: const EdgeInsets.all(7),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildCategoryHeader(
                context,
                icon: Icons.receipt_long_rounded,
                color: Colors.blue,
                title: 'Transaksi',
                actionTooltip: 'Analisa Transaksi',
                onTapAction: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const AnalisaTransaksiScreen(),
                    ),
                  );
                },
              ),
              const SizedBox(height: 14),
              _buildFlexibleMetricBoxes(metricBoxes),
              const SizedBox(height: 16),
              _SingleTrendLineChart(
                title: 'Arus Kas Masuk',
                totalText: totalMasuk.toIdr(),
                color: Colors.green,
                points: masukPoints,
                isCurrency: true,
              ),
              const SizedBox(height: 10),
              _SingleTrendLineChart(
                title: 'Arus Kas Keluar',
                totalText: totalKeluar.toIdr(),
                color: Colors.red,
                points: keluarPoints,
                isCurrency: true,
              ),
              const SizedBox(height: 10),
              _SingleTrendLineChart(
                title: 'Transfer Antarakun',
                totalText: totalTransfer.toIdr(),
                color: Colors.blue,
                points: transferPoints,
                isCurrency: true,
              ),
              const SizedBox(height: 28),

              // Ringkasan Akun (hanya akun yang digunakan hari ini, maksimal 4)
              if (visibleAkun.isEmpty)
                _buildEmptyInlineState(
                  context,
                  'Belum ada pergerakan akun hari ini.',
                )
              else
                _buildResponsiveBoxGrid(
                  boxes: [
                    for (final item in visibleAkun)
                      _buildAkunSummaryBox(context, item: item),
                  ],
                ),

              const SizedBox(height: 28),

              // Ringkasan Label (hanya label yang digunakan hari ini, maksimal 4)
              if (visibleLabel.isEmpty)
                _buildEmptyInlineState(
                  context,
                  'Belum ada pergerakan label hari ini.',
                )
              else
                _buildResponsiveBoxGrid(
                  boxes: [
                    for (final item in visibleLabel)
                      _buildLabelSummaryBox(context, item: item),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFlexibleMetricBoxes(List<Widget> boxes) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final w = constraints.maxWidth;
        if (w >= 480) {
          return IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (int i = 0; i < boxes.length; i++) ...[
                  if (i > 0) const SizedBox(width: 10),
                  Expanded(child: boxes[i]),
                ],
              ],
            ),
          );
        }
        if (w >= 260 && boxes.length == 3) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(child: boxes[0]),
                    const SizedBox(width: 10),
                    Expanded(child: boxes[1]),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              boxes[2],
            ],
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (int i = 0; i < boxes.length; i++) ...[
              if (i > 0) const SizedBox(height: 10),
              boxes[i],
            ],
          ],
        );
      },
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

  Widget _buildAkunSummaryBox(
    BuildContext context, {
    required AkunPeriodSummary item,
  }) {
    final metrics = <_CompactMetricItem>[
      if (item.pemasukan > 0)
        _CompactMetricItem('Masuk', item.pemasukan.toIdr(), Colors.green),
      if (item.pengeluaran > 0)
        _CompactMetricItem('Keluar', item.pengeluaran.toIdr(), Colors.red),
      if (item.transferKeluar > 0)
        _CompactMetricItem(
          'Trf Keluar',
          item.transferKeluar.toIdr(),
          Colors.blue,
        ),
      if (item.transferMasuk > 0)
        _CompactMetricItem(
          'Trf Masuk',
          item.transferMasuk.toIdr(),
          Colors.blue,
        ),
    ];

    return _buildSummaryBoxCard(
      context,
      title: item.nama,
      count: item.jumlahTransaksi,
      metrics: metrics,
    );
  }

  Widget _buildLabelSummaryBox(
    BuildContext context, {
    required LabelPeriodSummary item,
  }) {
    final metrics = <_CompactMetricItem>[
      if (item.pengeluaran > 0)
        _CompactMetricItem('Keluar', item.pengeluaran.toIdr(), Colors.red),
      if (item.pemasukan > 0)
        _CompactMetricItem('Masuk', item.pemasukan.toIdr(), Colors.green),
    ];

    return _buildSummaryBoxCard(
      context,
      title: item.nama,
      count: item.jumlahTransaksi,
      metrics: metrics,
    );
  }

  Widget _buildSummaryBoxCard(
    BuildContext context, {
    required String title,
    required int count,
    required List<_CompactMetricItem> metrics,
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

  Widget _buildUtangAnalysisCard(
    BuildContext context,
    MonthlyDashboardSummary summary, {
    required String scopeLabel,
    required List<_SingleTrendPoint> utangPoints,
    required List<_SingleTrendPoint> piutangPoints,
  }) {
    final total = summary.totalUtangPiutangCount;
    final colorScheme = Theme.of(context).colorScheme;
    final totalUtang = utangPoints.fold<double>(0, (s, p) => s + p.value);
    final totalPiutang = piutangPoints.fold<double>(0, (s, p) => s + p.value);

    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 15, 8, 2),
      child: Card.filled(
        margin: EdgeInsets.zero,
        color: colorScheme.surfaceContainerLow,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        clipBehavior: Clip.antiAlias,
        child: Padding(
          padding: const EdgeInsets.all(7),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildCategoryHeader(
                context,
                icon: Icons.account_balance_wallet_rounded,
                color: Colors.orange,
                title: 'Utang & Piutang',
                actionTooltip: 'Analisa Utang & Piutang',
                onTapAction: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const AnalisaUtangScreen(),
                    ),
                  );
                },
              ),
              const SizedBox(height: 12),
              if (total == 0)
                _buildEmptyInlineState(
                  context,
                  'Belum ada catatan utang atau piutang pada ${scopeLabel.toLowerCase()}.',
                )
              else ...[
                Row(
                  children: [
                    Expanded(
                      child: _buildMetricBox(
                        context,
                        label: 'Utang (${summary.jumlahUtang})',
                        value: summary.totalUtang.toIdr(),
                        color: Colors.orange,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _buildMetricBox(
                        context,
                        label: 'Piutang (${summary.jumlahPiutang})',
                        value: summary.totalPiutang.toIdr(),
                        color: Colors.blue,
                      ),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 14),
              _SingleTrendLineChart(
                title: 'Tren Utang',
                totalText: totalUtang.toIdr(),
                color: Colors.orange,
                points: utangPoints,
                isCurrency: true,
              ),
              const SizedBox(height: 10),
              _SingleTrendLineChart(
                title: 'Tren Piutang',
                totalText: totalPiutang.toIdr(),
                color: Colors.blue,
                points: piutangPoints,
                isCurrency: true,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPinjamAnalysisCard(
    BuildContext context,
    MonthlyDashboardSummary summary, {
    required String scopeLabel,
    required List<_SingleTrendPoint> meminjamkanPoints,
    required List<_SingleTrendPoint> dipinjamkanPoints,
  }) {
    final total = summary.totalPinjamCount;
    final colorScheme = Theme.of(context).colorScheme;
    final unitMeminjamkan = meminjamkanPoints
        .fold<double>(0, (s, p) => s + p.value)
        .round();
    final unitDipinjamkan = dipinjamkanPoints
        .fold<double>(0, (s, p) => s + p.value)
        .round();

    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 15, 8, 2),
      child: Card.filled(
        margin: EdgeInsets.zero,
        color: colorScheme.surfaceContainerLow,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        clipBehavior: Clip.antiAlias,
        child: Padding(
          padding: const EdgeInsets.all(7),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildCategoryHeader(
                context,
                icon: Icons.handshake_outlined,
                color: Colors.deepOrange,
                title: 'Pinjam Barang',
                actionTooltip: 'Analisa Pinjam Barang',
                onTapAction: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const AnalisaPinjamScreen(),
                    ),
                  );
                },
              ),
              const SizedBox(height: 12),
              if (total == 0)
                _buildEmptyInlineState(
                  context,
                  'Belum ada catatan pinjam barang pada ${scopeLabel.toLowerCase()}.',
                )
              else ...[
                Row(
                  children: [
                    Expanded(
                      child: _buildMetricBox(
                        context,
                        label: 'Meminjamkan',
                        value: '${summary.pinjamMeminjamkanCount} catatan',
                        color: Colors.orange,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _buildMetricBox(
                        context,
                        label: 'Dipinjamkan',
                        value: '${summary.pinjamDipinjamkanCount} catatan',
                        color: Colors.blue,
                      ),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 14),
              _SingleTrendLineChart(
                title: 'Tren Meminjamkan',
                totalText: '$unitMeminjamkan unit',
                color: Colors.orange,
                points: meminjamkanPoints,
                isCurrency: false,
              ),
              const SizedBox(height: 10),
              _SingleTrendLineChart(
                title: 'Tren Dipinjamkan',
                totalText: '$unitDipinjamkan unit',
                color: Colors.blue,
                points: dipinjamkanPoints,
                isCurrency: false,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTitipAnalysisCard(
    BuildContext context,
    MonthlyDashboardSummary summary, {
    required String scopeLabel,
    required List<_SingleTrendPoint> titipBeliPoints,
    required List<_SingleTrendPoint> titipLetakPoints,
  }) {
    final total = summary.totalTitipCount;
    final colorScheme = Theme.of(context).colorScheme;
    final totalNominalBeli = titipBeliPoints.fold<double>(
      0,
      (s, p) => s + p.value,
    );
    final unitTitipLetak = titipLetakPoints
        .fold<double>(0, (s, p) => s + p.value)
        .round();

    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 15, 8, 2),
      child: Card.filled(
        margin: EdgeInsets.zero,
        color: colorScheme.surfaceContainerLow,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        clipBehavior: Clip.antiAlias,
        child: Padding(
          padding: const EdgeInsets.all(7),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildCategoryHeader(
                context,
                icon: Icons.inventory_2_outlined,
                color: Colors.teal,
                title: 'Titip Barang',
                actionTooltip: 'Analisa Titip Barang',
                onTapAction: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const AnalisaTitipScreen(),
                    ),
                  );
                },
              ),
              const SizedBox(height: 12),
              if (total == 0)
                _buildEmptyInlineState(
                  context,
                  'Belum ada catatan titip barang pada ${scopeLabel.toLowerCase()}.',
                )
              else ...[
                Row(
                  children: [
                    Expanded(
                      child: _buildMetricBox(
                        context,
                        label: 'Titip Beli (${summary.titipBeliCount})',
                        value: summary.totalNominalTitipBeli > 0
                            ? summary.totalNominalTitipBeli.toIdr()
                            : '-',
                        color: Colors.deepOrange,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _buildMetricBox(
                        context,
                        label: 'Titip Letak',
                        value: '${summary.titipLetakCount} catatan',
                        color: Colors.teal,
                      ),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 14),
              _SingleTrendLineChart(
                title: 'Tren Titip Beli',
                totalText: totalNominalBeli.toIdr(),
                color: Colors.deepOrange,
                points: titipBeliPoints,
                isCurrency: true,
              ),
              const SizedBox(height: 10),
              _SingleTrendLineChart(
                title: 'Tren Titip Letak',
                totalText: '$unitTitipLetak unit',
                color: Colors.teal,
                points: titipLetakPoints,
                isCurrency: false,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTukarAnalysisCard(
    BuildContext context,
    MonthlyDashboardSummary summary, {
    required String scopeLabel,
    required List<_SingleTrendPoint> sayaMenukarPoints,
    required List<_SingleTrendPoint> orangLainPoints,
  }) {
    final total = summary.totalTukarCount;
    final colorScheme = Theme.of(context).colorScheme;
    final sayaMenukarNominal = sayaMenukarPoints.fold<double>(
      0,
      (s, p) => s + p.value,
    );
    final orangLainNominal = orangLainPoints.fold<double>(
      0,
      (s, p) => s + p.value,
    );

    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 15, 8, 2),
      child: Card.filled(
        margin: EdgeInsets.zero,
        color: colorScheme.surfaceContainerLow,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        clipBehavior: Clip.antiAlias,
        child: Padding(
          padding: const EdgeInsets.all(7),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildCategoryHeader(
                context,
                icon: Icons.currency_exchange_rounded,
                color: Colors.indigo,
                title: 'Tukar Uang',
                actionTooltip: 'Analisa Tukar Uang',
                onTapAction: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const AnalisaTukarScreen(),
                    ),
                  );
                },
              ),
              const SizedBox(height: 12),
              if (total == 0)
                _buildEmptyInlineState(
                  context,
                  'Belum ada catatan tukar uang pada ${scopeLabel.toLowerCase()}.',
                )
              else
                Row(
                  children: [
                    Expanded(
                      child: _buildMetricBox(
                        context,
                        label: 'Total Nominal',
                        value: summary.totalNominalTukar > 0
                            ? summary.totalNominalTukar.toIdr()
                            : '-',
                        color: Colors.indigo,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _buildMetricBox(
                        context,
                        label: 'Saya / Orang Lain',
                        value:
                            '${summary.tukarSayaMenukarCount} / ${summary.tukarOrangLainCount}',
                        color: Theme.of(context).colorScheme.onSurface,
                      ),
                    ),
                  ],
                ),
              const SizedBox(height: 14),
              _SingleTrendLineChart(
                title: 'Tren Saya Menukar',
                totalText: sayaMenukarNominal.toIdr(),
                color: Colors.indigo,
                points: sayaMenukarPoints,
                isCurrency: true,
              ),
              const SizedBox(height: 10),
              _SingleTrendLineChart(
                title: 'Tren Orang Lain Menukar',
                totalText: orangLainNominal.toIdr(),
                color: Colors.teal,
                points: orangLainPoints,
                isCurrency: true,
              ),
            ],
          ),
        ),
      ),
    );
  }

  List<_SingleTrendPoint> _buildTrendPoints<T>({
    required List<T> items,
    required DateTime rangeStart,
    required DateTime rangeEnd,
    required DateTime Function(T) waktuOf,
    required double Function(T) valueOf,
  }) {
    final isSingleDay =
        rangeStart.year == rangeEnd.year &&
        rangeStart.month == rangeEnd.month &&
        rangeStart.day == rangeEnd.day;

    if (isSingleDay) {
      final values = List<double>.filled(4, 0);
      for (final item in items) {
        final w = waktuOf(item);
        if (w.isBefore(rangeStart) || w.isAfter(rangeEnd)) continue;
        final idx = (w.hour ~/ 6).clamp(0, 3);
        values[idx] += valueOf(item);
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
        (i) => _SingleTrendPoint(
          label: labels[i],
          tooltipTitle: tooltips[i],
          value: values[i],
        ),
      );
    }

    final startDay = rangeStart.day;
    final endDay = rangeEnd.day;
    final count = (endDay - startDay + 1).clamp(1, 31);
    final values = List<double>.filled(count, 0);
    for (final item in items) {
      final w = waktuOf(item);
      if (w.isBefore(rangeStart) || w.isAfter(rangeEnd)) continue;
      final idx = (w.day - startDay).clamp(0, count - 1);
      values[idx] += valueOf(item);
    }

    final bulanNama = MonthlyDashboardSummary.bulanNames[rangeStart.month];
    return List.generate(
      count,
      (i) => _SingleTrendPoint(
        label: '${startDay + i}',
        tooltipTitle: 'Tanggal ${startDay + i} $bulanNama',
        value: values[i],
      ),
    );
  }

  Widget _buildCategoryHeader(
    BuildContext context, {
    required IconData icon,
    required Color color,
    required String title,
    required VoidCallback onTapAction,
    String? actionTooltip,
  }) {
    final colorScheme = Theme.of(context).colorScheme;
    return Tooltip(
      message: actionTooltip ?? 'Buka $title',
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTapAction,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 2),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(9),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.13),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(icon, size: 20, color: color),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    title,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      fontVariations: AppTypography.appBarHeadingFontVariations,
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(8),
                  child: Icon(
                    Icons.arrow_forward_ios_rounded,
                    size: 15,
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ),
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

  Widget _buildEmptyInlineState(BuildContext context, String text) {
    final colorScheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Text(
        text,
        style: TextStyle(fontSize: 12.5, color: colorScheme.onSurfaceVariant),
      ),
    );
  }
}

class _CompactMetricItem {
  final String label;
  final String value;
  final Color color;

  const _CompactMetricItem(this.label, this.value, this.color);
}

class _MonthWaveProgressPainter extends CustomPainter {
  const _MonthWaveProgressPainter({
    required this.progress,
    required this.backWaveColor,
    required this.frontWaveTopColor,
    required this.frontWaveBottomColor,
    required this.crestColor,
  });

  final double progress;
  final Color backWaveColor;
  final Color frontWaveTopColor;
  final Color frontWaveBottomColor;
  final Color crestColor;

  @override
  void paint(Canvas canvas, Size size) {
    final clamped = progress.clamp(0.0, 1.0);
    if (clamped <= 0 || size.width <= 0 || size.height <= 0) return;

    final fullRect = Offset.zero & size;
    final frontPaint = Paint()
      ..shader = LinearGradient(
        colors: [frontWaveTopColor, frontWaveBottomColor],
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
      ).createShader(fullRect);

    // Pada akhir bulan (100%), penuhi seluruh background kotak tanpa celah di atas
    if (clamped >= 1.0) {
      canvas.drawRect(fullRect, frontPaint);
      return;
    }

    // Gelombang naik dari bawah ke atas sesuai progres bulan
    final baseY = size.height * (1.0 - clamped);
    final edgeFactor = math.sin(clamped * math.pi).clamp(0.35, 1.0);
    final frontAmp = (size.height * 0.045).clamp(6.0, 12.0) * edgeFactor;
    final backAmp = frontAmp * 0.85;

    // 1. Gelombang belakang (fase bergeser agar tampak berlapis)
    final backPath = _buildWavePath(
      size: size,
      baseY: (baseY - frontAmp * 0.35).clamp(0.0, size.height),
      amplitude: backAmp,
      cycles: 1.5,
      phase: math.pi * 0.75,
    );
    canvas.drawPath(backPath, Paint()..color = backWaveColor);

    // 2. Gelombang depan utama dengan gradasi
    final frontPath = _buildWavePath(
      size: size,
      baseY: baseY,
      amplitude: frontAmp,
      cycles: 1.65,
      phase: 0.25,
    );
    canvas.drawPath(frontPath, frontPaint);

    // 3. Garis tepi halus pada puncak gelombang depan agar bentuk gelombang tegas
    final crestPath = _buildCrestPath(
      size: size,
      baseY: baseY,
      amplitude: frontAmp,
      cycles: 1.65,
      phase: 0.25,
    );
    canvas.drawPath(
      crestPath,
      Paint()
        ..color = crestColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4,
    );
  }

  Path _buildWavePath({
    required Size size,
    required double baseY,
    required double amplitude,
    required double cycles,
    required double phase,
  }) {
    final path = _buildCrestPath(
      size: size,
      baseY: baseY,
      amplitude: amplitude,
      cycles: cycles,
      phase: phase,
    );
    path.lineTo(size.width, size.height);
    path.lineTo(0, size.height);
    path.close();
    return path;
  }

  Path _buildCrestPath({
    required Size size,
    required double baseY,
    required double amplitude,
    required double cycles,
    required double phase,
  }) {
    final path = Path();
    const step = 4.0;
    for (double x = 0; x <= size.width; x += step) {
      final t = x / size.width;
      final y = (baseY + math.sin(t * cycles * 2 * math.pi + phase) * amplitude)
          .clamp(0.0, size.height);
      if (x == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    final endY = (baseY + math.sin(cycles * 2 * math.pi + phase) * amplitude)
        .clamp(0.0, size.height);
    path.lineTo(size.width, endY);
    return path;
  }

  @override
  bool shouldRepaint(covariant _MonthWaveProgressPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.backWaveColor != backWaveColor ||
        oldDelegate.frontWaveTopColor != frontWaveTopColor ||
        oldDelegate.frontWaveBottomColor != frontWaveBottomColor ||
        oldDelegate.crestColor != crestColor;
  }
}

class _OverdueAlertItem {
  final String title;
  final String subtitle;
  final IconData icon;
  final int daysLate;
  final WidgetBuilder destinationBuilder;

  const _OverdueAlertItem({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.daysLate,
    required this.destinationBuilder,
  });
}

class _SingleTrendPoint {
  final String label;
  final String tooltipTitle;
  final double value;

  const _SingleTrendPoint({
    required this.label,
    required this.tooltipTitle,
    required this.value,
  });
}

class _SingleTrendLineChart extends StatelessWidget {
  const _SingleTrendLineChart({
    required this.title,
    required this.totalText,
    required this.color,
    required this.points,
    required this.isCurrency,
  });

  final String title;
  final String totalText;
  final Color color;
  final List<_SingleTrendPoint> points;
  final bool isCurrency;

  String _formatAxisCurrency(double value) {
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

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    double maxVal = 0;
    for (final p in points) {
      if (p.value > maxVal) maxVal = p.value;
    }

    final spots = points.isEmpty
        ? const [FlSpot(0, 0), FlSpot(1, 0)]
        : List<FlSpot>.generate(
            points.length,
            (i) => FlSpot(i.toDouble(), points[i].value),
          );
    final lastIdx = points.length - 1;
    final showAllBottomLabels = points.length <= 7;
    final step = points.length <= 15 ? 3 : 5;
    final chartMaxY = isCurrency
        ? (maxVal > 0 ? maxVal * 1.2 : 3000.0)
        : (maxVal > 0 ? (maxVal * 1.25).clamp(2.0, double.infinity) : 3.0);
    final yInterval = isCurrency
        ? (chartMaxY / 3)
        : (maxVal > 0 ? (chartMaxY / 3).clamp(1.0, double.infinity) : 1.0);

    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    fontVariations: AppTypography.headingFontVariations,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                totalText,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: color,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          SizedBox(
            height: 185,
            child: Padding(
              padding: const EdgeInsets.only(right: 12),
              child: LineChart(
                LineChartData(
                  minX: 0,
                  maxX: lastIdx > 0 ? lastIdx.toDouble() : 1,
                  minY: 0,
                  maxY: chartMaxY,
                  lineTouchData: LineTouchData(
                    handleBuiltInTouches: true,
                    touchTooltipData: LineTouchTooltipData(
                      getTooltipColor: (_) => colorScheme.inverseSurface,
                      tooltipMargin: 8,
                      getTooltipItems: (touchedSpots) {
                        return touchedSpots.map((spot) {
                          final formatted = isCurrency
                              ? spot.y.toIdr()
                              : '${spot.y.round()} unit';
                          if (points.isEmpty) {
                            return LineTooltipItem(
                              formatted,
                              TextStyle(
                                color: colorScheme.onInverseSurface,
                                fontWeight: FontWeight.w600,
                                fontSize: 11.5,
                              ),
                            );
                          }
                          final idx = spot.x.round().clamp(0, lastIdx);
                          final p = points[idx];
                          return LineTooltipItem(
                            '${p.tooltipTitle}\n$formatted',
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
                              ((idx + 1) % step == 0 && (lastIdx - idx) >= 2);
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
                        reservedSize: isCurrency ? 42 : 34,
                        interval: yInterval,
                        getTitlesWidget: (val, meta) {
                          if (val == meta.max) {
                            return const SizedBox.shrink();
                          }
                          return SideTitleWidget(
                            meta: meta,
                            space: 6,
                            child: Text(
                              isCurrency
                                  ? _formatAxisCurrency(val)
                                  : val.round().toString(),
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
                    horizontalInterval: yInterval,
                    getDrawingHorizontalLine: (_) => FlLine(
                      color: colorScheme.outlineVariant.withValues(alpha: 0.45),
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
                        getDotPainter: (spot, _, _, _) => FlDotCirclePainter(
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
    );
  }
}
