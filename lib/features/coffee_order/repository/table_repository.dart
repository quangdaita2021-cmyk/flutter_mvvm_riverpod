import 'dart:convert';

import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../constants/constants.dart';
import '../model/cafe_table.dart';
import '../ui/view_model/session_view_model.dart';
import 'session_repository.dart';
import 'table_changes.dart';

part 'table_repository.g.dart';

@Riverpod(keepAlive: true)
TableRepository tableRepository(Ref ref) {
  final client = ref.watch(shopClientProvider);
  return client == null
      ? LocalTableRepository()
      : SupabaseTableRepository(client, ref.watch(currentShopProvider)?.id);
}

abstract interface class TableRepository {
  Future<List<CafeTable>> getTables();

  /// Fires when another device changed the tables.
  Stream<void> get changes;

  /// Replaces the table with the same number, or adds [table].
  Future<void> saveTable(CafeTable table);

  Future<void> removeTable(int number);
}

/// Keeps the tables on this device only, starting from [sampleTableCount].
class LocalTableRepository implements TableRepository {
  static const sampleTableCount = 12;

  @override
  Stream<void> get changes => const Stream.empty();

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
  Future<void> saveTable(CafeTable table) async {
    final tables = [...await getTables()];
    final index = tables.indexWhere((it) => it.number == table.number);
    if (index < 0) {
      tables.add(table);
    } else {
      tables[index] = table;
    }
    await _write(tables);
  }

  @override
  Future<void> removeTable(int number) async =>
      _write((await getTables()).where((it) => it.number != number).toList());

  Future<void> _write(List<CafeTable> tables) async {
    final prefs = await SharedPreferences.getInstance();
    final isSaved = await prefs.setString(
      Constants.coffeeTablesKey,
      jsonEncode(tables),
    );
    if (!isSaved) throw Exception('Failed to save tables');
  }
}

/// Shares the tables between all devices of the shop.
class SupabaseTableRepository implements TableRepository {
  const SupabaseTableRepository(this._client, this._shopId);

  final SupabaseClient _client;
  final String? _shopId;

  @override
  Stream<void> get changes => _client.tableChanges('cafe_tables');

  @override
  Future<List<CafeTable>> getTables() async {
    final shopId = _shopId;
    if (shopId == null) return [];
    final rows = await _client
        .from('cafe_tables')
        .select()
        .eq('shop_id', shopId)
        .order('number', ascending: true);
    return [
      for (final row in rows)
        CafeTable(number: row['number'], name: row['name']),
    ];
  }

  @override
  Future<void> saveTable(CafeTable table) => _client.from('cafe_tables').upsert(
        {'shop_id': _shopId, 'number': table.number, 'name': table.name},
      );

  @override
  Future<void> removeTable(int number) => _client
      .from('cafe_tables')
      .delete()
      .eq('shop_id', _shopId!)
      .eq('number', number);
}
