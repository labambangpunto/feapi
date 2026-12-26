import 'package:feapi/controllers/akun_controller.dart';
import 'package:feapi/controllers/label_controller.dart';
import 'package:feapi/controllers/pinjam_barang_controller.dart';
import 'package:feapi/controllers/titip_barang_controller.dart';
import 'package:feapi/controllers/transaksi_controller.dart';
import 'package:feapi/controllers/tukar_uang_controller.dart';
import 'package:feapi/controllers/utang_piutang_controller.dart';
import 'package:feapi/models/akun_model.dart';
import 'package:feapi/models/label_model.dart';
import 'package:feapi/models/pinjam_barang_model.dart';
import 'package:feapi/models/titip_barang_model.dart';
import 'package:feapi/models/transaksi_model.dart';
import 'package:feapi/models/tukar_uang_model.dart';
import 'package:feapi/models/utang_piutang_model.dart';
import 'package:feapi/main.dart';
import 'package:feapi/screens/atur_screen.dart';
import 'package:feapi/screens/main_screen.dart';
import 'package:feapi/screens/transaksi_screen.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

class _EmptyTransaksiController extends TransaksiController {
  @override
  Future<List<TransaksiModel>> build() async => const [];
}

class _EmptyAkunController extends AkunController {
  @override
  Future<List<AkunModel>> build() async => const [];
}

class _EmptyLabelController extends LabelController {
  @override
  Future<List<LabelModel>> build() async => const [];
}

class _EmptyUtangController extends UtangPiutangController {
  @override
  Future<List<UtangPiutangModel>> build() async => const [];
}

class _EmptyPinjamController extends PinjamBarangController {
  @override
  Future<List<PinjamBarangModel>> build() async => const [];
}

class _EmptyTitipController extends TitipBarangController {
  @override
  Future<List<TitipBarangModel>> build() async => const [];
}

class _EmptyTukarController extends TukarUangController {
  @override
  Future<List<TukarUangModel>> build() async => const [];
}

Widget _buildMainApp(TargetPlatform platform) {
  return ProviderScope(
    overrides: [
      transaksiControllerProvider.overrideWith(_EmptyTransaksiController.new),
      akunControllerProvider.overrideWith(_EmptyAkunController.new),
      labelControllerProvider.overrideWith(_EmptyLabelController.new),
      utangPiutangControllerProvider.overrideWith(_EmptyUtangController.new),
      pinjamBarangControllerProvider.overrideWith(_EmptyPinjamController.new),
      titipBarangControllerProvider.overrideWith(_EmptyTitipController.new),
      tukarUangControllerProvider.overrideWith(_EmptyTukarController.new),
      profilProvider.overrideWith((ref) async => null),
    ],
    child: MaterialApp(
      theme: ThemeData(platform: platform),
      home: const MainScreen(),
    ),
  );
}

void main() {
  testWidgets(
    'Desktop hanya menampilkan NavigationRail dengan 3 mode: expand (>=1024), normal (600-1023), toggle expand (<600)',
    (WidgetTester tester) async {
      // 1. Layar desktop lebar (>= 1024): NavigationRail otomatis expand, tanpa tombol toggle & tanpa NavigationBar
      await tester.binding.setSurfaceSize(const Size(1200, 700));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(_buildMainApp(TargetPlatform.linux));
      await tester.pumpAndSettle();

      expect(find.byType(NavigationBar), findsNothing);
      expect(find.byType(NavigationRail), findsOneWidget);
      expect(find.byIcon(Icons.menu_rounded), findsNothing);
      expect(
        tester.widget<NavigationRail>(find.byType(NavigationRail)).extended,
        isTrue,
      );

      // 2. Layar desktop sedang (900x700): NavigationRail normal, tanpa tombol expand & tanpa NavigationBar
      await tester.binding.setSurfaceSize(const Size(900, 700));
      await tester.pumpAndSettle();

      expect(find.byType(NavigationBar), findsNothing);
      expect(find.byType(NavigationRail), findsOneWidget);
      expect(find.byIcon(Icons.menu_rounded), findsNothing);
      final normalRail = tester.widget<NavigationRail>(
        find.byType(NavigationRail),
      );
      expect(normalRail.extended, isFalse);
      expect(normalRail.labelType, NavigationRailLabelType.selected);

      // 3. Layar desktop sangat sempit (420x700): tetap NavigationRail (tanpa NavigationBar),
      // ramping ikon saja, bisa di-expand menjadi extended NavigationRail saat tombol menu diklik
      await tester.binding.setSurfaceSize(const Size(420, 700));
      await tester.pumpAndSettle();

      expect(find.byType(NavigationBar), findsNothing);
      expect(find.byType(NavigationRail), findsOneWidget);
      final collapsedRail = tester.widget<NavigationRail>(
        find.byType(NavigationRail),
      );
      expect(collapsedRail.extended, isFalse);
      expect(collapsedRail.labelType, NavigationRailLabelType.none);
      expect(find.byIcon(Icons.menu_rounded), findsOneWidget);

      // Klik tombol menu -> melebar menjadi extended NavigationRail
      await tester.tap(find.byIcon(Icons.menu_rounded));
      await tester.pumpAndSettle();

      final expandedRail = tester.widget<NavigationRail>(
        find.byType(NavigationRail),
      );
      expect(expandedRail.extended, isTrue);
      expect(find.byIcon(Icons.menu_open_rounded), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(NavigationRail),
          matching: find.text('Transaksi'),
        ),
        findsOneWidget,
      );

      // Pilih tujuan Transaksi -> berpindah halaman dan otomatis ciut kembali
      await tester.tap(
        find.descendant(
          of: find.byType(NavigationRail),
          matching: find.text('Transaksi'),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(TransaksiScreen), findsOneWidget);
      expect(
        tester.widget<NavigationRail>(find.byType(NavigationRail)).extended,
        isFalse,
      );
    },
  );

  testWidgets(
    'MyApp di desktop menerapkan lebar minimum 420dp sehingga layar sangat sempit (240dp) tidak overflow di semua tab',
    (WidgetTester tester) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.linux;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);

      await tester.binding.setSurfaceSize(const Size(240, 700));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            transaksiControllerProvider.overrideWith(
              _EmptyTransaksiController.new,
            ),
            akunControllerProvider.overrideWith(_EmptyAkunController.new),
            labelControllerProvider.overrideWith(_EmptyLabelController.new),
            utangPiutangControllerProvider.overrideWith(
              _EmptyUtangController.new,
            ),
            pinjamBarangControllerProvider.overrideWith(
              _EmptyPinjamController.new,
            ),
            titipBarangControllerProvider.overrideWith(
              _EmptyTitipController.new,
            ),
            tukarUangControllerProvider.overrideWith(_EmptyTukarController.new),
            profilProvider.overrideWith((ref) async => null),
          ],
          child: const MyApp(),
        ),
      );
      await tester.pumpAndSettle();

      // MainScreen dirender dengan lebar minimum 420dp di dalam viewport 240dp
      expect(
        tester.getSize(find.byType(MainScreen)).width,
        MyApp.minDesktopViewportWidth,
      );
      expect(tester.takeException(), isNull);

      // Uji navigasi ke seluruh tab desktop lewat expandable NavigationRail
      for (final label in const [
        'Transaksi',
        'Utang',
        'Pinjam',
        'Titip',
        'Tukar',
        'Atur',
      ]) {
        await tester.tap(find.byIcon(Icons.menu_rounded));
        await tester.pumpAndSettle();
        await tester.tap(
          find.descendant(
            of: find.byType(NavigationRail),
            matching: find.text(label),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      }
    },
  );
}
