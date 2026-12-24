import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sqflite/sqflite.dart';

import '../data/database_helper.dart';
import '../models/transaksi_model.dart';
import '../models/akun_model.dart';
import '../models/label_model.dart';
import '../models/utang_piutang_model.dart';
import '../models/pinjam_barang_model.dart';
import '../models/titip_barang_model.dart';
import '../models/tukar_uang_model.dart';

final databaseRepositoryProvider = Provider<DatabaseRepository>((ref) {
  return DatabaseRepository();
});

class DatabaseRepository {
  final DatabaseHelper _dbHelper = DatabaseHelper.instance;

  // ==============================
  // CRUD TRANSAKSI
  // ==============================

  Future<int> insertTransaksi(TransaksiModel transaksi) async {
    final effectiveLabelId = transaksi.tipe == TipeTransaksi.transfer
        ? null
        : transaksi.labelId;

    if (effectiveLabelId != null && effectiveLabelId.isNotEmpty) {
      if (effectiveLabelId.split(',').length > 10) {
        throw Exception(
          'Maksimal hanya 10 label yang dapat digunakan bersamaan.',
        );
      }
    }

    final db = await _dbHelper.database;
    return await db.insert('transaksi', {
      'id': transaksi.id,
      'tipe': transaksi.tipe.name,
      'nominal': transaksi.nominal.toInt(),
      'biayaTambahan': transaksi.biayaTambahan?.toInt(),
      'kuantitas': transaksi.kuantitas,
      'akunSumberId': transaksi.akunSumberId,
      'akunTujuanId': transaksi.akunTujuanId,
      'labelId': effectiveLabelId,
      'waktu': transaksi.waktu.millisecondsSinceEpoch,
      'catatan': transaksi.catatan,
    });
  }

  Future<List<TransaksiModel>> getSemuaTransaksi() async {
    final db = await _dbHelper.database;
    final List<Map<String, dynamic>> maps = await db.query(
      'transaksi',
      orderBy: 'waktu DESC',
    );

    return List.generate(maps.length, (i) {
      final tipe = TipeTransaksi.values.byName(maps[i]['tipe']);
      return TransaksiModel(
        id: maps[i]['id'],
        tipe: tipe,
        nominal: (maps[i]['nominal'] as num).toDouble(),
        biayaTambahan: maps[i]['biayaTambahan'] != null
            ? (maps[i]['biayaTambahan'] as num).toDouble()
            : null,
        kuantitas: maps[i]['kuantitas'],
        akunSumberId: maps[i]['akunSumberId'],
        akunTujuanId: maps[i]['akunTujuanId'],
        labelId: tipe == TipeTransaksi.transfer ? null : maps[i]['labelId'],
        waktu: DateTime.fromMillisecondsSinceEpoch(maps[i]['waktu'] as int),
        catatan: maps[i]['catatan'],
      );
    });
  }

  Future<int> updateTransaksi(TransaksiModel transaksi) async {
    final effectiveLabelId = transaksi.tipe == TipeTransaksi.transfer
        ? null
        : transaksi.labelId;

    if (effectiveLabelId != null && effectiveLabelId.isNotEmpty) {
      if (effectiveLabelId.split(',').length > 10) {
        throw Exception(
          'Maksimal hanya 10 label yang dapat digunakan bersamaan.',
        );
      }
    }

    final db = await _dbHelper.database;
    return await db.update(
      'transaksi',
      {
        'tipe': transaksi.tipe.name,
        'nominal': transaksi.nominal.toInt(),
        'biayaTambahan': transaksi.biayaTambahan?.toInt(),
        'kuantitas': transaksi.kuantitas,
        'akunSumberId': transaksi.akunSumberId,
        'akunTujuanId': transaksi.akunTujuanId,
        'labelId': effectiveLabelId,
        'waktu': transaksi.waktu.millisecondsSinceEpoch,
        'catatan': transaksi.catatan,
      },
      where: 'id = ?',
      whereArgs: [transaksi.id],
    );
  }

  Future<int> deleteTransaksi(String id) async {
    final db = await _dbHelper.database;
    return await db.delete('transaksi', where: 'id = ?', whereArgs: [id]);
  }

