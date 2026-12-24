import '../models/akun_model.dart';
import '../models/label_model.dart';
import '../models/pinjam_barang_model.dart';
import '../models/titip_barang_model.dart';
import '../models/transaksi_model.dart';
import '../models/tukar_uang_model.dart';
import '../models/utang_piutang_model.dart';

enum HomeTimeScope { hariIni, mingguIni, bulanIni }

class MonthlyYearMonth implements Comparable<MonthlyYearMonth> {
  final int year;
  final int month;

  const MonthlyYearMonth(this.year, this.month);

  MonthlyYearMonth previousMonth() {
    if (month == 1) return MonthlyYearMonth(year - 1, 12);
    return MonthlyYearMonth(year, month - 1);
  }

  MonthlyYearMonth nextMonth() {
    if (month == 12) return MonthlyYearMonth(year + 1, 1);
    return MonthlyYearMonth(year, month + 1);
  }

  int get daysInMonth => DateTime(year, month + 1, 0).day;

  String get namaBulan => MonthlyDashboardSummary.bulanNames[month];

  String get labelLengkap => '$namaBulan $year';

  @override
  int compareTo(MonthlyYearMonth other) {
    if (year != other.year) return year.compareTo(other.year);
    return month.compareTo(other.month);
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is MonthlyYearMonth && year == other.year && month == other.month;

  @override
  int get hashCode => Object.hash(year, month);
}

class MonthlyAchievementBadge {
  final String id;
  final String title;
  final String subtitle;

  const MonthlyAchievementBadge({
    required this.id,
    required this.title,
    required this.subtitle,
  });
}

class CashflowChartBucket {
  final String label;
  final String tooltipTitle;
  final double pemasukan;
  final double pengeluaran;
  final double transfer;

  const CashflowChartBucket({
    required this.label,
    required this.tooltipTitle,
    required this.pemasukan,
    required this.pengeluaran,
    this.transfer = 0,
  });
}

class AkunPeriodSummary {
  final String id;
  final String nama;
  final int jumlahTransaksi;
  final double pemasukan;
  final double pengeluaran;
  final double transferKeluar;
  final double transferMasuk;

  const AkunPeriodSummary({
    required this.id,
    required this.nama,
    required this.jumlahTransaksi,
    required this.pemasukan,
    required this.pengeluaran,
    required this.transferKeluar,
    required this.transferMasuk,
  });

  double get totalPerputaran =>
      pemasukan + pengeluaran + transferKeluar + transferMasuk;
}

class LabelPeriodSummary {
  final String id;
  final String nama;
  final TipeLabel tipe;
  final int jumlahTransaksi;
  final double pemasukan;
  final double pengeluaran;

  const LabelPeriodSummary({
    required this.id,
    required this.nama,
    required this.tipe,
    required this.jumlahTransaksi,
    required this.pemasukan,
    required this.pengeluaran,
  });

  double get totalPerputaran => pemasukan + pengeluaran;
}

class _MutableAkunSummary {
  final String id;
  final String nama;
  int jumlahTransaksi = 0;
  double pemasukan = 0;
  double pengeluaran = 0;
  double transferKeluar = 0;
  double transferMasuk = 0;

  _MutableAkunSummary(this.id, this.nama);

  AkunPeriodSummary toSummary() => AkunPeriodSummary(
    id: id,
    nama: nama,
    jumlahTransaksi: jumlahTransaksi,
    pemasukan: pemasukan,
    pengeluaran: pengeluaran,
    transferKeluar: transferKeluar,
    transferMasuk: transferMasuk,
  );
}

class _MutableLabelSummary {
  final String id;
  final String nama;
  final TipeLabel tipe;
  int jumlahTransaksi = 0;
  double pemasukan = 0;
  double pengeluaran = 0;

  _MutableLabelSummary(this.id, this.nama, this.tipe);

