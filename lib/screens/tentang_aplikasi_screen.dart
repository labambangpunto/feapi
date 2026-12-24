import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../utils/app_typography.dart';

class TentangAplikasiScreen extends StatefulWidget {
  const TentangAplikasiScreen({super.key});

  @override
  State<TentangAplikasiScreen> createState() => _TentangAplikasiScreenState();
}

class _TentangAplikasiScreenState extends State<TentangAplikasiScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _snowController;
  late final List<_Snowflake> _snowflakes;

  // Daftar dependensi berdasarkan pubspec.yaml
  static const List<String> _dependencies = [
    'cupertino_icons',
    'material_3_expressive',
    'sqflite_common_ffi',
    'flutter_riverpod',
    'csv',
    'path_provider',
    'share_plus',
    'encrypt',
    'file_picker',
    'fl_chart',
    'google_sign_in',
    'googleapis',
    'googleapis_auth',
    'http',
    'path',
    'sqflite',
    'shared_preferences',
    'image_picker',
    'flutter_secure_storage',
    'image',
    'material_ui',
  ];

  @override
  void initState() {
    super.initState();
    _snowController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 20),
    )..repeat();

    final rng = math.Random(42);
    _snowflakes = List.generate(48, (_) {
      final depth = rng.nextDouble(); // 0 = jauh/kecil, 1 = dekat/besar
      final speedCycles = depth < 0.35 ? 1 : (depth < 0.75 ? 2 : 3);
      return _Snowflake(
        x: rng.nextDouble(),
        y: rng.nextDouble(),
        radius: 1.5 + depth * 3.0,
        speedCycles: speedCycles,
        driftAmplitude: 8.0 + rng.nextDouble() * 18.0,
        driftCycles: rng.nextBool() ? 1 : 2,
        driftPhase: rng.nextDouble() * math.pi * 2,
        opacity: 0.25 + depth * 0.50,
      );
    });
  }

  @override
  void dispose() {
    _snowController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final colorScheme = Theme.of(context).colorScheme;
    final snowBaseColor = isDark
        ? Colors.white
        : Color.lerp(colorScheme.primary, Colors.lightBlue.shade300, 0.5)!;

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Tentang Aplikasi',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppTypography.appBarHeadingStyle,
        ),
      ),
      body: Stack(
        fit: StackFit.expand,
        children: [
          IgnorePointer(
            child: RepaintBoundary(
              child: CustomPaint(
                painter: _SnowfallPainter(
                  animation: _snowController,
                  snowflakes: _snowflakes,
                  baseColor: snowBaseColor,
                  opacityMultiplier: isDark ? 1.0 : 0.6,
                ),
              ),
            ),
          ),
          SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final contentWidth = constraints.maxWidth < 320
                    ? 320.0
                    : constraints.maxWidth;
                return Center(
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: SizedBox(
                      width: contentWidth,
                      child: ListView(
                        shrinkWrap: true,
                        padding: const EdgeInsets.all(16.0),
                        children: [
                          const SizedBox(height: 16),
                          Image.asset(
                            'assets/icon/logo.png',
                            width: 80,
                            height: 80,
                          ),
                          const SizedBox(height: 16),
                          const Text(
                            'Tracker App',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                              fontVariations:
                                  AppTypography.headingFontVariations,
                            ),
                          ),
                          const SizedBox(height: 8),
                          const SizedBox(height: 32),
                          const Text(
                            'Aplikasi pencatatan uang masuk dan keluar dengan arsitektur sinkronisasi Google Drive terenkripsi (Zero-Knowledge).',
                            textAlign: TextAlign.center,
                            style: TextStyle(fontSize: 16),
                          ),
                          const SizedBox(height: 32),
                          const Divider(),
                          const SizedBox(height: 16),
                          const Text(
                            'Paket & Dependensi',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              fontVariations:
                                  AppTypography.headingFontVariations,
                            ),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 16),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            alignment: WrapAlignment.center,
                            children: _dependencies
                                .map(
                                  (dep) => Chip(
                                    label: Text(
                                      dep,
                                      style: const TextStyle(fontSize: 12),
                                    ),
                                    padding: EdgeInsets.zero,
                                  ),
                                )
                                .toList(),
                          ),
                          const SizedBox(height: 24),
                          Wrap(
                            spacing: 10,
                            runSpacing: 10,
                            alignment: WrapAlignment.center,
                            children: [
                              FilledButton.tonalIcon(
                                onPressed: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => const _LegalDocScreen(
                                        title: 'Kebijakan Privasi',
                                        updatedAt:
                                            'Terakhir diperbarui: Kamis, 24 Desember 2026',
                                        sections: _privacyPolicySections,
                                      ),
                                    ),
                                  );
                                },
                                icon: const Icon(Icons.privacy_tip_outlined),
                                label: const Text('Kebijakan Privasi'),
                              ),
                              FilledButton.tonalIcon(
                                onPressed: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => const _LegalDocScreen(
                                        title: 'Ketentuan Layanan',
                                        updatedAt:
                                            'Terakhir diperbarui: Kamis, 24 Desember 2026',
                                        sections: _termsOfServiceSections,
                                      ),
                                    ),
                                  );
                                },
                                icon: const Icon(Icons.gavel_rounded),
                                label: const Text('Ketentuan Layanan'),
                              ),
                              FilledButton.icon(
                                onPressed: () {
                                  showLicensePage(
                                    context: context,
                                    applicationName: 'Finance Tracker App',
                                  );
                                },
                                icon: const Icon(Icons.description),
                                label: const Text('Lisensi Perangkat Lunak'),
                              ),
                            ],
                          ),
                          const SizedBox(height: 48),
                          const Text(
                            '© 2026 Developer',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: Colors.grey),
                          ),
                          const SizedBox(height: 24),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _Snowflake {
  final double x;
  final double y;
  final double radius;
  final int speedCycles;
  final double driftAmplitude;
  final int driftCycles;
  final double driftPhase;
  final double opacity;

  const _Snowflake({
    required this.x,
    required this.y,
    required this.radius,
    required this.speedCycles,
    required this.driftAmplitude,
    required this.driftCycles,
    required this.driftPhase,
    required this.opacity,
  });
}

