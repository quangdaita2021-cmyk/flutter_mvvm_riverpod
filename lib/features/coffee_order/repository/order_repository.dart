import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../model/coffee_order.dart';
import '../model/order_line.dart';
import '../model/revenue_report.dart';
import '../ui/view_model/session_view_model.dart';
import 'local_order_repository.dart';
import 'session_repository.dart';
import 'supabase_order_repository.dart';

part 'order_repository.g.dart';

@Riverpod(keepAlive: true)
OrderRepository orderRepository(Ref ref) {
  final client = ref.watch(shopClientProvider);
  if (client == null) return LocalOrderRepository();

  final repository =
      SupabaseOrderRepository(client, ref.watch(currentShopProvider)?.id);
  ref.onDispose(repository.dispose);
  return repository;
}

/// Where the orders are kept. A change is in the next [getOrders] and in
/// [changes] once its call completes.
abstract interface class OrderRepository {
  Future<List<CoffeeOrder>> getOrders();

  /// The orders after every change, also those made on other devices.
  Stream<List<CoffeeOrder>> get changes;

  /// Adds [line] to the open order [orderId], or to the one open at the table,
  /// or to a new order. Returns the id of the order that holds the line.
  Future<String> addLine(
    OrderLine line, {
    String? orderId,
    int? tableNumber,
    String? tableName,
  });

  /// Changes how many of a draft line are ordered; 0 removes the line.
  Future<void> changeQuantity(String orderId, String lineId, int quantity);

  Future<void> sendToBar(String orderId);

  /// Marks one line as made, or all of them when [lineId] is null.
  Future<void> completeLines(String orderId, {String? lineId});

  /// Closes the order. Anything not sent yet goes to the bar.
  Future<void> pay(
    String orderId, {
    required PaymentMethod method,
    int? cashReceived,
  });

  /// Cancels the order and takes it off the bar's queue.
  Future<void> cancel(String orderId);

  /// Sales of this shop, or of all the owner's shops.
  Future<RevenueReport> getReport({
    required DateTime from,
    required DateTime to,
    bool isAllShops = false,
  });
}
