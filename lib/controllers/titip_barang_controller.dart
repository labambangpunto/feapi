import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/titip_barang_model.dart';
import '../repositories/database_repository.dart';

final titipBarangControllerProvider =
    AsyncNotifierProvider<TitipBarangController, List<TitipBarangModel>>(
      TitipBarangController.new,
    );

class TitipBarangController extends AsyncNotifier<List<TitipBarangModel>> {
  @override
  Future<List<TitipBarangModel>> build() async {
    final repository = ref.watch(databaseRepositoryProvider);
    return repository.getSemuaTitipBarang();
  }

  Future<void> fetchTitipBarang() async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(
      () => ref.read(databaseRepositoryProvider).getSemuaTitipBarang(),
    );
  }

  Future<void> tambahTitipBarang(TitipBarangModel data) async {
    await ref.read(databaseRepositoryProvider).insertTitipBarang(data);
    await fetchTitipBarang();
  }

  Future<void> updateTitipBarang(TitipBarangModel data) async {
    await ref.read(databaseRepositoryProvider).updateTitipBarang(data);
    await fetchTitipBarang();
  }

  Future<void> hapusTitipBarang(String id) async {
    await ref.read(databaseRepositoryProvider).deleteTitipBarang(id);
    await fetchTitipBarang();
  }
}
