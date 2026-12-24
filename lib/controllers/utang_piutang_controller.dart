import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/utang_piutang_model.dart';
import '../repositories/database_repository.dart';

final utangPiutangControllerProvider =
    AsyncNotifierProvider<UtangPiutangController, List<UtangPiutangModel>>(
      UtangPiutangController.new,
    );

class UtangPiutangController extends AsyncNotifier<List<UtangPiutangModel>> {
  @override
  Future<List<UtangPiutangModel>> build() async {
    final repository = ref.watch(databaseRepositoryProvider);
    return repository.getSemuaUtangPiutang();
  }

  Future<void> fetchUtangPiutang() async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(
      () => ref.read(databaseRepositoryProvider).getSemuaUtangPiutang(),
    );
  }

  Future<void> tambahUtangPiutang(UtangPiutangModel data) async {
    await ref.read(databaseRepositoryProvider).insertUtangPiutang(data);
    await fetchUtangPiutang();
  }

  Future<void> hapusUtangPiutang(String id) async {
    await ref.read(databaseRepositoryProvider).deleteUtangPiutang(id);
    await fetchUtangPiutang();
  }

  Future<void> updateUtangPiutang(UtangPiutangModel data) async {
    await ref.read(databaseRepositoryProvider).updateUtangPiutang(data);
    await fetchUtangPiutang();
  }
}
