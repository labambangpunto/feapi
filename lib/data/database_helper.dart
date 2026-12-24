import 'dart:io';

import 'package:path/path.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();
  static Database? _database;

  DatabaseHelper._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('feapi_app_data.db');
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    if (Platform.isWindows || Platform.isLinux) {
      sqfliteFfiInit();
      databaseFactory = databaseFactoryFfi;
    }

    final dbPath = await getDatabasesPath();
    final path = join(dbPath, filePath);

    return await openDatabase(
      path,
      version: 9,
      onConfigure: _onConfigure,
      onCreate: _createDB,
      onUpgrade: _onUpgrade,
    );
  }

  Future _onConfigure(Database db) async {
    await db.execute('PRAGMA foreign_keys = ON');
  }

  Future _createDB(Database db, int version) async {
    const idType = 'TEXT PRIMARY KEY';
    const textType = 'TEXT NOT NULL';
    const textNullType = 'TEXT';
    const intType = 'INTEGER NOT NULL';
    const intNullType = 'INTEGER';

    await db.execute('''
    CREATE TABLE akun(
      id $idType,
      nama $textType,
      isDibekukan INTEGER DEFAULT 0
    )
    ''');

    await db.execute('''
    CREATE TABLE label (
      id $idType,
      nama $textType,
      tipe $textType DEFAULT 'pengeluaran',
      isDibekukan INTEGER DEFAULT 0
    )
    ''');

    await db.execute('''
    CREATE TABLE transaksi (
      id $idType,
      tipe $textType,
      nominal $intType,
      biayaTambahan $intNullType,
      kuantitas $intType,
      akunSumberId $textNullType,
      akunTujuanId $textNullType,
      labelId $textNullType,
      waktu $intType,
      catatan $textType,
      FOREIGN KEY (akunSumberId) REFERENCES akun (id) ON DELETE SET NULL,
      FOREIGN KEY (akunTujuanId) REFERENCES akun (id) ON DELETE SET NULL
    )
    ''');

    await db.execute('''
    CREATE TABLE utang_piutang (
      id $idType,
      tipe $textType,
      nominal $intType,
      pihakTerkait $textType,
      akunId $textNullType,
      waktu $intType,
      tenggatWaktu $intType,
      tanggalPelunasan $intNullType,
      catatan $textType,
      isLunas $intType,
      FOREIGN KEY (akunId) REFERENCES akun (id) ON DELETE SET NULL
    )
    ''');

    await db.execute('''
    CREATE TABLE profil (
      id INTEGER PRIMARY KEY CHECK (id = 1),
      nama TEXT,
      fotoBase64 TEXT
    )
    ''');

    await db.execute('CREATE INDEX idx_transaksi_waktu ON transaksi(waktu)');
    await db.execute(
      'CREATE INDEX idx_transaksi_akun_sumber ON transaksi(akunSumberId)',
    );
    await db.execute(
      'CREATE INDEX idx_transaksi_akun_tujuan ON transaksi(akunTujuanId)',
    );
    await db.execute('CREATE INDEX idx_transaksi_label ON transaksi(labelId)');

    await db.execute('CREATE INDEX idx_up_waktu ON utang_piutang(waktu)');
    await db.execute('CREATE INDEX idx_up_akun ON utang_piutang(akunId)');

    await _createTablesV2(db);
  }

  Future _createTablesV2(Database db) async {
    const idType = 'TEXT PRIMARY KEY';
    const textType = 'TEXT NOT NULL';
    const intType = 'INTEGER NOT NULL';

    await db.execute('''
    CREATE TABLE IF NOT EXISTS pinjam_barang (
      id $idType,
      tipe $textType,
      namaBarang $textType,
      kuantitas $intType,
      pihakTerkait $textType,
      waktu $intType,
      tenggatWaktu $intType,
      tanggalKembali INTEGER,
      catatan $textType,
      isSelesai $intType
    )
    ''');

    await db.execute('''
    CREATE TABLE IF NOT EXISTS titip_barang (
      id $idType,
      skenario $textType DEFAULT 'titipLetak',
      tipe $textType,
      namaBarang $textType,
      kuantitas $intType,
      pihakTerkait $textType,
      nominal INTEGER,
      sudahDibeli $intType DEFAULT 0,
      sudahLunas $intType DEFAULT 0,
      akunBeliId TEXT,
      akunLunasId TEXT,
      tanggalBeli INTEGER,
      tanggalLunas INTEGER,
      tanggalAmbil INTEGER,
      tujuanAkhir TEXT,
      pihakKetiga TEXT,
      waktu $intType,
      tenggatWaktu $intType,
      catatan $textType,
      isSelesai $intType
    )
    ''');

    await db.execute('''
    CREATE TABLE IF NOT EXISTS tukar_uang (
      id $idType,
      pelaku $textType,
      arah TEXT DEFAULT '',
      nominal $intType,
      pihakTerkait $textType,
      akunDiberikanId TEXT,
      akunDiterimaId TEXT,
      waktu $intType,
      tenggatWaktu INTEGER,
      catatan $textType,
      isSelesai $intType
    )
    ''');

    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_pinjam_waktu ON pinjam_barang(waktu)',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_titip_waktu ON titip_barang(waktu)',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_tukar_waktu ON tukar_uang(waktu)',
    );
  }

  Future _migrateTitipBarangV3(Database db) async {
    final columns = await db.rawQuery('PRAGMA table_info(titip_barang)');
    final existingNames = columns.map((c) => c['name'] as String).toSet();

    Future<void> addColumnIfMissing(String name, String definition) async {
      if (!existingNames.contains(name)) {
        await db.execute('ALTER TABLE titip_barang ADD COLUMN $name $definition');
      }
    }

    await addColumnIfMissing('skenario', "TEXT NOT NULL DEFAULT 'titipLetak'");
    await addColumnIfMissing('nominal', 'INTEGER');
    await addColumnIfMissing('sudahDibeli', 'INTEGER NOT NULL DEFAULT 0');
    await addColumnIfMissing('sudahLunas', 'INTEGER NOT NULL DEFAULT 0');
    await addColumnIfMissing('tujuanAkhir', 'TEXT');
    await addColumnIfMissing('pihakKetiga', 'TEXT');
  }

  Future _migratePinjamBarangV4(Database db) async {
    final columns = await db.rawQuery('PRAGMA table_info(pinjam_barang)');
    final existingNames = columns.map((c) => c['name'] as String).toSet();

    if (!existingNames.contains('tanggalKembali')) {
      await db.execute(
        'ALTER TABLE pinjam_barang ADD COLUMN tanggalKembali INTEGER',
      );
    }
  }

  Future _migrateUtangPiutangV5(Database db) async {
    final columns = await db.rawQuery('PRAGMA table_info(utang_piutang)');
    final existingNames = columns.map((c) => c['name'] as String).toSet();

    if (!existingNames.contains('tanggalPelunasan')) {
      await db.execute(
        'ALTER TABLE utang_piutang ADD COLUMN tanggalPelunasan INTEGER',
      );
    }
  }

  Future _migrateTukarUangV6(Database db) async {
    final columns = await db.rawQuery('PRAGMA table_info(tukar_uang)');
    final existingNames = columns.map((c) => c['name'] as String).toSet();

    if (!existingNames.contains('akunDiberikanId')) {
      await db.execute(
        'ALTER TABLE tukar_uang ADD COLUMN akunDiberikanId TEXT',
      );
    }
    if (!existingNames.contains('akunDiterimaId')) {
      await db.execute('ALTER TABLE tukar_uang ADD COLUMN akunDiterimaId TEXT');
    }
  }

  Future _migrateLabelV7(Database db) async {
    final columns = await db.rawQuery('PRAGMA table_info(label)');
    final existingNames = columns.map((c) => c['name'] as String).toSet();

    if (!existingNames.contains('tipe')) {
      await db.execute(
        "ALTER TABLE label ADD COLUMN tipe TEXT NOT NULL DEFAULT 'pengeluaran'",
      );
    }

    // 1. Hapus label pada seluruh transaksi transfer antar akun
    await db.execute(
      "UPDATE transaksi SET labelId = NULL WHERE tipe = 'transfer'",
    );

    // 2. Pisahkan label lama berdasarkan pemakaian di transaksi pengeluaran & pemasukan
    final txRows = await db.query(
      'transaksi',
      columns: ['id', 'tipe', 'labelId'],
      where: "labelId IS NOT NULL AND labelId != ''",
    );

    final usedInPengeluaran = <String>{};
    final usedInPemasukan = <String>{};

    for (final row in txRows) {
      final tipe = row['tipe'] as String?;
      final rawLabelId = row['labelId'] as String?;
      if (rawLabelId == null || rawLabelId.isEmpty) continue;
      final ids = rawLabelId
          .split(',')
          .map((e) => e.trim())
          .where((e) => e.isNotEmpty);
      if (tipe == 'pengeluaran') {
        usedInPengeluaran.addAll(ids);
      } else if (tipe == 'pemasukan') {
        usedInPemasukan.addAll(ids);
      }
    }

    final labelRows = await db.query('label');
    final remappedPemasukanIds = <String, String>{};

    for (final labelRow in labelRows) {
      final id = labelRow['id'] as String;
      final inOut = usedInPengeluaran.contains(id);
      final inIn = usedInPemasukan.contains(id);

      if (inIn && !inOut) {
        await db.update(
          'label',
          {'tipe': 'pemasukan'},
          where: 'id = ?',
          whereArgs: [id],
        );
      } else if (inIn && inOut) {
        final newId = '${id}_pemasukan';
        await db.insert('label', {
          'id': newId,
          'nama': labelRow['nama'],
          'tipe': 'pemasukan',
          'isDibekukan': labelRow['isDibekukan'] ?? 0,
        }, conflictAlgorithm: ConflictAlgorithm.ignore);
        remappedPemasukanIds[id] = newId;
      }
    }

    if (remappedPemasukanIds.isNotEmpty) {
      for (final row in txRows) {
        if (row['tipe'] != 'pemasukan') continue;
        final rawLabelId = row['labelId'] as String?;
        if (rawLabelId == null || rawLabelId.isEmpty) continue;
        final ids = rawLabelId
            .split(',')
            .map((e) => e.trim())
            .where((e) => e.isNotEmpty)
            .toList();
        var changed = false;
        final updatedIds = ids.map((id) {
          final mapped = remappedPemasukanIds[id];
          if (mapped != null) {
            changed = true;
            return mapped;
          }
          return id;
        }).toList();
        if (changed) {
          await db.update(
            'transaksi',
            {'labelId': updatedIds.join(',')},
            where: 'id = ?',
            whereArgs: [row['id']],
          );
        }
      }
    }
  }

  Future _migrateTitipBarangV8(Database db) async {
    final columns = await db.rawQuery('PRAGMA table_info(titip_barang)');
    final existingNames = columns.map((c) => c['name'] as String).toSet();

    if (!existingNames.contains('akunBeliId')) {
      await db.execute('ALTER TABLE titip_barang ADD COLUMN akunBeliId TEXT');
    }
    if (!existingNames.contains('akunLunasId')) {
      await db.execute('ALTER TABLE titip_barang ADD COLUMN akunLunasId TEXT');
    }
  }

  Future _migrateTitipBarangV9(Database db) async {
    final columns = await db.rawQuery('PRAGMA table_info(titip_barang)');
    final existingNames = columns.map((c) => c['name'] as String).toSet();

    if (!existingNames.contains('tanggalBeli')) {
      await db.execute(
        'ALTER TABLE titip_barang ADD COLUMN tanggalBeli INTEGER',
      );
    }
    if (!existingNames.contains('tanggalLunas')) {
      await db.execute(
        'ALTER TABLE titip_barang ADD COLUMN tanggalLunas INTEGER',
      );
    }
    if (!existingNames.contains('tanggalAmbil')) {
      await db.execute(
        'ALTER TABLE titip_barang ADD COLUMN tanggalAmbil INTEGER',
      );
    }
  }

  Future _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await _createTablesV2(db);
    }
    if (oldVersion < 3) {
      await _migrateTitipBarangV3(db);
    }
    if (oldVersion < 4) {
      await _migratePinjamBarangV4(db);
    }
    if (oldVersion < 5) {
      await _migrateUtangPiutangV5(db);
    }
    if (oldVersion < 6) {
      await _migrateTukarUangV6(db);
    }
    if (oldVersion < 7) {
      await _migrateLabelV7(db);
    }
    if (oldVersion < 8) {
      await _migrateTitipBarangV8(db);
    }
    if (oldVersion < 9) {
      await _migrateTitipBarangV9(db);
    }
  }

  Future close() async {
    final db = await instance.database;
    db.close();
  }

  Future<void> resetSeluruhDatabase() async {
    final db = await instance.database;
    await db.transaction((txn) async {
      await txn.delete('transaksi');
      await txn.delete('utang_piutang');
      await txn.delete('pinjam_barang');
      await txn.delete('titip_barang');
      await txn.delete('tukar_uang');
      await txn.delete('akun');
      await txn.delete('label');
      await txn.execute('DROP TABLE IF EXISTS pembukuan');
    });
  }
}
