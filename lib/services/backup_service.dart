import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:csv/csv.dart';
import 'package:file_picker/file_picker.dart';
import 'package:share_plus/share_plus.dart';
import 'package:path_provider/path_provider.dart';
import 'package:encrypt/encrypt.dart' as enc;

import '../repositories/database_repository.dart';
import '../models/akun_model.dart';
import '../models/label_model.dart';
import '../models/transaksi_model.dart';
import '../models/utang_piutang_model.dart';
import '../models/pinjam_barang_model.dart';
import '../models/titip_barang_model.dart';
import '../models/tukar_uang_model.dart';

class BackupService {
  final DatabaseRepository _dbRepo;

  BackupService(this._dbRepo);

  Future<String> _generateCsvString() async {
    // 1. Ambil semua data dari database
    final transaksi = await _dbRepo.getSemuaTransaksi();
    final utangPiutang = await _dbRepo.getSemuaUtangPiutang();
    final akun = await _dbRepo.getSemuaAkun();
    final label = await _dbRepo.getSemuaLabel();
    final pinjamBarang = await _dbRepo.getSemuaPinjamBarang();
    final titipBarang = await _dbRepo.getSemuaTitipBarang();
    final tukarUang = await _dbRepo.getSemuaTukarUang();

    final Map<String, String> akunMap = {for (var a in akun) a.id: a.nama};
    final Map<String, String> labelMap = {for (var l in label) l.id: l.nama};

    List<List<dynamic>> rows = [];

    // ==========================================
    // 1. BAGIAN TRANSAKSI
    // ==========================================
    rows.add(['--- DAFTAR TRANSAKSI ---']);
    rows.add([
      'No',
      'Tipe',
      'Nominal',
      'Biaya Tambahan',
      'Kuantitas',
      'Akun Sumber',
      'Akun Tujuan',
      'Label',
      'Waktu',
      'Catatan',
    ]);

    int nomorTransaksi = 1;
    for (var t in transaksi) {
      final namaSumber =
          akunMap[t.akunSumberId] ??
          (t.akunSumberId != null && t.akunSumberId!.isNotEmpty
              ? 'Akun Terhapus'
              : '');
      final namaTujuan =
          akunMap[t.akunTujuanId] ??
          (t.akunTujuanId != null && t.akunTujuanId!.isNotEmpty
              ? 'Akun Terhapus'
              : '');

      String namaLabels = '';
      if (t.tipe != TipeTransaksi.transfer &&
          t.labelId != null &&
          t.labelId!.isNotEmpty) {
        final ids = t.labelId!.split(',');
        namaLabels = ids
            .map((id) => labelMap[id] ?? 'Label Terhapus')
            .join(', ');
      }

      final w = t.waktu;
      final waktuStr =
          '${w.year}-${w.month.toString().padLeft(2, '0')}-${w.day.toString().padLeft(2, '0')} ${w.hour.toString().padLeft(2, '0')}:${w.minute.toString().padLeft(2, '0')}';

      rows.add([
        nomorTransaksi++,
        t.tipe.name,
        t.nominal,
        t.biayaTambahan ?? 0,
        t.kuantitas,
        namaSumber,
        namaTujuan,
        namaLabels,
        waktuStr,
        t.catatan,
      ]);
    }

    // ==========================================
    // 2. BAGIAN UTANG PIUTANG
    // ==========================================
    rows.add([]);
    rows.add([]);
    rows.add(['--- DAFTAR UTANG PIUTANG ---']);
    rows.add([
      'No',
      'Tipe',
      'Nominal',
      'Pihak Terkait',
      'Akun Terkait',
      'Waktu Dibuat',
      'Jatuh Tempo',
      'Tanggal Pelunasan',
      'Catatan',
      'Status',
    ]);

    int nomorUtangPiutang = 1;
    for (var u in utangPiutang) {
      final namaAkun =
          akunMap[u.akunId] ??
          (u.akunId != null && u.akunId!.isNotEmpty ? 'Akun Terhapus' : '-');

      final wBuat = u.waktu;
      final waktuBuatStr =
          '${wBuat.year}-${wBuat.month.toString().padLeft(2, '0')}-${wBuat.day.toString().padLeft(2, '0')} ${wBuat.hour.toString().padLeft(2, '0')}:${wBuat.minute.toString().padLeft(2, '0')}';

      final wTempo = u.tenggatWaktu;
      final waktuTempoStr =
          '${wTempo.year}-${wTempo.month.toString().padLeft(2, '0')}-${wTempo.day.toString().padLeft(2, '0')}';

      final wLunas = u.tanggalPelunasan;
      final waktuLunasStr = wLunas != null
          ? '${wLunas.year}-${wLunas.month.toString().padLeft(2, '0')}-${wLunas.day.toString().padLeft(2, '0')}'
          : '-';

      rows.add([
        nomorUtangPiutang++,
        u.tipe.name,
        u.nominal,
        u.pihakTerkait,
        namaAkun,
        waktuBuatStr,
        waktuTempoStr,
        waktuLunasStr,
        u.catatan,
        u.isLunas ? 'Lunas' : 'Belum Lunas',
      ]);
    }

    // ==========================================
    // 3. BAGIAN AKUN
    // ==========================================
    rows.add([]);
    rows.add([]);
    rows.add(['--- DAFTAR AKUN ---']);
    rows.add(['No', 'Nama Akun']);

    int nomorAkun = 1;
    for (var a in akun) {
      rows.add([nomorAkun++, a.nama]);
    }

    // ==========================================
    // 4. BAGIAN LABEL
    // ==========================================
    rows.add([]);
    rows.add([]);
    rows.add(['--- DAFTAR LABEL ---']);
    rows.add(['No', 'Tipe', 'Nama Label']);

    int nomorLabel = 1;
    for (var l in label) {
      rows.add([
        nomorLabel++,
        l.tipe == TipeLabel.pemasukan ? 'Pemasukan' : 'Pengeluaran',
        l.nama,
      ]);
    }

    // ==========================================
    // 5. BAGIAN PEMINJAMAN BARANG
    // ==========================================
    rows.add([]);
    rows.add([]);
    rows.add(['--- DAFTAR PEMINJAMAN BARANG ---']);
    rows.add([
      'No',
      'Tipe',
      'Nama Barang',
      'Kuantitas',
      'Pihak Terkait',
      'Waktu Dibuat',
      'Tenggat Waktu',
      'Tanggal Kembali',
      'Catatan',
      'Status',
    ]);

    int nomorPinjam = 1;
    for (var item in pinjamBarang) {
      final wBuat = item.waktu;
      final waktuBuatStr =
          '${wBuat.year}-${wBuat.month.toString().padLeft(2, '0')}-${wBuat.day.toString().padLeft(2, '0')} ${wBuat.hour.toString().padLeft(2, '0')}:${wBuat.minute.toString().padLeft(2, '0')}';
      final wTempo = item.tenggatWaktu;
      final waktuTempoStr =
          '${wTempo.year}-${wTempo.month.toString().padLeft(2, '0')}-${wTempo.day.toString().padLeft(2, '0')}';
      final wKembali = item.tanggalKembali;
      final waktuKembaliStr = wKembali != null
          ? '${wKembali.year}-${wKembali.month.toString().padLeft(2, '0')}-${wKembali.day.toString().padLeft(2, '0')}'
          : '-';

      rows.add([
        nomorPinjam++,
        item.tipe == TipePinjamBarang.meminjamkan
            ? 'Saya Meminjamkan'
            : 'Saya Dipinjamkan',
        item.namaBarang,
        item.kuantitas,
        item.pihakTerkait,
        waktuBuatStr,
        waktuTempoStr,
        waktuKembaliStr,
        item.catatan,
        item.isSelesai ? 'Sudah Dikembalikan' : 'Belum Dikembalikan',
      ]);
    }

    // ==========================================
    // 7. BAGIAN TITIP BARANG
    // ==========================================
    rows.add([]);
    rows.add([]);
    rows.add(['--- DAFTAR TITIP BARANG ---']);
    rows.add([
      'No',
      'Skenario',
      'Tipe',
      'Nama Barang',
      'Kuantitas',
      'Pihak Terkait',
      'Nominal',
      'Sudah Dibeli',
      'Akun Pembelian',
      'Tanggal Pembelian',
      'Sudah Lunas',
      'Akun Pelunasan',
      'Tanggal Pelunasan',
      'Tujuan Akhir',
      'Pihak Ketiga',
      'Tanggal Pengambilan',
      'Waktu Dibuat',
      'Tenggat Waktu',
      'Catatan',
      'Status',
    ]);

    String formatDateOnly(DateTime? dt) {
      if (dt == null) return '-';
      return '${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}';
    }

    int nomorTitip = 1;
    for (var item in titipBarang) {
      final wBuat = item.waktu;
      final waktuBuatStr =
          '${wBuat.year}-${wBuat.month.toString().padLeft(2, '0')}-${wBuat.day.toString().padLeft(2, '0')} ${wBuat.hour.toString().padLeft(2, '0')}:${wBuat.minute.toString().padLeft(2, '0')}';
      final wTempo = item.tenggatWaktu;
      final waktuTempoStr =
          '${wTempo.year}-${wTempo.month.toString().padLeft(2, '0')}-${wTempo.day.toString().padLeft(2, '0')}';

      final isTitipBeli = item.skenario == SkenarioTitipBarang.titipBeli;
      final isMenitipkan = item.tipe == TipeTitipBarang.menitipkan;
      final namaAkunBeli =
          akunMap[item.akunBeliId] ??
          (item.akunBeliId != null && item.akunBeliId!.isNotEmpty
              ? 'Akun Terhapus'
              : '-');
      final namaAkunLunas =
          akunMap[item.akunLunasId] ??
          (item.akunLunasId != null && item.akunLunasId!.isNotEmpty
              ? 'Akun Terhapus'
              : '-');
      final tujuanStr = isTitipBeli || item.tujuanAkhir == null
          ? '-'
          : (item.tujuanAkhir == TujuanTitipLetak.dipindahkanKePihakKetiga
                ? 'Dipindahkan ke Pihak Ketiga'
                : 'Diambil Kembali');
      final statusStr = isTitipBeli
          ? (item.isSelesai
                ? (isMenitipkan ? 'Selesai (Lunas)' : 'Selesai (Dibeli & Lunas)')
                : (isMenitipkan
                      ? 'Belum Lunas'
                      : (item.sudahDibeli
                            ? 'Sudah Dibeli (Belum Lunas)'
                            : 'Belum Dibeli')))
          : (item.isSelesai
                ? (item.tujuanAkhir == TujuanTitipLetak.dipindahkanKePihakKetiga
                      ? 'Sudah Dipindahkan'
                      : 'Sudah Diambil')
                : 'Masih Dititip');

      rows.add([
        nomorTitip++,
        isTitipBeli ? 'Titip Beli' : 'Titip Letak',
        isMenitipkan ? 'Saya Menitipkan' : 'Saya Dititipkan',
        item.namaBarang,
        item.kuantitas,
        item.pihakTerkait,
        isTitipBeli ? (item.nominal ?? 0) : '-',
        isTitipBeli && !isMenitipkan ? (item.sudahDibeli ? 'Ya' : 'Belum') : '-',
        isTitipBeli && !isMenitipkan ? namaAkunBeli : '-',
        isTitipBeli && !isMenitipkan ? formatDateOnly(item.tanggalBeli) : '-',
        isTitipBeli ? (item.sudahLunas ? 'Ya' : 'Belum') : '-',
        isTitipBeli ? namaAkunLunas : '-',
        isTitipBeli ? formatDateOnly(item.tanggalLunas) : '-',
        tujuanStr,
        item.pihakKetiga ?? '-',
        !isTitipBeli ? formatDateOnly(item.tanggalAmbil) : '-',
        waktuBuatStr,
        waktuTempoStr,
        item.catatan,
        statusStr,
      ]);
    }

    // ==========================================
    // 8. BAGIAN TUKAR UANG
    // ==========================================
    rows.add([]);
    rows.add([]);
    rows.add(['--- DAFTAR TUKAR UANG ---']);
    rows.add([
      'No',
      'Pelaku',
      'Diberikan Dari',
      'Diterima Ke',
      'Nominal',
      'Pihak Terkait',
      'Waktu Dibuat',
      'Catatan',
    ]);

    int nomorTukar = 1;
    for (var item in tukarUang) {
      final wBuat = item.waktu;
      final waktuBuatStr =
          '${wBuat.year}-${wBuat.month.toString().padLeft(2, '0')}-${wBuat.day.toString().padLeft(2, '0')} ${wBuat.hour.toString().padLeft(2, '0')}:${wBuat.minute.toString().padLeft(2, '0')}';
      final namaDiberikan =
          akunMap[item.akunDiberikanId] ??
          (item.akunDiberikanId != null && item.akunDiberikanId!.isNotEmpty
              ? 'Akun Terhapus'
              : '-');
      final namaDiterima =
          akunMap[item.akunDiterimaId] ??
          (item.akunDiterimaId != null && item.akunDiterimaId!.isNotEmpty
              ? 'Akun Terhapus'
              : '-');

      rows.add([
        nomorTukar++,
        item.pelaku == PelakuTukarUang.sayaMenukar
            ? 'Saya Menukar'
            : 'Orang Lain Menukar',
        namaDiberikan,
        namaDiterima,
        item.nominal,
        item.pihakTerkait,
        waktuBuatStr,
        item.catatan,
      ]);
    }

    return csv.encode(rows);
  }

