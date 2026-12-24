import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/akun_model.dart';
import '../repositories/database_repository.dart';

final akunControllerProvider =
    AsyncNotifierProvider<AkunController, List<AkunModel>>(AkunController.new);

class AkunController extends AsyncNotifier<List<AkunModel>> {
  @override
  Future<List<AkunModel>> build() async {
    final repository = ref.watch(databaseRepositoryProvider);
    return repository.getSemuaAkun();
  }

  Future<void> fetchAkun() async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(
      () => ref.read(databaseRepositoryProvider).getSemuaAkun(),
    );
  }

  Future<void> tambahAkun(AkunModel akun) async {
    await ref.read(databaseRepositoryProvider).insertAkun(akun);
    await fetchAkun(); // Refresh state setelah insert
  }

  Future<void> updateAkun(AkunModel akun) async {
    await ref.read(databaseRepositoryProvider).updateAkun(akun);
    await fetchAkun(); // Refresh state menggunakan fungsi yang sudah ada
  }

  Future<void> hapusAkun(String id) async {
    await ref.read(databaseRepositoryProvider).deleteAkun(id);
    await fetchAkun(); // Refresh state setelah delete
  }

  Future<void> hapusBanyakAkun(List<String> ids) async {
    if (ids.isEmpty) return;
    final repo = ref.read(databaseRepositoryProvider);
    for (final id in ids) {
      await repo.deleteAkun(id);
    }
    await fetchAkun();
  }

  Future<void> updateBanyakAkun(List<AkunModel> akuns) async {
    if (akuns.isEmpty) return;
    final repo = ref.read(databaseRepositoryProvider);
    for (final akun in akuns) {
      await repo.updateAkun(akun);
    }
    await fetchAkun();
  }
}
