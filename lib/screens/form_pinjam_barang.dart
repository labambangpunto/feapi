import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../controllers/pinjam_barang_controller.dart';
import '../models/pinjam_barang_model.dart';
import '../utils/monthly_freeze_guard.dart';

class FormPinjamBarangScreen extends ConsumerStatefulWidget {
  final TipePinjamBarang tipe;
  final PinjamBarangModel? dataEdit;

  const FormPinjamBarangScreen({super.key, required this.tipe, this.dataEdit});

  @override
  ConsumerState<FormPinjamBarangScreen> createState() =>
      _FormPinjamBarangScreenState();
}

class _FormPinjamBarangScreenState
    extends ConsumerState<FormPinjamBarangScreen> {
  final _namaBarangController = TextEditingController();
  final _kuantitasController = TextEditingController();
  final _pihakController = TextEditingController();
  final _catatanController = TextEditingController();

  late DateTime _waktu;
  late DateTime _tenggatWaktu;
  DateTime? _tanggalKembali;
  late DateTime _initialWaktu;
  late DateTime _initialTenggatWaktu;

  @override
  void initState() {
    super.initState();
    if (widget.dataEdit != null) {
      final d = widget.dataEdit!;
      _namaBarangController.text = d.namaBarang;
      _kuantitasController.text = d.kuantitas.toString();
      _pihakController.text = d.pihakTerkait;
      _catatanController.text = d.catatan;
      _waktu = d.waktu;
      _tenggatWaktu = d.tenggatWaktu;
      _tanggalKembali = d.tanggalKembali;
      _initialWaktu = d.waktu;
      _initialTenggatWaktu = d.tenggatWaktu;
    } else {
      final now = DateTime.now();
      _kuantitasController.text = '1';
      _waktu = now;
      _tenggatWaktu = now.add(const Duration(days: 7));
      _tanggalKembali = null;
      _initialWaktu = now;
      _initialTenggatWaktu = _tenggatWaktu;
    }
  }

  @override
  void dispose() {
    _namaBarangController.dispose();
    _kuantitasController.dispose();
    _pihakController.dispose();
    _catatanController.dispose();
    super.dispose();
  }

  bool _hasChanges() {
    if (widget.dataEdit == null) {
      return _namaBarangController.text.isNotEmpty ||
          _kuantitasController.text != '1' ||
          _pihakController.text.isNotEmpty ||
          _catatanController.text.isNotEmpty ||
          _waktu != _initialWaktu ||
          _tenggatWaktu != _initialTenggatWaktu;
    } else {
      final d = widget.dataEdit!;
      return _namaBarangController.text != d.namaBarang ||
          _kuantitasController.text != d.kuantitas.toString() ||
          _pihakController.text != d.pihakTerkait ||
          _catatanController.text != d.catatan ||
          _waktu != d.waktu ||
          _tenggatWaktu != d.tenggatWaktu ||
          _tanggalKembali != d.tanggalKembali;
    }
  }

  void _ubahKuantitas(int delta) {
    final current = int.tryParse(_kuantitasController.text) ?? 1;
    final next = (current + delta).clamp(1, 99999);
    setState(() {
      _kuantitasController.text = next.toString();
    });
  }

  @override
  Widget build(BuildContext context) {
    final isMeminjamkan = widget.tipe == TipePinjamBarang.meminjamkan;
    final isEdit = widget.dataEdit != null;
    final title = isEdit
        ? 'Edit Peminjaman Barang'
        : (isMeminjamkan ? 'Saya Meminjamkan' : 'Saya Dipinjamkan');

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;
        if (_hasChanges()) {
          final confirm = await showDialog<bool>(
            context: context,
            builder: (dialogContext) => AlertDialog(
              title: const Text('Batalkan perubahan?'),
              content: const Text('Data yang sudah diisi tidak akan disimpan.'),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext, false),
                  child: const Text('Tidak'),
                ),
                FilledButton(
                  style: FilledButton.styleFrom(backgroundColor: Colors.red),
                  onPressed: () => Navigator.pop(dialogContext, true),
                  child: const Text('Ya, Batalkan'),
                ),
              ],
            ),
          );
          if (confirm == true && context.mounted) {
            Navigator.pop(context);
          }
        } else {
          Navigator.pop(context);
        }
      },
      child: Scaffold(
        appBar: AppBar(title: Text(title)),
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 600),
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  TextField(
                    controller: _namaBarangController,
                    maxLength: 64,
                    decoration: const InputDecoration(
                      labelText: 'Nama Barang',
                      hintText: 'Contoh: Charger Laptop, Obeng, Buku',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _kuantitasController,
                          keyboardType: TextInputType.number,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                          ],
                          maxLength: 5,
                          decoration: const InputDecoration(
                            labelText: 'Jumlah Barang',
                            counterText: '',
                            border: OutlineInputBorder(),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      IconButton.outlined(
                        onPressed: () => _ubahKuantitas(-1),
                        icon: const Icon(Icons.remove),
                        tooltip: 'Kurangi',
                      ),
                      const SizedBox(width: 4),
                      IconButton.outlined(
                        onPressed: () => _ubahKuantitas(1),
                        icon: const Icon(Icons.add),
                        tooltip: 'Tambah',
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _pihakController,
                    maxLength: 32,
                    decoration: InputDecoration(
                      labelText: isMeminjamkan
                          ? 'Dipinjam oleh (Nama)'
                          : 'Meminjam dari (Nama)',
                      border: const OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  ListTile(
                    title: const Text('Tanggal Pinjam'),
                    subtitle: Text(
                      '${_waktu.day.toString().padLeft(2, '0')}/${_waktu.month.toString().padLeft(2, '0')}/${_waktu.year}',
                    ),
                    trailing: const Icon(Icons.calendar_today),
                    shape: RoundedRectangleBorder(
                      side: const BorderSide(color: Colors.grey),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    onTap: () async {
                      final date = await showDatePicker(
                        context: context,
                        initialDate: _waktu,
                        firstDate: DateTime(2000),
                        lastDate: DateTime(2100),
                      );
                      if (date != null) setState(() => _waktu = date);
                    },
                  ),
                  const SizedBox(height: 12),
                  ListTile(
                    title: const Text('Tenggat Pengembalian'),
                    subtitle: Text(
                      '${_tenggatWaktu.day.toString().padLeft(2, '0')}/${_tenggatWaktu.month.toString().padLeft(2, '0')}/${_tenggatWaktu.year}',
                    ),
                    trailing: const Icon(Icons.event_busy),
                    shape: RoundedRectangleBorder(
                      side: const BorderSide(color: Colors.grey),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    onTap: () async {
                      final date = await showDatePicker(
                        context: context,
                        initialDate: _tenggatWaktu,
                        firstDate: DateTime(2000),
                        lastDate: DateTime(2100),
                      );
                      if (date != null) setState(() => _tenggatWaktu = date);
                    },
                  ),
                  if (widget.dataEdit?.isSelesai == true) ...[
                    const SizedBox(height: 12),
                    ListTile(
                      title: const Text('Tanggal Pengembalian'),
                      subtitle: Text(
                        _tanggalKembali != null
                            ? '${_tanggalKembali!.day.toString().padLeft(2, '0')}/${_tanggalKembali!.month.toString().padLeft(2, '0')}/${_tanggalKembali!.year}'
                            : '-',
                      ),
                      trailing: const Icon(Icons.event_available),
                      shape: RoundedRectangleBorder(
                        side: const BorderSide(color: Colors.grey),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      onTap: () async {
                        final date = await showDatePicker(
                          context: context,
                          initialDate: _tanggalKembali ?? DateTime.now(),
                          firstDate: DateTime(2000),
                          lastDate: DateTime(2100),
                        );
                        if (date != null) {
                          setState(() => _tanggalKembali = date);
                        }
                      },
                    ),
                  ],
                  const SizedBox(height: 12),
                  TextField(
                    controller: _catatanController,
                    maxLength: 100,
                    maxLines: 2,
                    decoration: const InputDecoration(
                      labelText: 'Catatan (Opsional)',
                      hintText: 'Kondisi barang, kelengkapan, dll.',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 24),
                  FilledButton(
                    onPressed: _simpanData,
                    child: const Text('Simpan'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  String _autoFormatText(String input) {
    String res = input.replaceAll(RegExp(r'[\\/:*?"<>|~#%&{}$]'), '');
    res = res.replaceAll(RegExp(r'\s{2,}'), ' ');
    res = res.replaceFirst(RegExp(r'^\.+'), '');
    res = res.trim();
    if (res.isNotEmpty) {
      res = res[0].toUpperCase() + res.substring(1);
    }
    return res;
  }

  Future<void> _simpanData() async {
    final namaBarang = _autoFormatText(_namaBarangController.text);
    final pihak = _autoFormatText(_pihakController.text);
    final catatan = _autoFormatText(_catatanController.text);
    final kuantitas = int.tryParse(_kuantitasController.text) ?? 0;

    if (namaBarang.isEmpty || pihak.isEmpty || kuantitas < 1) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Isi nama barang, jumlah minimal 1, dan pihak terkait!'),
        ),
      );
      return;
    }

    final shouldCheckFreeze =
        widget.dataEdit == null || widget.dataEdit!.isSelesai;
    if (shouldCheckFreeze) {
      final confirmed = await MonthlyFreezeGuard.confirmModification(
        context,
        waktu: widget.dataEdit?.waktu ?? _waktu,
        additionalDate: _waktu,
        actionLabel: widget.dataEdit != null
            ? 'mengubah catatan peminjaman ini'
            : 'menambahkan catatan peminjaman pada bulan beku',
        itemDescription: namaBarang,
      );
      if (!confirmed || !mounted) return;
    }

    final data = PinjamBarangModel(
      id:
          widget.dataEdit?.id ??
          DateTime.now().millisecondsSinceEpoch.toString(),
      tipe: widget.tipe,
      namaBarang: namaBarang,
      kuantitas: kuantitas,
      pihakTerkait: pihak,
      waktu: _waktu,
      tenggatWaktu: _tenggatWaktu,
      tanggalKembali: _tanggalKembali,
      catatan: catatan,
      isSelesai: widget.dataEdit?.isSelesai ?? false,
    );

    if (widget.dataEdit != null) {
      ref.read(pinjamBarangControllerProvider.notifier).updatePinjamBarang(data);
    } else {
      ref.read(pinjamBarangControllerProvider.notifier).tambahPinjamBarang(data);
    }

    Navigator.pop(context);
  }
}