  // ==============================
  // CRUD AKUN
  // ==============================

  Future<int> insertAkun(AkunModel akun) async {
    final db = await _dbHelper.database;
    return await db.insert('akun', akun.toMap());
  }

  Future<List<AkunModel>> getSemuaAkun() async {
    final db = await _dbHelper.database;
    final List<Map<String, dynamic>> maps = await db.query('akun');

    return List.generate(maps.length, (i) {
      return AkunModel.fromMap(maps[i]);
    });
  }

  Future<int> deleteAkun(String id) async {
    final db = await _dbHelper.database;
    return await db.delete('akun', where: 'id = ?', whereArgs: [id]);
  }

  Future<int> updateAkun(AkunModel akun) async {
    final db = await _dbHelper.database;
    return await db.update(
      'akun',
      akun.toMap(),
      where: 'id = ?',
      whereArgs: [akun.id],
    );
  }

  // ==============================
  // CRUD LABEL
  // ==============================

  Future<int> insertLabel(LabelModel label) async {
    final db = await _dbHelper.database;
    return await db.insert('label', label.toMap());
  }

  // UBAH FUNGSI INI
  Future<List<LabelModel>> getSemuaLabel() async {
    final db = await _dbHelper.database;
    final List<Map<String, dynamic>> maps = await db.query('label');

    // Hapus blok pengecekan `hasUtang` dan `hasPiutang` beserta logika insert
    return List.generate(maps.length, (i) {
      return LabelModel.fromMap(maps[i]);
    });
  }

  Future<int> deleteLabel(String id) async {
    final db = await _dbHelper.database;
    return await db.delete('label', where: 'id = ?', whereArgs: [id]);
  }

  Future<int> updateLabel(LabelModel label) async {
    final db = await _dbHelper.database;
    return await db.update(
      'label',
      label.toMap(),
      where: 'id = ?',
      whereArgs: [label.id],
    );
  }

  // ==============================
  // CRUD UTANG PIUTANG
  // ==============================

  Future<int> insertUtangPiutang(UtangPiutangModel data) async {
    final db = await _dbHelper.database;
    return await db.insert('utang_piutang', {
      'id': data.id,
      'tipe': data.tipe.name,
      'nominal': data.nominal.toInt(),
      'pihakTerkait': data.pihakTerkait,
      'akunId': data.akunId,
      'waktu': data.waktu.millisecondsSinceEpoch,
      'tenggatWaktu': data.tenggatWaktu.millisecondsSinceEpoch,
      'tanggalPelunasan': data.tanggalPelunasan?.millisecondsSinceEpoch,
      'catatan': data.catatan,
      'isLunas': data.isLunas ? 1 : 0,
    });
  }

  Future<List<UtangPiutangModel>> getSemuaUtangPiutang() async {
    final db = await _dbHelper.database;
    final List<Map<String, dynamic>> maps = await db.query(
      'utang_piutang',
      orderBy: 'waktu DESC',
    );

    return List.generate(maps.length, (i) {
      return UtangPiutangModel(
        id: maps[i]['id'],
        tipe: TipeUtangPiutang.values.byName(maps[i]['tipe']),
        nominal: (maps[i]['nominal'] as num).toDouble(),
        pihakTerkait: maps[i]['pihakTerkait'],
        akunId: maps[i]['akunId'],
        waktu: DateTime.fromMillisecondsSinceEpoch(maps[i]['waktu'] as int),
        tenggatWaktu: DateTime.fromMillisecondsSinceEpoch(
          maps[i]['tenggatWaktu'] as int,
        ),
        tanggalPelunasan: maps[i]['tanggalPelunasan'] != null
            ? DateTime.fromMillisecondsSinceEpoch(
                maps[i]['tanggalPelunasan'] as int,
              )
            : null,
        catatan: maps[i]['catatan'],
        isLunas: maps[i]['isLunas'] == 1,
      );
    });
  }

