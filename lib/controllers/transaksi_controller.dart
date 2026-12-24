import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/transaksi_model.dart';
import '../repositories/database_repository.dart';

final transaksiControllerProvider =
    AsyncNotifierProvider<TransaksiController, List<TransaksiModel>>(
      TransaksiController.new,
    );

class TransaksiController extends AsyncNotifier<List<TransaksiModel>> {
  @override
  Future<List<TransaksiModel>> build() async {
    final repository = ref.watch(databaseRepositoryProvider);
    return repository.getSemuaTransaksi();
  }

  Future<void> fetchTransaksi() async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(
      () => ref.read(databaseRepositoryProvider).getSemuaTransaksi(),
    );
  }

  Future<void> tambahTransaksi(TransaksiModel transaksi) async {
    await ref.read(databaseRepositoryProvider).insertTransaksi(transaksi);
    await fetchTransaksi();
  }

  Future<void> hapusTransaksi(String id) async {
    await ref.read(databaseRepositoryProvider).deleteTransaksi(id);
    await fetchTransaksi();
  }

  Future<void> updateTransaksi(TransaksiModel transaksi) async {
    await ref.read(databaseRepositoryProvider).updateTransaksi(transaksi);
    await fetchTransaksi();
  }
}
