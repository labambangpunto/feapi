import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../controllers/akun_controller.dart';
import '../controllers/label_controller.dart';
import '../controllers/transaksi_controller.dart';
import '../models/label_model.dart';
import '../models/transaksi_model.dart';
import '../utils/currency_formatter.dart';
import '../utils/currency_format.dart';
import '../utils/monthly_freeze_guard.dart';
import 'kelola_akun_screen.dart';
import 'kelola_label_screen.dart';

class FormTransaksiScreen extends ConsumerStatefulWidget {
  final TipeTransaksi tipeTransaksi;
  final TransaksiModel? dataEdit;

  const FormTransaksiScreen({
    super.key,
    required this.tipeTransaksi,
    this.dataEdit,
  });

  @override
  ConsumerState<FormTransaksiScreen> createState() =>
      _FormTransaksiScreenState();
}

class _FormTransaksiScreenState extends ConsumerState<FormTransaksiScreen> {
  final _nominalController = TextEditingController();
  final _biayaTambahanController = TextEditingController();
  final _kuantitasController = TextEditingController(text: '1');
  final _catatanController = TextEditingController();

  String? _selectedAkunSumberId;
  String? _selectedAkunTujuanId;
  List<String> _selectedLabelIds = [];
  DateTime _selectedDate = DateTime.now();

  @override
  void initState() {
    super.initState();
    if (widget.dataEdit != null) {
      final d = widget.dataEdit!;
      _nominalController.text = widget.dataEdit!.nominal.toRibuan();
      if (widget.dataEdit!.biayaTambahan != null) {
        _biayaTambahanController.text = widget.dataEdit!.biayaTambahan!
            .toRibuan();
      }
      _kuantitasController.text = d.kuantitas.toString();
      _catatanController.text = d.catatan;
      _selectedAkunSumberId = d.akunSumberId;
      _selectedAkunTujuanId = d.akunTujuanId;

      if (widget.tipeTransaksi != TipeTransaksi.transfer &&
          d.labelId != null &&
          d.labelId!.isNotEmpty) {
        _selectedLabelIds = d.labelId!.split(',');
      }

      _selectedDate = d.waktu;
    }
  }

  bool _hasChanges() {
    final isTransfer = widget.tipeTransaksi == TipeTransaksi.transfer;
    if (widget.dataEdit == null) {
      return _nominalController.text.isNotEmpty ||
          _biayaTambahanController.text.isNotEmpty ||
          _kuantitasController.text != '1' ||
          _catatanController.text.isNotEmpty ||
          _selectedAkunSumberId != null ||
          _selectedAkunTujuanId != null ||
          (!isTransfer && _selectedLabelIds.isNotEmpty);
    } else {
      final d = widget.dataEdit!;
      return _nominalController.text != d.nominal.toRibuan() ||
          _biayaTambahanController.text !=
              (d.biayaTambahan?.toRibuan() ?? '') ||
          _kuantitasController.text != d.kuantitas.toString() ||
          _catatanController.text != d.catatan ||
          _selectedAkunSumberId != d.akunSumberId ||
          _selectedAkunTujuanId != d.akunTujuanId ||
          (!isTransfer && _selectedLabelIds.join(',') != (d.labelId ?? '')) ||
          _selectedDate != d.waktu;
    }
  }

