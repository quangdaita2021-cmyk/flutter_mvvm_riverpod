import 'package:collection/collection.dart';
import 'package:flutter/foundation.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:uuid/uuid.dart';

import '../../../../constants/constants.dart';
import '../../../../extensions/date_time_extension.dart';
import '../../model/coffee_order.dart';
import '../../model/order_line.dart';
import '../../repository/order_repository.dart';
import '../state/coffee_order_state.dart';

part 'coffee_order_view_model.g.dart';

@Riverpod(keepAlive: true)
class CoffeeOrderViewModel extends _$CoffeeOrderViewModel {
  late OrderRepository _repository;

  /// Saves run one after another, so an older list never lands last.
  Future<void> _pendingSave = Future.value();

  @override
  Future<CoffeeOrderState> build() async {
    _repository = ref.watch(orderRepositoryProvider);
    return CoffeeOrderState(orders: await _repository.getOrders());
  }

  /// Adds [line] to the open order [orderId], or to a new order when there is
  /// none. Returns the id of the order that holds the line.
  Future<String> addLine(
    OrderLine line, {
    String? orderId,
    int? tableNumber,
    String? tableName,
  }) async {
    final current = await future;
    final existing = current.orderById(orderId);
    final order = existing != null && existing.isOpen
        ? existing
        : _newOrder(current.orders, tableNumber, tableName);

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

  /// Changes how many of a draft line are ordered; 0 removes the line.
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

  Future<void> sendToBar(String orderId) async {
    final order = await _openOrder(orderId);
    if (order == null) return;
    await _save(_withDraftsSent(order));
  }

  Future<void> completeLines(String orderId, {String? lineId}) async {
    final order = (await future).orderById(orderId);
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

  /// Closes the order. Anything not sent yet goes to the bar.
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

  /// Cancels the order and takes it off the bar's queue.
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

  Future<CoffeeOrder?> _openOrder(String id) async {
    final order = (await future).orderById(id);
    return order != null && order.isOpen ? order : null;
  }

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
    final orders = [...state.requireValue.orders];
    final index = orders.indexWhere((it) => it.id == order.id);
    if (index < 0) {
      orders.add(order);
    } else {
      orders[index] = order;
    }
    state = AsyncData(CoffeeOrderState(orders: orders));

    return _pendingSave = _pendingSave.then((_) async {
      try {
        await _repository.saveOrders(orders);
      } catch (error) {
        debugPrint(
            '${Constants.tag} [CoffeeOrderViewModel._save] Error: $error');
        state = AsyncData(state.requireValue.copyWith(isSaveFailed: true));
      }
    });
  }
}