  // ==============================
  // EKSPOR CSV
  // ==============================
  Future<String?> simpanCsvKeFolder() async {
    final csvData = await _generateCsvString();
    final bytes = Uint8List.fromList(utf8.encode(csvData));

    // file_picker v13+ akan otomatis menulis 'bytes' ke lokasi yang dipilih
    Uri? outputFile = await FilePicker.saveFile(
      dialogTitle: 'Simpan file CSV',
      fileName: 'feapi_app_data.csv',
      bytes: bytes,
    );

    // Mengembalikan properti path dari Uri sebagai String
    return outputFile?.path;
  }

  Future<void> bagikanCsvLangsung() async {
    final csvData = await _generateCsvString();
    final tempDir = await getTemporaryDirectory();
    final file = File('${tempDir.path}/feapi_app_data.csv');

    await file.writeAsString(csvData);
    await SharePlus.instance.share(
      ShareParams(files: [XFile(file.path)], text: 'Data CSV feapi App'),
    );
  }

  // ==============================
  // BACKUP JSON & ENKRIPSI
  // ==============================
  Future<String?> simpanBackupKeFolder(String password) async {
    final finalData = await generateEncryptedJson(password);
    final bytes = Uint8List.fromList(utf8.encode(finalData));

    // file_picker v13+ akan otomatis menulis 'bytes' ke lokasi yang dipilih
    Uri? outputFile = await FilePicker.saveFile(
      dialogTitle: 'Simpan file backup',
      fileName: 'feapi_app_data.enc',
      bytes: bytes,
    );

    // Mengembalikan properti path dari Uri sebagai String
    return outputFile?.path;
  }