  Future<int> updateUtangPiutang(UtangPiutangModel data) async {
    final db = await _dbHelper.database;
    return await db.update(
      'utang_piutang',
      {
        'tipe': data.tipe.name,
        'nominal': data.nominal.toInt(),
        'pihakTerkait': data.pihakTerkait,
        'akunId': data.akunId,
        'waktu': data.waktu.millisecondsSinceEpoch,
        'tenggatWaktu': data.tenggatWaktu.millisecondsSinceEpoch,
        'tanggalPelunasan': data.tanggalPelunasan?.millisecondsSinceEpoch,
        'catatan': data.catatan,
        'isLunas': data.isLunas ? 1 : 0,
      },
      where: 'id = ?',
      whereArgs: [data.id],
    );
  }

  Future<int> deleteUtangPiutang(String id) async {
    final db = await _dbHelper.database;
    return await db.delete('utang_piutang', where: 'id = ?', whereArgs: [id]);
  }

  // ==============================
  // CRUD PINJAM BARANG
  // ==============================

  Future<int> insertPinjamBarang(PinjamBarangModel data) async {
    final db = await _dbHelper.database;
    return await db.insert('pinjam_barang', {
      'id': data.id,
      'tipe': data.tipe.name,
      'namaBarang': data.namaBarang,
      'kuantitas': data.kuantitas,
      'pihakTerkait': data.pihakTerkait,
      'waktu': data.waktu.millisecondsSinceEpoch,
      'tenggatWaktu': data.tenggatWaktu.millisecondsSinceEpoch,
      'tanggalKembali': data.tanggalKembali?.millisecondsSinceEpoch,
      'catatan': data.catatan,
      'isSelesai': data.isSelesai ? 1 : 0,
    });
  }

  Future<List<PinjamBarangModel>> getSemuaPinjamBarang() async {
    final db = await _dbHelper.database;
    final List<Map<String, dynamic>> maps = await db.query(
      'pinjam_barang',
      orderBy: 'waktu DESC',
    );

    return List.generate(maps.length, (i) {
      return PinjamBarangModel(
        id: maps[i]['id'],
        tipe: TipePinjamBarang.values.byName(maps[i]['tipe']),
        namaBarang: maps[i]['namaBarang'],
        kuantitas: (maps[i]['kuantitas'] as num).toInt(),
        pihakTerkait: maps[i]['pihakTerkait'],
        waktu: DateTime.fromMillisecondsSinceEpoch(maps[i]['waktu'] as int),
        tenggatWaktu: DateTime.fromMillisecondsSinceEpoch(
          maps[i]['tenggatWaktu'] as int,
        ),
        tanggalKembali: maps[i]['tanggalKembali'] != null
            ? DateTime.fromMillisecondsSinceEpoch(
                maps[i]['tanggalKembali'] as int,
              )
            : null,
        catatan: maps[i]['catatan'],
        isSelesai: maps[i]['isSelesai'] == 1,
      );
    });
  }

  Future<int> updatePinjamBarang(PinjamBarangModel data) async {
    final db = await _dbHelper.database;
    return await db.update(
      'pinjam_barang',
      {
        'tipe': data.tipe.name,
        'namaBarang': data.namaBarang,
        'kuantitas': data.kuantitas,
        'pihakTerkait': data.pihakTerkait,
        'waktu': data.waktu.millisecondsSinceEpoch,
        'tenggatWaktu': data.tenggatWaktu.millisecondsSinceEpoch,
        'tanggalKembali': data.tanggalKembali?.millisecondsSinceEpoch,
        'catatan': data.catatan,
        'isSelesai': data.isSelesai ? 1 : 0,
      },
      where: 'id = ?',
      whereArgs: [data.id],
    );
  }

  Future<int> deletePinjamBarang(String id) async {
    final db = await _dbHelper.database;
    return await db.delete('pinjam_barang', where: 'id = ?', whereArgs: [id]);
  }

  // ==============================
  // CRUD TITIP BARANG
  // ==============================

