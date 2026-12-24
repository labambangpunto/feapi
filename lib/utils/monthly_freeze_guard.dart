import 'package:material_ui/material_ui.dart';

/// Utilitas pembekuan otomatis bulanan untuk seluruh log
/// (Transaksi, Utang/Piutang, Pinjam Barang, Titip Barang, dan Tukar Uang).
///
/// Semua catatan dari bulan-bulan sebelum bulan kalender berjalan otomatis
/// berstatus beku. Modifikasi tetap diperbolehkan, tetapi mewajibkan 2 kali
/// konfirmasi agar perubahan dilakukan secara sengaja dan sadar.
class MonthlyFreezeGuard {
  MonthlyFreezeGuard._();

  static const List<String> _bulanNames = [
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

  /// Mengembalikan `true` jika [waktu] berada di bulan sebelum bulan berjalan.
  static bool isFrozen(DateTime waktu, {DateTime? now}) {
    final reference = now ?? DateTime.now();
    return waktu.year < reference.year ||
        (waktu.year == reference.year && waktu.month < reference.month);
  }

  /// Format bulan dan tahun dalam Bahasa Indonesia (contoh: `November 2026`).
  static String formatBulanTahun(DateTime waktu) {
    return '${_bulanNames[waktu.month]} ${waktu.year}';
  }

  /// Menampilkan 2 kali konfirmasi beruntun jika [waktu] berada di bulan beku
  /// (atau jika [additionalDate] yang juga diperiksa berada di bulan beku).
  ///
  /// Mengembalikan `true` jika tidak beku atau pengguna menyetujui kedua dialog.
  static Future<bool> confirmModification(
    BuildContext context, {
    required DateTime waktu,
    DateTime? additionalDate,
    required String actionLabel,
    String? itemDescription,
    bool isDestructive = false,
    String? confirmLabel,
  }) async {
    final frozenTarget = isFrozen(waktu)
        ? waktu
        : (additionalDate != null && isFrozen(additionalDate)
              ? additionalDate
              : null);
    if (frozenTarget == null) return true;

    final bulanTahun = formatBulanTahun(frozenTarget);
    final detailText = itemDescription != null && itemDescription.isNotEmpty
        ? ' ($itemDescription)'
        : '';

    final firstConfirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        icon: Icon(
          Icons.ac_unit_rounded,
          color: isDestructive ? Colors.red : Colors.blueGrey,
        ),
        title: const Text('Catatan Sudah Membeku (1/2)'),
        content: Text(
          'Catatan pada bulan $bulanTahun telah membeku otomatis karena sudah memasuki bulan baru.\n\n'
          'Apakah Anda yakin ingin $actionLabel$detailText?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Lanjutkan'),
          ),
        ],
      ),
    );

    if (firstConfirmed != true || !context.mounted) return false;

    final secondConfirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        icon: Icon(
          Icons.warning_amber_rounded,
          color: isDestructive ? Colors.red : Colors.orange.shade700,
        ),
        title: const Text('Konfirmasi Akhir (2/2)'),
        content: Text(
          'Mengubah catatan bulan $bulanTahun yang sudah membeku akan memengaruhi riwayat dan capaian bulan lalu.\n\n'
          'Pastikan perubahan ini dilakukan secara sengaja dan sadar. Tetap $actionLabel?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: isDestructive
                ? FilledButton.styleFrom(backgroundColor: Colors.red)
                : null,
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(
              confirmLabel ??
                  (isDestructive ? 'Ya, Hapus' : 'Ya, Simpan Perubahan'),
            ),
          ),
        ],
      ),
    );

    return secondConfirmed == true;
  }
}
