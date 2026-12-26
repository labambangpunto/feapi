import 'package:feapi/controllers/theme_provider.dart';
import 'package:feapi/main.dart';
import 'package:feapi/models/akun_model.dart';
import 'package:feapi/models/label_model.dart';
import 'package:feapi/models/pinjam_barang_model.dart';
import 'package:feapi/models/titip_barang_model.dart';
import 'package:feapi/models/transaksi_model.dart';
import 'package:feapi/models/tukar_uang_model.dart';
import 'package:feapi/models/utang_piutang_model.dart';
import 'package:feapi/repositories/database_repository.dart';
import 'package:feapi/screens/analisa_pinjam_screen.dart';
import 'package:feapi/screens/analisa_titip_screen.dart';
import 'package:feapi/screens/analisa_transaksi_screen.dart';
import 'package:feapi/screens/analisa_tukar_screen.dart';
import 'package:feapi/screens/analisa_utang_screen.dart';
import 'package:feapi/screens/atur_screen.dart';
import 'package:feapi/screens/capaian_bulan_lalu_screen.dart';
import 'package:feapi/screens/form_pinjam_barang.dart';
import 'package:feapi/screens/form_titip_barang.dart';
import 'package:feapi/screens/form_transaksi.dart';
import 'package:feapi/screens/form_tukar_uang.dart';
import 'package:feapi/screens/home_screen.dart';
import 'package:feapi/screens/kelola_akun_screen.dart';
import 'package:feapi/screens/kelola_label_screen.dart';
import 'package:feapi/screens/lainnya_screen.dart';
import 'package:feapi/screens/main_screen.dart';
import 'package:feapi/screens/pinjam_screen.dart';
import 'package:feapi/screens/titip_screen.dart';
import 'package:feapi/screens/transaksi_screen.dart';
import 'package:feapi/screens/tukar_uang_screen.dart';
import 'package:feapi/screens/utang_screen.dart';
import 'package:feapi/services/backup_service.dart';
import 'package:feapi/utils/monthly_dashboard_summary.dart';
import 'package:feapi/utils/monthly_freeze_guard.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeDatabaseRepository extends DatabaseRepository {
  final List<TransaksiModel> transaksiList = [];
  final List<UtangPiutangModel> utangList = [];
  final List<AkunModel> akunList = [];
  final List<LabelModel> labelList = [];
  final List<PinjamBarangModel> pinjamList = [];
  final List<TitipBarangModel> titipList = [];
  final List<TukarUangModel> tukarList = [];
  Map<String, dynamic>? profilData;

  @override
  Future<List<TransaksiModel>> getSemuaTransaksi() async =>
      List.of(transaksiList);

  @override
  Future<int> insertTransaksi(TransaksiModel data) async {
    transaksiList.add(
      data.tipe == TipeTransaksi.transfer
          ? TransaksiModel(
              id: data.id,
              tipe: data.tipe,
              nominal: data.nominal,
              biayaTambahan: data.biayaTambahan,
              kuantitas: data.kuantitas,
              akunSumberId: data.akunSumberId,
              akunTujuanId: data.akunTujuanId,
              labelId: null,
              waktu: data.waktu,
              catatan: data.catatan,
            )
          : data,
    );
    return 1;
  }

  @override
  Future<int> updateTransaksi(TransaksiModel data) async {
    final idx = transaksiList.indexWhere((e) => e.id == data.id);
    if (idx >= 0) transaksiList[idx] = data;
    return 1;
  }

  @override
  Future<int> deleteTransaksi(String id) async {
    transaksiList.removeWhere((e) => e.id == id);
    return 1;
  }

  @override
  Future<List<UtangPiutangModel>> getSemuaUtangPiutang() async =>
      List.of(utangList);

  @override
  Future<int> insertUtangPiutang(UtangPiutangModel data) async {
    utangList.add(data);
    return 1;
  }

  @override
  Future<int> updateUtangPiutang(UtangPiutangModel data) async {
    final idx = utangList.indexWhere((e) => e.id == data.id);
    if (idx >= 0) utangList[idx] = data;
    return 1;
  }

  @override
  Future<int> deleteUtangPiutang(String id) async {
    utangList.removeWhere((e) => e.id == id);
    return 1;
  }

  @override
  Future<List<AkunModel>> getSemuaAkun() async => List.of(akunList);

  @override
  Future<int> insertAkun(AkunModel akun) async {
    akunList.add(akun);
    return 1;
  }

  @override
  Future<int> updateAkun(AkunModel akun) async {
    final idx = akunList.indexWhere((e) => e.id == akun.id);
    if (idx >= 0) akunList[idx] = akun;
    return 1;
  }

  @override
  Future<int> deleteAkun(String id) async {
    akunList.removeWhere((e) => e.id == id);
    return 1;
  }

  @override
  Future<List<LabelModel>> getSemuaLabel() async => List.of(labelList);

  @override
  Future<int> insertLabel(LabelModel label) async {
    labelList.add(label);
    return 1;
  }

  @override
  Future<int> updateLabel(LabelModel label) async {
    final idx = labelList.indexWhere((e) => e.id == label.id);
    if (idx >= 0) labelList[idx] = label;
    return 1;
  }

  @override
  Future<int> deleteLabel(String id) async {
    labelList.removeWhere((e) => e.id == id);
    return 1;
  }

  @override
  Future<Map<String, dynamic>?> getProfil() async => profilData;

  @override
  Future<List<PinjamBarangModel>> getSemuaPinjamBarang() async =>
      List.of(pinjamList);

  @override
  Future<int> insertPinjamBarang(PinjamBarangModel data) async {
    pinjamList.add(data);
    return 1;
  }

  @override
  Future<int> updatePinjamBarang(PinjamBarangModel data) async {
    final idx = pinjamList.indexWhere((e) => e.id == data.id);
    if (idx >= 0) pinjamList[idx] = data;
    return 1;
  }

  @override
  Future<int> deletePinjamBarang(String id) async {
    pinjamList.removeWhere((e) => e.id == id);
    return 1;
  }

  @override
  Future<List<TitipBarangModel>> getSemuaTitipBarang() async =>
      List.of(titipList);

  @override
  Future<int> insertTitipBarang(TitipBarangModel data) async {
    titipList.add(data);
    return 1;
  }

  @override
  Future<int> updateTitipBarang(TitipBarangModel data) async {
    final idx = titipList.indexWhere((e) => e.id == data.id);
    if (idx >= 0) titipList[idx] = data;
    return 1;
  }

  @override
  Future<int> deleteTitipBarang(String id) async {
    titipList.removeWhere((e) => e.id == id);
    return 1;
  }

  @override
  Future<List<TukarUangModel>> getSemuaTukarUang() async => List.of(tukarList);

  @override
  Future<int> insertTukarUang(TukarUangModel data) async {
    tukarList.add(data);
    return 1;
  }

  @override
  Future<int> updateTukarUang(TukarUangModel data) async {
    final idx = tukarList.indexWhere((e) => e.id == data.id);
    if (idx >= 0) tukarList[idx] = data;
    return 1;
  }

  @override
  Future<int> deleteTukarUang(String id) async {
    tukarList.removeWhere((e) => e.id == id);
    return 1;
  }

  @override
  Future<void> resetDatabase() async {
    transaksiList.clear();
    akunList.clear();
    labelList.clear();
    pinjamList.clear();
    titipList.clear();
    tukarList.clear();
  }
}

