import 'dart:async';
import 'dart:convert';

import 'package:collection/collection.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

import '../../../constants/constants.dart';
import '../../../extensions/date_time_extension.dart';
import '../model/coffee_order.dart';
import '../model/order_line.dart';
import '../model/revenue_report.dart';
import 'order_repository.dart';

/// Keeps the orders on this device only.
class LocalOrderRepository implements OrderRepository {
  final _changes = StreamController<List<CoffeeOrder>>.broadcast(sync: true);
  List<CoffeeOrder>? _orders;

  /// Saves run one after another, so an older list never lands last.
  Future<void> _pendingSave = Future.value();

  @override
  Stream<List<CoffeeOrder>> get changes => _changes.stream;

  @override
  Future<List<CoffeeOrder>> getOrders() async => _orders ??= await readOrders();

  Future<List<CoffeeOrder>> readOrders() async {
    final prefs = await SharedPreferences.getInstance();
    final data = prefs.getString(Constants.coffeeOrdersKey);
    if (data == null) return [];
    return (jsonDecode(data) as List)
        .map((json) => CoffeeOrder.fromJson(json))
        .toList();
  }

  Future<void> writeOrders(List<CoffeeOrder> orders) async {
    final prefs = await SharedPreferences.getInstance();
    final isSaved = await prefs.setString(
      Constants.coffeeOrdersKey,
      jsonEncode(orders),
    );
    if (!isSaved) throw Exception('Failed to save orders');
  }

  @override
  Future<String> addLine(
    OrderLine line, {
    String? orderId,
    int? tableNumber,
    String? tableName,
  }) async {
    final orders = await getOrders();
    final order = orders.firstWhereOrNull(
          (it) => it.isOpen && it.id == orderId,
        ) ??
        orders.firstWhereOrNull(
          (it) =>
              it.isOpen && tableNumber != null && it.tableNumber == tableNumber,
        ) ??
        _newOrder(orders, tableNumber, tableName);

    // The picture stays with the menu: a copy in every line would fill up the
    // storage.
    final newLine = line.copyWith(product: line.product.copyWith(image: null));
    final sameLine = order.lines.firstWhereOrNull(
      (it) => it.isDraft && it.isSameItemAs(newLine),
    );
    final lines = sameLine == null
        ? [...order.lines, newLine]
        : _replaceLine(
            order.lines,
            sameLine.copyWith(quantity: sameLine.quantity + line.quantity),
          );
    await _save(order.copyWith(lines: lines));
    return order.id;
  }

  @override
  Future<void> changeQuantity(
    String orderId,
    String lineId,
    int quantity,
  ) async {
    final order = await _openOrder(orderId);
    final line = order?.lines.firstWhereOrNull((it) => it.id == lineId);
    if (order == null || line == null || !line.isDraft) return;

    final lines = quantity > 0
        ? _replaceLine(order.lines, line.copyWith(quantity: quantity))
        : order.lines.where((it) => it.id != lineId).toList();
    await _save(
      order.copyWith(
        lines: lines,
        status: lines.isEmpty ? OrderStatus.cancelled : order.status,
      ),
    );
  }

  @override
  Future<void> sendToBar(String orderId) async {
    final order = await _openOrder(orderId);
    if (order != null) await _save(_withDraftsSent(order));
  }

  @override
  Future<void> completeLines(String orderId, {String? lineId}) async {
    final order =
        (await getOrders()).firstWhereOrNull((it) => it.id == orderId);
    if (order == null) return;
    await _save(
      order.copyWith(
        lines: [
          for (final line in order.lines)
            line.isPreparing && (lineId == null || line.id == lineId)
                ? line.copyWith(status: OrderLineStatus.done)
                : line,
        ],
      ),
    );
  }

  @override
  Future<void> pay(
    String orderId, {
    required PaymentMethod method,
    int? cashReceived,
  }) async {
    final order = await _openOrder(orderId);
    if (order == null) return;
    await _save(
      _withDraftsSent(order).copyWith(
        status: OrderStatus.paid,
        paymentMethod: method,
        cashReceived: cashReceived,
        paidAt: DateTime.now(),
      ),
    );
  }

  @override
  Future<void> cancel(String orderId) async {
    final order = await _openOrder(orderId);
    if (order == null) return;
    await _save(
      order.copyWith(
        status: OrderStatus.cancelled,
        lines: order.lines.where((line) => !line.isPreparing).toList(),
      ),
    );
  }

  @override
  Future<RevenueReport> getReport({
    required DateTime from,
    required DateTime to,
    bool isAllShops = false,
  }) async =>
      RevenueReport.fromOrders(await getOrders(), from: from, to: to);

  Future<CoffeeOrder?> _openOrder(String id) async => (await getOrders())
      .firstWhereOrNull((order) => order.isOpen && order.id == id);

  CoffeeOrder _newOrder(
    List<CoffeeOrder> orders,
    int? tableNumber,
    String? tableName,
  ) {
    final now = DateTime.now();
    final todayNumbers = orders
        .where((order) => order.createdAt.isSameDay(now))
        .map((order) => order.number);
    return CoffeeOrder(
      id: const Uuid().v4(),
      number: (todayNumbers.maxOrNull ?? 0) + 1,
      tableNumber: tableNumber,
      tableName: tableName,
      createdAt: now,
    );
  }

  CoffeeOrder _withDraftsSent(CoffeeOrder order) {
    final now = DateTime.now();
    return order.copyWith(
      lines: [
        for (final line in order.lines)
          line.isDraft
              ? line.copyWith(status: OrderLineStatus.preparing, sentAt: now)
              : line,
      ],
    );
  }

  List<OrderLine> _replaceLine(List<OrderLine> lines, OrderLine newLine) => [
        for (final line in lines) line.id == newLine.id ? newLine : line,
      ];

  Future<void> _save(CoffeeOrder order) {
    final orders = [...?_orders];
    final index = orders.indexWhere((it) => it.id == order.id);
    if (index < 0) {
      orders.add(order);
    } else {
      orders[index] = order;
    }
    _orders = orders;
    _changes.add(orders);

    final save = _pendingSave.then((_) => writeOrders(orders));
    _pendingSave = save.catchError((_) {});
    return save;
  }
}