  @override
  Widget build(BuildContext context) {
    final akunState = ref.watch(akunControllerProvider);
    final labelState = ref.watch(labelControllerProvider);

    final isPengeluaran = widget.tipeTransaksi == TipeTransaksi.pengeluaran;
    final isPemasukan = widget.tipeTransaksi == TipeTransaksi.pemasukan;
    final isTransfer = widget.tipeTransaksi == TipeTransaksi.transfer;

    String title = isPengeluaran
        ? 'Form Pengeluaran'
        : (isPemasukan ? 'Form Pemasukan' : 'Form Transfer');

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
                    maxLength: 11,
                    decoration: const InputDecoration(
                      labelText: 'Nominal (Rp)',
                      prefixText: 'Rp ',
                      counterText: '',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  if (isPengeluaran || isTransfer) ...[
                    const SizedBox(height: 12),
                    TextField(
                      controller: _biayaTambahanController,
                      keyboardType: TextInputType.number,
                      inputFormatters: [CurrencyFormatter()],
                      maxLength: 11,
                      decoration: const InputDecoration(
                        labelText: 'Biaya Tambahan (Opsional)',
                        prefixText: 'Rp ',
                        counterText: '',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ],
                  if (isPengeluaran) ...[
                    const SizedBox(height: 12),
                    TextField(
                      controller: _kuantitasController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Kuantitas (Qty)',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ],
                  const SizedBox(height: 16),
                  akunState.maybeWhen(
                    data: (akunList) => Column(
                      children: [
                        if (isPengeluaran || isTransfer)
                          DropdownButtonFormField<String>(
                            initialValue: _selectedAkunSumberId,
                            decoration: const InputDecoration(
                              labelText: 'Akun Sumber',
                              border: OutlineInputBorder(),
                            ),
                            items: [
                              ...akunList
                                  .where(
                                    (a) =>
                                        !a.isDibekukan ||
                                        a.id == _selectedAkunSumberId,
                                  )
                                  .map(
                                    (a) => DropdownMenuItem(
                                      value: a.id,
                                      child: Text(a.nama),
                                    ),
                                  ),
                              const DropdownMenuItem(
                                value: 'add_new',
                                child: Text(
                                  '+ Tambahkan akun',
                                  style: TextStyle(
                                    color: Colors.blue,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ],
                            onChanged: (val) {
                              if (val == 'add_new') {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => const KelolaAkunScreen(),
                                  ),
                                );
                                return;
                              }

                              setState(() {
                                _selectedAkunSumberId = val;
                                if (widget.tipeTransaksi ==
                                        TipeTransaksi.transfer &&
                                    _selectedAkunTujuanId == val) {
                                  _selectedAkunTujuanId = null;
                                }
                              });
                            },
                          ),
                        if (isTransfer) const SizedBox(height: 16),
                        if (isPemasukan || isTransfer)
                          DropdownButtonFormField<String>(
                            initialValue: _selectedAkunTujuanId,
                            decoration: const InputDecoration(
                              labelText: 'Akun Tujuan',
                              border: OutlineInputBorder(),
                            ),
                            items: [
                              ...akunList
                                  .where(
                                    (a) =>
                                        !a.isDibekukan ||
                                        a.id == _selectedAkunTujuanId,
                                  )
                                  .map(
                                    (a) => DropdownMenuItem(
                                      value: a.id,
                                      child: Text(a.nama),
                                    ),
                                  ),
                              const DropdownMenuItem(
                                value: 'add_new',
                                child: Text(
                                  '+ Tambahkan akun',
                                  style: TextStyle(
                                    color: Colors.blue,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ],
                            onChanged: (val) {
                              if (val == 'add_new') {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => const KelolaAkunScreen(),
                                  ),
                                );
                                return;
                              }

                              setState(() {
                                _selectedAkunTujuanId = val;
                                if (widget.tipeTransaksi ==
                                        TipeTransaksi.transfer &&
                                    _selectedAkunSumberId == val) {
                                  _selectedAkunSumberId = null;
                                }
                              });
                            },
                          ),
                      ],
                    ),
                    orElse: () => const CircularProgressIndicator(),
                  ),
                  if (!isTransfer) ...[
                    const SizedBox(height: 16),
                    Text(
                      isPengeluaran ? 'Label Pengeluaran' : 'Label Pemasukan',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 8),
                    labelState.maybeWhen(
                      data: (labelList) {
                        final targetTipe = isPemasukan
                            ? TipeLabel.pemasukan
                            : TipeLabel.pengeluaran;
                        return Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            ...labelList
                                .where(
                                  (l) =>
                                      l.tipe == targetTipe &&
                                      (!l.isDibekukan ||
                                          _selectedLabelIds.contains(l.id)),
                                )
                                .map(
                                  (l) => FilterChip(
                                    label: Text(l.nama),
                                    selected: _selectedLabelIds.contains(l.id),
                                    onSelected: (selected) {
                                      setState(() {
                                        if (selected) {
                                          if (_selectedLabelIds.length >= 10) {
                                            ScaffoldMessenger.of(context)
                                                .showSnackBar(
                                                  const SnackBar(
                                                    content: Text(
                                                      'Maksimal hanya 10 label yang dapat digunakan.',
                                                    ),
                                                  ),
                                                );
                                          } else {
                                            _selectedLabelIds.add(l.id);
                                          }
                                        } else {
                                          _selectedLabelIds.remove(l.id);
                                        }
                                      });
                                    },
                                  ),
                                ),
                            ActionChip(
                              label: const Text('Tambah'),
                              avatar: const Icon(Icons.add, size: 16),
                              onPressed: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => KelolaLabelScreen(
                                      initialTipe: targetTipe,
                                    ),
                                  ),
                                );
                              },
                            ),
                          ],
                        );
                      },
                      orElse: () => const CircularProgressIndicator(),
                    ),
                  ],
                  const SizedBox(height: 16),
                  ListTile(
                    title: const Text('Tanggal & Waktu'),
                    subtitle: Text(
                      '${_selectedDate.day}/${_selectedDate.month}/${_selectedDate.year}',
                    ),
                    trailing: const Icon(Icons.calendar_today),
                    shape: RoundedRectangleBorder(
                      side: const BorderSide(color: Colors.grey),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    onTap: () async {
                      final date = await showDatePicker(
                        context: context,
                        initialDate: _selectedDate,
                        firstDate: DateTime(2000),
                        lastDate: DateTime(2100),
                      );

                      if (date != null) {
                        if (MonthlyFreezeGuard.isFrozen(date) &&
                            context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                'Info: Bulan pada tanggal ini sudah membeku. Penyimpanan akan meminta 2x konfirmasi.',
                              ),
                            ),
                          );
                        }
                        setState(() => _selectedDate = date);
                      }
                    },
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _catatanController,
                    maxLength: 64,
                    decoration: const InputDecoration(
                      labelText: 'Catatan / Deskripsi',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 24),
                  FilledButton(
                    onPressed: _simpanTransaksi,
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

  Future<void> _simpanTransaksi() async {
    final isTransfer = widget.tipeTransaksi == TipeTransaksi.transfer;
    if (_nominalController.text.isEmpty ||
        (_selectedAkunSumberId == null &&
            widget.tipeTransaksi != TipeTransaksi.pemasukan) ||
        (_selectedAkunTujuanId == null && isTransfer) ||
        (!isTransfer && _selectedLabelIds.isEmpty)) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Isi field wajib!')));
      return;
    }
    if (widget.tipeTransaksi == TipeTransaksi.transfer &&
        _selectedAkunSumberId == _selectedAkunTujuanId) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Akun sumber dan tujuan tidak boleh sama!'),
        ),
      );
      return;
    }