  Future<void> bagikanBackupLangsung(String password) async {
    final finalData = await generateEncryptedJson(password);
    final tempDir = await getTemporaryDirectory();
    final file = File('${tempDir.path}/feapi_app_data.enc');

    await file.writeAsString(finalData);
    await SharePlus.instance.share(
      ShareParams(files: [XFile(file.path)], text: 'Backup feapi App'),
    );
  }

  /// Membuka file picker dan membaca isi file backup terenkripsi (.enc).
  /// Mengembalikan `null` jika pengguna membatalkan pemilihan file.
  Future<String?> bacaFileBackupLokal() async {
    final result = await FilePicker.pickFile();
    if (result == null || result.path == null) return null;

    final file = File(result.path!);
    final content = (await file.readAsString()).trim();
    final parts = content.split(':');
    if (parts.length != 2 || parts[0].isEmpty || parts[1].isEmpty) {
      throw Exception('Format file backup tidak valid.');
    }
    return content;
  }

  Future<bool> restoreJsonLokal(String password) async {
    final content = await bacaFileBackupLokal();
    if (content == null) return false;

    await restoreFromEncryptedString(content, password);
    return true;
  }

  // Menghasilkan string JSON terenkripsi
  Future<String> generateEncryptedJson(String password) async {
    final akun = await _dbRepo.getSemuaAkun();
    final label = await _dbRepo.getSemuaLabel();
    final transaksi = await _dbRepo.getSemuaTransaksi();
    final utang = await _dbRepo.getSemuaUtangPiutang();
    final profil = await _dbRepo.getProfil();

    final pinjamBarang = await _dbRepo.getSemuaPinjamBarang();
    final titipBarang = await _dbRepo.getSemuaTitipBarang();
    final tukarUang = await _dbRepo.getSemuaTukarUang();

    final Map<String, dynamic> seluruhData = {
      'akun': akun.map((e) => {'id': e.id, 'nama': e.nama}).toList(),
      'profil': profil,
      'label': label
          .map(
            (e) => {
              'id': e.id,
              'nama': e.nama,
              'tipe': e.tipe.name,
              'isDibekukan': e.isDibekukan ? 1 : 0,
            },
          )
          .toList(),
      'transaksi': transaksi
          .map(
            // ... sisa kode tidak berubah
            (e) => {
              'id': e.id,
              'tipe': e.tipe.name,
              'nominal': e.nominal,
              'biayaTambahan': e.biayaTambahan,
              'kuantitas': e.kuantitas,
              'akunSumberId': e.akunSumberId,
              'akunTujuanId': e.akunTujuanId,
              'labelId': e.tipe == TipeTransaksi.transfer ? null : e.labelId,
              'waktu': e.waktu.toIso8601String(),
              'catatan': e.catatan,
            },
          )
          .toList(),
      'utang_piutang': utang
          .map(
            (e) => {
              'id': e.id,
              'tipe': e.tipe.name,
              'nominal': e.nominal,
              'pihakTerkait': e.pihakTerkait,
              'akunId': e.akunId,
              'waktu': e.waktu.toIso8601String(),
              'tenggatWaktu': e.tenggatWaktu.toIso8601String(),
              'tanggalPelunasan': e.tanggalPelunasan?.toIso8601String(),
              'catatan': e.catatan,
              'isLunas': e.isLunas ? 1 : 0,
            },
          )
          .toList(),
      'pinjam_barang': pinjamBarang
          .map(
            (e) => {
              'id': e.id,
              'tipe': e.tipe.name,
              'namaBarang': e.namaBarang,
              'kuantitas': e.kuantitas,
              'pihakTerkait': e.pihakTerkait,
              'waktu': e.waktu.toIso8601String(),
              'tenggatWaktu': e.tenggatWaktu.toIso8601String(),
              'tanggalKembali': e.tanggalKembali?.toIso8601String(),
              'catatan': e.catatan,
              'isSelesai': e.isSelesai ? 1 : 0,
            },
          )
          .toList(),
      'titip_barang': titipBarang
          .map(
            (e) => {
              'id': e.id,
              'skenario': e.skenario.name,
              'tipe': e.tipe.name,
              'namaBarang': e.namaBarang,
              'kuantitas': e.kuantitas,
              'pihakTerkait': e.pihakTerkait,
              'nominal': e.nominal,
              'sudahDibeli': e.sudahDibeli ? 1 : 0,
              'sudahLunas': e.sudahLunas ? 1 : 0,
              'akunBeliId': e.akunBeliId,
              'akunLunasId': e.akunLunasId,
              'tanggalBeli': e.tanggalBeli?.toIso8601String(),
              'tanggalLunas': e.tanggalLunas?.toIso8601String(),
              'tanggalAmbil': e.tanggalAmbil?.toIso8601String(),
              'tujuanAkhir': e.tujuanAkhir?.name,
              'pihakKetiga': e.pihakKetiga,
              'waktu': e.waktu.toIso8601String(),
              'tenggatWaktu': e.tenggatWaktu.toIso8601String(),
              'catatan': e.catatan,
              'isSelesai': e.isSelesai ? 1 : 0,
            },
          )
          .toList(),
      'tukar_uang': tukarUang
          .map(
            (e) => {
              'id': e.id,
              'pelaku': e.pelaku.name,
              'nominal': e.nominal,
              'pihakTerkait': e.pihakTerkait,
              'akunDiberikanId': e.akunDiberikanId,
              'akunDiterimaId': e.akunDiterimaId,
              'waktu': e.waktu.toIso8601String(),
              'catatan': e.catatan,
            },
          )
          .toList(),
    };

    final rawJson = jsonEncode(seluruhData);
    final key = enc.Key.fromUtf8(password.padRight(32, '0').substring(0, 32));
    final iv = enc.IV.fromLength(16);
    final encrypter = enc.Encrypter(enc.AES(key));

    final encrypted = encrypter.encrypt(rawJson, iv: iv);
    return '${iv.base64}:${encrypted.base64}';
  }

