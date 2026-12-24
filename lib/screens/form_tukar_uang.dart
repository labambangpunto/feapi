import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../controllers/akun_controller.dart';
import '../controllers/tukar_uang_controller.dart';
import '../models/akun_model.dart';
import '../models/tukar_uang_model.dart';
import '../utils/currency_format.dart';
import '../utils/currency_formatter.dart';
import '../utils/monthly_freeze_guard.dart';
import 'kelola_akun_screen.dart';

class FormTukarUangScreen extends ConsumerStatefulWidget {
  final PelakuTukarUang pelaku;
  final TukarUangModel? dataEdit;

  const FormTukarUangScreen({super.key, required this.pelaku, this.dataEdit});

  @override
  ConsumerState<FormTukarUangScreen> createState() =>
      _FormTukarUangScreenState();
}

class _FormTukarUangScreenState extends ConsumerState<FormTukarUangScreen> {
  final _nominalController = TextEditingController();
  final _pihakController = TextEditingController();
  final _catatanController = TextEditingController();

  String? _selectedAkunDiberikanId;
  String? _selectedAkunDiterimaId;
  late DateTime _waktu;
  late DateTime _initialWaktu;

  @override
  void initState() {
    super.initState();
    if (widget.dataEdit != null) {
      final d = widget.dataEdit!;
      _nominalController.text = d.nominal.toRibuan();
      _pihakController.text = d.pihakTerkait;
      _catatanController.text = d.catatan;
      _selectedAkunDiberikanId = d.akunDiberikanId;
      _selectedAkunDiterimaId = d.akunDiterimaId;
      _waktu = d.waktu;
      _initialWaktu = d.waktu;
    } else {
      final now = DateTime.now();
      _waktu = now;
      _initialWaktu = now;
    }
  }

  @override
  void dispose() {
    _nominalController.dispose();
    _pihakController.dispose();
    _catatanController.dispose();
    super.dispose();
  }

  bool _hasChanges() {
    if (widget.dataEdit == null) {
      return _nominalController.text.isNotEmpty ||
          _pihakController.text.isNotEmpty ||
          _catatanController.text.isNotEmpty ||
          _selectedAkunDiberikanId != null ||
          _selectedAkunDiterimaId != null ||
          _waktu != _initialWaktu;
    } else {
      final d = widget.dataEdit!;
      return _nominalController.text != d.nominal.toRibuan() ||
          _pihakController.text != d.pihakTerkait ||
          _catatanController.text != d.catatan ||
          _selectedAkunDiberikanId != d.akunDiberikanId ||
          _selectedAkunDiterimaId != d.akunDiterimaId ||
          _waktu != d.waktu;
    }
  }

