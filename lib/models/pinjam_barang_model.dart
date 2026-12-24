enum TipePinjamBarang { meminjamkan, dipinjamkan }

class PinjamBarangModel {
  final String id;
  final TipePinjamBarang tipe;
  final String namaBarang;
  final int kuantitas;
  final String pihakTerkait;
  final DateTime waktu;
  final DateTime tenggatWaktu;
  final DateTime? tanggalKembali;
  final String catatan;
  final bool isSelesai;

  PinjamBarangModel({
    required this.id,
    required this.tipe,
    required this.namaBarang,
    this.kuantitas = 1,
    required this.pihakTerkait,
    required this.waktu,
    required this.tenggatWaktu,
    this.tanggalKembali,
    required this.catatan,
    this.isSelesai = false,
  });

  PinjamBarangModel copyWith({
    String? id,
    TipePinjamBarang? tipe,
    String? namaBarang,
    int? kuantitas,
    String? pihakTerkait,
    DateTime? waktu,
    DateTime? tenggatWaktu,
    DateTime? tanggalKembali,
    bool clearTanggalKembali = false,
    String? catatan,
    bool? isSelesai,
  }) {
    return PinjamBarangModel(
      id: id ?? this.id,
      tipe: tipe ?? this.tipe,
      namaBarang: namaBarang ?? this.namaBarang,
      kuantitas: kuantitas ?? this.kuantitas,
      pihakTerkait: pihakTerkait ?? this.pihakTerkait,
      waktu: waktu ?? this.waktu,
      tenggatWaktu: tenggatWaktu ?? this.tenggatWaktu,
      tanggalKembali: clearTanggalKembali
          ? null
          : (tanggalKembali ?? this.tanggalKembali),
      catatan: catatan ?? this.catatan,
      isSelesai: isSelesai ?? this.isSelesai,
    );
  }
}
