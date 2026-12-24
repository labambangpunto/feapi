import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/label_model.dart';
import '../repositories/database_repository.dart';

final labelControllerProvider =
    AsyncNotifierProvider<LabelController, List<LabelModel>>(
      LabelController.new,
    );

class LabelController extends AsyncNotifier<List<LabelModel>> {
  @override
  Future<List<LabelModel>> build() async {
    final repository = ref.watch(databaseRepositoryProvider);
    return repository.getSemuaLabel();
  }

  Future<void> fetchLabel() async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(
      () => ref.read(databaseRepositoryProvider).getSemuaLabel(),
    );
  }

  Future<void> tambahLabel(LabelModel label) async {
    await ref.read(databaseRepositoryProvider).insertLabel(label);
    await fetchLabel();
  }

  Future<void> updateLabel(LabelModel label) async {
    await ref.read(databaseRepositoryProvider).updateLabel(label);
    await fetchLabel(); // Refresh state menggunakan fungsi yang sudah ada
  }

  Future<void> hapusLabel(String id) async {
    await ref.read(databaseRepositoryProvider).deleteLabel(id);
    await fetchLabel();
  }

  Future<void> hapusBanyakLabel(List<String> ids) async {
    if (ids.isEmpty) return;
    final repo = ref.read(databaseRepositoryProvider);
    for (final id in ids) {
      await repo.deleteLabel(id);
    }
    await fetchLabel();
  }

  Future<void> updateBanyakLabel(List<LabelModel> labels) async {
    if (labels.isEmpty) return;
    final repo = ref.read(databaseRepositoryProvider);
    for (final label in labels) {
      await repo.updateLabel(label);
    }
    await fetchLabel();
  }
}