    final nominal = double.parse(_nominalController.text.replaceAll('.', ''));
    final biayaTambahan = _biayaTambahanController.text.isNotEmpty
        ? double.parse(_biayaTambahanController.text.replaceAll('.', ''))
        : null;
    final qty = int.parse(_kuantitasController.text);

    final catatanFormatted = _autoFormatText(_catatanController.text);

    final confirmed = await MonthlyFreezeGuard.confirmModification(
      context,
      waktu: widget.dataEdit?.waktu ?? _selectedDate,
      additionalDate: _selectedDate,
      actionLabel: widget.dataEdit != null
          ? 'mengubah transaksi ini'
          : 'menambahkan transaksi pada bulan beku',
      itemDescription: catatanFormatted,
    );
    if (!confirmed || !mounted) return;

    final transaksi = TransaksiModel(
      id:
          widget.dataEdit?.id ??
          DateTime.now().millisecondsSinceEpoch.toString(),
      tipe: widget.tipeTransaksi,
      nominal: nominal,
      biayaTambahan: biayaTambahan,
      kuantitas: qty,
      akunSumberId: _selectedAkunSumberId,
      akunTujuanId: _selectedAkunTujuanId,
      labelId: isTransfer ? null : _selectedLabelIds.join(','),
      waktu: _selectedDate,
      catatan: catatanFormatted,
    );

    if (widget.dataEdit != null) {
      ref.read(transaksiControllerProvider.notifier).updateTransaksi(transaksi);
    } else {
      ref.read(transaksiControllerProvider.notifier).tambahTransaksi(transaksi);
    }

    Navigator.pop(context);
  }
}
