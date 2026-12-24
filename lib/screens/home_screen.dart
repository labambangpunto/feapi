import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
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
  bool _showAllOverdue = false;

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
            final isWide = constraints.maxWidth >= 840;

            final transaksiCard = _buildTransaksiAnalysisCard(
              context,
              summary,
              todaySummary: todaySummary,
              scopeLabel: scopeLabel,
            );
            final utangCard = _buildUtangAnalysisCard(
              context,
              summary,
              scopeLabel: scopeLabel,
            );
            final pinjamCard = _buildPinjamAnalysisCard(
              context,
              summary,
              scopeLabel: scopeLabel,
            );
            final titipCard = _buildTitipAnalysisCard(
              context,
              summary,
              scopeLabel: scopeLabel,
            );
            final tukarCard = _buildTukarAnalysisCard(
              context,
              summary,
              scopeLabel: scopeLabel,
            );

            return SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(0, 15, 0, 16),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1120),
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
                          child: _buildOverdueAlertBanner(
                            context,
                            overdueItems,
                          ),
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
                ),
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
    final visibleItems = _showAllOverdue ? items : items.take(3).toList();
    final hasMore = items.length > 3;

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
          for (int i = 0; i < visibleItems.length; i++) ...[
            if (i > 0) const SizedBox(height: 4),
            Material(
              color: colorScheme.surface.withValues(alpha: isDark ? 0.45 : 0.72),
              borderRadius: BorderRadius.circular(10),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: visibleItems[i].destinationBuilder,
                    ),
                  );
                },
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 7,
                  ),
                  child: Row(
                    children: [
                      Icon(
                        visibleItems[i].icon,
                        size: 16,
                        color: Colors.red.shade600,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              visibleItems[i].title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            Text(
                              visibleItems[i].subtitle,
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
            ),
          ],
          if (hasMore) ...[
            const SizedBox(height: 4),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                style: TextButton.styleFrom(
                  foregroundColor: Colors.red,
                  visualDensity: VisualDensity.compact,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 2,
                  ),
                ),
                onPressed: () {
                  setState(() => _showAllOverdue = !_showAllOverdue);
                },
                child: Text(
                  _showAllOverdue
                      ? 'Sembunyikan'
                      : 'Lihat semua (${items.length})',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildTransaksiAnalysisCard(
    BuildContext context,
    MonthlyDashboardSummary summary, {
    required MonthlyDashboardSummary todaySummary,
    required String scopeLabel,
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
            const SizedBox(height: 24),
            _CashflowLineChart(
              heading: summary.chartHeading,
              buckets: summary.cashflowBuckets,
              emptyMessage:
                  'Belum ada arus kas pada ${scopeLabel.toLowerCase()}',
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
  }) {
    final total = summary.totalUtangPiutangCount;
    final colorScheme = Theme.of(context).colorScheme;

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
                  MaterialPageRoute(builder: (_) => const AnalisaUtangScreen()),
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
              if (summary.utangPiutangTerlambatCount > 0) ...[
                const SizedBox(height: 8),
                Text(
                  '${summary.utangPiutangTerlambatCount} catatan melewati tenggat waktu',
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: Colors.red,
                  ),
                ),
              ],
            ],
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
  }) {
    final total = summary.totalPinjamCount;
    final colorScheme = Theme.of(context).colorScheme;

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
  }) {
    final total = summary.totalTitipCount;
    final colorScheme = Theme.of(context).colorScheme;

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
                  MaterialPageRoute(builder: (_) => const AnalisaTitipScreen()),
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
  }) {
    final total = summary.totalTukarCount;
    final colorScheme = Theme.of(context).colorScheme;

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
                  MaterialPageRoute(builder: (_) => const AnalisaTukarScreen()),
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
          ],
        ),
      ),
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
                      fontSize: 15.5,
                      fontWeight: FontWeight.bold,
                      fontVariations: AppTypography.headingFontVariations,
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

class _CashflowLineChart extends StatelessWidget {
  const _CashflowLineChart({
    required this.heading,
    required this.buckets,
    required this.emptyMessage,
  });

  final String heading;
  final List<CashflowChartBucket> buckets;
  final String emptyMessage;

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