class _SnowfallPainter extends CustomPainter {
  final Animation<double> animation;
  final List<_Snowflake> snowflakes;
  final Color baseColor;
  final double opacityMultiplier;

  _SnowfallPainter({
    required this.animation,
    required this.snowflakes,
    required this.baseColor,
    required this.opacityMultiplier,
  }) : super(repaint: animation);

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;

    final t = animation.value;
    final paint = Paint()..style = PaintingStyle.fill;

    for (final flake in snowflakes) {
      final yNorm = (flake.y + t * flake.speedCycles) % 1.0;
      final dy = -flake.radius + yNorm * (size.height + flake.radius * 2);
      final sway =
          math.sin(t * math.pi * 2 * flake.driftCycles + flake.driftPhase) *
          flake.driftAmplitude;
      final dx = (flake.x * size.width + sway) % size.width;

      paint.color = baseColor.withValues(
        alpha: (flake.opacity * opacityMultiplier).clamp(0.0, 1.0),
      );
      canvas.drawCircle(Offset(dx < 0 ? dx + size.width : dx, dy), flake.radius, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _SnowfallPainter oldDelegate) {
    return oldDelegate.baseColor != baseColor ||
        oldDelegate.opacityMultiplier != opacityMultiplier ||
        oldDelegate.snowflakes != snowflakes;
  }
}

class _LegalSection {
  final String heading;
  final List<String> paragraphs;

