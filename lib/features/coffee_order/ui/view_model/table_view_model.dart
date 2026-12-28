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
    return _repository.getTables();
  }

  /// The number a new table gets.
  int get nextNumber =>
      ((state.value ?? []).map((it) => it.number).maxOrNull ?? 0) + 1;

  /// Replaces the table with the same number, or adds [table]. Returns whether
  /// the tables were saved.
  Future<bool> save(CafeTable table) async {
    final tables = [...await future];
    final index = tables.indexWhere((it) => it.number == table.number);
    if (index < 0) {
      tables.add(table);
    } else {
      tables[index] = table;
    }
    return _save(tables);
  }

  Future<bool> remove(int number) async =>
      _save((await future).where((it) => it.number != number).toList());

  Future<bool> _save(List<CafeTable> tables) async {
    try {
      await _repository.saveTables(tables);
      state = AsyncData(tables);
      return true;
    } catch (error) {
      debugPrint('${Constants.tag} [TableViewModel._save] Error: $error');
      return false;
    }
  }
}
