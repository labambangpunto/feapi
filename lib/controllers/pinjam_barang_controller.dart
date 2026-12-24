import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/pinjam_barang_model.dart';
import '../repositories/database_repository.dart';

final pinjamBarangControllerProvider =
    AsyncNotifierProvider<PinjamBarangController, List<PinjamBarangModel>>(
      PinjamBarangController.new,
    );

class PinjamBarangController extends AsyncNotifier<List<PinjamBarangModel>> {
  @override
  Future<List<PinjamBarangModel>> build() async {
    final repository = ref.watch(databaseRepositoryProvider);
    return repository.getSemuaPinjamBarang();
  }

  Future<void> fetchPinjamBarang() async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(
      () => ref.read(databaseRepositoryProvider).getSemuaPinjamBarang(),
    );
  }

  Future<void> tambahPinjamBarang(PinjamBarangModel data) async {
    await ref.read(databaseRepositoryProvider).insertPinjamBarang(data);
    await fetchPinjamBarang();
  }

  Future<void> updatePinjamBarang(PinjamBarangModel data) async {
    await ref.read(databaseRepositoryProvider).updatePinjamBarang(data);
    await fetchPinjamBarang();
  }

  Future<void> hapusPinjamBarang(String id) async {
    await ref.read(databaseRepositoryProvider).deletePinjamBarang(id);
    await fetchPinjamBarang();
  }
}
