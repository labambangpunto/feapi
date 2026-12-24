import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../controllers/titip_barang_controller.dart';
import '../models/titip_barang_model.dart';
import '../utils/currency_format.dart';
import '../utils/currency_formatter.dart';
import '../utils/monthly_freeze_guard.dart';

class FormTitipBarangScreen extends ConsumerStatefulWidget {
  final SkenarioTitipBarang skenario;
  final TipeTitipBarang tipe;
  final TitipBarangModel? dataEdit;

  const FormTitipBarangScreen({
    super.key,
    required this.skenario,
    required this.tipe,
    this.dataEdit,
  });

  @override
  ConsumerState<FormTitipBarangScreen> createState() =>
      _FormTitipBarangScreenState();
}

class _FormTitipBarangScreenState extends ConsumerState<FormTitipBarangScreen> {
  final _namaBarangController = TextEditingController();
  final _kuantitasController = TextEditingController();
  final _pihakController = TextEditingController();
  final _nominalController = TextEditingController();
  final _catatanController = TextEditingController();

  late SkenarioTitipBarang _skenario;
  late SkenarioTitipBarang _initialSkenario;
  late TipeTitipBarang _tipe;
  late TipeTitipBarang _initialTipe;

  late DateTime _waktu;
  late DateTime _tenggatWaktu;
  late DateTime _initialWaktu;
  late DateTime _initialTenggatWaktu;

  @override
  void initState() {
    super.initState();
    if (widget.dataEdit != null) {
      final d = widget.dataEdit!;
      _skenario = d.skenario;
      _initialSkenario = d.skenario;
      _tipe = d.tipe;
      _initialTipe = d.tipe;
      _namaBarangController.text = d.namaBarang;
      _kuantitasController.text = d.kuantitas.toString();
      _pihakController.text = d.pihakTerkait;
      if (d.nominal != null) {
        _nominalController.text = d.nominal!.toRibuan();
      }
      _catatanController.text = d.catatan;
      _waktu = d.waktu;
      _tenggatWaktu = d.tenggatWaktu;
      _initialWaktu = d.waktu;
      _initialTenggatWaktu = d.tenggatWaktu;
    } else {
      final now = DateTime.now();
      _skenario = widget.skenario;
      _initialSkenario = widget.skenario;
      _tipe = widget.tipe;
      _initialTipe = widget.tipe;
      _kuantitasController.text = '1';
      _waktu = now;
      _tenggatWaktu = now.add(
        Duration(days: widget.skenario == SkenarioTitipBarang.titipBeli ? 3 : 7),
      );
      _initialWaktu = now;
      _initialTenggatWaktu = _tenggatWaktu;
    }
  }

  @override
  void dispose() {
    _namaBarangController.dispose();
    _kuantitasController.dispose();
    _pihakController.dispose();
    _nominalController.dispose();
    _catatanController.dispose();
    super.dispose();
  }

