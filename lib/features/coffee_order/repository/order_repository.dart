import 'dart:convert';

import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../constants/constants.dart';
import '../model/coffee_order.dart';

part 'order_repository.g.dart';

@riverpod
OrderRepository orderRepository(Ref ref) => LocalOrderRepository();

/// Where the orders are kept. Screens only know this interface, so another
/// storage (Google Sheets, Supabase) can replace the local one.
abstract interface class OrderRepository {
  Future<List<CoffeeOrder>> getOrders();

  Future<void> saveOrders(List<CoffeeOrder> orders);
}

/// Keeps the orders on this device only.
class LocalOrderRepository implements OrderRepository {
  @override
  Future<List<CoffeeOrder>> getOrders() async {
    final prefs = await SharedPreferences.getInstance();
    final data = prefs.getString(Constants.coffeeOrdersKey);
    if (data == null) return [];
    return (jsonDecode(data) as List)
        .map((json) => CoffeeOrder.fromJson(json))
        .toList();
  }

  @override
  Future<void> saveOrders(List<CoffeeOrder> orders) async {
    final prefs = await SharedPreferences.getInstance();
    final isSaved = await prefs.setString(
      Constants.coffeeOrdersKey,
      jsonEncode(orders),
    );
    if (!isSaved) throw Exception('Failed to save orders');
  }
}
