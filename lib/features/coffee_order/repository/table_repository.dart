import 'dart:convert';

import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../constants/constants.dart';
import '../model/cafe_table.dart';

part 'table_repository.g.dart';

@riverpod
TableRepository tableRepository(Ref ref) => LocalTableRepository();

abstract interface class TableRepository {
  Future<List<CafeTable>> getTables();

  Future<void> saveTables(List<CafeTable> tables);
}

/// Keeps the tables on this device only, starting from [sampleTableCount].
class LocalTableRepository implements TableRepository {
  static const sampleTableCount = 12;

  @override
  Future<List<CafeTable>> getTables() async {
    final prefs = await SharedPreferences.getInstance();
    final data = prefs.getString(Constants.coffeeTablesKey);
    if (data == null) {
      return [
        for (var i = 1; i <= sampleTableCount; i++) CafeTable(number: i),
      ];
    }
    return (jsonDecode(data) as List)
        .map((json) => CafeTable.fromJson(json))
        .toList();
  }

  @override
  Future<void> saveTables(List<CafeTable> tables) async {
    final prefs = await SharedPreferences.getInstance();
    final isSaved = await prefs.setString(
      Constants.coffeeTablesKey,
      jsonEncode(tables),
    );
    if (!isSaved) throw Exception('Failed to save tables');
  }
}
