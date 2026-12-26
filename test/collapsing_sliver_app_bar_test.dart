import 'package:feapi/widgets/collapsing_sliver_app_bar.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets(
    'CollapsingAppBarSnapScrollPhysics menarik AppBar ke sisi terdekat saat dilepas di tengah animasi',
    (WidgetTester tester) async {
      await tester.binding.setSurfaceSize(const Size(412, 915));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final controller = ScrollController();
      addTearDown(controller.dispose);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: CustomScrollView(
              controller: controller,
              physics: CollapsingSliverAppBar.snapPhysics,
              slivers: const [
                CollapsingSliverAppBar(
                  title: 'Transaksi Des 2026',
                  expandedTitle: 'Transaksi',
                ),
                SliverToBoxAdapter(child: SizedBox(height: 1200)),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(controller.offset, 0.0);
      expect(tester.getSize(find.byType(AppBar)).height, 152.0);
      expect(find.text('Transaksi'), findsOneWidget);

      // 1. Tarik perlahan ~30px (< setengah dari 96px) lalu lepas -> tertarik kembali ke Large (0px)
      final gesture1 = await tester.startGesture(const Offset(200, 400));
      await gesture1.moveBy(const Offset(0, -30));
      await tester.pump();
      expect(controller.offset, closeTo(30.0, 2.0));
      await gesture1.up();
      await tester.pumpAndSettle();

      expect(controller.offset, closeTo(0.0, 0.5));
      expect(tester.getSize(find.byType(AppBar)).height, closeTo(152.0, 0.5));

      // 2. Tarik perlahan ~64px (> setengah dari 96px) lalu lepas -> tertarik penuh ke Small (96px)
      final gesture2 = await tester.startGesture(const Offset(200, 400));
      await gesture2.moveBy(const Offset(0, -64));
      await tester.pump();
      expect(controller.offset, closeTo(64.0, 2.0));
      await gesture2.up();
      await tester.pumpAndSettle();

      expect(controller.offset, closeTo(96.0, 0.5));
      expect(
        tester.getSize(find.byType(AppBar)).height,
        closeTo(kToolbarHeight, 0.5),
      );
      expect(find.text('Transaksi Des 2026'), findsOneWidget);

      // 3. Dari posisi collapsed (96px), tarik ke bawah perlahan ~30px (ke 66px) lalu lepas -> tertarik kembali ke Small (96px)
      final gesture3 = await tester.startGesture(const Offset(200, 400));
      await gesture3.moveBy(const Offset(0, 30));
      await tester.pump();
      await gesture3.up();
      await tester.pumpAndSettle();

      expect(controller.offset, closeTo(96.0, 0.5));
      expect(
        tester.getSize(find.byType(AppBar)).height,
        closeTo(kToolbarHeight, 0.5),
      );

      // 4. Dari posisi collapsed (96px), tarik ke bawah perlahan ~64px (ke 32px) lalu lepas -> tertarik penuh ke Large (0px)
      final gesture4 = await tester.startGesture(const Offset(200, 400));
      await gesture4.moveBy(const Offset(0, 64));
      await tester.pump();
      await gesture4.up();
      await tester.pumpAndSettle();

      expect(controller.offset, closeTo(0.0, 0.5));
      expect(tester.getSize(find.byType(AppBar)).height, closeTo(152.0, 0.5));
      expect(find.text('Transaksi'), findsOneWidget);
    },
  );

  testWidgets(
    'CollapsingSliverAppBar menampilkan AppBar biasa (tanpa collapsing) di desktop',
    (WidgetTester tester) async {
      await tester.binding.setSurfaceSize(const Size(1024, 768));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final controller = ScrollController();
      addTearDown(controller.dispose);

      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(platform: TargetPlatform.linux),
          home: Builder(
            builder: (context) => Scaffold(
              body: CustomScrollView(
                controller: controller,
                physics: CollapsingSliverAppBar.physicsFor(context),
                slivers: const [
                  CollapsingSliverAppBar(
                    title: 'Transaksi Des 2026',
                    expandedTitle: 'Transaksi',
                  ),
                  SliverToBoxAdapter(child: SizedBox(height: 1200)),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Di desktop, AppBar langsung tampil ukuran normal (56dp) dengan judul lengkap
      expect(tester.getSize(find.byType(AppBar)).height, kToolbarHeight);
      expect(find.text('Transaksi Des 2026'), findsOneWidget);

      // Saat digulir 40px, tidak ada snap ke 0 atau 96 dan tinggi AppBar tetap 56dp
      final gesture = await tester.startGesture(const Offset(500, 400));
      await gesture.moveBy(const Offset(0, -40));
      await tester.pump();
      await gesture.up();
      await tester.pumpAndSettle();

      expect(controller.offset, closeTo(40.0, 2.0));
      expect(tester.getSize(find.byType(AppBar)).height, kToolbarHeight);
    },
  );
}
