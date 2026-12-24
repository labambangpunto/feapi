enum SkenarioTitipBarang { titipBeli, titipLetak }

enum TipeTitipBarang { menitipkan, dititipkan }

enum TujuanTitipLetak { diambilKembali, dipindahkanKePihakKetiga }

class TitipBarangModel {
  final String id;
  final SkenarioTitipBarang skenario;
  final TipeTitipBarang tipe;
  final String namaBarang;
  final int kuantitas;
  final String pihakTerkait;
  final double? nominal;
  final bool sudahDibeli;
  final bool sudahLunas;
  final String? akunBeliId;
  final String? akunLunasId;
  final DateTime? tanggalBeli;
  final DateTime? tanggalLunas;
  final DateTime? tanggalAmbil;
  final TujuanTitipLetak? tujuanAkhir;
  final String? pihakKetiga;
  final DateTime waktu;
  final DateTime tenggatWaktu;
  final String catatan;
  final bool isSelesai;

  TitipBarangModel({
    required this.id,
    this.skenario = SkenarioTitipBarang.titipLetak,
    required this.tipe,
    required this.namaBarang,
    this.kuantitas = 1,
    required this.pihakTerkait,
    this.nominal,
    this.sudahDibeli = false,
    this.sudahLunas = false,
    this.akunBeliId,
    this.akunLunasId,
    this.tanggalBeli,
    this.tanggalLunas,
    this.tanggalAmbil,
    this.tujuanAkhir,
    this.pihakKetiga,
    required this.waktu,
    required this.tenggatWaktu,
    required this.catatan,
    this.isSelesai = false,
  });

  TitipBarangModel copyWith({
    String? id,
    SkenarioTitipBarang? skenario,
    TipeTitipBarang? tipe,
    String? namaBarang,
    int? kuantitas,
    String? pihakTerkait,
    double? nominal,
    bool clearNominal = false,
    bool? sudahDibeli,
    bool? sudahLunas,
    String? akunBeliId,
    bool clearAkunBeliId = false,
    String? akunLunasId,
    bool clearAkunLunasId = false,
    DateTime? tanggalBeli,
    bool clearTanggalBeli = false,
    DateTime? tanggalLunas,
    bool clearTanggalLunas = false,
    DateTime? tanggalAmbil,
    bool clearTanggalAmbil = false,
    TujuanTitipLetak? tujuanAkhir,
    bool clearTujuanAkhir = false,
    String? pihakKetiga,
    bool clearPihakKetiga = false,
    DateTime? waktu,
    DateTime? tenggatWaktu,
    String? catatan,
    bool? isSelesai,
  }) {
    return TitipBarangModel(
      id: id ?? this.id,
      skenario: skenario ?? this.skenario,
      tipe: tipe ?? this.tipe,
      namaBarang: namaBarang ?? this.namaBarang,
      kuantitas: kuantitas ?? this.kuantitas,
      pihakTerkait: pihakTerkait ?? this.pihakTerkait,
      nominal: clearNominal ? null : (nominal ?? this.nominal),
      sudahDibeli: sudahDibeli ?? this.sudahDibeli,
      sudahLunas: sudahLunas ?? this.sudahLunas,
      akunBeliId: clearAkunBeliId ? null : (akunBeliId ?? this.akunBeliId),
      akunLunasId: clearAkunLunasId ? null : (akunLunasId ?? this.akunLunasId),
      tanggalBeli: clearTanggalBeli ? null : (tanggalBeli ?? this.tanggalBeli),
      tanggalLunas: clearTanggalLunas
          ? null
          : (tanggalLunas ?? this.tanggalLunas),
      tanggalAmbil: clearTanggalAmbil
          ? null
          : (tanggalAmbil ?? this.tanggalAmbil),
      tujuanAkhir: clearTujuanAkhir ? null : (tujuanAkhir ?? this.tujuanAkhir),
      pihakKetiga: clearPihakKetiga ? null : (pihakKetiga ?? this.pihakKetiga),
      waktu: waktu ?? this.waktu,
      tenggatWaktu: tenggatWaktu ?? this.tenggatWaktu,
      catatan: catatan ?? this.catatan,
      isSelesai: isSelesai ?? this.isSelesai,
    );
  }
}