  LabelPeriodSummary toSummary() => LabelPeriodSummary(
    id: id,
    nama: nama,
    tipe: tipe,
    jumlahTransaksi: jumlahTransaksi,
    pemasukan: pemasukan,
    pengeluaran: pengeluaran,
  );
}

class MonthlyDashboardSummary {
  static const List<String> bulanNames = [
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

  static const List<String> hariNames = [
    '',
    'Senin',
    'Selasa',
    'Rabu',
    'Kamis',
    'Jumat',
    'Sabtu',
    'Minggu',
  ];

  static const List<String> hariShortNames = [
    '',
    'Sen',
    'Sel',
    'Rab',
    'Kam',
    'Jum',
    'Sab',
    'Min',
  ];

  final MonthlyYearMonth period;
  final String chartHeading;

  // 1. Transaksi
  final int jumlahTransaksi;
  final int jumlahPemasukan;
  final int jumlahPengeluaran;
  final int jumlahTransfer;
  final double totalPemasukan;
  final double totalPengeluaran;
  final double totalTransfer;
  final int hariAktifTransaksi;
  final String? topLabelPengeluaranNama;
  final double topLabelPengeluaranNominal;
  final String? topAkunAktifNama;
  final double topAkunAktifNominal;
  final List<CashflowChartBucket> cashflowBuckets;
  final List<AkunPeriodSummary> akunSummaries;
  final List<LabelPeriodSummary> labelSummaries;

  // 2. Utang & Piutang
  final int jumlahUtang;
  final int jumlahPiutang;
  final double totalUtang;
  final double totalPiutang;
  final double sisaUtangBelumLunas;
  final double sisaPiutangBelumLunas;
  final int utangPiutangLunasCount;
  final int utangPiutangBelumLunasCount;
  final int utangPiutangTerlambatCount;

  // 3. Pinjam Barang
  final int totalPinjamCount;
  final int totalPinjamUnit;
  final int pinjamMeminjamkanCount;
  final int pinjamDipinjamkanCount;
  final int pinjamKembaliCount;
  final int pinjamAktifCount;
  final int pinjamTerlambatCount;

  // 4. Titip Barang
  final int totalTitipCount;
  final int totalTitipUnit;
  final int titipBeliCount;
  final int titipLetakCount;
  final double totalNominalTitipBeli;
  final int titipSelesaiCount;
  final int titipAktifCount;
  final int titipTerlambatCount;

  // 5. Tukar Uang
  final int totalTukarCount;
  final double totalNominalTukar;
  final int tukarSayaMenukarCount;
  final int tukarOrangLainCount;

  // Agregat
  final List<MonthlyAchievementBadge> achievements;

  const MonthlyDashboardSummary({
    required this.period,
    required this.chartHeading,
    required this.jumlahTransaksi,
    required this.jumlahPemasukan,
    required this.jumlahPengeluaran,
    required this.jumlahTransfer,
    required this.totalPemasukan,
    required this.totalPengeluaran,
    required this.totalTransfer,
    required this.hariAktifTransaksi,
    required this.topLabelPengeluaranNama,
    required this.topLabelPengeluaranNominal,
    required this.topAkunAktifNama,
    required this.topAkunAktifNominal,
    required this.cashflowBuckets,
    required this.akunSummaries,
    required this.labelSummaries,
    required this.jumlahUtang,
    required this.jumlahPiutang,
    required this.totalUtang,
    required this.totalPiutang,
    required this.sisaUtangBelumLunas,
    required this.sisaPiutangBelumLunas,
    required this.utangPiutangLunasCount,
    required this.utangPiutangBelumLunasCount,
    required this.utangPiutangTerlambatCount,
    required this.totalPinjamCount,
    required this.totalPinjamUnit,
    required this.pinjamMeminjamkanCount,
    required this.pinjamDipinjamkanCount,
    required this.pinjamKembaliCount,
    required this.pinjamAktifCount,
    required this.pinjamTerlambatCount,
    required this.totalTitipCount,
    required this.totalTitipUnit,
    required this.titipBeliCount,
    required this.titipLetakCount,
    required this.totalNominalTitipBeli,
    required this.titipSelesaiCount,
    required this.titipAktifCount,
    required this.titipTerlambatCount,
    required this.totalTukarCount,
    required this.totalNominalTukar,
    required this.tukarSayaMenukarCount,
    required this.tukarOrangLainCount,
    required this.achievements,
  });

  double get selisihArusKas => totalPemasukan - totalPengeluaran;

  List<LabelPeriodSummary> get labelPengeluaranSummaries =>
      labelSummaries.where((l) => l.tipe == TipeLabel.pengeluaran).toList();

  List<LabelPeriodSummary> get labelPemasukanSummaries =>
      labelSummaries.where((l) => l.tipe == TipeLabel.pemasukan).toList();

  int get totalUtangPiutangCount => jumlahUtang + jumlahPiutang;

  int get totalSemuaAktivitas =>
      jumlahTransaksi +
      totalUtangPiutangCount +
      totalPinjamCount +
      totalTitipCount +
      totalTukarCount;

  int get jumlahKategoriAktif {
    int count = 0;
    if (jumlahTransaksi > 0) count++;
    if (totalUtangPiutangCount > 0) count++;
    if (totalPinjamCount > 0) count++;
    if (totalTitipCount > 0) count++;
    if (totalTukarCount > 0) count++;
    return count;
  }

  int get totalTargetPenyelesaian =>
      totalUtangPiutangCount + totalPinjamCount + totalTitipCount;

  int get totalSudahSelesai =>
      utangPiutangLunasCount + pinjamKembaliCount + titipSelesaiCount;

  int get totalMasihBerjalan =>
      utangPiutangBelumLunasCount + pinjamAktifCount + titipAktifCount;

  int get totalTerlambat =>
      utangPiutangTerlambatCount + pinjamTerlambatCount + titipTerlambatCount;

  double get rasioPenyelesaian => totalTargetPenyelesaian == 0
      ? 0.0
      : totalSudahSelesai / totalTargetPenyelesaian;

  static String greetingForHour(int hour) {
    if (hour >= 4 && hour < 11) return 'Selamat Pagi';
    if (hour >= 11 && hour < 15) return 'Selamat Siang';
    if (hour >= 15 && hour < 18) return 'Selamat Sore';
    return 'Selamat Malam';
  }

  static String formatTanggalLengkap(DateTime dt) {
    return '${hariNames[dt.weekday]}, ${dt.day} ${bulanNames[dt.month]} ${dt.year}';
  }

  static String scopeTitle(HomeTimeScope scope) {
    switch (scope) {
      case HomeTimeScope.hariIni:
        return 'Hari Ini';
      case HomeTimeScope.mingguIni:
        return 'Minggu Ini';
      case HomeTimeScope.bulanIni:
        return 'Bulan Ini';
    }
  }

  static String describeScopeRange(HomeTimeScope scope, DateTime now) {
    final today = DateTime(now.year, now.month, now.day);
    switch (scope) {
      case HomeTimeScope.hariIni:
        return formatTanggalLengkap(today);
      case HomeTimeScope.mingguIni:
        // Pekan kalender: Minggu (hari pertama) s/d Sabtu (hari terakhir)
        final startOfWeek = today.subtract(Duration(days: today.weekday % 7));
        if (startOfWeek.month == today.month &&
            startOfWeek.year == today.year) {
          if (startOfWeek.day == today.day) {
            return 'Minggu, ${today.day} ${bulanNames[today.month]} ${today.year}';
          }
          return '${startOfWeek.day} – ${today.day} ${bulanNames[today.month]} ${today.year}';
        }
        final startShort = bulanNames[startOfWeek.month].substring(0, 3);
        final endShort = bulanNames[today.month].substring(0, 3);
        return '${startOfWeek.day} $startShort – ${today.day} $endShort ${today.year}';
      case HomeTimeScope.bulanIni:
        if (today.day == 1) {
          return '1 ${bulanNames[today.month]} ${today.year}';
        }
        return '1 – ${today.day} ${bulanNames[today.month]} ${today.year}';
    }
  }

  static List<MonthlyYearMonth> collectPastMonthsWithData({
    required DateTime referenceNow,
    required List<TransaksiModel> transaksiList,
    required List<UtangPiutangModel> utangList,
    required List<PinjamBarangModel> pinjamList,
    required List<TitipBarangModel> titipList,
    required List<TukarUangModel> tukarList,
  }) {
    final currentPeriod = MonthlyYearMonth(
      referenceNow.year,
      referenceNow.month,
    );
    final months = <MonthlyYearMonth>{};

    void addIfPast(DateTime dt) {
      final ym = MonthlyYearMonth(dt.year, dt.month);
      if (ym.compareTo(currentPeriod) < 0) {
        months.add(ym);
      }
    }

    for (final t in transaksiList) {
      addIfPast(t.waktu);
    }
    for (final u in utangList) {
      addIfPast(u.waktu);
    }
    for (final p in pinjamList) {
      addIfPast(p.waktu);
    }
    for (final t in titipList) {
      addIfPast(t.waktu);
    }
    for (final u in tukarList) {
      addIfPast(u.waktu);
    }

    final sorted = months.toList()..sort((a, b) => b.compareTo(a));
    return sorted;
  }

  /// Ringkasan untuk rentang waktu aktif pada HomeScreen:
  /// - [HomeTimeScope.hariIni]: 1 hari (hari ini)
  /// - [HomeTimeScope.mingguIni]: 1 pekan kalender (Minggu s/d hari ini; akhir pekan Sabtu)
  /// - [HomeTimeScope.bulanIni]: 1 bulan kalender hingga hari ini (tgl 1 s/d hari ini)
  factory MonthlyDashboardSummary.forScope({
    required HomeTimeScope scope,
    required DateTime referenceNow,
    required List<TransaksiModel> transaksiList,
    required List<AkunModel> akunList,
    required List<LabelModel> labelList,
    required List<UtangPiutangModel> utangList,
    required List<PinjamBarangModel> pinjamList,
    required List<TitipBarangModel> titipList,
    required List<TukarUangModel> tukarList,
  }) {
    final todayStart = DateTime(
      referenceNow.year,
      referenceNow.month,
      referenceNow.day,
    );
    final todayEnd = DateTime(
      referenceNow.year,
      referenceNow.month,
      referenceNow.day,
      23,
      59,
      59,
      999,
    );

    final DateTime rangeStart;
    switch (scope) {
      case HomeTimeScope.hariIni:
        rangeStart = todayStart;
        break;
      case HomeTimeScope.mingguIni:
        // Hari pertama pekan = Minggu (weekday 7 -> offset 0), hari terakhir = Sabtu (weekday 6 -> offset 6)
        rangeStart = todayStart.subtract(Duration(days: todayStart.weekday % 7));
        break;
      case HomeTimeScope.bulanIni:
        rangeStart = DateTime(referenceNow.year, referenceNow.month, 1);
        break;
    }

    return MonthlyDashboardSummary._build(
      period: MonthlyYearMonth(referenceNow.year, referenceNow.month),
      scope: scope,
      rangeStart: rangeStart,
      rangeEnd: todayEnd,
      referenceNow: referenceNow,
      transaksiList: transaksiList,
      akunList: akunList,
      labelList: labelList,
      utangList: utangList,
      pinjamList: pinjamList,
      titipList: titipList,
      tukarList: tukarList,
    );
  }

  /// Ringkasan untuk rentang tanggal kustom (misalnya filter tanggal dalam satu bulan).
  factory MonthlyDashboardSummary.forDateRange({
    required DateTime rangeStart,
    required DateTime rangeEnd,
    required DateTime referenceNow,
    required List<TransaksiModel> transaksiList,
    required List<AkunModel> akunList,
    required List<LabelModel> labelList,
    List<UtangPiutangModel> utangList = const [],
    List<PinjamBarangModel> pinjamList = const [],
    List<TitipBarangModel> titipList = const [],
    List<TukarUangModel> tukarList = const [],
  }) {
    final normalizedStart = DateTime(
      rangeStart.year,
      rangeStart.month,
      rangeStart.day,
    );
    final normalizedEnd = DateTime(
      rangeEnd.year,
      rangeEnd.month,
      rangeEnd.day,
      23,
      59,
      59,
      999,
    );
    final isSingleDay =
        normalizedStart.year == normalizedEnd.year &&
        normalizedStart.month == normalizedEnd.month &&
        normalizedStart.day == normalizedEnd.day;

    return MonthlyDashboardSummary._build(
      period: MonthlyYearMonth(normalizedStart.year, normalizedStart.month),
      scope: isSingleDay ? HomeTimeScope.hariIni : HomeTimeScope.bulanIni,
      rangeStart: normalizedStart,
      rangeEnd: normalizedEnd,
      referenceNow: referenceNow,
      transaksiList: transaksiList,
      akunList: akunList,
      labelList: labelList,
      utangList: utangList,
      pinjamList: pinjamList,
      titipList: titipList,
      tukarList: tukarList,
    );
  }

  /// Ringkasan penuh 1 bulan kalender (digunakan oleh CapaianBulanLaluScreen).
  factory MonthlyDashboardSummary.fromData({
    required MonthlyYearMonth period,
    required DateTime referenceNow,
    required List<TransaksiModel> transaksiList,
    required List<AkunModel> akunList,
    required List<LabelModel> labelList,
    required List<UtangPiutangModel> utangList,
    required List<PinjamBarangModel> pinjamList,
    required List<TitipBarangModel> titipList,
    required List<TukarUangModel> tukarList,
  }) {
    final rangeStart = DateTime(period.year, period.month, 1);
    final rangeEnd = DateTime(
      period.year,
      period.month,
      period.daysInMonth,
      23,
      59,
      59,
      999,
    );

    return MonthlyDashboardSummary._build(
      period: period,
      scope: HomeTimeScope.bulanIni,
      rangeStart: rangeStart,
      rangeEnd: rangeEnd,
      referenceNow: referenceNow,
      transaksiList: transaksiList,
      akunList: akunList,
      labelList: labelList,
      utangList: utangList,
      pinjamList: pinjamList,
      titipList: titipList,
      tukarList: tukarList,
    );
  }

  factory MonthlyDashboardSummary._build({
    required MonthlyYearMonth period,
    required HomeTimeScope scope,
    required DateTime rangeStart,
    required DateTime rangeEnd,
    required DateTime referenceNow,
    required List<TransaksiModel> transaksiList,
    required List<AkunModel> akunList,
    required List<LabelModel> labelList,
    required List<UtangPiutangModel> utangList,
    required List<PinjamBarangModel> pinjamList,
    required List<TitipBarangModel> titipList,
    required List<TukarUangModel> tukarList,
  }) {
    bool isInRange(DateTime dt) =>
        !dt.isBefore(rangeStart) && !dt.isAfter(rangeEnd);

    final today = DateTime(
      referenceNow.year,
      referenceNow.month,
      referenceNow.day,
    );
    bool isOverdue(DateTime tenggat, bool selesai) {
      if (selesai) return false;
      final due = DateTime(tenggat.year, tenggat.month, tenggat.day);
      return due.isBefore(today);
    }

    final akunNamaMap = {for (final a in akunList) a.id: a.nama};
    final labelNamaMap = {for (final l in labelList) l.id: l.nama};

    // Siapkan bucket grafik sesuai rentang waktu (pekan kalender: Minggu s/d Sabtu)
    final firstDaySundayOffset = DateTime(period.year, period.month, 1).weekday % 7;
    final int bucketCount;
    final String chartHeading;
    if (scope == HomeTimeScope.hariIni) {
      bucketCount = 4;
      chartHeading = 'Arus Kas Hari Ini (per Waktu)';
    } else if (scope == HomeTimeScope.mingguIni) {
      bucketCount = 7;
      chartHeading = 'Arus Kas Minggu Ini (Min – Sab)';
    } else {
      bucketCount = ((firstDaySundayOffset + period.daysInMonth - 1) ~/ 7) + 1;
      chartHeading = 'Arus Kas per Pekan';
    }

    final bucketPemasukan = List<double>.filled(bucketCount, 0);
    final bucketPengeluaran = List<double>.filled(bucketCount, 0);
    final bucketTransfer = List<double>.filled(bucketCount, 0);

    int bucketIndexFor(DateTime dt) {
      if (scope == HomeTimeScope.hariIni) {
        return (dt.hour ~/ 6).clamp(0, 3);
      } else if (scope == HomeTimeScope.mingguIni) {
        // Minggu = 0, Senin = 1, ..., Sabtu = 6
        return dt.weekday % 7;
      } else {
        return ((firstDaySundayOffset + dt.day - 1) ~/ 7).clamp(
          0,
          bucketCount - 1,
        );
      }
    }

    // 1. Transaksi + Ringkasan Akun & Label
    int jumlahTransaksi = 0;
    int jumlahPemasukan = 0;
    int jumlahPengeluaran = 0;
    int jumlahTransfer = 0;
    double totalPemasukan = 0;
    double totalPengeluaran = 0;
    double totalTransfer = 0;
    final hariAktifSet = <String>{};

    final akunStatsMap = <String, _MutableAkunSummary>{};
    final labelStatsMap = <String, _MutableLabelSummary>{};

    _MutableAkunSummary getOrCreateAkun(String akunId) {
      final nama = akunNamaMap[akunId] ?? 'Akun Terhapus';
      return akunStatsMap.putIfAbsent(
        akunId,
        () => _MutableAkunSummary(akunId, nama),
      );
    }

    _MutableLabelSummary getOrCreateLabel(String labelId, TipeLabel tipe) {
      final nama = labelId == 'tanpa_label'
          ? 'Tanpa Label'
          : (labelNamaMap[labelId] ?? 'Label Terhapus');
      return labelStatsMap.putIfAbsent(
        '${tipe.name}::$labelId',
        () => _MutableLabelSummary(labelId, nama, tipe),
      );
    }

    for (final t in transaksiList) {
      if (!isInRange(t.waktu)) continue;
      jumlahTransaksi++;
      hariAktifSet.add('${t.waktu.year}-${t.waktu.month}-${t.waktu.day}');

      final bIdx = bucketIndexFor(t.waktu);
      final nominal = t.tipe == TipeTransaksi.transfer
          ? (t.nominal * t.kuantitas)
          : (t.nominal * t.kuantitas) + (t.biayaTambahan ?? 0);

      final labelIds =
          (t.tipe != TipeTransaksi.transfer &&
              t.labelId != null &&
              t.labelId!.isNotEmpty)
          ? t.labelId!
                .split(',')
                .map((e) => e.trim())
                .where((e) => e.isNotEmpty)
                .toList()
          : <String>['tanpa_label'];
      final effectiveLabelIds = labelIds.isEmpty
          ? <String>['tanpa_label']
          : labelIds;

      if (t.tipe == TipeTransaksi.pemasukan) {
        jumlahPemasukan++;
        totalPemasukan += nominal;
        bucketPemasukan[bIdx] += nominal;

        if (t.akunTujuanId != null && t.akunTujuanId!.isNotEmpty) {
          final akunStat = getOrCreateAkun(t.akunTujuanId!);
          akunStat.jumlahTransaksi++;
          akunStat.pemasukan += nominal;
        }
        for (final lid in effectiveLabelIds) {
          final labelStat = getOrCreateLabel(lid, TipeLabel.pemasukan);
          labelStat.jumlahTransaksi++;
          labelStat.pemasukan += nominal;
        }
      } else if (t.tipe == TipeTransaksi.pengeluaran) {
        jumlahPengeluaran++;
        totalPengeluaran += nominal;
        bucketPengeluaran[bIdx] += nominal;

        if (t.akunSumberId != null && t.akunSumberId!.isNotEmpty) {
          final akunStat = getOrCreateAkun(t.akunSumberId!);
          akunStat.jumlahTransaksi++;
          akunStat.pengeluaran += nominal;
        }
        for (final lid in effectiveLabelIds) {
          final labelStat = getOrCreateLabel(lid, TipeLabel.pengeluaran);
          labelStat.jumlahTransaksi++;
          labelStat.pengeluaran += nominal;
        }
      } else if (t.tipe == TipeTransaksi.transfer) {
        jumlahTransfer++;
        totalTransfer += nominal;
        bucketTransfer[bIdx] += nominal;

        final biaya = (t.biayaTambahan != null && t.biayaTambahan! > 0)
            ? t.biayaTambahan!
            : 0.0;
        if (biaya > 0) {
          totalPengeluaran += biaya;
          bucketPengeluaran[bIdx] += biaya;
        }

        if (t.akunSumberId != null && t.akunSumberId!.isNotEmpty) {
          final sumberStat = getOrCreateAkun(t.akunSumberId!);
          sumberStat.jumlahTransaksi++;
          sumberStat.transferKeluar += nominal;
          if (biaya > 0) sumberStat.pengeluaran += biaya;
        }
        if (t.akunTujuanId != null && t.akunTujuanId!.isNotEmpty) {
          final tujuanStat = getOrCreateAkun(t.akunTujuanId!);
          if (t.akunTujuanId != t.akunSumberId) {
            tujuanStat.jumlahTransaksi++;
          }
          tujuanStat.transferMasuk += nominal;
        }
      }
    }

    final akunSummaries =
        akunStatsMap.values.map((e) => e.toSummary()).toList()
          ..sort((a, b) => b.totalPerputaran.compareTo(a.totalPerputaran));
    final labelSummaries =
        labelStatsMap.values.map((e) => e.toSummary()).toList()
          ..sort((a, b) => b.totalPerputaran.compareTo(a.totalPerputaran));

    String? topLabelNama;
    double topLabelNominal = 0;
    for (final l in labelSummaries) {
      if (l.pengeluaran > topLabelNominal) {
        topLabelNominal = l.pengeluaran;
        topLabelNama = l.nama;
      }
    }

    final topAkunNama = akunSummaries.isNotEmpty
        ? akunSummaries.first.nama
        : null;
    final topAkunNominal = akunSummaries.isNotEmpty
        ? akunSummaries.first.totalPerputaran
        : 0.0;

    final List<CashflowChartBucket> cashflowBuckets;
    if (scope == HomeTimeScope.hariIni) {
      const labels = ['00–05', '06–11', '12–17', '18–23'];
      const tooltips = [
        'Dini Hari (00–05)',
        'Pagi (06–11)',
        'Siang (12–17)',
        'Malam (18–23)',
      ];
      cashflowBuckets = List.generate(
        4,
        (i) => CashflowChartBucket(
          label: labels[i],
          tooltipTitle: tooltips[i],
          pemasukan: bucketPemasukan[i],
          pengeluaran: bucketPengeluaran[i],
          transfer: bucketTransfer[i],
        ),
      );
    } else if (scope == HomeTimeScope.mingguIni) {
      const sundayFirstShort = ['Min', 'Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab'];
      const sundayFirstFull = [
        'Minggu',
        'Senin',
        'Selasa',
        'Rabu',
        'Kamis',
        'Jumat',
        'Sabtu',
      ];
      cashflowBuckets = List.generate(
        7,
        (i) => CashflowChartBucket(
          label: sundayFirstShort[i],
          tooltipTitle: sundayFirstFull[i],
          pemasukan: bucketPemasukan[i],
          pengeluaran: bucketPengeluaran[i],
          transfer: bucketTransfer[i],
        ),
      );
    } else {
      cashflowBuckets = List.generate(
        bucketCount,
        (i) => CashflowChartBucket(
          label: 'P${i + 1}',
          tooltipTitle: 'Pekan ${i + 1}',
          pemasukan: bucketPemasukan[i],
          pengeluaran: bucketPengeluaran[i],
          transfer: bucketTransfer[i],
        ),
      );
    }

    // 2. Utang & Piutang
    int jumlahUtang = 0;
    int jumlahPiutang = 0;
    double totalUtang = 0;
    double totalPiutang = 0;
    double sisaUtangBelumLunas = 0;
    double sisaPiutangBelumLunas = 0;
    int utangPiutangLunasCount = 0;
    int utangPiutangBelumLunasCount = 0;
    int utangPiutangTerlambatCount = 0;

    for (final u in utangList) {
      if (!isInRange(u.waktu)) continue;
      if (u.tipe == TipeUtangPiutang.utang) {
        jumlahUtang++;
        totalUtang += u.nominal;
        if (!u.isLunas) sisaUtangBelumLunas += u.nominal;
      } else {
        jumlahPiutang++;
        totalPiutang += u.nominal;
        if (!u.isLunas) sisaPiutangBelumLunas += u.nominal;
      }
      if (u.isLunas) {
        utangPiutangLunasCount++;
      } else {
        utangPiutangBelumLunasCount++;
        if (isOverdue(u.tenggatWaktu, false)) {
          utangPiutangTerlambatCount++;
        }
      }
    }

    // 3. Pinjam Barang
    int totalPinjamCount = 0;
    int totalPinjamUnit = 0;
    int pinjamMeminjamkanCount = 0;
    int pinjamDipinjamkanCount = 0;
    int pinjamKembaliCount = 0;
    int pinjamAktifCount = 0;
    int pinjamTerlambatCount = 0;

    for (final p in pinjamList) {
      if (!isInRange(p.waktu)) continue;
      totalPinjamCount++;
      totalPinjamUnit += p.kuantitas;
      if (p.tipe == TipePinjamBarang.meminjamkan) {
        pinjamMeminjamkanCount++;
      } else {
        pinjamDipinjamkanCount++;
      }
      if (p.isSelesai) {
        pinjamKembaliCount++;
      } else {
        pinjamAktifCount++;
        if (isOverdue(p.tenggatWaktu, false)) {
          pinjamTerlambatCount++;
        }
      }
    }

    // 4. Titip Barang
    int totalTitipCount = 0;
    int totalTitipUnit = 0;
    int titipBeliCount = 0;
    int titipLetakCount = 0;
    double totalNominalTitipBeli = 0;
    int titipSelesaiCount = 0;
    int titipAktifCount = 0;
    int titipTerlambatCount = 0;

    for (final t in titipList) {
      if (!isInRange(t.waktu)) continue;
      totalTitipCount++;
      totalTitipUnit += t.kuantitas;
      if (t.skenario == SkenarioTitipBarang.titipBeli) {
        titipBeliCount++;
        totalNominalTitipBeli += t.nominal ?? 0;
      } else {
        titipLetakCount++;
      }
      if (t.isSelesai) {
        titipSelesaiCount++;
      } else {
        titipAktifCount++;
        if (isOverdue(t.tenggatWaktu, false)) {
          titipTerlambatCount++;
        }
      }
    }

    // 5. Tukar Uang (instan, tanpa status selesai/proses)
    int totalTukarCount = 0;
    double totalNominalTukar = 0;
    int tukarSayaMenukarCount = 0;
    int tukarOrangLainCount = 0;

    for (final u in tukarList) {
      if (!isInRange(u.waktu)) continue;
      totalTukarCount++;
      totalNominalTukar += u.nominal;
      if (u.pelaku == PelakuTukarUang.sayaMenukar) {
        tukarSayaMenukarCount++;
      } else {
        tukarOrangLainCount++;
      }
    }

    // Hitung lencana capaian
    final achievements = <MonthlyAchievementBadge>[];
    final totalSemua =
        jumlahTransaksi +
        jumlahUtang +
        jumlahPiutang +
        totalPinjamCount +
        totalTitipCount +
        totalTukarCount;

    if (jumlahTransaksi > 0 && totalPemasukan > totalPengeluaran) {
      achievements.add(
        const MonthlyAchievementBadge(
          id: 'surplus',
          title: 'Arus Kas Surplus',
          subtitle: 'Pemasukan lebih besar dari pengeluaran',
        ),
      );
    }
    if (hariAktifSet.length >= 7 || totalSemua >= 10) {
      achievements.add(
        MonthlyAchievementBadge(
          id: 'disiplin',
          title: 'Pencatat Konsisten',
          subtitle: '$totalSemua aktivitas terdokumentasi rapi',
        ),
      );
    }
    if ((jumlahUtang + jumlahPiutang) > 0 && utangPiutangBelumLunasCount == 0) {
      achievements.add(
        const MonthlyAchievementBadge(
          id: 'utang_lunas',
          title: 'Utang-Piutang Lunas',
          subtitle: 'Semua catatan utang & piutang tuntas',
        ),
      );
    }
    if (totalPinjamCount > 0 && pinjamAktifCount == 0) {
      achievements.add(
        const MonthlyAchievementBadge(
          id: 'pinjam_tuntas',
          title: 'Pinjaman Kembali Tuntas',
          subtitle: 'Seluruh barang pinjaman sudah kembali',
        ),
      );
    }
    if (totalTitipCount > 0 && titipAktifCount == 0) {
      achievements.add(
        const MonthlyAchievementBadge(
          id: 'titip_tuntas',
          title: 'Titipan Selesai 100%',
          subtitle: 'Semua titipan barang beres',
        ),
      );
    }
    if (jumlahTransaksi > 0 &&
        (jumlahUtang + jumlahPiutang) > 0 &&
        totalPinjamCount > 0 &&
        totalTitipCount > 0 &&
        totalTukarCount > 0) {
      achievements.add(
        const MonthlyAchievementBadge(
          id: 'lima_kategori',
          title: 'Pengelola Lengkap',
          subtitle: 'Aktif mencatat di semua 5 kategori',
        ),
      );
    }
    if (achievements.isEmpty && totalSemua > 0) {
      achievements.add(
        MonthlyAchievementBadge(
          id: 'tercatat',
          title: 'Bulan Tercatat',
          subtitle: '$totalSemua catatan tersimpan di bulan ini',
        ),
      );
    }

    return MonthlyDashboardSummary(
      period: period,
      chartHeading: chartHeading,
      jumlahTransaksi: jumlahTransaksi,
      jumlahPemasukan: jumlahPemasukan,
      jumlahPengeluaran: jumlahPengeluaran,
      jumlahTransfer: jumlahTransfer,
      totalPemasukan: totalPemasukan,
      totalPengeluaran: totalPengeluaran,
      totalTransfer: totalTransfer,
      hariAktifTransaksi: hariAktifSet.length,
      topLabelPengeluaranNama: topLabelNama,
      topLabelPengeluaranNominal: topLabelNominal,
      topAkunAktifNama: topAkunNama,
      topAkunAktifNominal: topAkunNominal,
      cashflowBuckets: cashflowBuckets,
      akunSummaries: akunSummaries,
      labelSummaries: labelSummaries,
      jumlahUtang: jumlahUtang,
      jumlahPiutang: jumlahPiutang,
      totalUtang: totalUtang,
      totalPiutang: totalPiutang,
      sisaUtangBelumLunas: sisaUtangBelumLunas,
      sisaPiutangBelumLunas: sisaPiutangBelumLunas,
      utangPiutangLunasCount: utangPiutangLunasCount,
      utangPiutangBelumLunasCount: utangPiutangBelumLunasCount,
      utangPiutangTerlambatCount: utangPiutangTerlambatCount,
      totalPinjamCount: totalPinjamCount,
      totalPinjamUnit: totalPinjamUnit,
      pinjamMeminjamkanCount: pinjamMeminjamkanCount,
      pinjamDipinjamkanCount: pinjamDipinjamkanCount,
      pinjamKembaliCount: pinjamKembaliCount,
      pinjamAktifCount: pinjamAktifCount,
      pinjamTerlambatCount: pinjamTerlambatCount,
      totalTitipCount: totalTitipCount,
      totalTitipUnit: totalTitipUnit,
      titipBeliCount: titipBeliCount,
      titipLetakCount: titipLetakCount,
      totalNominalTitipBeli: totalNominalTitipBeli,
      titipSelesaiCount: titipSelesaiCount,
      titipAktifCount: titipAktifCount,
      titipTerlambatCount: titipTerlambatCount,
      totalTukarCount: totalTukarCount,
      totalNominalTukar: totalNominalTukar,
      tukarSayaMenukarCount: tukarSayaMenukarCount,
      tukarOrangLainCount: tukarOrangLainCount,
      achievements: achievements,
    );
  }
}
