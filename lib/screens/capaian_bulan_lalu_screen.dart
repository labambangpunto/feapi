import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../controllers/akun_controller.dart';
import '../controllers/label_controller.dart';
import '../controllers/pinjam_barang_controller.dart';
import '../controllers/titip_barang_controller.dart';
import '../controllers/transaksi_controller.dart';
import '../controllers/tukar_uang_controller.dart';
import '../controllers/utang_piutang_controller.dart';
import '../utils/app_typography.dart';
import '../utils/currency_format.dart';
import '../utils/monthly_dashboard_summary.dart';

class CapaianBulanLaluScreen extends ConsumerStatefulWidget {
  const CapaianBulanLaluScreen({super.key, this.initialPeriod});

  final MonthlyYearMonth? initialPeriod;

  @override
  ConsumerState<CapaianBulanLaluScreen> createState() =>
      _CapaianBulanLaluScreenState();
}

class _CapaianBulanLaluScreenState
    extends ConsumerState<CapaianBulanLaluScreen> {
  MonthlyYearMonth? _selectedPeriod;

  @override
  void initState() {
    super.initState();
    _selectedPeriod = widget.initialPeriod;
  }

  Future<void> _showMonthPickerDialog({
    required BuildContext context,
    required List<MonthlyYearMonth> availableMonths,
    required Map<MonthlyYearMonth, int> txCountByMonth,
    required MonthlyYearMonth activePeriod,
    required Color goldAccent,
  }) async {
    final chosen = await showDialog<MonthlyYearMonth>(
      context: context,
      builder: (dialogContext) {
        final maxDialogHeight = MediaQuery.of(dialogContext).size.height * 0.55;
        return AlertDialog(
          title: const Text(
            'Pilih Bulan',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontVariations: AppTypography.headingFontVariations,
            ),
          ),
          content: SizedBox(
            width: 320,
            child: ConstrainedBox(
              constraints: BoxConstraints(maxHeight: maxDialogHeight),
              child: ListView.separated(
                shrinkWrap: true,
                itemCount: availableMonths.length,
                separatorBuilder: (_, _) => const Divider(height: 1),
                itemBuilder: (context, index) {
                  final ym = availableMonths[index];
                  final isSelected = ym == activePeriod;
                  final count = txCountByMonth[ym] ?? 0;
                  return ListTile(
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 2,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    selected: isSelected,
                    selectedTileColor: goldAccent.withValues(alpha: 0.12),
                    leading: Icon(
                      Icons.calendar_month_rounded,
                      color: isSelected ? goldAccent : null,
                    ),
                    title: Text(
                      ym.labelLengkap,
                      style: TextStyle(
                        fontWeight: isSelected
                            ? FontWeight.bold
                            : FontWeight.w500,
                      ),
                    ),
                    subtitle: Text('$count transaksi'),
                    trailing: isSelected
                        ? Icon(Icons.check_circle_rounded, color: goldAccent)
                        : null,
                    onTap: () => Navigator.pop(dialogContext, ym),
                  );
                },
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Tutup'),
            ),
          ],
        );
      },
    );

    if (chosen != null && mounted) {
      setState(() => _selectedPeriod = chosen);
    }
  }

  IconData _badgeIcon(String badgeId) {
    switch (badgeId) {
      case 'surplus':
        return Icons.trending_up_rounded;
      case 'disiplin':
        return Icons.auto_awesome_rounded;
      case 'utang_lunas':
        return Icons.verified_rounded;
      case 'pinjam_tuntas':
        return Icons.handshake_rounded;
      case 'titip_tuntas':
        return Icons.inventory_2_rounded;
      case 'lima_kategori':
        return Icons.workspace_premium_rounded;
      default:
        return Icons.emoji_events_rounded;
    }
  }

  String _celebrationHeadline(MonthlyDashboardSummary s) {
    if (s.totalSemuaAktivitas == 0) {
      return 'Belum ada catatan pada ${s.period.labelLengkap}';
    }
    if (s.totalTargetPenyelesaian > 0 &&
        s.totalMasihBerjalan == 0 &&
        s.selisihArusKas >= 0) {
      return 'Luar biasa! Bulan yang tuntas dan sehat!';
    }
    if (s.selisihArusKas > 0 && s.jumlahTransaksi > 0) {
      return 'Hebat! Kamu menutup bulan dengan arus kas surplus.';
    }
    if (s.totalSudahSelesai > 0) {
      return 'Kerja bagus! ${s.totalSudahSelesai} catatan berhasil kamu tuntaskan.';
    }
    return 'Kamu berhasil mendokumentasikan ${s.totalSemuaAktivitas} aktivitas bulan ini!';
  }

  String _celebrationSubtitle(MonthlyDashboardSummary s) {
    if (s.totalSemuaAktivitas == 0) {
      return 'Pilih bulan lain untuk melihat kilas balik capaianmu.';
    }
    final parts = <String>[
      '${s.totalSemuaAktivitas} aktivitas tercatat di ${s.jumlahKategoriAktif} dari 5 kategori',
    ];
    if (s.totalTargetPenyelesaian > 0) {
      parts.add(
        '${s.totalSudahSelesai} dari ${s.totalTargetPenyelesaian} tanggungan telah diselesaikan',
      );
    }
    return '${parts.join(', ')}.';
  }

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

    // Kumpulkan hanya bulan yang sudah dilewati dan memiliki minimal 1 transaksi
    final txCountByMonth = <MonthlyYearMonth, int>{};
    for (final t in transaksiList) {
      final ym = MonthlyYearMonth(t.waktu.year, t.waktu.month);
      if (ym.compareTo(currentPeriod) < 0) {
        txCountByMonth[ym] = (txCountByMonth[ym] ?? 0) + 1;
      }
    }
    final availableMonths = txCountByMonth.keys.toList()
      ..sort((a, b) => b.compareTo(a));

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final colorScheme = Theme.of(context).colorScheme;
    final goldAccent = isDark ? Colors.amber.shade300 : const Color(0xFFB45309);
    final goldSurfaceStart = isDark
        ? const Color(0xFF2E2412)
        : const Color(0xFFFFF8E1);
    final goldSurfaceEnd = isDark
        ? const Color(0xFF3E2F14)
        : const Color(0xFFFFECB3);
    final emeraldAccent = isDark
        ? Colors.teal.shade300
        : const Color(0xFF047857);
    final cardSurface = Color.alphaBlend(
      Colors.amber.withValues(alpha: isDark ? 0.08 : 0.07),
      colorScheme.surfaceContainerHighest,
    );
    final capsuleSurface = Color.alphaBlend(
      Colors.amber.withValues(alpha: isDark ? 0.16 : 0.14),
      colorScheme.surfaceContainerHighest,
    );

    if (availableMonths.isEmpty) {
      return Scaffold(
        appBar: AppBar(
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Capaian Bulan Lalu',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.appBarHeadingStyle,
              ),
              Text(
                'Arsip Kilas Balik Bulanan',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: goldAccent,
                ),
              ),
            ],
          ),
        ),
        body: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.emoji_events_outlined,
                    size: 56,
                    color: goldAccent.withValues(alpha: 0.7),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Belum ada capaian bulan lalu',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                      fontVariations: AppTypography.headingFontVariations,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Hanya bulan yang sudah dilewati dan memiliki catatan transaksi yang ditampilkan di sini.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 13,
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

    final effectivePeriod =
        (_selectedPeriod != null && availableMonths.contains(_selectedPeriod))
        ? _selectedPeriod!
        : availableMonths.first;

    final summary = MonthlyDashboardSummary.fromData(
      period: effectivePeriod,
      referenceNow: now,
      transaksiList: transaksiList,
      akunList: akunList,
      labelList: labelList,
      utangList: utangList,
      pinjamList: pinjamList,
      titipList: titipList,
      tukarList: tukarList,
    );

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Capaian Bulan Lalu',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.appBarHeadingStyle,
            ),
            Text(
              'Arsip Kilas Balik Bulanan',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: goldAccent,
              ),
            ),
          ],
        ),
      ),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final isWide = constraints.maxWidth >= 840;
            final categoryCards = [
              _buildTransaksiMilestoneCard(
                context,
                summary: summary,
                cardSurface: cardSurface,
                goldAccent: goldAccent,
                emeraldAccent: emeraldAccent,
              ),
              _buildUtangMilestoneCard(
                context,
                summary: summary,
                cardSurface: cardSurface,
                goldAccent: goldAccent,
                emeraldAccent: emeraldAccent,
              ),
              _buildPinjamMilestoneCard(
                context,
                summary: summary,
                cardSurface: cardSurface,
                goldAccent: goldAccent,
                emeraldAccent: emeraldAccent,
              ),
              _buildTitipMilestoneCard(
                context,
                summary: summary,
                cardSurface: cardSurface,
                goldAccent: goldAccent,
                emeraldAccent: emeraldAccent,
              ),
              _buildTukarMilestoneCard(
                context,
                summary: summary,
                cardSurface: cardSurface,
                goldAccent: goldAccent,
                emeraldAccent: emeraldAccent,
              ),
            ];

            return ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
              children: [
                Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 1100),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Kapsul Pemilih Bulan (klik untuk membuka dialog pilih bulan bertransaksi)
                        Align(
                          alignment: Alignment.center,
                          child: Material(
                            key: const ValueKey(
                              'capaian_month_selector_capsule',
                            ),
                            color: capsuleSurface,
                            shape: const StadiumBorder(),
                            child: InkWell(
                              customBorder: const StadiumBorder(),
                              onTap: () => _showMonthPickerDialog(
                                context: context,
                                availableMonths: availableMonths,
                                txCountByMonth: txCountByMonth,
                                activePeriod: effectivePeriod,
                                goldAccent: goldAccent,
                              ),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 18,
                                  vertical: 10,
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.calendar_month_rounded,
                                      size: 18,
                                      color: goldAccent,
                                    ),
                                    const SizedBox(width: 8),
                                    Flexible(
                                      child: Text(
                                        effectivePeriod.labelLengkap,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.bold,
                                          fontVariations: AppTypography
                                              .headingFontVariations,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    Icon(
                                      Icons.keyboard_arrow_down_rounded,
                                      size: 20,
                                      color: goldAccent,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),

                        // Kartu Hero Capaian (bernuansa emas/selebrasi, berbeda dari Home)
                        Container(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [goldSurfaceStart, goldSurfaceEnd],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          padding: const EdgeInsets.all(20),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(10),
                                    decoration: BoxDecoration(
                                      color: goldAccent.withValues(alpha: 0.16),
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                    child: Icon(
                                      Icons.emoji_events_rounded,
                                      color: goldAccent,
                                      size: 28,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 10,
                                            vertical: 3,
                                        ),
                                        decoration: BoxDecoration(
                                          color: goldAccent.withValues(
                                            alpha: 0.14,
                                          ),
                                          borderRadius: BorderRadius.circular(
                                            999,
                                          ),
                                        ),
                                        child: Text(
                                          'KILAS BALIK • ${effectivePeriod.labelLengkap.toUpperCase()}',
                                          style: TextStyle(
                                            fontSize: 10.5,
                                            fontWeight: FontWeight.bold,
                                            letterSpacing: 0.5,
                                            color: goldAccent,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                      Text(
                                        _celebrationHeadline(summary),
                                        style: const TextStyle(
                                          fontSize: 18,
                                          fontWeight: FontWeight.bold,
                                          fontVariations: AppTypography
                                              .headingFontVariations,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Text(
                              _celebrationSubtitle(summary),
                              style: TextStyle(
                                fontSize: 13,
                                color: colorScheme.onSurfaceVariant,
                              ),
                            ),
                            const SizedBox(height: 16),
                            Row(
                              children: [
                                Expanded(
                                  child: _buildHeroStat(
                                    context,
                                    label: 'Aktivitas',
                                    value: '${summary.totalSemuaAktivitas}',
                                    accent: goldAccent,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: _buildHeroStat(
                                    context,
                                    label: 'Kategori',
                                    value: '${summary.jumlahKategoriAktif}/5',
                                    accent: goldAccent,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: _buildHeroStat(
                                    context,
                                    label: 'Tuntas',
                                    value: summary.totalTargetPenyelesaian == 0
                                        ? '-'
                                        : '${(summary.rasioPenyelesaian * 100).round()}%',
                                    accent: emeraldAccent,
                                  ),
                                ),
                              ],
                            ),
                            if (summary.achievements.isNotEmpty) ...[
                              const SizedBox(height: 16),
                              Text(
                                'Lencana Capaian Diraih',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  color: goldAccent,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: summary.achievements.map((badge) {
                                  return Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 6,
                                    ),
                                    decoration: BoxDecoration(
                                      color: colorScheme.surface.withValues(
                                        alpha: isDark ? 0.65 : 0.88,
                                      ),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          _badgeIcon(badge.id),
                                          size: 16,
                                          color: goldAccent,
                                        ),
                                        const SizedBox(width: 6),
                                        Flexible(
                                          child: Text(
                                            badge.title,
                                            style: const TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  );
                                }).toList(),
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),

                      // Judul Rekap 5 Kategori
                      Row(
                        children: [
                          Icon(
                            Icons.checklist_rounded,
                            size: 20,
                            color: goldAccent,
                          ),
                          const SizedBox(width: 8),
                          const Expanded(
                            child: Text(
                              'Rekap 5 Kategori di Bulan Ini',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                fontVariations:
                                    AppTypography.headingFontVariations,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),

                      if (isWide)
                        Column(
                          children: [
                            categoryCards[0],
                            const SizedBox(height: 12),
                            IntrinsicHeight(
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Expanded(child: categoryCards[1]),
                                  const SizedBox(width: 12),
                                  Expanded(child: categoryCards[2]),
                                ],
                              ),
                            ),
                            const SizedBox(height: 12),
                            IntrinsicHeight(
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Expanded(child: categoryCards[3]),
                                  const SizedBox(width: 12),
                                  Expanded(child: categoryCards[4]),
                                ],
                              ),
                            ),
                          ],
                        )
                      else
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            for (int i = 0; i < categoryCards.length; i++) ...[
                              if (i > 0) const SizedBox(height: 12),
                              categoryCards[i],
                            ],
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildHeroStat(
    BuildContext context, {
    required String label,
    required String value,
    required Color accent,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final colorScheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      decoration: BoxDecoration(
        color: colorScheme.surface.withValues(alpha: isDark ? 0.5 : 0.8),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: accent,
              ),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 11, color: colorScheme.onSurfaceVariant),
          ),
        ],
      ),
    );
  }

  Widget _buildMilestoneShell(
    BuildContext context, {
    required IconData icon,
    required Color iconColor,
    required String title,
    required String statusText,
    required Color statusColor,
    required Color cardSurface,
    required String summaryNote,
    required List<Widget> metricRows,
  }) {
    final colorScheme = Theme.of(context).colorScheme;
    return Card.filled(
      margin: EdgeInsets.zero,
      color: cardSurface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: iconColor.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(icon, size: 18, color: iconColor),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    title,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      fontVariations: AppTypography.headingFontVariations,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    statusText,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: statusColor,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ...metricRows,
            const SizedBox(height: 10),
            Text(
              summaryNote,
              style: TextStyle(
                fontSize: 12.5,
                color: colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMetricPair(
    BuildContext context, {
    required String leftLabel,
    required String leftValue,
    required Color leftColor,
    required String rightLabel,
    required String rightValue,
    required Color rightColor,
  }) {
    final secondaryColor = Theme.of(context).colorScheme.onSurfaceVariant;
    Widget buildSide(String label, String val, Color color) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 11, color: secondaryColor),
          ),
          const SizedBox(height: 2),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              val,
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
          ),
        ],
      );
    }

    return Row(
      children: [
        Expanded(child: buildSide(leftLabel, leftValue, leftColor)),
        const SizedBox(width: 12),
        Expanded(child: buildSide(rightLabel, rightValue, rightColor)),
      ],
    );
  }

  Widget _buildTransaksiMilestoneCard(
    BuildContext context, {
    required MonthlyDashboardSummary summary,
    required Color cardSurface,
    required Color goldAccent,
    required Color emeraldAccent,
  }) {
    final isSurplus = summary.selisihArusKas >= 0;
    final statusText = summary.jumlahTransaksi == 0
        ? 'Kosong'
        : (isSurplus ? 'Surplus' : 'Defisit');
    final statusColor = summary.jumlahTransaksi == 0
        ? Colors.grey
        : (isSurplus ? emeraldAccent : Colors.red);

    String note;
    if (summary.jumlahTransaksi == 0) {
      note = 'Tidak ada transaksi yang tercatat di bulan ini.';
    } else {
      final selisihText = summary.selisihArusKas.abs().toIdr();
      final topLabelPart = summary.topLabelPengeluaranNama != null
          ? ' Pengeluaran terbesar ada di "${summary.topLabelPengeluaranNama}" (${summary.topLabelPengeluaranNominal.toIdr()}).'
          : '';
      note =
          '${summary.jumlahTransaksi} transaksi tercatat selama ${summary.hariAktifTransaksi} hari aktif dengan ${isSurplus ? 'surplus' : 'defisit'} $selisihText.$topLabelPart';
    }

    return _buildMilestoneShell(
      context,
      icon: Icons.receipt_long_rounded,
      iconColor: emeraldAccent,
      title: 'Transaksi',
      statusText: statusText,
      statusColor: statusColor,
      cardSurface: cardSurface,
      summaryNote: note,
      metricRows: [
        _buildMetricPair(
          context,
          leftLabel: 'Total Pemasukan',
          leftValue: summary.totalPemasukan.toIdr(),
          leftColor: Colors.green,
          rightLabel: 'Total Pengeluaran',
          rightValue: summary.totalPengeluaran.toIdr(),
          rightColor: Colors.red,
        ),
        const SizedBox(height: 8),
        _buildMetricPair(
          context,
          leftLabel: 'Selisih Arus Kas',
          leftValue:
              '${summary.selisihArusKas >= 0 ? '+' : '-'}${summary.selisihArusKas.abs().toIdr()}',
          leftColor: isSurplus ? emeraldAccent : Colors.red,
          rightLabel: 'Transfer Antarakun',
          rightValue: summary.totalTransfer > 0
              ? summary.totalTransfer.toIdr()
              : '-',
          rightColor: Colors.blue,
        ),
      ],
    );
  }

  Widget _buildUtangMilestoneCard(
    BuildContext context, {
    required MonthlyDashboardSummary summary,
    required Color cardSurface,
    required Color goldAccent,
    required Color emeraldAccent,
  }) {
    final allDone =
        summary.totalUtangPiutangCount > 0 &&
        summary.utangPiutangBelumLunasCount == 0;
    final statusText = summary.totalUtangPiutangCount == 0
        ? 'Kosong'
        : (allDone
              ? 'Tuntas'
              : '${summary.utangPiutangLunasCount}/${summary.totalUtangPiutangCount} Lunas');
    final statusColor = summary.totalUtangPiutangCount == 0
        ? Colors.grey
        : (allDone ? emeraldAccent : goldAccent);

    final note = summary.totalUtangPiutangCount == 0
        ? 'Tidak ada catatan utang atau piutang di bulan ini.'
        : allDone
        ? 'Semua ${summary.totalUtangPiutangCount} catatan utang & piutang bulan ini sudah dilunasi.'
        : '${summary.utangPiutangLunasCount} catatan lunas dan ${summary.utangPiutangBelumLunasCount} masih belum lunas.';

    return _buildMilestoneShell(
      context,
      icon: Icons.account_balance_wallet_rounded,
      iconColor: Colors.orange,
      title: 'Utang & Piutang',
      statusText: statusText,
      statusColor: statusColor,
      cardSurface: cardSurface,
      summaryNote: note,
      metricRows: [
        _buildMetricPair(
          context,
          leftLabel: 'Total Utang (${summary.jumlahUtang})',
          leftValue: summary.totalUtang.toIdr(),
          leftColor: Colors.orange,
          rightLabel: 'Total Piutang (${summary.jumlahPiutang})',
          rightValue: summary.totalPiutang.toIdr(),
          rightColor: Colors.blue,
        ),
      ],
    );
  }

  Widget _buildPinjamMilestoneCard(
    BuildContext context, {
    required MonthlyDashboardSummary summary,
    required Color cardSurface,
    required Color goldAccent,
    required Color emeraldAccent,
  }) {
    final allDone =
        summary.totalPinjamCount > 0 && summary.pinjamAktifCount == 0;
    final statusText = summary.totalPinjamCount == 0
        ? 'Kosong'
        : (allDone
              ? 'Tuntas'
              : '${summary.pinjamKembaliCount}/${summary.totalPinjamCount} Kembali');
    final statusColor = summary.totalPinjamCount == 0
        ? Colors.grey
        : (allDone ? emeraldAccent : goldAccent);

    final note = summary.totalPinjamCount == 0
        ? 'Tidak ada aktivitas pinjam barang di bulan ini.'
        : allDone
        ? 'Seluruh ${summary.totalPinjamCount} peminjaman (${summary.totalPinjamUnit} unit) sudah dikembalikan.'
        : '${summary.pinjamKembaliCount} sudah kembali, ${summary.pinjamAktifCount} masih dalam status dipinjam.';

    return _buildMilestoneShell(
      context,
      icon: Icons.handshake_rounded,
      iconColor: Colors.deepOrange,
      title: 'Pinjam Barang',
      statusText: statusText,
      statusColor: statusColor,
      cardSurface: cardSurface,
      summaryNote: note,
      metricRows: [
        _buildMetricPair(
          context,
          leftLabel: 'Meminjamkan / Dipinjamkan',
          leftValue:
              '${summary.pinjamMeminjamkanCount} / ${summary.pinjamDipinjamkanCount}',
          leftColor: Theme.of(context).colorScheme.onSurface,
          rightLabel: 'Total Unit Barang',
          rightValue: '${summary.totalPinjamUnit} barang',
          rightColor: Colors.deepOrange,
        ),
      ],
    );
  }

  Widget _buildTitipMilestoneCard(
    BuildContext context, {
    required MonthlyDashboardSummary summary,
    required Color cardSurface,
    required Color goldAccent,
    required Color emeraldAccent,
  }) {
    final allDone = summary.totalTitipCount > 0 && summary.titipAktifCount == 0;
    final statusText = summary.totalTitipCount == 0
        ? 'Kosong'
        : (allDone
              ? 'Tuntas'
              : '${summary.titipSelesaiCount}/${summary.totalTitipCount} Selesai');
    final statusColor = summary.totalTitipCount == 0
        ? Colors.grey
        : (allDone ? emeraldAccent : goldAccent);

    final note = summary.totalTitipCount == 0
        ? 'Tidak ada catatan titip barang di bulan ini.'
        : allDone
        ? 'Seluruh ${summary.totalTitipCount} titipan barang bulan ini selesai ditangani.'
        : '${summary.titipSelesaiCount} titipan selesai dan ${summary.titipAktifCount} masih berjalan.';

    return _buildMilestoneShell(
      context,
      icon: Icons.inventory_2_rounded,
      iconColor: Colors.teal,
      title: 'Titip Barang',
      statusText: statusText,
      statusColor: statusColor,
      cardSurface: cardSurface,
      summaryNote: note,
      metricRows: [
        _buildMetricPair(
          context,
          leftLabel: 'Titip Beli / Titip Letak',
          leftValue: '${summary.titipBeliCount} / ${summary.titipLetakCount}',
          leftColor: Theme.of(context).colorScheme.onSurface,
          rightLabel: 'Nilai Titip Beli',
          rightValue: summary.totalNominalTitipBeli > 0
              ? summary.totalNominalTitipBeli.toIdr()
              : '-',
          rightColor: Colors.teal,
        ),
      ],
    );
  }

  Widget _buildTukarMilestoneCard(
    BuildContext context, {
    required MonthlyDashboardSummary summary,
    required Color cardSurface,
    required Color goldAccent,
    required Color emeraldAccent,
  }) {
    final statusText = summary.totalTukarCount == 0
        ? 'Kosong'
        : '${summary.totalTukarCount} Penukaran';
    final statusColor = summary.totalTukarCount == 0
        ? Colors.grey
        : goldAccent;

    final note = summary.totalTukarCount == 0
        ? 'Tidak ada aktivitas tukar uang di bulan ini.'
        : 'Tercatat ${summary.totalTukarCount} penukaran uang senilai ${summary.totalNominalTukar.toIdr()} di bulan ini.';

    return _buildMilestoneShell(
      context,
      icon: Icons.currency_exchange_rounded,
      iconColor: Colors.indigo,
      title: 'Tukar Uang',
      statusText: statusText,
      statusColor: statusColor,
      cardSurface: cardSurface,
      summaryNote: note,
      metricRows: [
        _buildMetricPair(
          context,
          leftLabel: 'Total Nominal',
          leftValue: summary.totalNominalTukar > 0
              ? summary.totalNominalTukar.toIdr()
              : '-',
          leftColor: Colors.indigo,
          rightLabel: 'Saya / Orang Lain',
          rightValue:
              '${summary.tukarSayaMenukarCount} / ${summary.tukarOrangLainCount}',
          rightColor: Theme.of(context).colorScheme.onSurface,
        ),
      ],
    );
  }
}