  // Memproses string terenkripsi dan memasukkannya ke database
  Future<void> restoreFromEncryptedString(
    String content,
    String password,
  ) async {
    final parts = content.split(':');
    if (parts.length != 2) throw Exception('Format file tidak valid.');

    final iv = enc.IV.fromBase64(parts[0]);
    final encrypted = enc.Encrypted.fromBase64(parts[1]);
    final key = enc.Key.fromUtf8(password.padRight(32, '0').substring(0, 32));
    final encrypter = enc.Encrypter(enc.AES(key));

    final decryptedJson = encrypter.decrypt(encrypted, iv: iv);
    final Map<String, dynamic> data = jsonDecode(decryptedJson);

    await _dbRepo.resetDatabase();
    if (data['profil'] != null) {
      await _dbRepo.saveProfil(
        data['profil']['nama'],
        data['profil']['fotoBase64'],
      );
    }
    if (data['akun'] != null) {
      for (var item in data['akun']) {
        await _dbRepo.insertAkun(AkunModel(id: item['id'], nama: item['nama']));
      }
    }
    final remappedPemasukanLabelIds = <String, String>{};
    if (data['label'] != null) {
      final rawLabels = List<Map<String, dynamic>>.from(
        (data['label'] as List).map((e) => Map<String, dynamic>.from(e)),
      );
      final rawTx = data['transaksi'] != null
          ? List<Map<String, dynamic>>.from(
              (data['transaksi'] as List).map(
                (e) => Map<String, dynamic>.from(e),
              ),
            )
          : <Map<String, dynamic>>[];

      final usedInPengeluaran = <String>{};
      final usedInPemasukan = <String>{};
      for (final tx in rawTx) {
        final rawLabelId = tx['labelId'] as String?;
        if (rawLabelId == null || rawLabelId.isEmpty) continue;
        final ids = rawLabelId
            .split(',')
            .map((e) => e.trim())
            .where((e) => e.isNotEmpty);
        if (tx['tipe'] == TipeTransaksi.pengeluaran.name) {
          usedInPengeluaran.addAll(ids);
        } else if (tx['tipe'] == TipeTransaksi.pemasukan.name) {
          usedInPemasukan.addAll(ids);
        }
      }

      for (final item in rawLabels) {
        final id = item['id'] as String;
        final nama = item['nama'] as String;
        final isDibekukan = item['isDibekukan'] == 1;
        final rawTipe = item['tipe'] as String?;

        if (rawTipe != null) {
          final tipe = TipeLabel.values.firstWhere(
            (e) => e.name == rawTipe,
            orElse: () => TipeLabel.pengeluaran,
          );
          await _dbRepo.insertLabel(
            LabelModel(
              id: id,
              nama: nama,
              tipe: tipe,
              isDibekukan: isDibekukan,
            ),
          );
        } else {
          // Kompatibilitas backup lama yang belum memiliki field tipe label
          final inOut = usedInPengeluaran.contains(id);
          final inIn = usedInPemasukan.contains(id);
          if (inIn && !inOut) {
            await _dbRepo.insertLabel(
              LabelModel(
                id: id,
                nama: nama,
                tipe: TipeLabel.pemasukan,
                isDibekukan: isDibekukan,
              ),
            );
          } else {
            await _dbRepo.insertLabel(
              LabelModel(
                id: id,
                nama: nama,
                tipe: TipeLabel.pengeluaran,
                isDibekukan: isDibekukan,
              ),
            );
            if (inIn && inOut) {
              final newId = '${id}_pemasukan';
              await _dbRepo.insertLabel(
                LabelModel(
                  id: newId,
                  nama: nama,
                  tipe: TipeLabel.pemasukan,
                  isDibekukan: isDibekukan,
                ),
              );
              remappedPemasukanLabelIds[id] = newId;
            }
          }
        }
      }
    }
    if (data['transaksi'] != null) {
      for (var item in data['transaksi']) {
        final tipe = TipeTransaksi.values.firstWhere(
          (e) => e.name == item['tipe'],
        );
        String? restoredLabelId = tipe == TipeTransaksi.transfer
            ? null
            : item['labelId'] as String?;
        if (tipe == TipeTransaksi.pemasukan &&
            restoredLabelId != null &&
            restoredLabelId.isNotEmpty &&
            remappedPemasukanLabelIds.isNotEmpty) {
          restoredLabelId = restoredLabelId
              .split(',')
              .map((id) => remappedPemasukanLabelIds[id.trim()] ?? id.trim())
              .where((id) => id.isNotEmpty)
              .join(',');
        }
        await _dbRepo.insertTransaksi(
          TransaksiModel(
            id: item['id'],
            tipe: tipe,
            nominal: (item['nominal'] as num).toDouble(),
            biayaTambahan: item['biayaTambahan'] != null
                ? (item['biayaTambahan'] as num).toDouble()
                : null,
            kuantitas: item['kuantitas'],
            akunSumberId: item['akunSumberId'],
            akunTujuanId: item['akunTujuanId'],
            labelId: restoredLabelId,
            waktu: DateTime.parse(item['waktu']),
            catatan: item['catatan'],
          ),
        );
      }
    }
    if (data['utang_piutang'] != null) {
      for (var item in data['utang_piutang']) {
        await _dbRepo.insertUtangPiutang(
          UtangPiutangModel(
            id: item['id'],
            tipe: TipeUtangPiutang.values.firstWhere(
              (e) => e.name == item['tipe'],
            ),
            nominal: (item['nominal'] as num).toDouble(),
            pihakTerkait: item['pihakTerkait'],
            akunId: item['akunId'],
            waktu: DateTime.parse(item['waktu']),
            tenggatWaktu: DateTime.parse(item['tenggatWaktu']),
            tanggalPelunasan: item['tanggalPelunasan'] != null
                ? DateTime.tryParse(item['tanggalPelunasan'].toString())
                : null,
            catatan: item['catatan'],
            isLunas: item['isLunas'] == 1,
          ),
        );
      }
    }
    if (data['pinjam_barang'] != null) {
      for (var item in data['pinjam_barang']) {
        await _dbRepo.insertPinjamBarang(
          PinjamBarangModel(
            id: item['id'],
            tipe: TipePinjamBarang.values.firstWhere(
              (e) => e.name == item['tipe'],
            ),
            namaBarang: item['namaBarang'],
            kuantitas: (item['kuantitas'] as num?)?.toInt() ?? 1,
            pihakTerkait: item['pihakTerkait'],
            waktu: DateTime.parse(item['waktu']),
            tenggatWaktu: DateTime.parse(item['tenggatWaktu']),
            tanggalKembali: item['tanggalKembali'] != null
                ? DateTime.parse(item['tanggalKembali'])
                : null,
            catatan: item['catatan'] ?? '',
            isSelesai: item['isSelesai'] == 1,
          ),
        );
      }
    }
    if (data['titip_barang'] != null) {
      for (var item in data['titip_barang']) {
        final skenarioName = item['skenario'] as String?;
        final skenario = skenarioName != null
            ? SkenarioTitipBarang.values.firstWhere(
                (e) => e.name == skenarioName,
                orElse: () => SkenarioTitipBarang.titipLetak,
              )
            : SkenarioTitipBarang.titipLetak;
        final tujuanName = item['tujuanAkhir'] as String?;
        final tujuanAkhir = tujuanName != null
            ? TujuanTitipLetak.values.firstWhere(
                (e) => e.name == tujuanName,
                orElse: () => TujuanTitipLetak.diambilKembali,
              )
            : null;

        final tipe = TipeTitipBarang.values.firstWhere(
          (e) => e.name == item['tipe'],
        );
        final waktu = DateTime.parse(item['waktu']);
        final rawTenggat = item['tenggatWaktu'] as String?;

        await _dbRepo.insertTitipBarang(
          TitipBarangModel(
            id: item['id'],
            skenario: skenario,
            tipe: tipe,
            namaBarang: item['namaBarang'],
            kuantitas: (item['kuantitas'] as num?)?.toInt() ?? 1,
            pihakTerkait: item['pihakTerkait'],
            nominal: item['nominal'] != null
                ? (item['nominal'] as num).toDouble()
                : null,
            sudahDibeli: item['sudahDibeli'] == 1,
            sudahLunas: item['sudahLunas'] == 1,
            akunBeliId: item['akunBeliId'] as String?,
            akunLunasId: item['akunLunasId'] as String?,
            tanggalBeli: item['tanggalBeli'] != null
                ? DateTime.parse(item['tanggalBeli'])
                : null,
            tanggalLunas: item['tanggalLunas'] != null
                ? DateTime.parse(item['tanggalLunas'])
                : null,
            tanggalAmbil: item['tanggalAmbil'] != null
                ? DateTime.parse(item['tanggalAmbil'])
                : null,
            tujuanAkhir: tujuanAkhir,
            pihakKetiga: item['pihakKetiga'] as String?,
            waktu: waktu,
            tenggatWaktu: rawTenggat != null
                ? DateTime.parse(rawTenggat)
                : waktu,
            catatan: item['catatan'] ?? '',
            isSelesai: item['isSelesai'] == 1,
          ),
        );
      }
    }
    if (data['tukar_uang'] != null) {
      for (var item in data['tukar_uang']) {
        await _dbRepo.insertTukarUang(
          TukarUangModel(
            id: item['id'],
            pelaku: PelakuTukarUang.values.firstWhere(
              (e) => e.name == item['pelaku'],
            ),
            nominal: (item['nominal'] as num).toDouble(),
            pihakTerkait: item['pihakTerkait'],
            akunDiberikanId: item['akunDiberikanId'] as String?,
            akunDiterimaId: item['akunDiterimaId'] as String?,
            waktu: DateTime.parse(item['waktu']),
            catatan: item['catatan'] ?? '',
          ),
        );
      }
    }
  }
}