  bool _hasChanges() {
    if (widget.dataEdit == null) {
      return _skenario != _initialSkenario ||
          _tipe != _initialTipe ||
          _namaBarangController.text.isNotEmpty ||
          _kuantitasController.text != '1' ||
          _pihakController.text.isNotEmpty ||
          _nominalController.text.isNotEmpty ||
          _catatanController.text.isNotEmpty ||
          _waktu != _initialWaktu ||
          _tenggatWaktu != _initialTenggatWaktu;
    } else {
      final d = widget.dataEdit!;
      final initialNominalStr = d.nominal != null ? d.nominal!.toRibuan() : '';
      return _skenario != _initialSkenario ||
          _tipe != _initialTipe ||
          _namaBarangController.text != d.namaBarang ||
          _kuantitasController.text != d.kuantitas.toString() ||
          _pihakController.text != d.pihakTerkait ||
          _nominalController.text != initialNominalStr ||
          _catatanController.text != d.catatan ||
          _waktu != d.waktu ||
          _tenggatWaktu != d.tenggatWaktu;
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
    final isTitipBeli = _skenario == SkenarioTitipBarang.titipBeli;
    final isMenitipkan = _tipe == TipeTitipBarang.menitipkan;
    final isEdit = widget.dataEdit != null;
    final title = isEdit
        ? 'Edit Titip Barang'
        : (isTitipBeli ? 'Tambah Titip Beli' : 'Tambah Titip Letak');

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
                  const Text(
                    'Skenario Penitipan',
                    style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                  ),
                  const SizedBox(height: 8),
                  SegmentedButton<SkenarioTitipBarang>(
                    segments: const [
                      ButtonSegment(
                        value: SkenarioTitipBarang.titipBeli,
                        label: Text('Titip Beli'),
                        icon: Icon(Icons.shopping_bag_outlined),
                      ),
                      ButtonSegment(
                        value: SkenarioTitipBarang.titipLetak,
                        label: Text('Titip Letak'),
                        icon: Icon(Icons.inventory_2_outlined),
                      ),
                    ],
                    selected: {_skenario},
                    onSelectionChanged: (selection) {
                      setState(() => _skenario = selection.first);
                    },
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Posisi Anda',
                    style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                  ),
                  const SizedBox(height: 8),
                  SegmentedButton<TipeTitipBarang>(
                    segments: const [
                      ButtonSegment(
                        value: TipeTitipBarang.menitipkan,
                        label: Text('Saya Menitipkan'),
                        icon: Icon(Icons.outbox_rounded),
                      ),
                      ButtonSegment(
                        value: TipeTitipBarang.dititipkan,
                        label: Text('Saya Dititipkan'),
                        icon: Icon(Icons.move_to_inbox_rounded),
                      ),
                    ],
                    selected: {_tipe},
                    onSelectionChanged: (selection) {
                      setState(() => _tipe = selection.first);
                    },
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _namaBarangController,
                    maxLength: 64,
                    decoration: InputDecoration(
                      labelText: 'Nama Barang',
                      hintText: isTitipBeli
                          ? 'Contoh: Nasi Padang, Obat, Kabel HDMI'
                          : 'Contoh: Helm, Paket, Kunci Cadangan',
                      border: const OutlineInputBorder(),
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
                      labelText: isTitipBeli
                          ? (isMenitipkan
                                ? 'Titip beli ke (Nama)'
                                : 'Dititipi beli oleh (Nama)')
                          : (isMenitipkan
                                ? 'Diletakkan di (Nama Pihak)'
                                : 'Pemilik barang / Penitip (Nama)'),
                      border: const OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (isTitipBeli) ...[
                    TextField(
                      controller: _nominalController,
                      keyboardType: TextInputType.number,
                      inputFormatters: [CurrencyFormatter()],
                      maxLength: 14,
                      decoration: const InputDecoration(
                        labelText: 'Nominal / Harga Barang (Rp)',
                        prefixText: 'Rp ',
                        counterText: '',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                  ListTile(
                    title: const Text('Tanggal Titip'),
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
                    title: Text(
                      isTitipBeli
                          ? 'Tenggat Pembelian / Pelunasan'
                          : 'Tenggat Pengambilan',
                    ),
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
                  const SizedBox(height: 12),
                  TextField(
                    controller: _catatanController,
                    maxLength: 100,
                    maxLines: 2,
                    decoration: InputDecoration(
                      labelText: 'Catatan (Opsional)',
                      hintText: isTitipBeli
                          ? 'Nama toko/penjual, varian, dll.'
                          : 'Lokasi penyimpanan, kondisi barang, dll.',
                      border: const OutlineInputBorder(),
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
    final isTitipBeli = _skenario == SkenarioTitipBarang.titipBeli;

    if (namaBarang.isEmpty || pihak.isEmpty || kuantitas < 1) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Isi nama barang, jumlah minimal 1, dan pihak terkait!'),
        ),
      );
      return;
    }

    double? nominal;

    if (isTitipBeli) {
      final rawNominal = _nominalController.text.replaceAll('.', '');
      final parsed = double.tryParse(rawNominal) ?? 0;
      if (rawNominal.isEmpty || parsed <= 0) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Isi nominal harga barang lebih dari 0!'),
          ),
        );
        return;
      }
      nominal = parsed;
    }

    final shouldCheckFreeze =
        widget.dataEdit == null || widget.dataEdit!.isSelesai;
    if (shouldCheckFreeze) {
      final confirmed = await MonthlyFreezeGuard.confirmModification(
        context,
        waktu: widget.dataEdit?.waktu ?? _waktu,
        additionalDate: _waktu,
        actionLabel: widget.dataEdit != null
            ? 'mengubah catatan titip barang ini'
            : 'menambahkan catatan titip barang pada bulan beku',
        itemDescription: namaBarang,
      );
      if (!confirmed || !mounted) return;
    }

    final bool preservedBeli =
        widget.dataEdit?.skenario == SkenarioTitipBarang.titipBeli;
    final bool preservedLetak =
        widget.dataEdit?.skenario == SkenarioTitipBarang.titipLetak;
    final bool sudahDibeli = isTitipBeli && preservedBeli
        ? (widget.dataEdit?.sudahDibeli ?? false)
        : false;
    final bool sudahLunas = isTitipBeli && preservedBeli
        ? (widget.dataEdit?.sudahLunas ?? false)
        : false;
    final String? akunBeliId =
        isTitipBeli && preservedBeli && _tipe == TipeTitipBarang.dititipkan
        ? widget.dataEdit?.akunBeliId
        : null;
    final String? akunLunasId = isTitipBeli && preservedBeli
        ? widget.dataEdit?.akunLunasId
        : null;
    final DateTime? tanggalBeli =
        isTitipBeli && preservedBeli && _tipe == TipeTitipBarang.dititipkan
        ? widget.dataEdit?.tanggalBeli
        : null;
    final DateTime? tanggalLunas = isTitipBeli && preservedBeli
        ? widget.dataEdit?.tanggalLunas
        : null;
    final DateTime? tanggalAmbil = !isTitipBeli && preservedLetak
        ? widget.dataEdit?.tanggalAmbil
        : null;
    final bool isSelesai = isTitipBeli
        ? (_tipe == TipeTitipBarang.menitipkan
              ? sudahLunas
              : (sudahDibeli && sudahLunas))
        : (preservedLetak ? (widget.dataEdit?.isSelesai ?? false) : false);

    final data = TitipBarangModel(
      id:
          widget.dataEdit?.id ??
          DateTime.now().millisecondsSinceEpoch.toString(),
      skenario: _skenario,
      tipe: _tipe,
      namaBarang: namaBarang,
      kuantitas: kuantitas,
      pihakTerkait: pihak,
      nominal: isTitipBeli ? nominal : null,
      sudahDibeli: sudahDibeli,
      sudahLunas: sudahLunas,
      akunBeliId: akunBeliId,
      akunLunasId: akunLunasId,
      tanggalBeli: tanggalBeli,
      tanggalLunas: tanggalLunas,
      tanggalAmbil: tanggalAmbil,
      tujuanAkhir: !isTitipBeli && preservedLetak
          ? widget.dataEdit?.tujuanAkhir
          : null,
      pihakKetiga: !isTitipBeli && preservedLetak
          ? widget.dataEdit?.pihakKetiga
          : null,
      waktu: _waktu,
      tenggatWaktu: _tenggatWaktu,
      catatan: catatan,
      isSelesai: isSelesai,
    );

    if (widget.dataEdit != null) {
      ref.read(titipBarangControllerProvider.notifier).updateTitipBarang(data);
    } else {
      ref.read(titipBarangControllerProvider.notifier).tambahTitipBarang(data);
    }

    Navigator.pop(context);
  }
}