  Future<int> insertTitipBarang(TitipBarangModel data) async {
    final db = await _dbHelper.database;
    return await db.insert('titip_barang', {
      'id': data.id,
      'skenario': data.skenario.name,
      'tipe': data.tipe.name,
      'namaBarang': data.namaBarang,
      'kuantitas': data.kuantitas,
      'pihakTerkait': data.pihakTerkait,
      'nominal': data.nominal?.toInt(),
      'sudahDibeli': data.sudahDibeli ? 1 : 0,
      'sudahLunas': data.sudahLunas ? 1 : 0,
      'akunBeliId': data.akunBeliId,
      'akunLunasId': data.akunLunasId,
      'tanggalBeli': data.tanggalBeli?.millisecondsSinceEpoch,
      'tanggalLunas': data.tanggalLunas?.millisecondsSinceEpoch,
      'tanggalAmbil': data.tanggalAmbil?.millisecondsSinceEpoch,
      'tujuanAkhir': data.tujuanAkhir?.name,
      'pihakKetiga': data.pihakKetiga,
      'waktu': data.waktu.millisecondsSinceEpoch,
      'tenggatWaktu': data.tenggatWaktu.millisecondsSinceEpoch,
      'catatan': data.catatan,
      'isSelesai': data.isSelesai ? 1 : 0,
    });
  }

  Future<List<TitipBarangModel>> getSemuaTitipBarang() async {
    final db = await _dbHelper.database;
    final List<Map<String, dynamic>> maps = await db.query(
      'titip_barang',
      orderBy: 'waktu DESC',
    );

    return List.generate(maps.length, (i) {
      final skenarioName = maps[i]['skenario'] as String?;
      final skenario = skenarioName != null
          ? SkenarioTitipBarang.values.byName(skenarioName)
          : SkenarioTitipBarang.titipLetak;
      final tipe = TipeTitipBarang.values.byName(maps[i]['tipe']);
      final tujuanName = maps[i]['tujuanAkhir'] as String?;
      final tujuanAkhir = tujuanName != null
          ? TujuanTitipLetak.values.byName(tujuanName)
          : null;
      final waktu = DateTime.fromMillisecondsSinceEpoch(
        maps[i]['waktu'] as int,
      );
      final rawTenggat = maps[i]['tenggatWaktu'] as int?;
      final rawTanggalBeli = maps[i]['tanggalBeli'] as int?;
      final rawTanggalLunas = maps[i]['tanggalLunas'] as int?;
      final rawTanggalAmbil = maps[i]['tanggalAmbil'] as int?;

      return TitipBarangModel(
        id: maps[i]['id'],
        skenario: skenario,
        tipe: tipe,
        namaBarang: maps[i]['namaBarang'],
        kuantitas: (maps[i]['kuantitas'] as num).toInt(),
        pihakTerkait: maps[i]['pihakTerkait'],
        nominal: maps[i]['nominal'] != null
            ? (maps[i]['nominal'] as num).toDouble()
            : null,
        sudahDibeli: maps[i]['sudahDibeli'] == 1,
        sudahLunas: maps[i]['sudahLunas'] == 1,
        akunBeliId: maps[i]['akunBeliId'] as String?,
        akunLunasId: maps[i]['akunLunasId'] as String?,
        tanggalBeli: rawTanggalBeli != null
            ? DateTime.fromMillisecondsSinceEpoch(rawTanggalBeli)
            : null,
        tanggalLunas: rawTanggalLunas != null
            ? DateTime.fromMillisecondsSinceEpoch(rawTanggalLunas)
            : null,
        tanggalAmbil: rawTanggalAmbil != null
            ? DateTime.fromMillisecondsSinceEpoch(rawTanggalAmbil)
            : null,
        tujuanAkhir: tujuanAkhir,
        pihakKetiga: maps[i]['pihakKetiga'] as String?,
        waktu: waktu,
        tenggatWaktu: rawTenggat != null
            ? DateTime.fromMillisecondsSinceEpoch(rawTenggat)
            : waktu,
        catatan: maps[i]['catatan'],
        isSelesai: maps[i]['isSelesai'] == 1,
      );
    });
  }