  LineChartBarData _buildLineBar({
    required List<FlSpot> spots,
    required Color color,
  }) {
    return LineChartBarData(
      isCurved: true,
      preventCurveOverShooting: true,
      color: color,
      barWidth: 4,
      isStrokeCapRound: true,
      dotData: const FlDotData(show: false),
      belowBarData: BarAreaData(show: false),
      spots: spots,
    );
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    double maxY = 0;
    for (final b in buckets) {
      if (b.pemasukan > maxY) maxY = b.pemasukan;
      if (b.pengeluaran > maxY) maxY = b.pengeluaran;
      if (b.transfer > maxY) maxY = b.transfer;
    }

    if (maxY == 0 || buckets.isEmpty) {
      return Container(
        height: 96,
        alignment: Alignment.center,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.35),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Text(
          emptyMessage,
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 12, color: colorScheme.onSurfaceVariant),
        ),
      );
    }

    final chartMaxY = maxY * 1.2;
    final intervalY = chartMaxY / 3;
    final maxX = (buckets.length - 1).toDouble();

    final masukSpots = <FlSpot>[];
    final keluarSpots = <FlSpot>[];
    final transferSpots = <FlSpot>[];
    for (int i = 0; i < buckets.length; i++) {
      final x = i.toDouble();
      masukSpots.add(FlSpot(x, buckets[i].pemasukan));
      keluarSpots.add(FlSpot(x, buckets[i].pengeluaran));
      transferSpots.add(FlSpot(x, buckets[i].transfer));
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 10,
          runSpacing: 6,
          children: [
            Text(
              heading,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: colorScheme.onSurfaceVariant,
              ),
            ),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _buildLegendDot(Colors.green, 'Masuk'),
                const SizedBox(width: 10),
                _buildLegendDot(Colors.red, 'Keluar'),
                const SizedBox(width: 10),
                _buildLegendDot(Colors.blue, 'Transfer'),
              ],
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
                maxX: maxX > 0 ? maxX : 1,
                minY: 0,
                maxY: chartMaxY,
                lineTouchData: LineTouchData(
                  handleBuiltInTouches: true,
                  touchTooltipData: LineTouchTooltipData(
                    getTooltipColor: (_) => colorScheme.inverseSurface,
                    tooltipMargin: 8,
                    getTooltipItems: (touchedSpots) {
                      return touchedSpots.asMap().entries.map((entry) {
                        final idx = entry.key;
                        final spot = entry.value;
                        final bucketIdx = spot.x.round().clamp(
                          0,
                          buckets.length - 1,
                        );
                        final title = buckets[bucketIdx].tooltipTitle;
                        final (label, color) = switch (spot.barIndex) {
                          0 => ('Masuk', Colors.green.shade300),
                          1 => ('Keluar', Colors.red.shade300),
                          _ => ('Transfer', Colors.blue.shade300),
                        };
                        return LineTooltipItem(
                          idx == 0
                              ? '$title\n$label: ${spot.y.toIdr()}'
                              : '$label: ${spot.y.toIdr()}',
                          TextStyle(
                            color: idx == 0
                                ? colorScheme.onInverseSurface
                                : color,
                            fontWeight: FontWeight.w600,
                            fontSize: 11,
                          ),
                        );
                      }).toList();
                    },
                  ),
                ),
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: false,
                  horizontalInterval: intervalY,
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
                            idx >= buckets.length) {
                          return const SizedBox.shrink();
                        }
                        return SideTitleWidget(
                          meta: meta,
                          space: 8,
                          child: Text(
                            buckets[idx].label,
                            style: const TextStyle(
                              fontSize: 11,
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
                      interval: intervalY,
                      getTitlesWidget: (val, meta) {
                        if (val == meta.max) return const SizedBox.shrink();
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
                  _buildLineBar(spots: masukSpots, color: Colors.green),
                  _buildLineBar(spots: keluarSpots, color: Colors.red),
                  _buildLineBar(spots: transferSpots, color: Colors.blue),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildLegendDot(Color color, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 4),
        Text(label, style: const TextStyle(fontSize: 11)),
      ],
    );
  }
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
