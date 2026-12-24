enum TipeLabel { pengeluaran, pemasukan }

class LabelModel {
  final String id;
  final String nama;
  final TipeLabel tipe;
  final bool isDibekukan;

  LabelModel({
    required this.id,
    required this.nama,
    this.tipe = TipeLabel.pengeluaran,
    this.isDibekukan = false,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'nama': nama,
      'tipe': tipe.name,
      'isDibekukan': isDibekukan ? 1 : 0,
    };
  }

  factory LabelModel.fromMap(Map<String, dynamic> map) {
    final rawTipe = map['tipe'] as String?;
    final tipe = TipeLabel.values.firstWhere(
      (e) => e.name == rawTipe,
      orElse: () => TipeLabel.pengeluaran,
    );
    return LabelModel(
      id: map['id'],
      nama: map['nama'],
      tipe: tipe,
      isDibekukan: map['isDibekukan'] == 1,
    );
  }

  LabelModel copyWith({
    String? id,
    String? nama,
    TipeLabel? tipe,
    bool? isDibekukan,
  }) {
    return LabelModel(
      id: id ?? this.id,
      nama: nama ?? this.nama,
      tipe: tipe ?? this.tipe,
      isDibekukan: isDibekukan ?? this.isDibekukan,
    );
  }
}