  Widget _buildAkunDropdown({
    required List<AkunModel> akunList,
    required String label,
    required String? selectedValue,
    required ValueChanged<String?> onSelected,
  }) {
    final availableAkun = akunList
        .where((a) => !a.isDibekukan || a.id == selectedValue)
        .toList();
    final safeValue = availableAkun.any((a) => a.id == selectedValue)
        ? selectedValue
        : null;

    return DropdownButtonFormField<String>(
      isExpanded: true,
      initialValue: safeValue,
      decoration: InputDecoration(
        labelText: label,
        border: const OutlineInputBorder(),
      ),
      items: [
        ...availableAkun.map(
          (a) => DropdownMenuItem<String>(
            value: a.id,
            child: Text(a.nama, overflow: TextOverflow.ellipsis),
          ),
        ),
        const DropdownMenuItem<String>(
          value: 'add_new',
          child: Text(
            '+ Tambahkan akun',
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontWeight: FontWeight.bold, color: Colors.blue),
          ),
        ),
      ],
      onChanged: (val) {
        if (val == 'add_new') {
          onSelected(null);
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const KelolaAkunScreen()),
          );
          return;
        }
        onSelected(val);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final isSayaMenukar = widget.pelaku == PelakuTukarUang.sayaMenukar;
    final isEdit = widget.dataEdit != null;
    final title = isEdit
        ? 'Edit Tukar Uang'
        : (isSayaMenukar ? 'Saya Menukar Uang' : 'Orang Lain Menukar ke Saya');
    final akunState = ref.watch(akunControllerProvider);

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
                    controller: _nominalController,
                    keyboardType: TextInputType.number,
                    inputFormatters: [CurrencyFormatter()],
                    maxLength: 14,
                    decoration: const InputDecoration(
                      labelText: 'Nominal (Rp)',
                      prefixText: 'Rp ',
                      counterText: '',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _pihakController,
                    maxLength: 32,
                    decoration: InputDecoration(
                      labelText: isSayaMenukar
                          ? 'Menukar dengan (Nama)'
                          : 'Orang yang menukar (Nama)',
                      border: const OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  akunState.when(
                    loading: () => const Padding(
                      padding: EdgeInsets.symmetric(vertical: 12),
                      child: Center(child: CircularProgressIndicator()),
                    ),
                    error: (err, _) => Text('Gagal memuat akun: $err'),
                    data: (akunList) => Column(
                      children: [
                        _buildAkunDropdown(
                          akunList: akunList,
                          label: 'Diberikan dari',
                          selectedValue: _selectedAkunDiberikanId,
                          onSelected: (val) =>
                              setState(() => _selectedAkunDiberikanId = val),
                        ),
                        const SizedBox(height: 12),
                        _buildAkunDropdown(
                          akunList: akunList,
                          label: 'Diterima ke',
                          selectedValue: _selectedAkunDiterimaId,
                          onSelected: (val) =>
                              setState(() => _selectedAkunDiterimaId = val),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  ListTile(
                    title: const Text('Tanggal penukaran'),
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
                  TextField(
                    controller: _catatanController,
                    maxLength: 100,
                    maxLines: 2,
                    decoration: const InputDecoration(
                      labelText: 'Catatan (Opsional)',
                      hintText: 'Contoh: Uang pecahan / Transfer QRIS',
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
    final pihak = _autoFormatText(_pihakController.text);
    final catatan = _autoFormatText(_catatanController.text);
    final rawNominal = _nominalController.text.replaceAll('.', '');
    final nominal = double.tryParse(rawNominal) ?? 0;

    if (rawNominal.isEmpty || nominal <= 0 || pihak.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Isi nominal lebih dari 0 dan pihak terkait!'),
        ),
      );
      return;
    }

    if (_selectedAkunDiberikanId == null || _selectedAkunDiterimaId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Pilih akun "Diberikan dari" dan "Diterima ke"!'),
        ),
      );
      return;
    }

    if (_selectedAkunDiberikanId == _selectedAkunDiterimaId) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Akun "Diberikan dari" dan "Diterima ke" tidak boleh sama!',
          ),
        ),
      );
      return;
    }

    final confirmed = await MonthlyFreezeGuard.confirmModification(
      context,
      waktu: widget.dataEdit?.waktu ?? _waktu,
      additionalDate: _waktu,
      actionLabel: widget.dataEdit != null
          ? 'mengubah catatan tukar uang ini'
          : 'menambahkan catatan tukar uang pada bulan beku',
      itemDescription: '${nominal.toIdr()} • $pihak',
    );
    if (!confirmed || !mounted) return;

    final data = TukarUangModel(
      id:
          widget.dataEdit?.id ??
          DateTime.now().millisecondsSinceEpoch.toString(),
      pelaku: widget.pelaku,
      nominal: nominal,
      pihakTerkait: pihak,
      akunDiberikanId: _selectedAkunDiberikanId,
      akunDiterimaId: _selectedAkunDiterimaId,
      waktu: _waktu,
      catatan: catatan,
    );

    if (widget.dataEdit != null) {
      ref.read(tukarUangControllerProvider.notifier).updateTukarUang(data);
    } else {
      ref.read(tukarUangControllerProvider.notifier).tambahTukarUang(data);
    }

    Navigator.pop(context);
  }
}
