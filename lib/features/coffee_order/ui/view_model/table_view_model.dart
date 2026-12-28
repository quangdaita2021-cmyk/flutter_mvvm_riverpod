import 'package:collection/collection.dart';
import 'package:flutter/foundation.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../../constants/constants.dart';
import '../../model/cafe_table.dart';
import '../../repository/table_repository.dart';

part 'table_view_model.g.dart';

@Riverpod(keepAlive: true)
class TableViewModel extends _$TableViewModel {
  late TableRepository _repository;

  @override
  Future<List<CafeTable>> build() {
    _repository = ref.watch(tableRepositoryProvider);
    final subscription = _repository.changes.listen((_) => _reload());
    ref.onDispose(subscription.cancel);
    return _repository.getTables();
  }

  /// The number a new table gets.
  int get nextNumber =>
      ((state.value ?? []).map((it) => it.number).maxOrNull ?? 0) + 1;

  /// Replaces the table with the same number, or adds [table]. Returns whether it
  /// was saved.
  Future<bool> save(CafeTable table) =>
      _run(() => _repository.saveTable(table));

  Future<bool> remove(int number) =>
      _run(() => _repository.removeTable(number));

  Future<bool> _run(Future<void> Function() change) async {
    try {
      await change();
      await _reload();
      return true;
    } catch (error) {
      debugPrint('${Constants.tag} [TableViewModel] Error: $error');
      return false;
    }
  }

  Future<void> _reload() async {
    final tables = await _repository.getTables();
    if (ref.mounted) state = AsyncData(tables);
  }
}