void main() {
  testWidgets(
    'Default aplikasi mode terang dan toggle Mode Gelap mengubah tema dengan benar',
    (WidgetTester tester) async {
      SharedPreferences.setMockInitialValues({});
      tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
      addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            databaseRepositoryProvider.overrideWithValue(
              _FakeDatabaseRepository(),
            ),
          ],
          child: const MyApp(),
        ),
      );
      await tester.pumpAndSettle();

      // Default harus mode terang meskipun OS dalam mode gelap
      final lightTheme = Theme.of(tester.element(find.byType(Scaffold).first));
      expect(lightTheme.brightness, Brightness.light);

      // Pindah ke tab Atur di NavigationRail
      final aturDestination = find.byKey(
        const ValueKey('nav_rail_profile_avatar'),
      );
      await tester.ensureVisible(aturDestination);
      await tester.tap(aturDestination);
      await tester.pumpAndSettle();

      final switchFinder = find.byType(Switch);
      expect(switchFinder, findsOneWidget);
      expect(tester.widget<Switch>(switchFinder).value, isFalse);

      // Nyalakan Mode Gelap
      await tester.tap(find.text('Mode Gelap'));
      await tester.pumpAndSettle();

      expect(tester.widget<Switch>(switchFinder).value, isTrue);
      final darkTheme = Theme.of(tester.element(find.byType(AturScreen)));
      expect(darkTheme.brightness, Brightness.dark);

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getBool(ThemeNotifier.isDarkPrefKey), isTrue);

      // Matikan kembali ke Mode Terang
      await tester.tap(switchFinder);
      await tester.pumpAndSettle();

      expect(tester.widget<Switch>(switchFinder).value, isFalse);
      final restoredLightTheme = Theme.of(
        tester.element(find.byType(AturScreen)),
      );
      expect(restoredLightTheme.brightness, Brightness.light);
      expect(prefs.getBool(ThemeNotifier.isDarkPrefKey), isFalse);
    },
  );

  testWidgets(
    'Tata letak ponsel menampilkan 4 tab (termasuk Lainnya), tombol Atur di pojok kanan atas, dan hub Pinjam/Titip/Tukar',
    (WidgetTester tester) async {
      SharedPreferences.setMockInitialValues({});
      tester.view.physicalSize = const Size(412, 915);
      tester.view.devicePixelRatio = 1.0;
      tester.platformDispatcher.textScaleFactorTestValue = 0.5;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            databaseRepositoryProvider.overrideWithValue(
              _FakeDatabaseRepository(),
            ),
          ],
          child: const MyApp(),
        ),
      );
      await tester.pumpAndSettle();

      // NavigationBar punya 5 tujuan: Home, Transaksi, Utang, Pinjam, Lainnya (tanpa Atur, dengan label)
      final navBar = tester.widget<NavigationBar>(find.byType(NavigationBar));
      expect(navBar.destinations.length, 5);
      expect(
        navBar.labelBehavior,
        NavigationDestinationLabelBehavior.alwaysShow,
      );
      expect(
        find.descendant(
          of: find.byType(NavigationBar),
          matching: find.text('Atur'),
        ),
        findsNothing,
      );
      for (final label in const [
        'Home',
        'Transaksi',
        'Utang',
        'Pinjam',
        'Lainnya',
      ]) {
        expect(
          find.descendant(
            of: find.byType(NavigationBar),
            matching: find.text(label),
          ),
          findsOneWidget,
        );
      }
      expect(
        find.descendant(
          of: find.byType(NavigationBar),
          matching: find.byIcon(Icons.grid_view_rounded),
        ),
        findsOneWidget,
      );

      // 1. HomeScreen (tanpa AppBar dan tanpa tombol setting)
      expect(find.byType(AppBar), findsNothing);
      expect(find.byTooltip('Atur'), findsNothing);
      expect(find.byIcon(Icons.settings), findsNothing);

      // 2. TransaksiScreen (dengan animasi SlideTransition horizontal & AppBar judul bulan/tahun)
      await tester.tap(
        find.descendant(
          of: find.byType(NavigationBar),
          matching: find.byIcon(Icons.list_alt),
        ),
      );
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.byType(SlideTransition), findsWidgets);
      await tester.pumpAndSettle();
      expect(find.byType(AppBar), findsOneWidget);
      expect(find.byTooltip('Filter'), findsOneWidget);
      expect(find.byTooltip('Atur'), findsNothing);
      expect(find.byIcon(Icons.settings), findsNothing);

      // 3. UtangScreen (dengan AppBar judul bulan/tahun)
      await tester.tap(
        find.descendant(
          of: find.byType(NavigationBar),
          matching: find.byIcon(Icons.account_balance_wallet),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(AppBar), findsOneWidget);
      expect(find.byTooltip('Pilih bulan'), findsOneWidget);
      expect(find.byTooltip('Filter'), findsOneWidget);
      expect(find.byTooltip('Atur'), findsNothing);
      expect(find.byIcon(Icons.settings), findsNothing);

      // 4. PinjamScreen (di tengah antara Utang dan Lainnya, dengan AppBar judul bulan/tahun)
      final utangNavIcon = find.descendant(
        of: find.byType(NavigationBar),
        matching: find.byIcon(Icons.account_balance_wallet),
      );
      final pinjamNavIcon = find.descendant(
        of: find.byType(NavigationBar),
        matching: find.byIcon(Icons.handshake_outlined),
      );
      final lainnyaNavIcon = find.descendant(
        of: find.byType(NavigationBar),
        matching: find.byIcon(Icons.grid_view_rounded),
      );
      expect(
        tester.getCenter(pinjamNavIcon).dx,
        greaterThan(tester.getCenter(utangNavIcon).dx),
      );
      expect(
        tester.getCenter(pinjamNavIcon).dx,
        lessThan(tester.getCenter(lainnyaNavIcon).dx),
      );
      await tester.tap(pinjamNavIcon);
      await tester.pumpAndSettle();
      expect(find.byType(PinjamScreen), findsOneWidget);
      expect(find.byType(AppBar), findsOneWidget);

      // 5. LainnyaScreen: tanpa Pinjam Barang dan tanpa tombol setting di AppBar; Pengaturan berada di bawah Tukar Uang
      await tester.tap(lainnyaNavIcon);
      await tester.pumpAndSettle();
      expect(find.byType(LainnyaScreen), findsOneWidget);
      expect(find.text('Pinjam Barang'), findsNothing);
      expect(
        find.descendant(
          of: find.byType(AppBar),
          matching: find.byIcon(Icons.settings),
        ),
        findsNothing,
      );
      expect(find.text('Pengaturan'), findsOneWidget);
      expect(
        find.textContaining('Catat barang yang dipinjamkan'),
        findsNothing,
      );
      expect(
        find.textContaining('Profil, tema, kelola akun'),
        findsNothing,
      );
      expect(
        tester.getRect(find.text('Pengaturan')).top,
        greaterThan(tester.getRect(find.text('Tukar Uang')).bottom),
      );

      await tester.tap(find.text('Titip Barang'));
      await tester.pumpAndSettle();
      expect(find.byType(TitipScreen), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();

      await tester.tap(find.text('Tukar Uang'));
      await tester.pumpAndSettle();
      expect(find.byType(TukarUangScreen), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();

      await tester.tap(find.text('Pengaturan'));
      await tester.pumpAndSettle();
      expect(find.byType(AturScreen), findsOneWidget);
    },
  );

  testWidgets(
    'Tata letak desktop menampilkan 7 menu di NavigationRail: Home, Transaksi, Utang, Pinjam, Titip, Tukar, Atur',
    (WidgetTester tester) async {
      SharedPreferences.setMockInitialValues({});
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      tester.platformDispatcher.textScaleFactorTestValue = 0.5;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            databaseRepositoryProvider.overrideWithValue(
              _FakeDatabaseRepository(),
            ),
          ],
          child: const MyApp(),
        ),
      );
      await tester.pumpAndSettle();

      final navRail = tester.widget<NavigationRail>(
        find.byType(NavigationRail),
      );
      expect(navRail.destinations.length, 7);
      expect(navRail.labelType, NavigationRailLabelType.selected);

      final expectedLabels = [
        'Home',
        'Transaksi',
        'Utang',
        'Pinjam',
        'Titip',
        'Tukar',
        'Atur',
      ];
      for (int i = 0; i < expectedLabels.length; i++) {
        final labelWidget = navRail.destinations[i].label as Text;
        expect(labelWidget.data, expectedLabels[i]);
      }

      await tester.tap(
        find.descendant(
          of: find.byType(NavigationRail),
          matching: find.byIcon(Icons.handshake_outlined),
        ),
      );
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.byType(SlideTransition), findsWidgets);
      await tester.pumpAndSettle();
      expect(find.byType(PinjamScreen), findsOneWidget);

      await tester.tap(
        find.descendant(
          of: find.byType(NavigationRail),
          matching: find.byIcon(Icons.inventory_2_outlined),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(TitipScreen), findsOneWidget);

      await tester.tap(
        find.descendant(
          of: find.byType(NavigationRail),
          matching: find.byIcon(Icons.currency_exchange_rounded),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(TukarUangScreen), findsOneWidget);
    },
  );

  test(
    'Backup terenkripsi dan restore memulihkan data Pinjam, Titip, dan Tukar Uang',
    () async {
      final repo = _FakeDatabaseRepository();
      final now = DateTime(2026, 12, 18, 12, 0);

      await repo.insertPinjamBarang(
        PinjamBarangModel(
          id: 'p1',
          tipe: TipePinjamBarang.meminjamkan,
          namaBarang: 'Charger Laptop',
          kuantitas: 2,
          pihakTerkait: 'Budi',
          waktu: now,
          tenggatWaktu: now.add(const Duration(days: 3)),
          tanggalKembali: now.add(const Duration(days: 2)),
          catatan: 'USB-C 65W',
          isSelesai: true,
        ),
      );
      await repo.insertTitipBarang(
        TitipBarangModel(
          id: 't1',
          skenario: SkenarioTitipBarang.titipLetak,
          tipe: TipeTitipBarang.dititipkan,
          namaBarang: 'Helm',
          kuantitas: 1,
          pihakTerkait: 'Siti',
          tujuanAkhir: TujuanTitipLetak.dipindahkanKePihakKetiga,
          pihakKetiga: 'Rina',
          waktu: now,
          tenggatWaktu: now.add(const Duration(days: 5)),
          catatan: 'Di rak depan',
          isSelesai: true,
        ),
      );
      await repo.insertTitipBarang(
        TitipBarangModel(
          id: 't2',
          skenario: SkenarioTitipBarang.titipBeli,
          tipe: TipeTitipBarang.menitipkan,
          namaBarang: 'Nasi Padang',
          kuantitas: 2,
          pihakTerkait: 'Dedi',
          nominal: 45000,
          sudahDibeli: true,
          sudahLunas: false,
          waktu: now,
          tenggatWaktu: now.add(const Duration(days: 1)),
          catatan: 'Lauk rendang',
          isSelesai: false,
        ),
      );
      await repo.insertTukarUang(
        TukarUangModel(
          id: 'u1',
          pelaku: PelakuTukarUang.orangLainMenukar,
          nominal: 150000,
          pihakTerkait: 'Andi',
          akunDiberikanId: 'a1',
          akunDiterimaId: 'a2',
          waktu: now,
          catatan: 'Transfer QRIS',
        ),
      );

      final backupService = BackupService(repo);
      final encrypted = await backupService.generateEncryptedJson('rahasia123');

      await repo.resetDatabase();
      expect(await repo.getSemuaPinjamBarang(), isEmpty);
      expect(await repo.getSemuaTitipBarang(), isEmpty);
      expect(await repo.getSemuaTukarUang(), isEmpty);

      await backupService.restoreFromEncryptedString(encrypted, 'rahasia123');

      final restoredPinjam = await repo.getSemuaPinjamBarang();
      final restoredTitip = await repo.getSemuaTitipBarang();
      final restoredTukar = await repo.getSemuaTukarUang();

      expect(restoredPinjam.length, 1);
      expect(restoredPinjam.first.namaBarang, 'Charger Laptop');
      expect(restoredPinjam.first.kuantitas, 2);
      expect(restoredPinjam.first.tipe, TipePinjamBarang.meminjamkan);
      expect(restoredPinjam.first.isSelesai, isTrue);
      expect(restoredPinjam.first.tanggalKembali, now.add(const Duration(days: 2)));

      expect(restoredTitip.length, 2);
      final restoredLetak = restoredTitip.firstWhere((e) => e.id == 't1');
      expect(restoredLetak.skenario, SkenarioTitipBarang.titipLetak);
      expect(restoredLetak.namaBarang, 'Helm');
      expect(
        restoredLetak.tujuanAkhir,
        TujuanTitipLetak.dipindahkanKePihakKetiga,
      );
      expect(restoredLetak.pihakKetiga, 'Rina');
      expect(restoredLetak.isSelesai, isTrue);

      final restoredBeli = restoredTitip.firstWhere((e) => e.id == 't2');
      expect(restoredBeli.skenario, SkenarioTitipBarang.titipBeli);
      expect(restoredBeli.namaBarang, 'Nasi Padang');
      expect(restoredBeli.nominal, 45000);
      expect(restoredBeli.sudahDibeli, isTrue);
      expect(restoredBeli.sudahLunas, isFalse);
      expect(restoredBeli.isSelesai, isFalse);

      expect(restoredTukar.length, 1);
      expect(restoredTukar.first.nominal, 150000);
      expect(restoredTukar.first.pelaku, PelakuTukarUang.orangLainMenukar);
      expect(restoredTukar.first.akunDiberikanId, 'a1');
      expect(restoredTukar.first.akunDiterimaId, 'a2');
    },
  );

  testWidgets(
    'TitipScreen menampilkan skenario Titip Beli (uang keluar & pelunasan) dan Titip Letak (pihak ketiga)',
    (WidgetTester tester) async {
      final repo = _FakeDatabaseRepository();
      final now = DateTime(2026, 12, 18, 12, 0);
      await repo.insertTitipBarang(
        TitipBarangModel(
          id: 'tb1',
          skenario: SkenarioTitipBarang.titipBeli,
          tipe: TipeTitipBarang.dititipkan,
          namaBarang: 'Kopi Susu',
          kuantitas: 2,
          pihakTerkait: 'Rudi',
          nominal: 36000,
          sudahDibeli: true,
          sudahLunas: false,
          waktu: now,
          tenggatWaktu: now.add(const Duration(days: 1)),
          catatan: 'Less sugar',
          isSelesai: false,
        ),
      );
      await repo.insertTitipBarang(
        TitipBarangModel(
          id: 'tl1',
          skenario: SkenarioTitipBarang.titipLetak,
          tipe: TipeTitipBarang.menitipkan,
          namaBarang: 'Paket Buku',
          kuantitas: 1,
          pihakTerkait: 'Pos Satpam',
          tujuanAkhir: TujuanTitipLetak.dipindahkanKePihakKetiga,
          pihakKetiga: 'Kurir A',
          waktu: now,
          tenggatWaktu: now.add(const Duration(days: 2)),
          catatan: 'Diambil sore',
          isSelesai: false,
        ),
      );

      repo.akunList.add(AkunModel(id: 'a1', nama: 'Bank BCA'));

      await tester.binding.setSurfaceSize(const Size(360, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        ProviderScope(
          overrides: [databaseRepositoryProvider.overrideWithValue(repo)],
          child: const MaterialApp(home: TitipScreen()),
        ),
      );
      await tester.pumpAndSettle();

      // Verifikasi semua detail kartu Titip Beli langsung terbaca di card
      expect(find.text('Kopi Susu'), findsOneWidget);
      expect(find.text('Rp 36.000'), findsWidgets);
      expect(find.text('Belum Lunas'), findsOneWidget);
      expect(find.textContaining('Dititipi beli oleh: Rudi'), findsOneWidget);
      expect(find.textContaining('Pembelian: Sudah dibelikan'), findsOneWidget);
      expect(find.textContaining('Pelunasan: Belum lunas'), findsOneWidget);
      expect(find.textContaining('Catatan: Less sugar'), findsOneWidget);

      // Verifikasi kartu Titip Letak lengkap langsung di card
      expect(find.text('Paket Buku'), findsOneWidget);
      expect(
        find.textContaining('Tujuan: Dipindahkan ke Kurir A'),
        findsOneWidget,
      );

      // Menekan card tidak lagi memunculkan popup dialog detail
      await tester.tap(find.text('Kopi Susu'));
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);

      // Tandai pelunasan selesai lewat PopupMenuButton pada card Kopi Susu -> pilih akun & tanggal pelunasan
      await tester.tap(find.byType(PopupMenuButton<String>).first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Tandai Sudah Lunas'));
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsOneWidget);
      await tester.tap(find.byType(DropdownButtonFormField<String>));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Bank BCA').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Pilih tanggal pelunasan'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Simpan'));
      await tester.pumpAndSettle();

      // Pastikan status tersimpan sebagai selesai (sudahDibeli && sudahLunas) dengan akunLunasId & tanggalLunas
      final updated = (await repo.getSemuaTitipBarang()).firstWhere(
        (e) => e.id == 'tb1',
      );
      expect(updated.sudahDibeli, isTrue);
      expect(updated.sudahLunas, isTrue);
      expect(updated.akunLunasId, 'a1');
      expect(updated.tanggalLunas, isNotNull);
      expect(updated.isSelesai, isTrue);
      expect(repo.transaksiList, isEmpty);
      expect(repo.utangList, isEmpty);
      expect(find.text('Selesai'), findsOneWidget);
    },
  );

  testWidgets(
    'PinjamScreen menampilkan semua detail di card tanpa dialog dan meminta tanggal pengembalian',
    (WidgetTester tester) async {
      final repo = _FakeDatabaseRepository();
      final tglPinjam = DateTime(2026, 12, 10, 9, 0);
      final tenggat = DateTime(2026, 12, 20, 9, 0);
      await repo.insertPinjamBarang(
        PinjamBarangModel(
          id: 'pj1',
          tipe: TipePinjamBarang.meminjamkan,
          namaBarang: 'Kabel HDMI 5m',
          kuantitas: 2,
          pihakTerkait: 'Budi Santoso',
          waktu: tglPinjam,
          tenggatWaktu: tenggat,
          catatan: 'Pinjam untuk presentasi di ruang rapat lantai 3',
          isSelesai: false,
        ),
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [databaseRepositoryProvider.overrideWithValue(repo)],
          child: const MaterialApp(home: PinjamScreen()),
        ),
      );
      await tester.pumpAndSettle();

      // Semua informasi peminjaman tampil langsung di dalam satu card
      expect(find.text('Kabel HDMI 5m'), findsOneWidget);
      expect(find.text('x2'), findsOneWidget);
      expect(find.textContaining('Dipinjam oleh: Budi Santoso'), findsOneWidget);
      expect(find.textContaining('Tanggal Pinjam: 10/12/2026'), findsOneWidget);
      expect(find.textContaining('Tenggat: 20/12/2026'), findsOneWidget);
      expect(
        find.textContaining(
          'Catatan: Pinjam untuk presentasi di ruang rapat lantai 3',
        ),
        findsOneWidget,
      );

      // Menekan card tidak memunculkan dialog detail
      await tester.tap(find.text('Kabel HDMI 5m'));
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);

      // Buka menu card dan tekan "Tandai Sudah Kembali", lalu batal -> status belum berubah
      await tester.tap(find.byIcon(Icons.more_vert));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Tandai Sudah Kembali'));
      await tester.pumpAndSettle();

      expect(find.text('Pilih Tanggal Pengembalian'), findsOneWidget);
      await tester.tap(find.text('Batal'));
      await tester.pumpAndSettle();

      final afterCancel = (await repo.getSemuaPinjamBarang()).first;
      expect(afterCancel.isSelesai, isFalse);
      expect(afterCancel.tanggalKembali, isNull);

      // Tekan "Tandai Sudah Kembali" lagi dan simpan tanggal kembali
      await tester.tap(find.byIcon(Icons.more_vert));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Tandai Sudah Kembali'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Simpan'));
      await tester.pumpAndSettle();

      final afterConfirm = (await repo.getSemuaPinjamBarang()).first;
      expect(afterConfirm.isSelesai, isTrue);
      expect(afterConfirm.tanggalKembali, isNotNull);
      expect(find.text('Dikembalikan'), findsOneWidget);
      expect(find.textContaining('Tanggal Kembali:'), findsOneWidget);

      // Tandai belum kembali -> tanggalKembali terhapus
      await tester.tap(find.byIcon(Icons.more_vert));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Tandai Belum Kembali'));
      await tester.pumpAndSettle();

      final afterUndo = (await repo.getSemuaPinjamBarang()).first;
      expect(afterUndo.isSelesai, isFalse);
      expect(afterUndo.tanggalKembali, isNull);
    },
  );

  testWidgets(
    'PinjamScreen menggunakan FAB pilih bulan & FAB filter kriteria (tanpa filter tanggal) dengan dropdown Nama',
    (WidgetTester tester) async {
      final repo = _FakeDatabaseRepository();
      await repo.insertPinjamBarang(
        PinjamBarangModel(
          id: 'f1',
          tipe: TipePinjamBarang.meminjamkan,
          namaBarang: 'Obeng Set',
          kuantitas: 1,
          pihakTerkait: 'Andi',
          waktu: DateTime(2026, 12, 10, 9, 0),
          tenggatWaktu: DateTime(2026, 12, 15, 9, 0),
          catatan: '',
          isSelesai: false,
        ),
      );
      await repo.insertPinjamBarang(
        PinjamBarangModel(
          id: 'f2',
          tipe: TipePinjamBarang.dipinjamkan,
          namaBarang: 'Buku Flutter',
          kuantitas: 1,
          pihakTerkait: 'Siti',
          waktu: DateTime(2026, 12, 12, 10, 0),
          tenggatWaktu: DateTime(2026, 12, 20, 10, 0),
          catatan: '',
          isSelesai: false,
        ),
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [databaseRepositoryProvider.overrideWithValue(repo)],
          child: const MaterialApp(home: PinjamScreen()),
        ),
      );
      await tester.pumpAndSettle();

      // AppBar tidak memiliki icon filter/menu; urutan FAB: Pilih bulan -> Filter -> Plus
      expect(
        find.descendant(
          of: find.byType(AppBar),
          matching: find.byIcon(Icons.menu_rounded),
        ),
        findsNothing,
      );
      expect(
        find.descendant(
          of: find.byType(AppBar),
          matching: find.byIcon(Icons.filter_alt_rounded),
        ),
        findsNothing,
      );
      final monthFab = find.byTooltip('Pilih bulan');
      final filterFab = find.byTooltip('Filter');
      final addFab = find.byIcon(Icons.add_rounded);
      expect(monthFab, findsOneWidget);
      expect(filterFab, findsOneWidget);
      expect(addFab, findsOneWidget);
      expect(
        tester.getCenter(monthFab).dx,
        lessThan(tester.getCenter(filterFab).dx),
      );
      expect(
        tester.getCenter(filterFab).dx,
        lessThan(tester.getCenter(addFab).dx),
      );

      // Tekan FAB filter -> buka dialog kriteria (tanpa filter tanggal)
      await tester.tap(filterFab);
      await tester.pumpAndSettle();

      expect(find.text('Filter Pinjam Barang'), findsOneWidget);
      expect(find.text('Nama Pihak'), findsOneWidget);
      expect(find.text('Tanggal Pinjam'), findsNothing);
      expect(find.text('Rentang (Maks. 60 Hari)'), findsNothing);

      // Buka dropdown Nama Pihak dan pilih "Siti"
      await tester.tap(find.byType(DropdownButtonFormField<String>));
      await tester.pumpAndSettle();
      expect(find.text('Andi'), findsOneWidget);
      expect(find.text('Siti'), findsOneWidget);

      await tester.tap(find.text('Siti').last);
      await tester.pumpAndSettle();

      await tester.tap(find.text('Terapkan'));
      await tester.pumpAndSettle();

      // Hanya catatan milik Siti yang tampil
      expect(find.text('Buku Flutter'), findsOneWidget);
      expect(find.text('Obeng Set'), findsNothing);
      expect(find.text('Filter nyala'), findsOneWidget);

      // Saat filter aktif, klik FAB filter menampilkan menu -> Hapus Semua Filter
      await tester.tap(filterFab);
      await tester.pumpAndSettle();
      expect(find.text('Modifikasi Filter'), findsOneWidget);
      expect(find.text('Hapus Semua Filter'), findsOneWidget);
      await tester.tap(find.text('Hapus Semua Filter'));
      await tester.pumpAndSettle();

      expect(find.text('Buku Flutter'), findsOneWidget);
      expect(find.text('Obeng Set'), findsOneWidget);
      expect(find.text('Filter nyala'), findsNothing);
    },
  );

  testWidgets(
    'PinjamScreen, TitipScreen, dan TukarUangScreen mendukung FAB pilih bulan & FAB filter kriteria tanpa filter tanggal',
    (WidgetTester tester) async {
      final repo = _FakeDatabaseRepository();
      final now = DateTime.now();
      final prevMonth = DateTime(now.year, now.month - 1, 15, 10, 0);
      const bulanShortMap = [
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
      final prevMonthLabel = '${bulanShortMap[prevMonth.month]} ${prevMonth.year}';

      repo.akunList.addAll([
        AkunModel(id: 'a1', nama: 'Bank BCA'),
        AkunModel(id: 'a2', nama: 'Dompet Tunai'),
      ]);
      repo.pinjamList.addAll([
        PinjamBarangModel(
          id: 'p_now',
          tipe: TipePinjamBarang.meminjamkan,
          namaBarang: 'Bor Bulan Ini',
          kuantitas: 1,
          pihakTerkait: 'Andi',
          waktu: now,
          tenggatWaktu: now.add(const Duration(days: 5)),
          catatan: '',
          isSelesai: false,
        ),
        PinjamBarangModel(
          id: 'p_prev',
          tipe: TipePinjamBarang.meminjamkan,
          namaBarang: 'Tangga Bulan Lalu',
          kuantitas: 1,
          pihakTerkait: 'Budi',
          waktu: prevMonth,
          tenggatWaktu: prevMonth.add(const Duration(days: 5)),
          tanggalKembali: prevMonth.add(const Duration(days: 3)),
          catatan: '',
          isSelesai: true,
        ),
      ]);
      repo.titipList.addAll([
        TitipBarangModel(
          id: 't_now',
          skenario: SkenarioTitipBarang.titipLetak,
          tipe: TipeTitipBarang.menitipkan,
          namaBarang: 'Helm Bulan Ini',
          kuantitas: 1,
          pihakTerkait: 'Sari',
          tujuanAkhir: TujuanTitipLetak.diambilKembali,
          waktu: now,
          tenggatWaktu: now.add(const Duration(days: 5)),
          catatan: '',
          isSelesai: false,
        ),
        TitipBarangModel(
          id: 't_prev',
          skenario: SkenarioTitipBarang.titipLetak,
          tipe: TipeTitipBarang.menitipkan,
          namaBarang: 'Jaket Bulan Lalu',
          kuantitas: 1,
          pihakTerkait: 'Rina',
          tujuanAkhir: TujuanTitipLetak.diambilKembali,
          waktu: prevMonth,
          tenggatWaktu: prevMonth.add(const Duration(days: 5)),
          catatan: '',
          isSelesai: true,
        ),
      ]);
      repo.tukarList.addAll([
        TukarUangModel(
          id: 'tk_now',
          pelaku: PelakuTukarUang.sayaMenukar,
          nominal: 50000,
          pihakTerkait: 'Dedi Kini',
          akunDiberikanId: 'a1',
          akunDiterimaId: 'a2',
          waktu: now,
          catatan: 'Tukar Kini',
        ),
        TukarUangModel(
          id: 'tk_prev',
          pelaku: PelakuTukarUang.sayaMenukar,
          nominal: 100000,
          pihakTerkait: 'Eka Lalu',
          akunDiberikanId: 'a1',
          akunDiterimaId: 'a2',
          waktu: prevMonth,
          catatan: 'Tukar Lalu',
        ),
      ]);

      await tester.binding.setSurfaceSize(const Size(360, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      // 1. PinjamScreen: pilih bulan lalu menampilkan item selesai bulan lalu, tanpa badge filter & muncul FAB kembali
      await tester.pumpWidget(
        ProviderScope(
          key: UniqueKey(),
          overrides: [databaseRepositoryProvider.overrideWithValue(repo)],
          child: const MaterialApp(home: PinjamScreen()),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byTooltip('Kembali ke bulan ini'), findsNothing);
      expect(find.text('Bor Bulan Ini'), findsOneWidget);
      expect(find.text('Tangga Bulan Lalu'), findsNothing);
      await tester.tap(find.byTooltip('Pilih bulan'));
      await tester.pumpAndSettle();
      await tester.tap(find.text(prevMonthLabel));
      await tester.pumpAndSettle();
      expect(find.text('Tangga Bulan Lalu'), findsOneWidget);
      expect(find.text('Bor Bulan Ini'), findsNothing);
      expect(find.byType(Badge), findsNothing);
      expect(find.text('Filter nyala'), findsNothing);
      expect(find.byTooltip('Kembali ke bulan ini'), findsOneWidget);
      expect(
        tester.getCenter(find.byTooltip('Kembali ke bulan ini')).dx,
        lessThan(tester.getCenter(find.byTooltip('Pilih bulan')).dx),
      );
      await tester.tap(find.byTooltip('Kembali ke bulan ini'));
      await tester.pumpAndSettle();
      expect(find.byTooltip('Kembali ke bulan ini'), findsNothing);
      expect(find.text('Bor Bulan Ini'), findsOneWidget);

      // 2. TitipScreen: urutan 3 FAB, dialog filter tanpa tanggal, pilih bulan lalu tanpa badge filter & FAB kembali
      await tester.pumpWidget(
        ProviderScope(
          key: UniqueKey(),
          overrides: [databaseRepositoryProvider.overrideWithValue(repo)],
          child: const MaterialApp(home: TitipScreen()),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byTooltip('Kembali ke bulan ini'), findsNothing);
      expect(
        find.descendant(
          of: find.byType(AppBar),
          matching: find.byIcon(Icons.menu_rounded),
        ),
        findsNothing,
      );
      expect(
        tester.getCenter(find.byTooltip('Pilih bulan')).dx,
        lessThan(tester.getCenter(find.byTooltip('Filter')).dx),
      );
      expect(
        tester.getCenter(find.byTooltip('Filter')).dx,
        lessThan(tester.getCenter(find.byIcon(Icons.add_rounded)).dx),
      );
      await tester.tap(find.byTooltip('Filter'));
      await tester.pumpAndSettle();
      expect(find.text('Filter Titip Barang'), findsOneWidget);
      expect(find.text('Filter Tanggal Spesifik'), findsNothing);
      await tester.tap(find.text('Batal'));
      await tester.pumpAndSettle();

      expect(find.text('Helm Bulan Ini'), findsOneWidget);
      expect(find.text('Jaket Bulan Lalu'), findsNothing);
      await tester.tap(find.byTooltip('Pilih bulan'));
      await tester.pumpAndSettle();
      await tester.tap(find.text(prevMonthLabel));
      await tester.pumpAndSettle();
      expect(find.text('Jaket Bulan Lalu'), findsOneWidget);
      expect(find.text('Helm Bulan Ini'), findsNothing);
      expect(find.byType(Badge), findsNothing);
      expect(find.text('Filter nyala'), findsNothing);
      expect(find.byTooltip('Kembali ke bulan ini'), findsOneWidget);
      expect(
        tester.getCenter(find.byTooltip('Kembali ke bulan ini')).dx,
        lessThan(tester.getCenter(find.byTooltip('Pilih bulan')).dx),
      );
      await tester.tap(find.byTooltip('Kembali ke bulan ini'));
      await tester.pumpAndSettle();
      expect(find.byTooltip('Kembali ke bulan ini'), findsNothing);
      expect(find.text('Helm Bulan Ini'), findsOneWidget);

      // 3. TukarUangScreen: urutan 3 FAB, dialog filter tanpa tanggal, pilih bulan lalu tanpa badge filter & FAB kembali
      await tester.pumpWidget(
        ProviderScope(
          key: UniqueKey(),
          overrides: [databaseRepositoryProvider.overrideWithValue(repo)],
          child: const MaterialApp(home: TukarUangScreen()),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byTooltip('Kembali ke bulan ini'), findsNothing);
      expect(
        find.descendant(
          of: find.byType(AppBar),
          matching: find.byIcon(Icons.menu_rounded),
        ),
        findsNothing,
      );
      expect(
        tester.getCenter(find.byTooltip('Pilih bulan')).dx,
        lessThan(tester.getCenter(find.byTooltip('Filter')).dx),
      );
      expect(
        tester.getCenter(find.byTooltip('Filter')).dx,
        lessThan(tester.getCenter(find.byIcon(Icons.add_rounded)).dx),
      );
      await tester.tap(find.byTooltip('Filter'));
      await tester.pumpAndSettle();
      expect(find.text('Filter Tukar Uang'), findsOneWidget);
      expect(find.text('Filter Tanggal Spesifik'), findsNothing);
      await tester.tap(find.text('Batal'));
      await tester.pumpAndSettle();

      expect(find.textContaining('Dedi Kini'), findsOneWidget);
      expect(find.textContaining('Eka Lalu'), findsNothing);
      await tester.tap(find.byTooltip('Pilih bulan'));
      await tester.pumpAndSettle();
      await tester.tap(find.text(prevMonthLabel));
      await tester.pumpAndSettle();
      expect(find.textContaining('Eka Lalu'), findsOneWidget);
      expect(find.textContaining('Dedi Kini'), findsNothing);
      expect(find.byType(Badge), findsNothing);
      expect(find.text('Filter nyala'), findsNothing);
      expect(find.byTooltip('Kembali ke bulan ini'), findsOneWidget);
      expect(
        tester.getCenter(find.byTooltip('Kembali ke bulan ini')).dx,
        lessThan(tester.getCenter(find.byTooltip('Pilih bulan')).dx),
      );
      await tester.tap(find.byTooltip('Kembali ke bulan ini'));
      await tester.pumpAndSettle();
      expect(find.byTooltip('Kembali ke bulan ini'), findsNothing);
      expect(find.textContaining('Dedi Kini'), findsOneWidget);
    },
  );

  testWidgets(
    'HomeScreen menampilkan greeting, tanggal, dan dashboard bulanan 5 kategori tanpa overflow di layar 360dp',
    (WidgetTester tester) async {
      final repo = _FakeDatabaseRepository();
      final now = DateTime.now();
      final currentPeriod = MonthlyYearMonth(now.year, now.month);
      final prevPeriod = currentPeriod.previousMonth();
      final prevDate = DateTime(prevPeriod.year, prevPeriod.month, 15, 10, 0);

      repo.profilData = {'nama': 'Bambang', 'fotoBase64': null};
      repo.akunList.addAll([
        AkunModel(id: 'a1', nama: 'Bank BCA'),
        AkunModel(id: 'a2', nama: 'Dompet Tunai'),
        AkunModel(id: 'a3', nama: 'Bank Kemarin'),
      ]);
      repo.labelList.addAll([
        LabelModel(id: 'l1', nama: 'Makan'),
        LabelModel(id: 'l2', nama: 'Belanja Kemarin'),
      ]);

      // Data bulan berjalan untuk semua 5 kategori
      repo.transaksiList.addAll([
        TransaksiModel(
          id: 'tx_now_1',
          tipe: TipeTransaksi.pemasukan,
          nominal: 4000000,
          kuantitas: 1,
          akunTujuanId: 'a1',
          waktu: now,
          catatan: 'Gaji',
        ),
        TransaksiModel(
          id: 'tx_now_2',
          tipe: TipeTransaksi.pengeluaran,
          nominal: 500000,
          kuantitas: 1,
          akunSumberId: 'a1',
          labelId: 'l1',
          waktu: now,
          catatan: 'Makan bulanan',
        ),
        TransaksiModel(
          id: 'tx_now_3',
          tipe: TipeTransaksi.transfer,
          nominal: 250000,
          kuantitas: 1,
          akunSumberId: 'a1',
          akunTujuanId: 'a2',
          waktu: now,
          catatan: 'Tarik tunai',
        ),
        // Transaksi hari lain (kemarin) tidak boleh tampil di Ringkasan Akun & Label hari ini
        TransaksiModel(
          id: 'tx_yesterday',
          tipe: TipeTransaksi.pengeluaran,
          nominal: 100000,
          kuantitas: 1,
          akunSumberId: 'a3',
          labelId: 'l2',
          waktu: now.subtract(const Duration(days: 1)),
          catatan: 'Belanja kemarin',
        ),
        // Data bulan lalu tidak boleh tercampur ke bulan berjalan
        TransaksiModel(
          id: 'tx_prev_1',
          tipe: TipeTransaksi.pemasukan,
          nominal: 9000000,
          kuantitas: 1,
          akunTujuanId: 'a1',
          waktu: prevDate,
          catatan: 'Bonus bulan lalu',
        ),
      ]);
      repo.utangList.add(
        UtangPiutangModel(
          id: 'up_now_1',
          tipe: TipeUtangPiutang.utang,
          nominal: 200000,
          pihakTerkait: 'Rina',
          waktu: now,
          tenggatWaktu: now.add(const Duration(days: 5)),
          catatan: 'Talangan',
          isLunas: false,
        ),
      );
      repo.pinjamList.add(
        PinjamBarangModel(
          id: 'pj_now_1',
          tipe: TipePinjamBarang.meminjamkan,
          namaBarang: 'Obeng',
          kuantitas: 2,
          pihakTerkait: 'Dedi',
          waktu: now,
          tenggatWaktu: now.add(const Duration(days: 3)),
          catatan: '',
          isSelesai: true,
          tanggalKembali: now,
        ),
      );
      repo.titipList.add(
        TitipBarangModel(
          id: 'tt_now_1',
          skenario: SkenarioTitipBarang.titipBeli,
          tipe: TipeTitipBarang.menitipkan,
          namaBarang: 'Kopi',
          kuantitas: 1,
          pihakTerkait: 'Sari',
          nominal: 35000,
          waktu: now,
          tenggatWaktu: now.add(const Duration(days: 1)),
          catatan: '',
          isSelesai: false,
        ),
      );
      repo.tukarList.add(
        TukarUangModel(
          id: 'tk_now_1',
          pelaku: PelakuTukarUang.sayaMenukar,
          nominal: 150000,
          pihakTerkait: 'Andi',
          akunDiberikanId: 'a1',
          akunDiterimaId: 'a2',
          waktu: now,
          catatan: '',
        ),
      );

      await tester.binding.setSurfaceSize(const Size(360, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        ProviderScope(
          overrides: [databaseRepositoryProvider.overrideWithValue(repo)],
          child: const MaterialApp(home: HomeScreen()),
        ),
      );
      await tester.pumpAndSettle();

      // HomeScreen tidak memakai AppBar, tombol setting, tulisan "Bulan Berjalan", maupun greeting
      expect(find.byType(AppBar), findsNothing);
      expect(find.byIcon(Icons.settings), findsNothing);
      expect(find.textContaining('Bulan Berjalan'), findsNothing);
      expect(
        find.textContaining(MonthlyDashboardSummary.greetingForHour(now.hour)),
        findsNothing,
      );

      // Verifikasi 4 baris waktu rata kiri: Hari, Tanggal (besar), Bulan, Tahun
      final namaHari = MonthlyDashboardSummary.hariNames[now.weekday];
      expect(find.text(namaHari), findsOneWidget);
      expect(find.text('${now.day}'), findsOneWidget);
      expect(find.text(currentPeriod.namaBulan), findsOneWidget);
      expect(find.text('${currentPeriod.year}'), findsOneWidget);

      final dayTextWidget = tester.widget<Text>(find.text('${now.day}'));
      final monthTextWidget = tester.widget<Text>(
        find.text(currentPeriod.namaBulan),
      );
      expect(
        dayTextWidget.style!.fontSize,
        greaterThan(monthTextWidget.style!.fontSize!),
      );

      // Verifikasi background gelombang progres bulan + sisa hari ke akhir bulan & persentase
      final sisaHari = (currentPeriod.daysInMonth - now.day).clamp(
        0,
        currentPeriod.daysInMonth,
      );
      final expectedRemaining = sisaHari == 0
          ? 'Hari terakhir bulan ini'
          : '$sisaHari hari lagi ke akhir bulan';
      final expectedPercent =
          '${((now.day / currentPeriod.daysInMonth).clamp(0.0, 1.0) * 100).round()}%';
      expect(
        find.byKey(const ValueKey('month_wave_progress_paint')),
        findsOneWidget,
      );
      expect(find.text(expectedRemaining), findsOneWidget);
      expect(find.text(expectedPercent), findsOneWidget);
      expect(find.textContaining('Progres bulan:'), findsNothing);

      // Tidak ada lagi opsi tab "Hari Ini"/"Minggu Ini" dan kotak "Aktivitas Bulan Ini"/"Tanggungan Selesai" sudah dihapus
      expect(find.text('Hari Ini'), findsNothing);
      expect(find.text('Minggu Ini'), findsNothing);
      expect(find.text('Aktivitas Bulan Ini'), findsNothing);
      expect(find.text('Tanggungan Selesai'), findsNothing);

      // Verifikasi Transaksi + LineChart 3 garis (Masuk, Keluar, Transfer) + isolasi bulan ini
      expect(find.text('Transaksi'), findsOneWidget);
      final transaksiCard = find.ancestor(
        of: find.text('Transaksi'),
        matching: find.byType(Card),
      );
      // 1 & 2: Tidak ada badge Surplus/Defisit dan tidak ada subtitle "N transaksi"
      expect(
        find.descendant(of: transaksiCard, matching: find.text('Surplus')),
        findsNothing,
      );
      expect(
        find.descendant(of: transaksiCard, matching: find.text('Defisit')),
        findsNothing,
      );
      expect(
        find.descendant(
          of: transaksiCard,
          matching: find.textContaining(' transaksi'),
        ),
        findsNothing,
      );
      // 3: Tidak ada garis separator Divider di dalam card Transaksi
      expect(
        find.descendant(of: transaksiCard, matching: find.byType(Divider)),
        findsNothing,
      );
      // 4: Di layar sempit 360dp, Pemasukan & Pengeluaran sejajar, Transfer Antar Akun di bawahnya
      expect(
        tester.getRect(find.text('Pemasukan')).top,
        equals(tester.getRect(find.text('Pengeluaran')).top),
      );
      expect(
        tester.getRect(find.text('Transfer Antar Akun')).top,
        greaterThan(tester.getRect(find.text('Pemasukan')).bottom),
      );

      expect(find.text('Arus Kas per Pekan'), findsOneWidget);
      expect(find.byType(BarChart), findsNothing);
      final weeklyLineChart = tester.widget<LineChart>(find.byType(LineChart));
      expect(weeklyLineChart.data.lineBarsData.length, 3);
      expect(find.text('Transfer'), findsWidgets);
      expect(find.text('Transfer Antar Akun'), findsOneWidget);
      expect(find.text('Rp 250.000'), findsWidgets);
      expect(find.text('Keluar: Rp 250.000'), findsNothing);
      expect(find.text('Masuk: Rp 250.000'), findsNothing);
      expect(find.byIcon(Icons.arrow_upward_rounded), findsNothing);
      expect(find.byIcon(Icons.arrow_downward_rounded), findsNothing);
      expect(find.text('Rp 4.000.000'), findsWidgets);
      expect(find.text('Rp 9.000.000'), findsNothing);

      // Verifikasi di layar lebar 900dp ketiga box (Pemasukan, Pengeluaran, Transfer Antar Akun) sejajar 1 baris
      await tester.binding.setSurfaceSize(const Size(900, 800));
      await tester.pumpAndSettle();
      expect(
        tester.getRect(find.text('Transfer Antar Akun')).top,
        equals(tester.getRect(find.text('Pemasukan')).top),
      );
      await tester.binding.setSurfaceSize(const Size(360, 800));
      await tester.pumpAndSettle();

      // Verifikasi kotak Akun di atas kotak Label (hanya hari ini) bermetrik vertikal tanpa sub-section header
      await tester.scrollUntilVisible(
        find.text('Bank BCA'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      expect(find.text('Akun hari ini'), findsNothing);
      expect(find.text('Label hari ini'), findsNothing);
      expect(find.text('Bank BCA'), findsWidgets);
      expect(find.text('Bank Kemarin'), findsNothing);
      final akunBox = find.ancestor(
        of: find.text('Bank BCA').last,
        matching: find.byType(Container),
      );
      expect(
        tester
            .getRect(
              find.descendant(of: akunBox.first, matching: find.text('Masuk')),
            )
            .top,
        lessThan(
          tester
              .getRect(
                find.descendant(
                  of: akunBox.first,
                  matching: find.text('Keluar'),
                ),
              )
              .top,
        ),
      );

      await tester.scrollUntilVisible(
        find.text('Makan'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      expect(find.text('Makan'), findsOneWidget);
      expect(find.text('Belanja Kemarin'), findsNothing);
      expect(
        tester.getRect(find.text('Bank BCA').last).top,
        lessThan(tester.getRect(find.text('Makan')).top),
      );

      // Verifikasi 4 kategori lainnya tampil lengkap tanpa badge maupun subtitle header
      for (final section in [
        'Utang & Piutang',
        'Pinjam Barang',
        'Titip Barang',
        'Tukar Uang',
      ]) {
        await tester.scrollUntilVisible(
          find.text(section),
          250,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();
        expect(find.text(section), findsOneWidget);
      }
      expect(find.text('1 Aktif'), findsNothing);
      expect(find.text('Kembali Semua'), findsNothing);
      expect(find.text('1 Berjalan'), findsNothing);
      expect(find.text('1 penukaran'), findsNothing);
      expect(find.text('1 catatan • 2 barang'), findsNothing);
    },
  );

  testWidgets(
    'Tombol Capaian Bulan Lalu membuka tampilan capaian bulan yang sudah dilewati bertransaksi dengan kapsul pemilih dialog',
    (WidgetTester tester) async {
      final repo = _FakeDatabaseRepository();
      final now = DateTime.now();
      final currentPeriod = MonthlyYearMonth(now.year, now.month);
      final prevPeriod = currentPeriod.previousMonth();
      final twoMonthsAgo = prevPeriod.previousMonth();
      final threeMonthsAgo = twoMonthsAgo.previousMonth();
      final prevDate = DateTime(prevPeriod.year, prevPeriod.month, 12, 10, 0);
      final twoMonthsDate = DateTime(
        twoMonthsAgo.year,
        twoMonthsAgo.month,
        12,
        10,
        0,
      );
      final threeMonthsDate = DateTime(
        threeMonthsAgo.year,
        threeMonthsAgo.month,
        10,
        10,
        0,
      );

      repo.transaksiList.addAll([
        // Transaksi bulan berjalan tidak boleh muncul di daftar bulan lalu
        TransaksiModel(
          id: 'curr_tx',
          tipe: TipeTransaksi.pemasukan,
          nominal: 1000000,
          kuantitas: 1,
          waktu: now,
          catatan: 'Bulan berjalan',
        ),
        TransaksiModel(
          id: 'p_tx1',
          tipe: TipeTransaksi.pemasukan,
          nominal: 6000000,
          kuantitas: 1,
          waktu: prevDate,
          catatan: 'Gaji',
        ),
        TransaksiModel(
          id: 'p_tx2',
          tipe: TipeTransaksi.pengeluaran,
          nominal: 2000000,
          kuantitas: 1,
          waktu: prevDate,
          catatan: 'Belanja',
        ),
        // 3 bulan lalu punya transaksi -> boleh dipilih
        TransaksiModel(
          id: 'p3_tx1',
          tipe: TipeTransaksi.pemasukan,
          nominal: 3000000,
          kuantitas: 1,
          waktu: threeMonthsDate,
          catatan: 'Proyek',
        ),
      ]);
      // 2 bulan lalu hanya punya utang tanpa transaksi -> tidak boleh muncul di pilihan bulan
      repo.utangList.addAll([
        UtangPiutangModel(
          id: 'p_up1',
          tipe: TipeUtangPiutang.piutang,
          nominal: 300000,
          pihakTerkait: 'Budi',
          waktu: prevDate,
          tenggatWaktu: prevDate.add(const Duration(days: 5)),
          catatan: '',
          isLunas: true,
        ),
        UtangPiutangModel(
          id: 'p2_up1',
          tipe: TipeUtangPiutang.utang,
          nominal: 100000,
          pihakTerkait: 'Eko',
          waktu: twoMonthsDate,
          tenggatWaktu: twoMonthsDate.add(const Duration(days: 5)),
          catatan: '',
          isLunas: true,
        ),
      ]);
      repo.pinjamList.add(
        PinjamBarangModel(
          id: 'p_pj1',
          tipe: TipePinjamBarang.meminjamkan,
          namaBarang: 'Charger',
          kuantitas: 1,
          pihakTerkait: 'Siti',
          waktu: prevDate,
          tenggatWaktu: prevDate.add(const Duration(days: 2)),
          tanggalKembali: prevDate.add(const Duration(days: 1)),
          catatan: '',
          isSelesai: true,
        ),
      );

      await tester.binding.setSurfaceSize(const Size(360, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        ProviderScope(
          overrides: [databaseRepositoryProvider.overrideWithValue(repo)],
          child: const MaterialApp(home: HomeScreen()),
        ),
      );
      await tester.pumpAndSettle();

      // Tekan tombol "Capaian bulan lalu" di sebelah kanan waktu
      final capaianButton = find.text('Capaian bulan lalu');
      expect(capaianButton, findsOneWidget);
      expect(
        tester.getRect(capaianButton).left,
        greaterThan(tester.getRect(find.text('${now.day}')).right),
      );
      await tester.tap(capaianButton);
      await tester.pumpAndSettle();

      expect(find.byType(CapaianBulanLaluScreen), findsOneWidget);
      expect(find.text('Capaian Bulan Lalu'), findsOneWidget);
      expect(find.text('Arsip Kilas Balik Bulanan'), findsOneWidget);
      // Tidak ada pil ChoiceChip dan tidak ada SingleChildScrollView di CapaianBulanLaluScreen
      expect(find.byType(ChoiceChip), findsNothing);
      expect(
        find.descendant(
          of: find.byType(CapaianBulanLaluScreen),
          matching: find.byType(SingleChildScrollView),
        ),
        findsNothing,
      );

      // Kapsul pemilih bulan menampilkan bulan lalu terbaru yang bertransaksi
      final monthCapsule = find.byKey(
        const ValueKey('capaian_month_selector_capsule'),
      );
      expect(monthCapsule, findsOneWidget);
      expect(
        find.descendant(
          of: monthCapsule,
          matching: find.text(prevPeriod.labelLengkap),
        ),
        findsOneWidget,
      );

      // Lencana capaian diraih tampil
      expect(find.text('Lencana Capaian Diraih'), findsOneWidget);
      expect(find.text('Arus Kas Surplus'), findsOneWidget);
      expect(find.text('Utang-Piutang Lunas'), findsOneWidget);
      expect(find.text('Pinjaman Kembali Tuntas'), findsOneWidget);

      // Klik kapsul -> dialog Pilih Bulan hanya menampilkan bulan lalu yang punya transaksi
      await tester.tap(monthCapsule);
      await tester.pumpAndSettle();
      expect(find.text('Pilih Bulan'), findsOneWidget);
      expect(find.text(prevPeriod.labelLengkap), findsWidgets);
      expect(find.text(threeMonthsAgo.labelLengkap), findsOneWidget);
      expect(find.text(twoMonthsAgo.labelLengkap), findsNothing);
      expect(find.text(currentPeriod.labelLengkap), findsNothing);

      // Pilih 3 bulan lalu dari dialog
      await tester.tap(find.text(threeMonthsAgo.labelLengkap));
      await tester.pumpAndSettle();
      expect(find.text('Pilih Bulan'), findsNothing);
      expect(
        find.descendant(
          of: monthCapsule,
          matching: find.text(threeMonthsAgo.labelLengkap),
        ),
        findsOneWidget,
      );
    },
  );

  test(
    'MonthlyDashboardSummary.forScope memisahkan data Hari Ini, Minggu Ini (Min-Sab), dan Bulan Ini hingga hari ini secara akurat',
    () {
      // Jumat, 18 Desember 2026 (pekan kalender: Minggu 13 Des s/d Sabtu 19 Des -> hingga hari ini: 13–18 Des)
      final refNow = DateTime(2026, 12, 18, 15, 30);
      final akun = [AkunModel(id: 'a1', nama: 'BCA')];
      final label = [LabelModel(id: 'l1', nama: 'Makan')];
      final transaksi = [
        // Hari ini (Jumat 18 Des)
        TransaksiModel(
          id: 't_today',
          tipe: TipeTransaksi.pengeluaran,
          nominal: 50000,
          akunSumberId: 'a1',
          labelId: 'l1',
          waktu: DateTime(2026, 12, 18, 10, 0),
          catatan: 'Hari ini',
        ),
        // Hari pertama pekan ini (Minggu 13 Des -> harus masuk Minggu Ini)
        TransaksiModel(
          id: 't_sunday',
          tipe: TipeTransaksi.pengeluaran,
          nominal: 100000,
          akunSumberId: 'a1',
          labelId: 'l1',
          waktu: DateTime(2026, 12, 13, 12, 0),
          catatan: 'Minggu awal pekan',
        ),
        // Hari terakhir pekan sebelumnya (Sabtu 12 Des -> tidak masuk Minggu Ini, tapi masuk Bulan Ini)
        TransaksiModel(
          id: 't_prev_saturday',
          tipe: TipeTransaksi.pengeluaran,
          nominal: 200000,
          akunSumberId: 'a1',
          labelId: 'l1',
          waktu: DateTime(2026, 12, 12, 9, 0),
          catatan: 'Sabtu pekan lalu',
        ),
        // Tanggal masa depan di bulan yang sama (25 Des -> di luar "hingga hari ini")
        TransaksiModel(
          id: 't_future',
          tipe: TipeTransaksi.pengeluaran,
          nominal: 999000,
          akunSumberId: 'a1',
          labelId: 'l1',
          waktu: DateTime(2026, 12, 25, 9, 0),
          catatan: 'Rencana Natal',
        ),
      ];

      MonthlyDashboardSummary build(HomeTimeScope scope) =>
          MonthlyDashboardSummary.forScope(
            scope: scope,
            referenceNow: refNow,
            transaksiList: transaksi,
            akunList: akun,
            labelList: label,
            utangList: const [],
            pinjamList: const [],
            titipList: const [],
            tukarList: const [],
          );

      final hari = build(HomeTimeScope.hariIni);
      expect(hari.totalPengeluaran, 50000);
      expect(hari.akunSummaries.single.nama, 'BCA');
      expect(hari.labelSummaries.single.nama, 'Makan');

      final minggu = build(HomeTimeScope.mingguIni);
      expect(minggu.totalPengeluaran, 150000);
      expect(minggu.akunSummaries.single.jumlahTransaksi, 2);
      expect(minggu.cashflowBuckets.first.label, 'Min');
      expect(minggu.cashflowBuckets.last.label, 'Sab');
      expect(minggu.cashflowBuckets.first.pengeluaran, 100000); // Minggu 13 Des
      expect(minggu.cashflowBuckets[5].pengeluaran, 50000); // Jumat 18 Des
      expect(
        MonthlyDashboardSummary.describeScopeRange(
          HomeTimeScope.mingguIni,
          refNow,
        ),
        '13 – 18 Desember 2026',
      );

      final bulan = build(HomeTimeScope.bulanIni);
      expect(bulan.totalPengeluaran, 350000);
      expect(bulan.labelSummaries.single.jumlahTransaksi, 3);
    },
  );

  testWidgets(
    'Card Transaksi membatasi maksimal 4 akun & 4 label dan tombol panah membuka AnalisaTransaksiScreen & AnalisaUtangScreen',
    (WidgetTester tester) async {
      final repo = _FakeDatabaseRepository();
      final now = DateTime.now();

      for (int i = 1; i <= 5; i++) {
        repo.akunList.add(AkunModel(id: 'a$i', nama: 'Akun $i'));
        repo.labelList.add(LabelModel(id: 'l$i', nama: 'Label $i'));
        repo.transaksiList.add(
          TransaksiModel(
            id: 'tx$i',
            tipe: TipeTransaksi.pengeluaran,
            // Akun 1 terbesar (500rb) ... Akun 5 terkecil (100rb)
            nominal: (6 - i) * 100000.0,
            akunSumberId: 'a$i',
            labelId: 'l$i',
            waktu: now,
            catatan: 'Catatan $i',
          ),
        );
      }
      repo.utangList.addAll([
        UtangPiutangModel(
          id: 'u1',
          tipe: TipeUtangPiutang.utang,
          nominal: 400000,
          pihakTerkait: 'Budi',
          waktu: now,
          tenggatWaktu: now.add(const Duration(days: 3)),
          catatan: 'Pinjam sementara',
          isLunas: false,
        ),
        UtangPiutangModel(
          id: 'u2',
          tipe: TipeUtangPiutang.piutang,
          nominal: 650000,
          pihakTerkait: 'Siti',
          waktu: now,
          tenggatWaktu: now.add(const Duration(days: 5)),
          catatan: 'Talangan tiket',
          isLunas: true,
        ),
      ]);

      await tester.binding.setSurfaceSize(const Size(360, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        ProviderScope(
          overrides: [databaseRepositoryProvider.overrideWithValue(repo)],
          child: const MaterialApp(home: HomeScreen()),
        ),
      );
      await tester.pumpAndSettle();

      // Maksimal 4 akun & 4 label di HomeScreen (item ke-5 tidak tampil di Home)
      await tester.scrollUntilVisible(
        find.text('Akun 1'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      expect(find.text('Akun 1'), findsOneWidget);
      expect(find.text('Akun 4'), findsOneWidget);
      expect(find.text('Akun 5'), findsNothing);

      await tester.scrollUntilVisible(
        find.text('Label 1'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      expect(find.text('Label 1'), findsOneWidget);
      expect(find.text('Label 4'), findsOneWidget);
      expect(find.text('Label 5'), findsNothing);

      // Tekan judul "Transaksi" (area klik header penuh) -> masuk ke AnalisaTransaksiScreen (semua 5 akun & 5 label tampil)
      expect(find.byTooltip('Analisa Transaksi'), findsOneWidget);
      await tester.ensureVisible(find.text('Transaksi'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Transaksi'));
      await tester.pumpAndSettle();

      expect(find.byType(AnalisaTransaksiScreen), findsOneWidget);
      expect(find.text('Analisa Transaksi'), findsOneWidget);
      // Tab Hari Ini / Minggu Ini / Bulan Ini sudah dihapus, diganti FAB Filter Tanggal
      expect(find.text('Hari Ini'), findsNothing);
      expect(find.text('Minggu Ini'), findsNothing);
      expect(find.text('Bulan Ini'), findsNothing);
      expect(
        find.descendant(
          of: find.byType(AppBar),
          matching: find.byTooltip('Filter Tanggal'),
        ),
        findsNothing,
      );
      expect(find.byTooltip('Filter Tanggal'), findsOneWidget);
      expect(find.text('Komposisi Arus Kas'), findsOneWidget);
      expect(find.text('Arus Kas Masuk'), findsOneWidget);
      expect(find.text('Arus Kas Keluar'), findsOneWidget);
      expect(find.text('Transfer Antarakun'), findsOneWidget);
      expect(find.byType(BarChart), findsNothing);
      expect(find.byType(LineChart), findsWidgets);

      // Uji dialog Filter Tanggal (spesifik & rentang, dibatasi di bulan berjalan)
      await tester.tap(find.byTooltip('Filter Tanggal'));
      await tester.pumpAndSettle();
      expect(find.text('Filter Tanggal'), findsOneWidget);
      expect(find.text('Tanggal Spesifik'), findsOneWidget);
      expect(find.text('Rentang Tanggal'), findsOneWidget);
      expect(
        find.text(
          'Hanya tanggal di bulan ${MonthlyDashboardSummary.bulanNames[now.month]} ${now.year}',
        ),
        findsOneWidget,
      );

      // Pilih tanggal spesifik hari ini lewat DatePicker lalu Terapkan
      await tester.tap(find.text('Pilih Tanggal'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Terapkan'));
      await tester.pumpAndSettle();

      expect(
        find.descendant(
          of: find.byType(AppBar),
          matching: find.textContaining('Cakupan:'),
        ),
        findsOneWidget,
      );
      expect(find.byType(Badge), findsOneWidget);
      // Hapus filter kembali ke default Bulan Ini lewat FAB Filter Tanggal
      await tester.tap(find.byTooltip('Filter Tanggal'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Hapus Filter'));
      await tester.pumpAndSettle();
      expect(find.byType(Badge), findsNothing);

      await tester.scrollUntilVisible(
        find.text('Akun 5'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      expect(find.text('Akun 5'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.text('Label 5'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      expect(find.text('Label 5'), findsOneWidget);

      // Kembali ke HomeScreen lalu buka AnalisaUtangScreen lewat judul "Utang & Piutang"
      await tester.pageBack();
      await tester.pumpAndSettle();

      expect(find.byTooltip('Analisa Utang & Piutang'), findsOneWidget);
      await tester.ensureVisible(find.text('Utang & Piutang'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Utang & Piutang'));
      await tester.pumpAndSettle();

      expect(find.byType(AnalisaUtangScreen), findsOneWidget);
      expect(find.text('Analisa Utang & Piutang'), findsOneWidget);
      // Tab Hari Ini / Minggu Ini / Bulan Ini / Semua dihapus, diganti FAB Filter Tanggal
      expect(find.text('Hari Ini'), findsNothing);
      expect(find.text('Minggu Ini'), findsNothing);
      expect(find.text('Bulan Ini'), findsNothing);
      expect(find.text('Semua'), findsNothing);
      expect(
        find.descendant(
          of: find.byType(AppBar),
          matching: find.byTooltip('Filter Tanggal'),
        ),
        findsNothing,
      );
      expect(find.byTooltip('Filter Tanggal'), findsOneWidget);
      // Dua grafik garis terpisah: Tren Utang dan Tren Piutang
      expect(find.text('Tren Utang'), findsOneWidget);
      expect(find.text('Tren Piutang'), findsOneWidget);
      expect(find.byType(BarChart), findsNothing);
      expect(find.byType(LineChart), findsNWidgets(2));

      // Uji dialog Filter Tanggal khusus bulan berjalan
      await tester.tap(find.byTooltip('Filter Tanggal'));
      await tester.pumpAndSettle();
      expect(find.text('Tanggal Spesifik'), findsOneWidget);
      expect(find.text('Rentang Tanggal'), findsOneWidget);
      await tester.tap(find.text('Batal'));
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.text('Ringkasan per Pihak (2)'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      expect(find.text('Budi'), findsWidgets);
      expect(find.text('Siti'), findsWidgets);
    },
  );

  testWidgets(
    'Fitur pull-to-peek profile sudah dihapus total dari HomeScreen',
    (WidgetTester tester) async {
      const tinyPngBase64 =
          'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==';
      final repo = _FakeDatabaseRepository()
        ..profilData = {'nama': 'Bambang', 'fotoBase64': tinyPngBase64};

      await tester.binding.setSurfaceSize(const Size(360, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        ProviderScope(
          overrides: [databaseRepositoryProvider.overrideWithValue(repo)],
          child: const MaterialApp(home: HomeScreen()),
        ),
      );
      await tester.pumpAndSettle();

      final capsuleFinder = find.byKey(const ValueKey('profile_peek_capsule'));
      expect(capsuleFinder, findsNothing);

      // Tarikan ke bawah panjang tidak lagi memunculkan pil profil
      final longGesture = await tester.startGesture(const Offset(180, 220));
      await longGesture.moveBy(const Offset(0, 320));
      await tester.pump(const Duration(milliseconds: 200));

      expect(capsuleFinder, findsNothing);
      expect(find.text('Profil aktif'), findsNothing);

      await longGesture.up();
      await tester.pumpAndSettle();
      expect(capsuleFinder, findsNothing);
    },
  );

  testWidgets(
    'Desktop (Linux/Windows) menyembunyikan pil profil pojok kiri atas, menonaktifkan pull-down, dan mengganti ikon Atur di NavigationRail dengan foto profil aktif',
    (WidgetTester tester) async {
      const tinyPngBase64 =
          'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==';
      final repo = _FakeDatabaseRepository()
        ..profilData = {'nama': 'Bambang', 'fotoBase64': tinyPngBase64};

      await tester.binding.setSurfaceSize(const Size(1200, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        ProviderScope(
          overrides: [databaseRepositoryProvider.overrideWithValue(repo)],
          child: MaterialApp(
            theme: ThemeData(platform: TargetPlatform.linux),
            home: const MainScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Pil profil pojok kiri atas tidak tampil di desktop
      final capsuleFinder = find.byKey(const ValueKey('profile_peek_capsule'));
      expect(capsuleFinder, findsNothing);

      // Ikon pengaturan di NavigationRail diganti lingkaran berisi foto profil aktif
      final navRailFinder = find.byType(NavigationRail);
      expect(navRailFinder, findsOneWidget);
      expect(
        find.descendant(of: navRailFinder, matching: find.byIcon(Icons.settings)),
        findsNothing,
      );
      final avatarFinder = find.descendant(
        of: navRailFinder,
        matching: find.byKey(const ValueKey('nav_rail_profile_avatar')),
      );
      expect(avatarFinder, findsOneWidget);
      final avatar = tester.widget<CircleAvatar>(
        find.descendant(of: avatarFinder, matching: find.byType(CircleAvatar)),
      );
      expect(avatar.backgroundImage, isA<MemoryImage>());

      final heroRect = tester.getRect(
        find.byKey(const ValueKey('month_wave_progress_paint')),
      );

      // Tarikan ke bawah tidak mengaktifkan efek pull-down di desktop
      await tester.drag(
        find.descendant(
          of: find.byType(HomeScreen),
          matching: find.byType(SingleChildScrollView),
        ),
        const Offset(0, 320),
      );
      await tester.pumpAndSettle();
      expect(capsuleFinder, findsNothing);
      expect(
        tester
            .getRect(find.byKey(const ValueKey('month_wave_progress_paint')))
            .top,
        closeTo(heroRect.top, 0.5),
      );
    },
  );

  testWidgets(
    'UtangScreen menampilkan kartu informasi lengkap dengan tanggal pelunasan dan mewajibkan pemilihan tanggal pada dialog pelunasan',
    (WidgetTester tester) async {
      final repo = _FakeDatabaseRepository();
      final now = DateTime.now();
      repo.akunList.add(AkunModel(id: 'a1', nama: 'Bank BCA'));
      repo.utangList.add(
        UtangPiutangModel(
          id: 'u_test_1',
          tipe: TipeUtangPiutang.utang,
          nominal: 350000,
          pihakTerkait: 'Rudi',
          akunId: 'a1',
          waktu: now,
          tenggatWaktu: now.add(const Duration(days: 5)),
          catatan: 'Talangan belanja',
          isLunas: false,
        ),
      );

      await tester.binding.setSurfaceSize(const Size(360, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        ProviderScope(
          overrides: [databaseRepositoryProvider.overrideWithValue(repo)],
          child: const MaterialApp(home: UtangScreen()),
        ),
      );
      await tester.pumpAndSettle();

      // 1 & 2: Verifikasi tampilan card baru lengkap beserta baris Tanggal Pelunasan
      expect(find.text('Utang'), findsOneWidget);
      expect(find.text('Aktif'), findsOneWidget);
      expect(find.text('Rp 350.000'), findsOneWidget);
      expect(find.textContaining('Utang ke: Rudi'), findsOneWidget);
      expect(find.textContaining('Akun: Bank BCA'), findsOneWidget);
      expect(find.textContaining('Catatan: Talangan belanja'), findsOneWidget);
      expect(
        find.textContaining('Tanggal Pelunasan: Belum lunas'),
        findsOneWidget,
      );

      // 3: Buka menu popup -> Pelunasan
      await tester.tap(find.byIcon(Icons.more_vert));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Pelunasan'));
      await tester.pumpAndSettle();

      expect(find.text('Pelunasan Utang'), findsOneWidget);
      // Field tanggal pelunasan awalnya kosong
      expect(find.text('Pilih tanggal pelunasan'), findsOneWidget);

      // Pilih akun pelunasan tanpa memilih tanggal -> tekan Lunas harus menampilkan validasi & dialog tetap terbuka
      await tester.tap(find.byType(DropdownButtonFormField<String>));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Bank BCA').last);
      await tester.pumpAndSettle();

      await tester.tap(find.text('Lunas'));
      await tester.pumpAndSettle();
      expect(find.text('Pelunasan Utang'), findsOneWidget);
      expect(
        find.text('Pilih tanggal pelunasan terlebih dahulu!'),
        findsOneWidget,
      );

      // Pilih tanggal pelunasan lewat DatePicker lalu simpan Lunas
      await tester.tap(find.text('Pilih tanggal pelunasan'));
      await tester.pumpAndSettle();

      // Pastikan batas minimal DatePicker adalah tanggal dibuatnya utang/piutang
      final datePicker = tester.widget<CalendarDatePicker>(
        find.byType(CalendarDatePicker),
      );
      expect(
        datePicker.firstDate,
        DateTime(now.year, now.month, now.day),
      );

      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Lunas'));
      await tester.pumpAndSettle();

      // Dialog tertutup, status card menjadi Lunas dan ringkas (hanya nominal & nama orang)
      expect(find.text('Pelunasan Utang'), findsNothing);
      expect(find.text('Lunas'), findsOneWidget);
      expect(repo.utangList.single.isLunas, isTrue);
      expect(repo.utangList.single.tanggalPelunasan, isNotNull);

      expect(find.text('Rp 350.000'), findsOneWidget);
      expect(find.text('Rudi'), findsOneWidget);
      expect(find.textContaining('Tanggal Pelunasan:'), findsNothing);
      expect(find.textContaining('Akun Pelunasan:'), findsNothing);
      expect(find.textContaining('Catatan:'), findsNothing);

      // Klik card lunas untuk memperluas dan melihat informasi lengkap
      await tester.tap(find.text('Rudi'));
      await tester.pumpAndSettle();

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
      final lunasDate = repo.utangList.single.tanggalPelunasan!;
      final formattedLunas =
          '${lunasDate.day.toString().padLeft(2, '0')} ${bulanMap[lunasDate.month]} ${lunasDate.year}';
      expect(
        find.textContaining('Tanggal Pelunasan: $formattedLunas'),
        findsOneWidget,
      );
      expect(find.textContaining('Akun Pelunasan: Bank BCA'), findsOneWidget);
      expect(find.textContaining('Catatan: Talangan belanja'), findsOneWidget);

      // Klik card lagi untuk menciutkan kembali
      await tester.tap(find.text('Rp 350.000'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Tanggal Pelunasan:'), findsNothing);
      expect(find.text('Rudi'), findsOneWidget);
    },
  );

  testWidgets(
    'Utang, Pinjam, Titip, dan Tukar Uang menampilkan data bulan berjalan dan tetap mempertahankan item belum lunas/kembali lintas bulan',
    (WidgetTester tester) async {
      final repo = _FakeDatabaseRepository();
      final now = DateTime.now();
      final prevMonth = MonthlyYearMonth(now.year, now.month).previousMonth();
      final prevDate = DateTime(prevMonth.year, prevMonth.month, 15, 10, 0);

      repo.akunList.add(AkunModel(id: 'a1', nama: 'Bank BCA'));

      // Utang: bulan ini lunas (tampil), bulan lalu lunas (sembunyi), bulan lalu belum lunas (tetap tampil)
      repo.utangList.addAll([
        UtangPiutangModel(
          id: 'u_curr_lunas',
          tipe: TipeUtangPiutang.utang,
          nominal: 100000,
          pihakTerkait: 'Utang Bulan Ini',
          akunId: 'a1',
          waktu: now,
          tenggatWaktu: now.add(const Duration(days: 2)),
          tanggalPelunasan: now,
          catatan: '',
          isLunas: true,
        ),
        UtangPiutangModel(
          id: 'u_prev_lunas',
          tipe: TipeUtangPiutang.utang,
          nominal: 200000,
          pihakTerkait: 'Utang Lama Lunas',
          akunId: 'a1',
          waktu: prevDate,
          tenggatWaktu: prevDate.add(const Duration(days: 2)),
          tanggalPelunasan: prevDate,
          catatan: '',
          isLunas: true,
        ),
        UtangPiutangModel(
          id: 'u_prev_aktif',
          tipe: TipeUtangPiutang.piutang,
          nominal: 300000,
          pihakTerkait: 'Piutang Lama Aktif',
          akunId: 'a1',
          waktu: prevDate,
          tenggatWaktu: prevDate.add(const Duration(days: 2)),
          catatan: '',
          isLunas: false,
        ),
      ]);

      // Pinjam: bulan ini selesai (tampil), bulan lalu selesai (sembunyi), bulan lalu belum kembali (tetap tampil)
      repo.pinjamList.addAll([
        PinjamBarangModel(
          id: 'p_curr_done',
          tipe: TipePinjamBarang.meminjamkan,
          namaBarang: 'Pinjam Bulan Ini',
          kuantitas: 1,
          pihakTerkait: 'Andi',
          waktu: now,
          tenggatWaktu: now.add(const Duration(days: 2)),
          tanggalKembali: now,
          catatan: '',
          isSelesai: true,
        ),
        PinjamBarangModel(
          id: 'p_prev_done',
          tipe: TipePinjamBarang.meminjamkan,
          namaBarang: 'Pinjam Lama Kembali',
          kuantitas: 1,
          pihakTerkait: 'Budi',
          waktu: prevDate,
          tenggatWaktu: prevDate.add(const Duration(days: 2)),
          tanggalKembali: prevDate,
          catatan: '',
          isSelesai: true,
        ),
        PinjamBarangModel(
          id: 'p_prev_open',
          tipe: TipePinjamBarang.dipinjamkan,
          namaBarang: 'Pinjam Lama Aktif',
          kuantitas: 1,
          pihakTerkait: 'Cici',
          waktu: prevDate,
          tenggatWaktu: prevDate.add(const Duration(days: 2)),
          catatan: '',
          isSelesai: false,
        ),
      ]);

      // Titip: bulan ini selesai (tampil), bulan lalu selesai (sembunyi), bulan lalu belum selesai (tetap tampil)
      repo.titipList.addAll([
        TitipBarangModel(
          id: 't_curr_done',
          skenario: SkenarioTitipBarang.titipLetak,
          tipe: TipeTitipBarang.menitipkan,
          namaBarang: 'Titip Bulan Ini',
          kuantitas: 1,
          pihakTerkait: 'Dedi',
          waktu: now,
          tenggatWaktu: now.add(const Duration(days: 2)),
          catatan: '',
          isSelesai: true,
        ),
        TitipBarangModel(
          id: 't_prev_done',
          skenario: SkenarioTitipBarang.titipLetak,
          tipe: TipeTitipBarang.menitipkan,
          namaBarang: 'Titip Lama Selesai',
          kuantitas: 1,
          pihakTerkait: 'Eka',
          waktu: prevDate,
          tenggatWaktu: prevDate.add(const Duration(days: 2)),
          catatan: '',
          isSelesai: true,
        ),
        TitipBarangModel(
          id: 't_prev_open',
          skenario: SkenarioTitipBarang.titipBeli,
          tipe: TipeTitipBarang.dititipkan,
          namaBarang: 'Titip Lama Belum Lunas',
          kuantitas: 1,
          pihakTerkait: 'Fajar',
          nominal: 50000,
          sudahDibeli: true,
          sudahLunas: false,
          waktu: prevDate,
          tenggatWaktu: prevDate.add(const Duration(days: 2)),
          catatan: '',
          isSelesai: false,
        ),
      ]);

      repo.akunList.add(AkunModel(id: 'a2', nama: 'Dompet Tunai'));

      // Tukar Uang: hanya bulan berjalan
      repo.tukarList.addAll([
        TukarUangModel(
          id: 'tk_curr',
          pelaku: PelakuTukarUang.sayaMenukar,
          nominal: 120000,
          pihakTerkait: 'Tukar Bulan Ini',
          akunDiberikanId: 'a1',
          akunDiterimaId: 'a2',
          waktu: now,
          catatan: 'Uang pecah untuk parkir',
        ),
        TukarUangModel(
          id: 'tk_prev_open',
          pelaku: PelakuTukarUang.orangLainMenukar,
          nominal: 250000,
          pihakTerkait: 'Tukar Bulan Lalu',
          akunDiberikanId: 'a1',
          akunDiterimaId: 'a2',
          waktu: prevDate,
          catatan: '',
        ),
      ]);

      // 1. UtangScreen
      await tester.pumpWidget(
        ProviderScope(
          overrides: [databaseRepositoryProvider.overrideWithValue(repo)],
          child: const MaterialApp(home: UtangScreen()),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('Utang Bulan Ini'), findsOneWidget);
      expect(find.textContaining('Piutang Lama Aktif'), findsOneWidget);
      expect(find.textContaining('Utang Lama Lunas'), findsNothing);

      // 2. PinjamScreen
      await tester.pumpWidget(
        ProviderScope(
          overrides: [databaseRepositoryProvider.overrideWithValue(repo)],
          child: const MaterialApp(home: PinjamScreen()),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Pinjam Bulan Ini'), findsOneWidget);
      expect(find.text('Pinjam Lama Aktif'), findsOneWidget);
      expect(find.text('Pinjam Lama Kembali'), findsNothing);

      // 3. TitipScreen
      await tester.pumpWidget(
        ProviderScope(
          overrides: [databaseRepositoryProvider.overrideWithValue(repo)],
          child: const MaterialApp(home: TitipScreen()),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Titip Bulan Ini'), findsOneWidget);
      expect(find.text('Titip Lama Belum Lunas'), findsOneWidget);
      expect(find.text('Titip Lama Selesai'), findsNothing);

      // 4. TukarUangScreen
      await tester.binding.setSurfaceSize(const Size(360, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        ProviderScope(
          overrides: [databaseRepositoryProvider.overrideWithValue(repo)],
          child: const MaterialApp(home: TukarUangScreen()),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('Tukar Bulan Ini'), findsOneWidget);
      expect(find.textContaining('Tukar Bulan Lalu'), findsNothing);
      // Secara default kartu Tukar Uang dalam keadaan collapse dengan ikon penanda tipe
      expect(find.byIcon(Icons.swap_horiz_rounded), findsWidgets);
      expect(find.textContaining('Diberikan dari: Bank BCA'), findsNothing);

      // Klik kartu untuk expand dan melihat seluruh informasi lengkap
      await tester.tap(find.textContaining('Tukar Bulan Ini'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Diberikan dari: Bank BCA'), findsOneWidget);
      expect(find.textContaining('Diterima ke: Dompet Tunai'), findsOneWidget);
      expect(find.textContaining('Dicatat: '), findsOneWidget);
      expect(
        find.textContaining('Catatan: Uang pecah untuk parkir'),
        findsOneWidget,
      );
      // Sistem status Selesai / Proses sudah dihapus dari Tukar Uang
      expect(find.text('Proses'), findsNothing);
      expect(find.text('Selesai'), findsNothing);
      expect(find.text('Tandai Selesai'), findsNothing);
      // Mengklik card tidak memunculkan popup dialog detail
      await tester.tap(find.textContaining('Tukar Bulan Ini'));
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);
    },
  );

  testWidgets(
    'Header Pinjam Barang, Titip Barang, dan Tukar Uang di HomeScreen membuka halaman Analisa masing-masing',
    (WidgetTester tester) async {
      final repo = _FakeDatabaseRepository();
      final now = DateTime.now();

      repo.pinjamList.add(
        PinjamBarangModel(
          id: 'ap1',
          tipe: TipePinjamBarang.meminjamkan,
          namaBarang: 'Kabel HDMI',
          kuantitas: 2,
          pihakTerkait: 'Dedi',
          waktu: now,
          tenggatWaktu: now.add(const Duration(days: 3)),
          catatan: 'Rapat',
          isSelesai: false,
        ),
      );
      repo.titipList.add(
        TitipBarangModel(
          id: 'at1',
          skenario: SkenarioTitipBarang.titipBeli,
          tipe: TipeTitipBarang.dititipkan,
          namaBarang: 'Kopi',
          kuantitas: 1,
          pihakTerkait: 'Sari',
          nominal: 40000,
          sudahDibeli: true,
          sudahLunas: false,
          waktu: now,
          tenggatWaktu: now.add(const Duration(days: 2)),
          catatan: '',
          isSelesai: false,
        ),
      );
      repo.tukarList.add(
        TukarUangModel(
          id: 'ak1',
          pelaku: PelakuTukarUang.sayaMenukar,
          nominal: 200000,
          pihakTerkait: 'Andi',
          akunDiberikanId: 'a1',
          akunDiterimaId: 'a2',
          waktu: now,
          catatan: '',
        ),
      );

      await tester.binding.setSurfaceSize(const Size(360, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        ProviderScope(
          overrides: [databaseRepositoryProvider.overrideWithValue(repo)],
          child: const MaterialApp(home: HomeScreen()),
        ),
      );
      await tester.pumpAndSettle();

      // 1. Pinjam Barang -> AnalisaPinjamScreen
      await tester.scrollUntilVisible(
        find.text('Pinjam Barang'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Pinjam Barang'));
      await tester.pumpAndSettle();
      expect(find.byType(AnalisaPinjamScreen), findsOneWidget);
      expect(find.text('Analisa Pinjam Barang'), findsOneWidget);
      expect(find.byTooltip('Filter Tanggal'), findsOneWidget);
      expect(find.text('Tren Meminjamkan'), findsOneWidget);
      expect(find.byType(LineChart), findsWidgets);
      await tester.pageBack();
      await tester.pumpAndSettle();

      // 2. Titip Barang -> AnalisaTitipScreen
      await tester.scrollUntilVisible(
        find.text('Titip Barang'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Titip Barang'));
      await tester.pumpAndSettle();
      expect(find.byType(AnalisaTitipScreen), findsOneWidget);
      expect(find.text('Analisa Titip Barang'), findsOneWidget);
      expect(find.byTooltip('Filter Tanggal'), findsOneWidget);
      expect(find.text('Tren Titip Beli'), findsOneWidget);
      expect(find.byType(LineChart), findsWidgets);
      await tester.pageBack();
      await tester.pumpAndSettle();

      // 3. Tukar Uang -> AnalisaTukarScreen
      await tester.scrollUntilVisible(
        find.text('Tukar Uang'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Tukar Uang'));
      await tester.pumpAndSettle();
      expect(find.byType(AnalisaTukarScreen), findsOneWidget);
      expect(find.text('Analisa Tukar Uang'), findsOneWidget);
      expect(find.byTooltip('Filter Tanggal'), findsOneWidget);
      expect(find.text('Tren Saya Menukar'), findsOneWidget);
      expect(find.text('Masih Berjalan'), findsNothing);
      expect(find.byType(LineChart), findsWidgets);
    },
  );

  testWidgets(
    'FormTukarUangScreen menghapus tanggal & arah Cash-Digital, menyediakan akun Diberikan dari & Diterima ke, serta terpisah dari transaksi/utang',
    (WidgetTester tester) async {
      final repo = _FakeDatabaseRepository();
      repo.akunList.addAll([
        AkunModel(id: 'a1', nama: 'Dompet Tunai'),
        AkunModel(id: 'a2', nama: 'Bank BCA'),
      ]);

      await tester.binding.setSurfaceSize(const Size(360, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        ProviderScope(
          overrides: [databaseRepositoryProvider.overrideWithValue(repo)],
          child: const MaterialApp(
            home: FormTukarUangScreen(pelaku: PelakuTukarUang.sayaMenukar),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // 1 & 3: Tersedia field "Tanggal penukaran", tanpa Tenggat Penyelesaian maupun Arah Penukaran Cash-Digital
      expect(find.text('Tanggal penukaran'), findsOneWidget);
      expect(find.text('Tenggat Penyelesaian'), findsNothing);
      expect(find.text('Arah Penukaran'), findsNothing);
      expect(find.text('Cash → Digital'), findsNothing);
      expect(find.text('Digital → Cash'), findsNothing);

      // 2: Tersedia dua field akun "Diberikan dari" dan "Diterima ke"
      expect(find.text('Diberikan dari'), findsOneWidget);
      expect(find.text('Diterima ke'), findsOneWidget);

      await tester.enterText(
        find.widgetWithText(TextField, 'Nominal (Rp)'),
        '150000',
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'Menukar dengan (Nama)'),
        'Budi',
      );

      final dropdowns = find.byType(DropdownButtonFormField<String>);
      expect(dropdowns, findsNWidgets(2));

      // Pilih Diberikan dari = Dompet Tunai
      await tester.tap(dropdowns.at(0));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Dompet Tunai').last);
      await tester.pumpAndSettle();

      // Pilih Diterima ke = Bank BCA
      await tester.tap(dropdowns.at(1));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Bank BCA').last);
      await tester.pumpAndSettle();

      await tester.tap(find.text('Simpan'));
      await tester.pumpAndSettle();

      // Tersimpan hanya di tukarList, terpisah murni dari transaksi & utang-piutang
      expect(repo.tukarList.length, 1);
      expect(repo.tukarList.single.nominal, 150000);
      expect(repo.tukarList.single.pihakTerkait, 'Budi');
      expect(repo.tukarList.single.akunDiberikanId, 'a1');
      expect(repo.tukarList.single.akunDiterimaId, 'a2');
      expect(repo.transaksiList, isEmpty);
      expect(repo.utangList, isEmpty);
    },
  );

  testWidgets(
    'Form Titip Beli menghapus checkbox pembelian/pelunasan dan mengembalikan tenggat waktu termasuk untuk Saya Dititipkan',
    (WidgetTester tester) async {
      final repo = _FakeDatabaseRepository();

      await tester.binding.setSurfaceSize(const Size(360, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      // 1. Verifikasi FormTitipBarangScreen untuk Titip Beli + Saya Dititipkan
      await tester.pumpWidget(
        ProviderScope(
          overrides: [databaseRepositoryProvider.overrideWithValue(repo)],
          child: const MaterialApp(
            home: FormTitipBarangScreen(
              skenario: SkenarioTitipBarang.titipBeli,
              tipe: TipeTitipBarang.dititipkan,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Checkbox pembelian & pelunasan dihapus dari form Titip Beli
      expect(find.text('Barang sudah dibelikan'), findsNothing);
      expect(find.text('Pelunasan selesai'), findsNothing);
      // Field Tenggat Pembelian / Pelunasan kembali tersedia untuk Saya Dititipkan
      await tester.scrollUntilVisible(
        find.text('Tenggat Pembelian / Pelunasan'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Tenggat Pembelian / Pelunasan'), findsOneWidget);

      // Cek juga untuk Saya Menitipkan: checkbox tetap tidak ada & tenggat tetap ada
      await tester.scrollUntilVisible(
        find.text('Saya Menitipkan'),
        -200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('Saya Menitipkan'));
      await tester.pumpAndSettle();
      expect(find.text('Barang sudah dibelikan'), findsNothing);
      expect(find.text('Pelunasan selesai'), findsNothing);
      await tester.scrollUntilVisible(
        find.text('Tenggat Pembelian / Pelunasan'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Tenggat Pembelian / Pelunasan'), findsOneWidget);

      // Kembali ke Saya Dititipkan lalu simpan
      await tester.scrollUntilVisible(
        find.text('Saya Dititipkan'),
        -200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('Saya Dititipkan'));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.widgetWithText(TextField, 'Nama Barang'),
        'Kopi Gula Aren',
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'Dititipi beli oleh (Nama)'),
        'Sinta',
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'Nominal / Harga Barang (Rp)'),
        '25000',
      );
      await tester.scrollUntilVisible(
        find.text('Simpan'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(find.text('Simpan'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Simpan'));
      await tester.pumpAndSettle();

      expect(repo.titipList.length, 1);
      final saved = repo.titipList.single;
      expect(saved.sudahDibeli, isFalse);
      expect(saved.sudahLunas, isFalse);
      expect(saved.isSelesai, isFalse);

      // 2. Uji item Titip Beli + Saya Dititipkan yang melewati tenggat kembali dianggap terlambat
      final now = DateTime.now();
      final overdueDate = now.subtract(const Duration(days: 5));
      repo.titipList[0] = saved.copyWith(
        waktu: DateTime(now.year, now.month, 1),
        tenggatWaktu: overdueDate,
        sudahDibeli: true,
        sudahLunas: false,
      );

      final summary = MonthlyDashboardSummary.fromData(
        period: MonthlyYearMonth(now.year, now.month),
        referenceNow: now,
        transaksiList: const [],
        utangList: const [],
        pinjamList: const [],
        titipList: repo.titipList,
        tukarList: const [],
        akunList: const [],
        labelList: const [],
      );
      expect(summary.titipAktifCount, 1);
      expect(summary.titipTerlambatCount, 1);

      // TitipScreen: menampilkan status Terlambat dan Tenggat di card, tanpa popup dialog saat diklik
      await tester.pumpWidget(
        ProviderScope(
          key: UniqueKey(),
          overrides: [databaseRepositoryProvider.overrideWithValue(repo)],
          child: const MaterialApp(home: TitipScreen()),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Kopi Gula Aren'), findsOneWidget);
      expect(find.text('Terlambat'), findsOneWidget);
      expect(find.textContaining('Tenggat:'), findsOneWidget);

      await tester.tap(find.text('Kopi Gula Aren'));
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);

      // 3. AnalisaTitipScreen: menampilkan keterlambatan hari untuk item yang melewati tenggat
      await tester.pumpWidget(
        ProviderScope(
          key: UniqueKey(),
          overrides: [databaseRepositoryProvider.overrideWithValue(repo)],
          child: const MaterialApp(home: AnalisaTitipScreen()),
        ),
      );
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.textContaining('Terlambat '),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.textContaining('Terlambat '), findsOneWidget);
    },
  );

  testWidgets(
    'Banner terlambat di HomeScreen merinci catatan yang terlambat dan membuka halaman terkait saat diklik',
    (WidgetTester tester) async {
      final repo = _FakeDatabaseRepository();
      final now = DateTime.now();
      final createdAt = now.subtract(const Duration(days: 10));

      repo.utangList.add(
        UtangPiutangModel(
          id: 'ov_u1',
          tipe: TipeUtangPiutang.utang,
          nominal: 250000,
          pihakTerkait: 'Budi',
          waktu: createdAt,
          tenggatWaktu: now.subtract(const Duration(days: 4)),
          catatan: '',
          isLunas: false,
        ),
      );
      repo.pinjamList.add(
        PinjamBarangModel(
          id: 'ov_p1',
          tipe: TipePinjamBarang.meminjamkan,
          namaBarang: 'Bor Listrik',
          kuantitas: 1,
          pihakTerkait: 'Rudi',
          waktu: createdAt,
          tenggatWaktu: now.subtract(const Duration(days: 2)),
          catatan: '',
          isSelesai: false,
        ),
      );
      repo.titipList.add(
        TitipBarangModel(
          id: 'ov_t1',
          skenario: SkenarioTitipBarang.titipBeli,
          tipe: TipeTitipBarang.dititipkan,
          namaBarang: 'Kopi Susu',
          kuantitas: 2,
          pihakTerkait: 'Sari',
          nominal: 45000,
          sudahDibeli: true,
          sudahLunas: false,
          waktu: createdAt,
          tenggatWaktu: now.subtract(const Duration(days: 1)),
          catatan: '',
          isSelesai: false,
        ),
      );

      await tester.binding.setSurfaceSize(const Size(360, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        ProviderScope(
          overrides: [databaseRepositoryProvider.overrideWithValue(repo)],
          child: const MaterialApp(home: HomeScreen()),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.text('3 catatan melewati tenggat waktu:'),
        findsOneWidget,
      );
      expect(find.text('Utang • Budi'), findsOneWidget);
      expect(find.text('Pinjam • Bor Listrik (Rudi)'), findsOneWidget);
      expect(find.text('Titip Beli • Kopi Susu (Sari)'), findsOneWidget);

      // Klik item Utang -> UtangScreen
      await tester.tap(find.text('Utang • Budi'));
      await tester.pumpAndSettle();
      expect(find.byType(UtangScreen), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();

      // Klik item Pinjam -> PinjamScreen
      await tester.tap(find.text('Pinjam • Bor Listrik (Rudi)'));
      await tester.pumpAndSettle();
      expect(find.byType(PinjamScreen), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();

      // Klik item Titip -> TitipScreen
      await tester.tap(find.text('Titip Beli • Kopi Susu (Sari)'));
      await tester.pumpAndSettle();
      expect(find.byType(TitipScreen), findsOneWidget);
    },
  );

  testWidgets(
    'Pembukuan bulanan manual dihapus; catatan bulan lalu otomatis membeku dan modifikasi mewajibkan 2x konfirmasi',
    (WidgetTester tester) async {
      final repo = _FakeDatabaseRepository();
      final now = DateTime.now();
      final prevMonth = DateTime(now.year, now.month - 1, 15, 10, 0);

      // Verifikasi logika MonthlyFreezeGuard
      expect(MonthlyFreezeGuard.isFrozen(prevMonth, now: now), isTrue);
      expect(MonthlyFreezeGuard.isFrozen(now, now: now), isFalse);

      repo.akunList.addAll([
        AkunModel(id: 'a1', nama: 'Bank BCA'),
        AkunModel(id: 'a2', nama: 'Dompet Tunai'),
      ]);
      repo.labelList.add(LabelModel(id: 'l1', nama: 'Makan'));

      repo.transaksiList.add(
        TransaksiModel(
          id: 'tx_prev',
          tipe: TipeTransaksi.pengeluaran,
          nominal: 50000,
          akunSumberId: 'a1',
          labelId: 'l1',
          waktu: prevMonth,
          catatan: 'Makan Bulan Lalu',
        ),
      );
      repo.utangList.add(
        UtangPiutangModel(
          id: 'ut_prev',
          tipe: TipeUtangPiutang.utang,
          nominal: 150000,
          pihakTerkait: 'Budi Lama',
          akunId: 'a1',
          waktu: prevMonth,
          tenggatWaktu: now.add(const Duration(days: 5)),
          catatan: 'Utang Beku',
          isLunas: false,
        ),
      );
      repo.pinjamList.add(
        PinjamBarangModel(
          id: 'pj_prev',
          tipe: TipePinjamBarang.meminjamkan,
          namaBarang: 'Tangga Lipat',
          kuantitas: 1,
          pihakTerkait: 'Dedi',
          waktu: prevMonth,
          tenggatWaktu: now.add(const Duration(days: 5)),
          catatan: '',
          isSelesai: false,
        ),
      );
      repo.titipList.add(
        TitipBarangModel(
          id: 'tt_prev',
          skenario: SkenarioTitipBarang.titipLetak,
          tipe: TipeTitipBarang.menitipkan,
          namaBarang: 'Helm Lama',
          kuantitas: 1,
          pihakTerkait: 'Sari',
          tujuanAkhir: TujuanTitipLetak.diambilKembali,
          waktu: prevMonth,
          tenggatWaktu: now.add(const Duration(days: 5)),
          catatan: '',
          isSelesai: false,
        ),
      );
      repo.tukarList.add(
        TukarUangModel(
          id: 'tk_prev',
          pelaku: PelakuTukarUang.sayaMenukar,
          nominal: 100000,
          pihakTerkait: 'Rudi',
          akunDiberikanId: 'a1',
          akunDiterimaId: 'a2',
          waktu: prevMonth,
          catatan: 'Pecahan',
        ),
      );

      await tester.binding.setSurfaceSize(const Size(360, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      // 1. AturScreen tidak lagi memuat menu Pembukuan Bulanan
      await tester.pumpWidget(
        ProviderScope(
          key: UniqueKey(),
          overrides: [databaseRepositoryProvider.overrideWithValue(repo)],
          child: const MaterialApp(home: AturScreen()),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Pembukuan Bulanan'), findsNothing);

      // 2. Transaksi bulan lalu (beku): ikon beku muncul, edit & hapus butuh 2x konfirmasi
      await tester.pumpWidget(
        ProviderScope(
          key: UniqueKey(),
          overrides: [
            databaseRepositoryProvider.overrideWithValue(repo),
            selectedDateProvider.overrideWith((ref) => prevMonth),
          ],
          child: const MaterialApp(home: TransaksiScreen()),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Makan Bulan Lalu'), findsOneWidget);
      expect(find.byIcon(Icons.ac_unit_rounded), findsOneWidget);

      // Edit Tahap 1/2 -> Batal: tidak membuka FormTransaksiScreen
      await tester.tap(find.text('Makan Bulan Lalu'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Edit'));
      await tester.pumpAndSettle();
      expect(find.text('Catatan Sudah Membeku (1/2)'), findsOneWidget);
      await tester.tap(find.text('Batal'));
      await tester.pumpAndSettle();
      expect(find.byType(FormTransaksiScreen), findsNothing);

      // Edit Tahap 1/2 Lanjutkan -> Tahap 2/2 Ya, Edit -> membuka FormTransaksiScreen
      await tester.tap(find.text('Makan Bulan Lalu'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Edit'));
      await tester.pumpAndSettle();
      expect(find.text('Catatan Sudah Membeku (1/2)'), findsOneWidget);
      await tester.tap(find.text('Lanjutkan'));
      await tester.pumpAndSettle();
      expect(find.text('Konfirmasi Akhir (2/2)'), findsOneWidget);
      await tester.tap(find.text('Ya, Edit'));
      await tester.pumpAndSettle();
      expect(find.byType(FormTransaksiScreen), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();

      await tester.tap(find.text('Makan Bulan Lalu'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Hapus'));
      await tester.pumpAndSettle();

      // Tahap 1/2 -> Batal: tidak terhapus
      expect(find.text('Catatan Sudah Membeku (1/2)'), findsOneWidget);
      await tester.tap(find.text('Batal'));
      await tester.pumpAndSettle();
      expect(repo.transaksiList.length, 1);

      // Ulangi Hapus -> Tahap 1/2 Lanjutkan -> Tahap 2/2 Ya, Hapus -> terhapus
      await tester.tap(find.text('Makan Bulan Lalu'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Hapus'));
      await tester.pumpAndSettle();
      expect(find.text('Catatan Sudah Membeku (1/2)'), findsOneWidget);
      await tester.tap(find.text('Lanjutkan'));
      await tester.pumpAndSettle();
      expect(find.text('Konfirmasi Akhir (2/2)'), findsOneWidget);
      await tester.tap(find.text('Ya, Hapus'));
      await tester.pumpAndSettle();
      expect(repo.transaksiList, isEmpty);

      // 3. Utang bulan lalu yang belum lunas TIDAK beku: tidak ada ikon beku & hapus pakai dialog normal
      await tester.pumpWidget(
        ProviderScope(
          key: UniqueKey(),
          overrides: [databaseRepositoryProvider.overrideWithValue(repo)],
          child: const MaterialApp(home: UtangScreen()),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('Budi Lama'), findsOneWidget);
      expect(find.byIcon(Icons.ac_unit_rounded), findsNothing);
      await tester.tap(find.byIcon(Icons.more_vert));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Hapus'));
      await tester.pumpAndSettle();
      expect(find.text('Catatan Sudah Membeku (1/2)'), findsNothing);
      expect(find.text('Konfirmasi Hapus'), findsOneWidget);
      await tester.tap(find.text('Hapus'));
      await tester.pumpAndSettle();
      expect(repo.utangList, isEmpty);

      // 4. Pinjam bulan lalu yang belum selesai TIDAK beku: edit via form langsung tersimpan tanpa 2x konfirmasi
      await tester.pumpWidget(
        ProviderScope(
          key: UniqueKey(),
          overrides: [databaseRepositoryProvider.overrideWithValue(repo)],
          child: MaterialApp(
            home: FormPinjamBarangScreen(
              tipe: TipePinjamBarang.meminjamkan,
              dataEdit: repo.pinjamList.single,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.enterText(
        find.widgetWithText(TextField, 'Nama Barang'),
        'Tangga Lipat Baru',
      );
      await tester.scrollUntilVisible(
        find.text('Simpan'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(find.text('Simpan'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Simpan'));
      await tester.pumpAndSettle();
      expect(find.text('Catatan Sudah Membeku (1/2)'), findsNothing);
      expect(repo.pinjamList.single.namaBarang, 'Tangga Lipat Baru');

      // 5. Titip bulan lalu yang belum selesai TIDAK beku: tidak ada ikon beku & toggle selesai tanpa 2x konfirmasi
      await tester.pumpWidget(
        ProviderScope(
          key: UniqueKey(),
          overrides: [databaseRepositoryProvider.overrideWithValue(repo)],
          child: const MaterialApp(home: TitipScreen()),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Helm Lama'), findsOneWidget);
      expect(find.byIcon(Icons.ac_unit_rounded), findsNothing);
      await tester.tap(find.byType(PopupMenuButton<String>).first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Tandai Sudah Diambil'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Pilih tanggal pengambilan'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Simpan'));
      await tester.pumpAndSettle();
      expect(find.text('Catatan Sudah Membeku (1/2)'), findsNothing);
      expect(repo.titipList.single.isSelesai, isTrue);

      // Setelah selesai, catatan bulan lalu baru berstatus beku (ikon beku muncul saat melihat bulan lalu)
      await tester.pumpWidget(
        ProviderScope(
          key: UniqueKey(),
          overrides: [
            databaseRepositoryProvider.overrideWithValue(repo),
            titipSelectedMonthProvider.overrideWith((ref) => prevMonth),
          ],
          child: const MaterialApp(home: TitipScreen()),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Helm Lama'), findsOneWidget);
      expect(find.byIcon(Icons.ac_unit_rounded), findsOneWidget);

      // 6. Tukar Uang bulan lalu (beku): edit via form minta 2x konfirmasi
      await tester.pumpWidget(
        ProviderScope(
          key: UniqueKey(),
          overrides: [databaseRepositoryProvider.overrideWithValue(repo)],
          child: MaterialApp(
            home: FormTukarUangScreen(
              pelaku: PelakuTukarUang.sayaMenukar,
              dataEdit: repo.tukarList.single,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.enterText(
        find.widgetWithText(TextField, 'Menukar dengan (Nama)'),
        'Rudi Edit',
      );
      await tester.scrollUntilVisible(
        find.text('Simpan'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(find.text('Simpan'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Simpan'));
      await tester.pumpAndSettle();
      expect(find.text('Catatan Sudah Membeku (1/2)'), findsOneWidget);
      await tester.tap(find.text('Lanjutkan'));
      await tester.pumpAndSettle();
      expect(find.text('Konfirmasi Akhir (2/2)'), findsOneWidget);
      await tester.tap(find.text('Ya, Simpan Perubahan'));
      await tester.pumpAndSettle();
      expect(repo.tukarList.single.pihakTerkait, 'Rudi Edit');
    },
  );

  testWidgets(
    'Sistem label terpisah untuk pengeluaran & pemasukan, dan dihapus pada transfer antarakun',
    (WidgetTester tester) async {
      final repo = _FakeDatabaseRepository();
      final now = DateTime.now();

      repo.akunList.addAll([
        AkunModel(id: 'a1', nama: 'BCA'),
        AkunModel(id: 'a2', nama: 'Dompet'),
      ]);
      repo.labelList.addAll([
        LabelModel(
          id: 'l_out_1',
          nama: 'Makan',
          tipe: TipeLabel.pengeluaran,
        ),
        LabelModel(
          id: 'l_in_1',
          nama: 'Gaji',
          tipe: TipeLabel.pemasukan,
        ),
      ]);

      // 1. KelolaLabelScreen memisahkan tab Pengeluaran & Pemasukan
      await tester.pumpWidget(
        ProviderScope(
          key: UniqueKey(),
          overrides: [databaseRepositoryProvider.overrideWithValue(repo)],
          child: const MaterialApp(home: KelolaLabelScreen()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Pengeluaran'), findsOneWidget);
      expect(find.text('Pemasukan'), findsOneWidget);
      expect(find.text('Makan'), findsOneWidget);
      expect(find.text('Gaji'), findsNothing);

      // Tambah label "Lainnya" di tab Pengeluaran
      await tester.tap(find.byType(FloatingActionButton));
      await tester.pumpAndSettle();
      expect(find.text('Tambah Label Pengeluaran'), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'Lainnya');
      await tester.tap(find.text('Simpan'));
      await tester.pumpAndSettle();
      expect(find.text('Lainnya'), findsOneWidget);

      // Pindah ke tab Pemasukan -> hanya tampil label pemasukan & boleh pakai nama "Lainnya" lagi
      await tester.tap(find.text('Pemasukan'));
      await tester.pumpAndSettle();
      expect(find.text('Gaji'), findsOneWidget);
      expect(find.text('Makan'), findsNothing);

      await tester.tap(find.byType(FloatingActionButton));
      await tester.pumpAndSettle();
      expect(find.text('Tambah Label Pemasukan'), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'Lainnya');
      await tester.tap(find.text('Simpan'));
      await tester.pumpAndSettle();
      expect(find.text('Lainnya'), findsOneWidget);
      expect(
        repo.labelList.where((l) => l.tipe == TipeLabel.pengeluaran).length,
        2,
      );
      expect(
        repo.labelList.where((l) => l.tipe == TipeLabel.pemasukan).length,
        2,
      );

      // 2. Form Pengeluaran hanya menampilkan label pengeluaran
      await tester.pumpWidget(
        ProviderScope(
          key: UniqueKey(),
          overrides: [databaseRepositoryProvider.overrideWithValue(repo)],
          child: const MaterialApp(
            home: FormTransaksiScreen(tipeTransaksi: TipeTransaksi.pengeluaran),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Label Pengeluaran'), findsOneWidget);
      expect(find.text('Makan'), findsOneWidget);
      expect(find.text('Gaji'), findsNothing);

      // 3. Form Pemasukan hanya menampilkan label pemasukan
      await tester.pumpWidget(
        ProviderScope(
          key: UniqueKey(),
          overrides: [databaseRepositoryProvider.overrideWithValue(repo)],
          child: const MaterialApp(
            home: FormTransaksiScreen(tipeTransaksi: TipeTransaksi.pemasukan),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Label Pemasukan'), findsOneWidget);
      expect(find.text('Gaji'), findsOneWidget);
      expect(find.text('Makan'), findsNothing);

      // 4. Form Transfer Antar Akun tidak menampilkan sistem label dan bisa disimpan tanpa label
      await tester.pumpWidget(
        ProviderScope(
          key: UniqueKey(),
          overrides: [databaseRepositoryProvider.overrideWithValue(repo)],
          child: const MaterialApp(
            home: FormTransaksiScreen(tipeTransaksi: TipeTransaksi.transfer),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Label Pengeluaran'), findsNothing);
      expect(find.text('Label Pemasukan'), findsNothing);
      expect(find.byType(FilterChip), findsNothing);
      expect(find.text('Makan'), findsNothing);
      expect(find.text('Gaji'), findsNothing);

      await tester.enterText(
        find.widgetWithText(TextField, 'Nominal (Rp)'),
        '150000',
      );
      await tester.tap(
        find.widgetWithText(DropdownButtonFormField<String>, 'Akun Sumber'),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('BCA').last);
      await tester.pumpAndSettle();

      await tester.tap(
        find.widgetWithText(DropdownButtonFormField<String>, 'Akun Tujuan'),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Dompet').last);
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.text('Simpan'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('Simpan'));
      await tester.pumpAndSettle();

      expect(repo.transaksiList.length, 1);
      expect(repo.transaksiList.single.tipe, TipeTransaksi.transfer);
      expect(repo.transaksiList.single.labelId, isNull);

      // 5. MonthlyDashboardSummary memisahkan label pengeluaran/pemasukan & mengabaikan label di transfer
      repo.transaksiList.addAll([
        TransaksiModel(
          id: 'tx_out',
          tipe: TipeTransaksi.pengeluaran,
          nominal: 50000,
          akunSumberId: 'a1',
          labelId: 'l_out_1',
          waktu: now,
          catatan: 'Makan siang',
        ),
        TransaksiModel(
          id: 'tx_in',
          tipe: TipeTransaksi.pemasukan,
          nominal: 5000000,
          akunTujuanId: 'a1',
          labelId: 'l_in_1',
          waktu: now,
          catatan: 'Gaji bulanan',
        ),
      ]);

      final summary = MonthlyDashboardSummary.fromData(
        period: MonthlyYearMonth(now.year, now.month),
        referenceNow: now,
        transaksiList: repo.transaksiList,
        akunList: repo.akunList,
        labelList: repo.labelList,
        utangList: const [],
        pinjamList: const [],
        titipList: const [],
        tukarList: const [],
      );
      expect(summary.labelPengeluaranSummaries.length, 1);
      expect(summary.labelPengeluaranSummaries.single.nama, 'Makan');
      expect(summary.labelPemasukanSummaries.length, 1);
      expect(summary.labelPemasukanSummaries.single.nama, 'Gaji');
      expect(summary.labelSummaries.length, 2);

      // 6. Backup & restore mempertahankan tipe label dan tidak menyertakan label di transfer
      final backupService = BackupService(repo);
      final encrypted = await backupService.generateEncryptedJson('pw123456');
      await repo.resetDatabase();
      await backupService.restoreFromEncryptedString(encrypted, 'pw123456');

      final restoredLabels = await repo.getSemuaLabel();
      expect(
        restoredLabels.where((l) => l.tipe == TipeLabel.pengeluaran).length,
        2,
      );
      expect(
        restoredLabels.where((l) => l.tipe == TipeLabel.pemasukan).length,
        2,
      );
      final restoredTransfer = (await repo.getSemuaTransaksi()).firstWhere(
        (t) => t.tipe == TipeTransaksi.transfer,
      );
      expect(restoredTransfer.labelId, isNull);
    },
  );

  testWidgets(
    'KelolaLabelScreen: 2 kolom compact di ponsel, fade overflow, long-press FAB Edit & Hapus, edit 1 saja, hapus batch maks 5',
    (WidgetTester tester) async {
      final repo = _FakeDatabaseRepository();
      for (int i = 1; i <= 6; i++) {
        repo.labelList.add(
          LabelModel(
            id: 'l$i',
            nama: 'Label Sangat $i',
            tipe: TipeLabel.pengeluaran,
          ),
        );
      }

      await tester.binding.setSurfaceSize(const Size(360, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        ProviderScope(
          overrides: [databaseRepositoryProvider.overrideWithValue(repo)],
          child: const MaterialApp(home: KelolaLabelScreen()),
        ),
      );
      await tester.pumpAndSettle();

      // 1. Tidak ada PopupMenuButton / titik tiga dan jumlah label tampil
      expect(find.byIcon(Icons.more_vert), findsNothing);
      expect(find.byType(PopupMenuButton<String>), findsNothing);
      expect(find.text('Total 6 label'), findsOneWidget);
      expect(find.text('6 label pengeluaran'), findsOneWidget);

      // 5 & 6. Layar ponsel (360dp) memakai 2 kolom compact dengan efek fade overflow
      final gridView = tester.widget<GridView>(find.byType(GridView));
      final delegate =
          gridView.gridDelegate as SliverGridDelegateWithFixedCrossAxisCount;
      expect(delegate.crossAxisCount, 2);
      expect(delegate.mainAxisExtent, lessThanOrEqualTo(60));

      final labelTextWidget = tester.widget<Text>(find.text('Label Sangat 1'));
      expect(labelTextWidget.overflow, TextOverflow.fade);
      expect(labelTextWidget.maxLines, 1);
      expect(labelTextWidget.softWrap, isFalse);

      // Awalnya tombol plus tampil, FAB Edit & Hapus belum tampil
      expect(find.byIcon(Icons.add), findsOneWidget);
      expect(find.text('Edit'), findsNothing);
      expect(find.text('Hapus'), findsNothing);

      // 2. Tekan lama 1 label -> tombol plus hilang, muncul FAB Edit & Hapus
      await tester.longPress(find.text('Label Sangat 1'));
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.add), findsNothing);
      expect(find.text('Edit'), findsOneWidget);
      expect(find.text('Hapus'), findsOneWidget);
      expect(find.text('1/5 dipilih'), findsOneWidget);

      // 3. Edit 1 label berfungsi
      await tester.tap(find.text('Edit'));
      await tester.pumpAndSettle();
      expect(find.text('Edit Label Pengeluaran'), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'Label Diubah');
      await tester.tap(find.text('Simpan'));
      await tester.pumpAndSettle();
      expect(find.text('Label Diubah'), findsOneWidget);
      expect(find.byIcon(Icons.add), findsOneWidget);

      // 3 & 4. Pilih banyak label (maks 5): saat >1 label dipilih, Edit hilang (tidak bisa edit batch)
      await tester.longPress(find.text('Label Diubah'));
      await tester.pumpAndSettle();
      expect(find.text('Edit'), findsOneWidget);

      await tester.tap(find.text('Label Sangat 2'));
      await tester.pumpAndSettle();
      expect(find.text('Edit'), findsNothing);
      expect(find.text('Hapus (2)'), findsOneWidget);

      await tester.tap(find.text('Label Sangat 3'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Label Sangat 4'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Label Sangat 5'));
      await tester.pumpAndSettle();
      expect(find.text('5/5 dipilih'), findsOneWidget);
      expect(find.text('Hapus (5)'), findsOneWidget);

      // Coba pilih label ke-6 -> ditolak dengan snackbar, tetap 5/5 dipilih
      await tester.tap(find.text('Label Sangat 6'));
      await tester.pumpAndSettle();
      expect(
        find.text('Maksimal 5 label dapat dipilih sekaligus'),
        findsOneWidget,
      );
      expect(find.text('5/5 dipilih'), findsOneWidget);

      // Hapus batch 5 label sekaligus
      await tester.tap(find.text('Hapus (5)'));
      await tester.pumpAndSettle();
      expect(find.text('Hapus 5 Label'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, 'Hapus'));
      await tester.pumpAndSettle();

      // Hanya Label Sangat 6 tersisa & tombol plus kembali muncul
      expect(repo.labelList.length, 1);
      expect(repo.labelList.single.nama, 'Label Sangat 6');
      expect(find.text('Label Sangat 6'), findsOneWidget);
      expect(find.text('Total 1 label'), findsOneWidget);
      expect(find.text('1 label pengeluaran'), findsOneWidget);
      expect(find.byIcon(Icons.add), findsOneWidget);
    },
  );

  testWidgets(
    'KelolaAkunScreen: 2 kolom compact di ponsel, fade overflow, long-press FAB Edit & Hapus, edit 1 saja, hapus batch maks 5',
    (WidgetTester tester) async {
      final repo = _FakeDatabaseRepository();
      for (int i = 1; i <= 6; i++) {
        repo.akunList.add(AkunModel(id: 'a$i', nama: 'Akun Bank $i'));
      }

      await tester.binding.setSurfaceSize(const Size(360, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        ProviderScope(
          overrides: [databaseRepositoryProvider.overrideWithValue(repo)],
          child: const MaterialApp(home: KelolaAkunScreen()),
        ),
      );
      await tester.pumpAndSettle();

      // 1. Tidak ada PopupMenuButton / titik tiga dan jumlah akun tampil
      expect(find.byIcon(Icons.more_vert), findsNothing);
      expect(find.byType(PopupMenuButton<String>), findsNothing);
      expect(find.text('Total 6 akun'), findsOneWidget);

      // 5 & 6. Layar ponsel (360dp) memakai 2 kolom compact dengan efek fade overflow
      final gridView = tester.widget<GridView>(find.byType(GridView));
      final delegate =
          gridView.gridDelegate as SliverGridDelegateWithFixedCrossAxisCount;
      expect(delegate.crossAxisCount, 2);
      expect(delegate.mainAxisExtent, lessThanOrEqualTo(60));

      final akunTextWidget = tester.widget<Text>(find.text('Akun Bank 1'));
      expect(akunTextWidget.overflow, TextOverflow.fade);
      expect(akunTextWidget.maxLines, 1);
      expect(akunTextWidget.softWrap, isFalse);

      // Awalnya tombol plus tampil
      expect(find.byIcon(Icons.add), findsOneWidget);
      expect(find.text('Edit'), findsNothing);
      expect(find.text('Hapus'), findsNothing);

      // 2. Tekan lama 1 akun -> tombol plus hilang, muncul FAB Edit & Hapus
      await tester.longPress(find.text('Akun Bank 1'));
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.add), findsNothing);
      expect(find.text('Edit'), findsOneWidget);
      expect(find.text('Hapus'), findsOneWidget);
      expect(find.text('1/5 dipilih'), findsOneWidget);

      // 3. Edit 1 akun berfungsi
      await tester.tap(find.text('Edit'));
      await tester.pumpAndSettle();
      expect(find.text('Edit Akun'), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'Akun Utama');
      await tester.tap(find.text('Simpan'));
      await tester.pumpAndSettle();
      expect(find.text('Akun Utama'), findsOneWidget);
      expect(find.byIcon(Icons.add), findsOneWidget);

      // 3 & 4. Pilih banyak akun (maks 5): saat >1 dipilih, Edit hilang (tidak bisa edit batch)
      await tester.longPress(find.text('Akun Utama'));
      await tester.pumpAndSettle();
      expect(find.text('Edit'), findsOneWidget);

      await tester.tap(find.text('Akun Bank 2'));
      await tester.pumpAndSettle();
      expect(find.text('Edit'), findsNothing);
      expect(find.text('Hapus (2)'), findsOneWidget);

      await tester.tap(find.text('Akun Bank 3'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Akun Bank 4'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Akun Bank 5'));
      await tester.pumpAndSettle();
      expect(find.text('5/5 dipilih'), findsOneWidget);
      expect(find.text('Hapus (5)'), findsOneWidget);

      // Coba pilih akun ke-6 -> ditolak dengan snackbar, tetap 5/5 dipilih
      await tester.tap(find.text('Akun Bank 6'));
      await tester.pumpAndSettle();
      expect(
        find.text('Maksimal 5 akun dapat dipilih sekaligus'),
        findsOneWidget,
      );
      expect(find.text('5/5 dipilih'), findsOneWidget);

      // Hapus batch 5 akun sekaligus (dengan konfirmasi checkbox + ketik HAPUS)
      await tester.tap(find.text('Hapus (5)'));
      await tester.pumpAndSettle();
      expect(find.text('Hapus 5 Akun'), findsOneWidget);
      await tester.tap(find.byType(CheckboxListTile));
      await tester.enterText(find.byType(TextField), 'HAPUS');
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Hapus'));
      await tester.pumpAndSettle();

      // Hanya Akun Bank 6 tersisa & tombol plus kembali muncul
      expect(repo.akunList.length, 1);
      expect(repo.akunList.single.nama, 'Akun Bank 6');
      expect(find.text('Akun Bank 6'), findsOneWidget);
      expect(find.text('Total 1 akun'), findsOneWidget);
      expect(find.byIcon(Icons.add), findsOneWidget);
    },
  );

  testWidgets(
    'TransaksiScreen memakai card riwayat lebih compact dan FAB pilih bulan di kiri FAB plus',
    (WidgetTester tester) async {
      final repo = _FakeDatabaseRepository();
      final now = DateTime.now();
      final prevMonth = DateTime(now.year, now.month - 1, 15, 10, 0);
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
      final currentMonthLabel = '${bulanMap[now.month]} ${now.year}';
      final prevMonthLabel = '${bulanMap[prevMonth.month]} ${prevMonth.year}';

      repo.akunList.add(AkunModel(id: 'a1', nama: 'Bank BCA'));
      repo.labelList.add(LabelModel(id: 'l1', nama: 'Makan'));
      repo.transaksiList.addAll([
        TransaksiModel(
          id: 'tx_now',
          tipe: TipeTransaksi.pengeluaran,
          nominal: 25000,
          akunSumberId: 'a1',
          labelId: 'l1',
          waktu: now,
          catatan: 'Kopi Bulan Ini',
        ),
        TransaksiModel(
          id: 'tx_prev',
          tipe: TipeTransaksi.pengeluaran,
          nominal: 45000,
          akunSumberId: 'a1',
          labelId: 'l1',
          waktu: prevMonth,
          catatan: 'Makan Bulan Lalu',
        ),
      ]);

      await tester.binding.setSurfaceSize(const Size(360, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        ProviderScope(
          overrides: [databaseRepositoryProvider.overrideWithValue(repo)],
          child: const MaterialApp(home: TransaksiScreen()),
        ),
      );
      await tester.pumpAndSettle();

      // Memakai AppBar dengan heading nama halaman + bulan + tahun; bulan aktif juga tampil di FAB pilih bulan
      expect(find.byType(AppBar), findsOneWidget);
      expect(find.text(currentMonthLabel), findsOneWidget);

      // Card riwayat compact (tinggi <= 84), bergaya filled (tanpa border outline),
      // dan dibungkus dalam card grup per hari
      final ancestorCards = find.ancestor(
        of: find.text('Kopi Bulan Ini'),
        matching: find.byType(Card),
      );
      expect(ancestorCards, findsNWidgets(2));
      final itemCardFinder = ancestorCards.first;
      final itemCardRect = tester.getRect(itemCardFinder);
      expect(itemCardRect.height, lessThanOrEqualTo(84));
      final itemCard = tester.widget<Card>(itemCardFinder);
      expect(itemCard.color, isNotNull);
      final itemShape = itemCard.shape as RoundedRectangleBorder;
      expect(itemShape.side, BorderSide.none);

      // Urutan FAB dari kiri ke kanan: Pilih bulan -> Filter -> Plus
      final monthFabFinder = find.byTooltip('Pilih bulan');
      final filterFabFinder = find.byTooltip('Filter');
      final addFabFinder = find.byIcon(Icons.add_rounded);
      expect(monthFabFinder, findsOneWidget);
      expect(filterFabFinder, findsOneWidget);
      expect(addFabFinder, findsOneWidget);
      expect(
        tester.getCenter(monthFabFinder).dx,
        lessThan(tester.getCenter(filterFabFinder).dx),
      );
      expect(
        tester.getCenter(filterFabFinder).dx,
        lessThan(tester.getCenter(addFabFinder).dx),
      );

      // Saat filter belum aktif, klik FAB filter membuka popup dialog Filter Transaksi (tanpa filter tanggal)
      await tester.tap(filterFabFinder);
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsOneWidget);
      expect(find.text('Filter Transaksi'), findsOneWidget);
      expect(find.text('Jenis Transaksi'), findsOneWidget);
      expect(find.text('Catatan'), findsOneWidget);
      expect(find.text('2. Rentang Tanggal'), findsNothing);
      expect(find.text('Tanggal Spesifik'), findsNothing);
      expect(find.text('Rentang (Max 30 Hari)'), findsNothing);
      await tester.tap(find.text('Batal'));
      await tester.pumpAndSettle();

      // Transaksi bulan ini tampil; klik FAB pilih bulan -> pilih bulan lalu
      expect(find.text('Kopi Bulan Ini'), findsOneWidget);
      expect(find.text('Makan Bulan Lalu'), findsNothing);

      await tester.tap(monthFabFinder);
      await tester.pumpAndSettle();
      expect(find.text(prevMonthLabel), findsOneWidget);

      await tester.tap(find.text(prevMonthLabel));
      await tester.pumpAndSettle();

      // Berpindah ke bulan lalu: label FAB pilih bulan & riwayat ikut berubah, tanpa memicu badge FAB filter
      expect(find.text(prevMonthLabel), findsOneWidget);
      expect(find.text('Makan Bulan Lalu'), findsOneWidget);
      expect(find.text('Kopi Bulan Ini'), findsNothing);
      expect(find.byType(Badge), findsNothing);

      // Muncul FAB kembali ke bulan ini di sisi kiri FAB pilih bulan
      final backMonthFabFinder = find.byTooltip('Kembali ke bulan ini');
      expect(backMonthFabFinder, findsOneWidget);
      expect(
        tester.getCenter(backMonthFabFinder).dx,
        lessThan(tester.getCenter(monthFabFinder).dx),
      );

      // Klik FAB kembali -> kembali ke bulan ini dan FAB kembali hilang
      await tester.tap(backMonthFabFinder);
      await tester.pumpAndSettle();
      expect(backMonthFabFinder, findsNothing);
      expect(find.text('Kopi Bulan Ini'), findsOneWidget);
      expect(find.text('Makan Bulan Lalu'), findsNothing);

      // Aktifkan filter kriteria (Catatan) -> baru memicu badge & menu Modifikasi / Hapus Semua Filter
      await tester.tap(filterFabFinder);
      await tester.pumpAndSettle();
      await tester.enterText(
        find.widgetWithText(TextField, 'Catatan'),
        'Kopi',
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Terapkan'));
      await tester.pumpAndSettle();
      expect(find.byType(Badge), findsOneWidget);

      await tester.tap(filterFabFinder);
      await tester.pumpAndSettle();
      expect(find.text('Modifikasi Filter'), findsOneWidget);
      expect(find.text('Hapus Semua Filter'), findsOneWidget);
      await tester.tap(find.text('Hapus Semua Filter'));
      await tester.pumpAndSettle();
      expect(find.byType(Badge), findsNothing);
    },
  );

  testWidgets(
    'UtangScreen memiliki FAB pilih bulan di kiri, FAB filter di tengah, dan tanpa filter tanggal spesifik',
    (WidgetTester tester) async {
      final repo = _FakeDatabaseRepository();
      final now = DateTime.now();
      final prevMonth = DateTime(now.year, now.month - 1, 15, 10, 0);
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
      final currentMonthLabel = '${bulanMap[now.month]} ${now.year}';
      final prevMonthLabel = '${bulanMap[prevMonth.month]} ${prevMonth.year}';

      repo.akunList.add(AkunModel(id: 'a1', nama: 'Bank BCA'));
      repo.utangList.addAll([
        UtangPiutangModel(
          id: 'ut_now',
          tipe: TipeUtangPiutang.utang,
          nominal: 50000,
          pihakTerkait: 'Andi Kini',
          akunId: 'a1',
          waktu: now,
          tenggatWaktu: now.add(const Duration(days: 5)),
          catatan: 'Utang Bulan Ini',
          isLunas: false,
        ),
        UtangPiutangModel(
          id: 'ut_prev_lunas',
          tipe: TipeUtangPiutang.piutang,
          nominal: 75000,
          pihakTerkait: 'Sari Lunas Lalu',
          akunId: 'a1',
          waktu: prevMonth,
          tenggatWaktu: prevMonth.add(const Duration(days: 5)),
          tanggalPelunasan: prevMonth.add(const Duration(days: 2)),
          catatan: 'Piutang Lunas Bulan Lalu',
          isLunas: true,
        ),
      ]);

      await tester.binding.setSurfaceSize(const Size(360, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        ProviderScope(
          overrides: [databaseRepositoryProvider.overrideWithValue(repo)],
          child: const MaterialApp(home: UtangScreen()),
        ),
      );
      await tester.pumpAndSettle();

      // Memakai AppBar dengan heading nama halaman + bulan + tahun; bulan aktif juga tampil di FAB pilih bulan
      expect(find.byType(AppBar), findsOneWidget);
      expect(find.text(currentMonthLabel), findsOneWidget);

      // Urutan FAB dari kiri ke kanan: Pilih bulan -> Filter -> Plus
      final monthFabFinder = find.byTooltip('Pilih bulan');
      final filterFabFinder = find.byTooltip('Filter');
      final addFabFinder = find.byIcon(Icons.add_rounded);
      expect(monthFabFinder, findsOneWidget);
      expect(filterFabFinder, findsOneWidget);
      expect(addFabFinder, findsOneWidget);
      expect(
        tester.getCenter(monthFabFinder).dx,
        lessThan(tester.getCenter(filterFabFinder).dx),
      );
      expect(
        tester.getCenter(filterFabFinder).dx,
        lessThan(tester.getCenter(addFabFinder).dx),
      );

      // Klik FAB filter langsung buka dialog Filter Utang Piutang (tanpa filter tanggal spesifik)
      await tester.tap(filterFabFinder);
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsOneWidget);
      expect(find.text('Filter Utang Piutang'), findsOneWidget);
      expect(find.text('Filter Tanggal Spesifik'), findsNothing);
      await tester.tap(find.text('Batal'));
      await tester.pumpAndSettle();

      // Default bulan ini: catatan bulan ini tampil, catatan lunas bulan lalu tidak tampil
      expect(find.textContaining('Andi Kini'), findsOneWidget);
      expect(find.textContaining('Sari Lunas Lalu'), findsNothing);

      // Klik FAB pilih bulan -> pilih bulan lalu -> catatan bulan lalu tampil
      await tester.tap(monthFabFinder);
      await tester.pumpAndSettle();
      expect(find.text(prevMonthLabel), findsOneWidget);
      await tester.tap(find.text(prevMonthLabel));
      await tester.pumpAndSettle();

      expect(find.text(prevMonthLabel), findsOneWidget);
      expect(find.textContaining('Sari Lunas Lalu'), findsOneWidget);
      expect(find.textContaining('Andi Kini'), findsNothing);

      // Pilih bulan tidak memicu badge FAB filter, dan memunculkan FAB kembali di kiri FAB pilih bulan
      expect(find.byType(Badge), findsNothing);
      final backMonthFabFinder = find.byTooltip('Kembali ke bulan ini');
      expect(backMonthFabFinder, findsOneWidget);
      expect(
        tester.getCenter(backMonthFabFinder).dx,
        lessThan(tester.getCenter(monthFabFinder).dx),
      );

      await tester.tap(backMonthFabFinder);
      await tester.pumpAndSettle();
      expect(backMonthFabFinder, findsNothing);
      expect(find.textContaining('Andi Kini'), findsOneWidget);
      expect(find.textContaining('Sari Lunas Lalu'), findsNothing);
    },
  );

  testWidgets(
    'MainScreen menyembunyikan NavigationBar saat scroll ke bawah dan memunculkannya lagi saat scroll ke atas khusus Android/iOS',
    (WidgetTester tester) async {
      final repo = _FakeDatabaseRepository();
      final now = DateTime.now();
      repo.akunList.add(AkunModel(id: 'a1', nama: 'Bank BCA'));
      repo.labelList.add(LabelModel(id: 'l1', nama: 'Makan'));
      for (int i = 0; i < 20; i++) {
        repo.transaksiList.add(
          TransaksiModel(
            id: 'tx_scroll_$i',
            tipe: TipeTransaksi.pengeluaran,
            nominal: 10000 + i * 1000,
            akunSumberId: 'a1',
            labelId: 'l1',
            waktu: DateTime(now.year, now.month, (i % 15) + 1, 9, i),
            catatan: 'Transaksi Scroll $i',
          ),
        );
        repo.utangList.add(
          UtangPiutangModel(
            id: 'ut_scroll_$i',
            tipe: TipeUtangPiutang.utang,
            nominal: 20000 + i * 1000,
            pihakTerkait: 'Pihak Scroll $i',
            akunId: 'a1',
            waktu: DateTime(now.year, now.month, (i % 15) + 1, 9, i),
            tenggatWaktu: now.add(const Duration(days: 5)),
            catatan: 'Utang Scroll $i',
            isLunas: false,
          ),
        );
      }

      await tester.binding.setSurfaceSize(const Size(360, 720));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      const double systemBottomInset = 48.0;
      const double safeBottomLimit = 720.0 - systemBottomInset;

      // 1. Android dengan system nav bar 48dp: scroll lambat/cepat & FAB tetap di atas SafeArea
      await tester.pumpWidget(
        ProviderScope(
          key: UniqueKey(),
          overrides: [databaseRepositoryProvider.overrideWithValue(repo)],
          child: MaterialApp(
            theme: ThemeData(platform: TargetPlatform.android),
            home: const MediaQuery(
              data: MediaQueryData(
                size: Size(360, 720),
                padding: EdgeInsets.only(bottom: systemBottomInset),
                viewPadding: EdgeInsets.only(bottom: systemBottomInset),
              ),
              child: MainScreen(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(
        find.descendant(
          of: find.byType(NavigationBar),
          matching: find.byIcon(Icons.list_alt),
        ),
      );
      await tester.pumpAndSettle();

      final navClipFinder = find
          .ancestor(
            of: find.byType(NavigationBar),
            matching: find.byType(ClipRect),
          )
          .first;
      expect(tester.getSize(navClipFinder).height, greaterThan(0));
      final txFabBottomBefore = tester
          .getBottomRight(find.byIcon(Icons.add_rounded))
          .dy;

      // Scroll lambat ke bawah (~160 px/s): NavigationBar tetap pada kondisi terakhirnya (tampil)
      await tester.timedDrag(
        find.byType(CustomScrollView),
        const Offset(0, -160),
        const Duration(milliseconds: 1000),
      );
      await tester.pumpAndSettle();
      expect(tester.getSize(navClipFinder).height, greaterThan(0));

      // Scroll cepat ke bawah (~1500 px/s): NavigationBar slide down (height 0),
      // FAB ikut turun namun tidak melewati SafeArea (<= safeBottomLimit)
      await tester.timedDrag(
        find.byType(CustomScrollView),
        const Offset(0, -300),
        const Duration(milliseconds: 200),
      );
      await tester.pumpAndSettle();
      expect(tester.getSize(navClipFinder).height, 0);
      final txFabBottomAfter = tester
          .getBottomRight(find.byIcon(Icons.add_rounded))
          .dy;
      expect(txFabBottomAfter, greaterThan(txFabBottomBefore));
      expect(txFabBottomAfter, lessThanOrEqualTo(safeBottomLimit));

      // Scroll lambat ke atas (~120 px/s): NavigationBar tetap pada kondisi terakhirnya (tersembunyi)
      await tester.timedDrag(
        find.byType(CustomScrollView),
        const Offset(0, 120),
        const Duration(milliseconds: 1000),
      );
      await tester.pumpAndSettle();
      expect(tester.getSize(navClipFinder).height, 0);

      // Scroll cepat ke atas (~1444 px/s): NavigationBar muncul lagi
      await tester.timedDrag(
        find.byType(CustomScrollView),
        const Offset(0, 260),
        const Duration(milliseconds: 180),
      );
      await tester.pumpAndSettle();
      expect(tester.getSize(navClipFinder).height, greaterThan(0));

      // Pindah ke tab Utang: FAB ikut slide down namun tetap di atas SafeArea
      await tester.tap(
        find.descendant(
          of: find.byType(NavigationBar),
          matching: find.byIcon(Icons.account_balance_wallet),
        ),
      );
      await tester.pumpAndSettle();
      final utangFabBottomBefore = tester
          .getBottomRight(find.byIcon(Icons.add_rounded))
          .dy;
      await tester.timedDrag(
        find.byType(CustomScrollView),
        const Offset(0, -300),
        const Duration(milliseconds: 200),
      );
      await tester.pumpAndSettle();
      expect(tester.getSize(navClipFinder).height, 0);
      final utangFabBottomAfter = tester
          .getBottomRight(find.byIcon(Icons.add_rounded))
          .dy;
      expect(utangFabBottomAfter, greaterThan(utangFabBottomBefore));
      expect(utangFabBottomAfter, lessThanOrEqualTo(safeBottomLimit));

      // 2. iOS: perilaku kecepatan scroll yang sama
      await tester.pumpWidget(
        ProviderScope(
          key: UniqueKey(),
          overrides: [databaseRepositoryProvider.overrideWithValue(repo)],
          child: MaterialApp(
            theme: ThemeData(platform: TargetPlatform.iOS),
            home: const MainScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(
        find.descendant(
          of: find.byType(NavigationBar),
          matching: find.byIcon(Icons.list_alt),
        ),
      );
      await tester.pumpAndSettle();

      // Lambat ke bawah -> tetap tampil
      await tester.timedDrag(
        find.byType(CustomScrollView),
        const Offset(0, -160),
        const Duration(milliseconds: 1000),
      );
      await tester.pumpAndSettle();
      expect(tester.getSize(navClipFinder).height, greaterThan(0));

      // Cepat ke bawah -> slide down
      await tester.timedDrag(
        find.byType(CustomScrollView),
        const Offset(0, -300),
        const Duration(milliseconds: 200),
      );
      await tester.pumpAndSettle();
      expect(tester.getSize(navClipFinder).height, 0);

      // Cepat ke atas -> muncul lagi
      await tester.timedDrag(
        find.byType(CustomScrollView),
        const Offset(0, 260),
        const Duration(milliseconds: 180),
      );
      await tester.pumpAndSettle();
      expect(tester.getSize(navClipFinder).height, greaterThan(0));

      // 3. Linux (non-Android/iOS): NavigationBar tetap tampil meski scroll cepat ke bawah
      await tester.pumpWidget(
        ProviderScope(
          key: UniqueKey(),
          overrides: [databaseRepositoryProvider.overrideWithValue(repo)],
          child: MaterialApp(
            theme: ThemeData(platform: TargetPlatform.linux),
            home: const MainScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(
        find.descendant(
          of: find.byType(NavigationBar),
          matching: find.byIcon(Icons.list_alt),
        ),
      );
      await tester.pumpAndSettle();

      await tester.timedDrag(
        find.byType(CustomScrollView),
        const Offset(0, -300),
        const Duration(milliseconds: 200),
      );
      await tester.pumpAndSettle();
      expect(tester.getSize(find.byType(NavigationBar)).height, greaterThan(0));
    },
  );

  testWidgets(
    'AturScreen menyusutkan Large AppBar menjadi Small AppBar saat digulir dengan transisi judul halus',
    (WidgetTester tester) async {
      final repo = _FakeDatabaseRepository();
      await tester.binding.setSurfaceSize(const Size(412, 915));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        ProviderScope(
          overrides: [databaseRepositoryProvider.overrideWithValue(repo)],
          child: const MaterialApp(home: AturScreen()),
        ),
      );
      await tester.pumpAndSettle();

      // Kondisi awal (expanded): tinggi AppBar 152, hanya judul besar (32sp) yang tampil
      expect(tester.getSize(find.byType(AppBar)).height, 152.0);
      final initialTitles = tester
          .widgetList<Text>(find.text('Pengaturan'))
          .toList();
      expect(initialTitles.length, 1);
      expect(initialTitles.first.style?.fontSize, 32);

      // Gulir turun penuh: AppBar menyusut menjadi Small AppBar (kToolbarHeight)
      // dan judul besar menghilang lalu digantikan judul kecil (20sp)
      await tester.drag(find.byType(CustomScrollView), const Offset(0, -200));
      await tester.pumpAndSettle();

      expect(tester.getSize(find.byType(AppBar)).height, kToolbarHeight);
      final collapsedTitles = tester
          .widgetList<Text>(find.text('Pengaturan'))
          .toList();
      expect(collapsedTitles.length, 1);
      expect(collapsedTitles.first.style?.fontSize, 20);

      // Gulir kembali ke atas: AppBar mengembang lagi ke 152 dan judul besar muncul kembali
      await tester.drag(find.byType(CustomScrollView), const Offset(0, 200));
      await tester.pumpAndSettle();

      expect(tester.getSize(find.byType(AppBar)).height, 152.0);
      final expandedAgainTitles = tester
          .widgetList<Text>(find.text('Pengaturan'))
          .toList();
      expect(expandedAgainTitles.length, 1);
      expect(expandedAgainTitles.first.style?.fontSize, 32);
    },
  );
}
