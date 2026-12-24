enum PelakuTukarUang { sayaMenukar, orangLainMenukar }

class TukarUangModel {
  final String id;
  final PelakuTukarUang pelaku;
  final double nominal;
  final String pihakTerkait;
  final String? akunDiberikanId;
  final String? akunDiterimaId;
  final DateTime waktu;
  final String catatan;

  TukarUangModel({
    required this.id,
    required this.pelaku,
    required this.nominal,
    required this.pihakTerkait,
    this.akunDiberikanId,
    this.akunDiterimaId,
    required this.waktu,
    required this.catatan,
  });

  TukarUangModel copyWith({
    String? id,
    PelakuTukarUang? pelaku,
    double? nominal,
    String? pihakTerkait,
    String? akunDiberikanId,
    String? akunDiterimaId,
    DateTime? waktu,
    String? catatan,
  }) {
    return TukarUangModel(
      id: id ?? this.id,
      pelaku: pelaku ?? this.pelaku,
      nominal: nominal ?? this.nominal,
      pihakTerkait: pihakTerkait ?? this.pihakTerkait,
      akunDiberikanId: akunDiberikanId ?? this.akunDiberikanId,
      akunDiterimaId: akunDiterimaId ?? this.akunDiterimaId,
      waktu: waktu ?? this.waktu,
      catatan: catatan ?? this.catatan,
    );
  }
}