  Future<int> updateTitipBarang(TitipBarangModel data) async {
    final db = await _dbHelper.database;
    return await db.update(
      'titip_barang',
      {
        'skenario': data.skenario.name,
        'tipe': data.tipe.name,
        'namaBarang': data.namaBarang,
        'kuantitas': data.kuantitas,
        'pihakTerkait': data.pihakTerkait,
        'nominal': data.nominal?.toInt(),
        'sudahDibeli': data.sudahDibeli ? 1 : 0,
        'sudahLunas': data.sudahLunas ? 1 : 0,
        'akunBeliId': data.akunBeliId,
        'akunLunasId': data.akunLunasId,
        'tanggalBeli': data.tanggalBeli?.millisecondsSinceEpoch,
        'tanggalLunas': data.tanggalLunas?.millisecondsSinceEpoch,
        'tanggalAmbil': data.tanggalAmbil?.millisecondsSinceEpoch,
        'tujuanAkhir': data.tujuanAkhir?.name,
        'pihakKetiga': data.pihakKetiga,
        'waktu': data.waktu.millisecondsSinceEpoch,
        'tenggatWaktu': data.tenggatWaktu.millisecondsSinceEpoch,
        'catatan': data.catatan,
        'isSelesai': data.isSelesai ? 1 : 0,
      },
      where: 'id = ?',
      whereArgs: [data.id],
    );
  }

  Future<int> deleteTitipBarang(String id) async {
    final db = await _dbHelper.database;
    return await db.delete('titip_barang', where: 'id = ?', whereArgs: [id]);
  }

  // ==============================
  // CRUD TUKAR UANG
  // ==============================

  Future<int> insertTukarUang(TukarUangModel data) async {
    final db = await _dbHelper.database;
    return await db.insert('tukar_uang', {
      'id': data.id,
      'pelaku': data.pelaku.name,
      'arah': '',
      'nominal': data.nominal.toInt(),
      'pihakTerkait': data.pihakTerkait,
      'akunDiberikanId': data.akunDiberikanId,
      'akunDiterimaId': data.akunDiterimaId,
      'waktu': data.waktu.millisecondsSinceEpoch,
      'tenggatWaktu': data.waktu.millisecondsSinceEpoch,
      'catatan': data.catatan,
      'isSelesai': 1,
    });
  }

  Future<List<TukarUangModel>> getSemuaTukarUang() async {
    final db = await _dbHelper.database;
    final List<Map<String, dynamic>> maps = await db.query(
      'tukar_uang',
      orderBy: 'waktu DESC',
    );

    return List.generate(maps.length, (i) {
      return TukarUangModel(
        id: maps[i]['id'],
        pelaku: PelakuTukarUang.values.byName(maps[i]['pelaku']),
        nominal: (maps[i]['nominal'] as num).toDouble(),
        pihakTerkait: maps[i]['pihakTerkait'],
        akunDiberikanId: maps[i]['akunDiberikanId'] as String?,
        akunDiterimaId: maps[i]['akunDiterimaId'] as String?,
        waktu: DateTime.fromMillisecondsSinceEpoch(maps[i]['waktu'] as int),
        catatan: maps[i]['catatan'],
      );
    });
  }

  Future<int> updateTukarUang(TukarUangModel data) async {
    final db = await _dbHelper.database;
    return await db.update(
      'tukar_uang',
      {
        'pelaku': data.pelaku.name,
        'arah': '',
        'nominal': data.nominal.toInt(),
        'pihakTerkait': data.pihakTerkait,
        'akunDiberikanId': data.akunDiberikanId,
        'akunDiterimaId': data.akunDiterimaId,
        'waktu': data.waktu.millisecondsSinceEpoch,
        'tenggatWaktu': data.waktu.millisecondsSinceEpoch,
        'catatan': data.catatan,
        'isSelesai': 1,
      },
      where: 'id = ?',
      whereArgs: [data.id],
    );
  }

  Future<int> deleteTukarUang(String id) async {
    final db = await _dbHelper.database;
    return await db.delete('tukar_uang', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> resetDatabase() async {
    await _dbHelper.resetSeluruhDatabase();
  }

  // ==============================
  // BUAT PROFIL YGY
  // ==============================

  Future<Map<String, dynamic>?> getProfil() async {
    final db = await _dbHelper.database;
    final result = await db.query('profil', where: 'id = 1');
    return result.isNotEmpty ? result.first : null;
  }

  Future<void> saveProfil(String nama, String? fotoBase64) async {
    final db = await _dbHelper.database;
    await db.insert('profil', {
      'id': 1,
      'nama': nama,
      'fotoBase64': fotoBase64,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }
}