  const _LegalSection({required this.heading, required this.paragraphs});
}

const List<_LegalSection> _privacyPolicySections = [
  _LegalSection(
    heading: 'Ringkasan Singkat',
    paragraphs: [
      'Feapi adalah aplikasi pribadi berbasis open source (GNU GPLv3) yang dibuat untuk kebutuhan pribadi pengembang dan dibagikan secara terbuka demi semangat kebebasan perangkat lunak (freedom / open source).',
      'Pengembang tidak mengumpulkan, melacak, menjual, atau menyimpan data pribadi maupun data keuangan Anda di server mana pun. Seluruh data berada sepenuhnya di perangkat Anda, serta di Google Drive pribadi Anda sendiri apabila Anda memilih menggunakan fitur pencadangan cloud terenkripsi.',
    ],
  ),
  _LegalSection(
    heading: '1. Tidak Ada Pengumpulan Data & Pelacakan',
    paragraphs: [
      '• Feapi dirancang dengan pendekatan offline-first dan privacy by design.',
      '• Tidak ada server pusat milik pengembang yang menerima atau menyimpan data Anda.',
      '• Tidak ada analitik, telemetri, pelacakan perilaku pengguna, iklan, cookie pelacak, maupun SDK pihak ketiga untuk pengumpulan data.',
      '• Pengembang telah mengupayakan sebaik mungkin — termasuk melalui cara penyusunan prompt dan arahan pengembangan — agar kode aplikasi ini bebas dari telemetri, bebas dari kode jahat (malware/spyware/backdoor), dan tidak memiliki rencana teknis tersembunyi apa pun.',
    ],
  ),
  _LegalSection(
    heading: '2. Data yang Disimpan Secara Lokal di Perangkat Anda',
    paragraphs: [
      'Semua catatan yang Anda buat — termasuk transaksi (pemasukan, pengeluaran, transfer antarakun), utang & piutang, pinjam barang, titip barang, tukar uang, daftar akun, label, preferensi tema, serta nama dan foto profil opsional — disimpan secara lokal di database SQLite internal perangkat Anda.',
      'Pengembang tidak memiliki akses ke perangkat Anda dan secara teknis tidak dapat melihat, membaca, atau mengambil data tersebut.',
    ],
  ),
  _LegalSection(
    heading: '3. Pencadangan Google Drive Opsional (Zero-Knowledge)',
    paragraphs: [
      '• Ruang Lingkup Terbatas (Hanya 2 Scope): Aplikasi hanya menggunakan izin https://www.googleapis.com/auth/drive.appdata (folder data aplikasi tersembunyi untuk berkas feapi_app_data.enc) dan https://www.googleapis.com/auth/drive.file (akses terbatas hanya pada berkas yang dibuat atau dibuka secara eksplisit oleh aplikasi). Aplikasi tidak pernah meminta akses penuh ke Google Drive Anda.',
      '• Algoritma Enkripsi Lokal (Zero-Knowledge): Sebelum diunggah ke Google Drive maupun disimpan sebagai backup lokal (.enc), seluruh data JSON dienkripsi terlebih dahulu di perangkat menggunakan algoritma AES-256 (kunci 256-bit / 32-byte dari password Anda, mode SIC/CTR, IV 128-bit / 16-byte melalui pustaka Dart encrypt, format Base64(IV):Base64(Ciphertext)). Pengembang tidak memiliki password Anda.',
      '• Token Sesi: Token autentikasi Google hanya disimpan secara lokal di secure storage perangkat dan langsung dihapus saat Anda menekan Logout Google Drive.',
      '• Kepatuhan Google API: Penggunaan data Google API mematuhi Google API Services User Data Policy (termasuk persyaratan Limited Use). Data tidak pernah dibagikan ke pihak ketiga atau dipakai untuk iklan maupun pelatihan model AI.',
    ],
  ),
  _LegalSection(
    heading: '4. Ekspor Lokal (.enc & .csv) dan Izin Perangkat',
    paragraphs: [
      '• Backup lokal (.enc) dan ekspor (.csv) hanya dibuat ketika Anda secara eksplisit menekan tombol terkait. Berkas CSV tidak terenkripsi sehingga tanggung jawab penyimpanannya berada pada Anda.',
      '• Akses galeri/berkas hanya digunakan secara lokal saat memilih foto profil, folder simpan backup, atau berkas restore.',
    ],
  ),
  _LegalSection(
    heading: '5. Kendali, Keamanan, dan Penghapusan Data',
    paragraphs: [
      '• Anda memegang kendali penuh atas seluruh data. Data lokal dapat dihapus kapan saja lewat Pengaturan → RESET SELURUH DATABASE atau dengan mencopot aplikasi.',
      '• Akses Google Drive dapat dicabut kapan saja melalui Kelola Data → Logout Google Drive atau melalui pengaturan keamanan Akun Google Anda.',
      '• Keamanan perangkat (kunci layar, PIN, biometrik, serta kerahasiaan password enkripsi) menjadi tanggung jawab pengguna.',
    ],
  ),
  _LegalSection(
    heading: '6. Pengembangan dengan AI Gemini, Open Source & Audit Kode',
    paragraphs: [
      'Secara jujur dan transparan, nyaris seluruh kode aplikasi Flutter pada Feapi dibuat dengan bantuan kecerdasan buatan (AI Gemini). Meski demikian, pengembang telah mengusahakan sebaik-baiknya, baik dalam cara memberikan prompt dan arahan — agar aplikasi ini berjalan bersih tanpa telemetri, tanpa kode jahat, dan tanpa rencana teknis tersembunyi apa pun di dalam kode.',
      'Seluruh kode sumber Feapi terbuka dan dapat diaudit secara bebas oleh siapa pun di GitHub (github.com/labambangpunto/feapi) di bawah lisensi GNU GPLv3.',
    ],
  ),
  _LegalSection(
    heading: '7. Kontak',
    paragraphs: [
      'Pertanyaan terkait privasi atau arsitektur data dapat disampaikan melalui email liabalanocreation@gmail.com atau GitHub Discussions (github.com/labambangpunto/feapi/discussions).',
    ],
  ),
];

const List<_LegalSection> _termsOfServiceSections = [
  _LegalSection(
    heading: 'Dibuat untuk Diri Sendiri, Dibagikan untuk Kebebasan',
    paragraphs: [
      'Feapi adalah proyek pribadi yang dibuat oleh pengembang khusus untuk kebutuhan pengembang sendiri. Seluruh fitur, tampilan, dan cara kerjanya disesuaikan dengan selera serta kebiasaan pribadi pengembang.',
      'Aplikasi dan kode sumbernya sengaja dipublikasikan secara terbuka hanya untuk bersenang-senang dan menunjukkan semangat kebebasan perangkat lunak (freedom / open source). Dengan menggunakan aplikasi ini, Anda menyetujui ketentuan di bawah ini.',
    ],
  ),
  _LegalSection(
    heading: '1. Kode Dibuat Nyaris Seluruhnya dengan AI Gemini & Tanpa Jaminan (AS IS)',
    paragraphs: [
      'Pengembang secara terbuka menyatakan bahwa nyaris seluruh kode aplikasi Flutter ini dibuat menggunakan AI Gemini. Pengembang telah mengusahakan sebaik-baiknya — termasuk dalam cara menyusun prompt dan mengarahkan pembuatan fitur — agar kode ini bersih tanpa telemetri, tanpa kode jahat, dan tanpa rencana teknis tersembunyi apa pun di dalam kode. Seluruh kode terbuka di GitHub (github.com/labambangpunto/feapi) untuk ditinjau dan diaudit secara langsung.',
      'Aplikasi dan kode sumbernya disediakan "APA ADANYA" (AS IS) dan "SEBAGAIMANA TERSEDIA" (AS AVAILABLE), tanpa jaminan dalam bentuk apa pun mengenai kestabilan, keamanan, keakuratan perhitungan, bebas bug/error, atau kesesuaian untuk tujuan tertentu. Seluruh risiko penggunaan menjadi tanggung jawab Anda sendiri.',
    ],
  ),
  _LegalSection(
    heading: '2. Proyek Pribadi & Tanpa Kewajiban Dukungan',
    paragraphs: [
      '• Pengembang tidak berkewajiban memenuhi permintaan fitur, menyediakan pembaruan rutin, memperbaiki bug tertentu, atau memberikan dukungan teknis.',
      '• Pengembang berhak mengubah, menghapus fitur, atau menghentikan pengembangan kapan saja.',
      '• Jika menginginkan perubahan sesuai kebutuhan Anda, Anda dipersilakan untuk melakukan fork dan memodifikasi kode sumbernya sendiri.',
    ],
  ),
  _LegalSection(
    heading: '3. Lisensi Perangkat Lunak Bebas (GNU GPLv3)',
    paragraphs: [
      'Kode sumber Feapi dilisensikan di bawah GNU General Public License v3.0 (GPLv3). Anda bebas menggunakan, mempelajari, memodifikasi, dan mendistribusikan ulang sesuai ketentuan GPLv3 (lihat berkas LICENSE di repository).',
    ],
  ),
  _LegalSection(
    heading: '4. Tanggung Jawab Data & Pencadangan Pengguna',
    paragraphs: [
      '• Anda bertanggung jawab penuh atas pencatatan, verifikasi angka, dan pencadangan berkala data Anda sendiri (.enc, .csv, atau Google Drive).',
      '• Cadangan terenkripsi (.enc) menggunakan algoritma AES-256 (mode SIC/CTR, IV 128-bit) dengan password Anda sendiri. Jika lupa password, data tidak dapat dipulihkan oleh siapa pun termasuk pengembang.',
      '• Feapi bukan layanan konsultasi keuangan, akuntansi, perpajakan, maupun hukum.',
    ],
  ),
  _LegalSection(
    heading: '5. Batasan Tanggung Jawab',
    paragraphs: [
      'Sejauh diizinkan oleh hukum yang berlaku, pengembang (labambangpunto) dan kontributor tidak bertanggung jawab atas kerugian langsung, tidak langsung, insidental, khusus, atau konsekuensial — termasuk kehilangan data atau kerugian finansial — akibat penggunaan aplikasi ini.',
    ],
  ),
  _LegalSection(
    heading: '6. Layanan Pihak Ketiga',
    paragraphs: [
      'Fitur sinkronisasi opsional memanfaatkan Google Drive dengan akses terbatas hanya pada 2 ruang lingkup: https://www.googleapis.com/auth/drive.appdata dan https://www.googleapis.com/auth/drive.file. Penggunaannya tunduk pada syarat, ketentuan, dan kebijakan privasi Google.',
    ],
  ),
  _LegalSection(
    heading: '7. Perubahan Ketentuan & Kontak',
    paragraphs: [
      'Ketentuan Layanan ini dapat diperbarui sewaktu-waktu. Pertanyaan atau diskusi dapat disampaikan melalui email liabalanocreation@gmail.com atau GitHub Discussions (github.com/labambangpunto/feapi/discussions).',
    ],
  ),
];

class _LegalDocScreen extends StatelessWidget {
  final String title;
  final String updatedAt;
  final List<_LegalSection> sections;

  const _LegalDocScreen({
    required this.title,
    required this.updatedAt,
    required this.sections,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.appBarHeadingStyle,
            ),
            Text(
              updatedAt,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(0, 0, 0, 24),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 840),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final section in sections)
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
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                section.heading,
                                style: const TextStyle(
                                  fontSize: 15.5,
                                  fontWeight: FontWeight.bold,
                                  fontVariations:
                                      AppTypography.headingFontVariations,
                                ),
                              ),
                              const SizedBox(height: 8),
                              for (int i = 0; i < section.paragraphs.length; i++) ...[
                                if (i > 0) const SizedBox(height: 6),
                                Text(
                                  section.paragraphs[i],
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    height: 1.45,
                                    color: colorScheme.onSurfaceVariant,
                                  ),
                                ),
                              ],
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
      ),
    );
  }
}
