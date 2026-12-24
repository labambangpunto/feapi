import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/tukar_uang_model.dart';
import '../repositories/database_repository.dart';

final tukarUangControllerProvider =
    AsyncNotifierProvider<TukarUangController, List<TukarUangModel>>(
      TukarUangController.new,
    );

class TukarUangController extends AsyncNotifier<List<TukarUangModel>> {
  @override
  Future<List<TukarUangModel>> build() async {
    final repository = ref.watch(databaseRepositoryProvider);
    return repository.getSemuaTukarUang();
  }

  Future<void> fetchTukarUang() async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(
      () => ref.read(databaseRepositoryProvider).getSemuaTukarUang(),
    );
  }

  Future<void> tambahTukarUang(TukarUangModel data) async {
    await ref.read(databaseRepositoryProvider).insertTukarUang(data);
    await fetchTukarUang();
  }

  Future<void> updateTukarUang(TukarUangModel data) async {
    await ref.read(databaseRepositoryProvider).updateTukarUang(data);
    await fetchTukarUang();
  }

  Future<void> hapusTukarUang(String id) async {
    await ref.read(databaseRepositoryProvider).deleteTukarUang(id);
    await fetchTukarUang();
  }
}
