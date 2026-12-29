import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../constants/constants.dart';
import '../model/coffee_order.dart';
import '../model/drink_options.dart';
import '../model/order_line.dart';
import '../model/product.dart';
import '../model/revenue_report.dart';
import 'order_repository.dart';

/// Keeps the orders in the shops' project, so all devices of a shop share them.
/// The database functions it calls are in supabase/migrations.
class SupabaseOrderRepository implements OrderRepository {
  SupabaseOrderRepository(this._client, this._shopId) {
    if (_shopId != null) _listen();
  }

  static const _recentOrderCount = 50;

  final SupabaseClient _client;
  final String? _shopId;
  final _changes = StreamController<List<CoffeeOrder>>.broadcast(sync: true);
  RealtimeChannel? _channel;

  /// Counts reloads, so that a slow older one does not replace a newer one.
  int _reloadCount = 0;

  @override
  Stream<List<CoffeeOrder>> get changes => _changes.stream;

  void _listen() {
    // Row level security only lets through orders of the person's own shops.
    // The owner's report covers all of them, so any of them counts.
    _channel = _client.channel('orders:$_shopId')
      ..onPostgresChanges(
        event: PostgresChangeEvent.all,
        schema: 'public',
        table: 'orders',
        callback: (_) => _reload(),
      )
      // Also after a lost connection, when changes may have been missed.
      ..subscribe((status, _) {
        if (status == RealtimeSubscribeStatus.subscribed) _reload();
      });
  }

  Future<void> dispose() async {
    await _changes.close();
    final channel = _channel;
    if (channel != null) await _client.removeChannel(channel);
  }

  Future<void> _reload() async {
    final reload = ++_reloadCount;
    try {
      final orders = await getOrders();
      if (reload == _reloadCount && !_changes.isClosed) _changes.add(orders);
    } catch (error) {
      debugPrint('${Constants.tag} [SupabaseOrderRepository] Error: $error');
    }
  }

  /// The open orders and those touched today; older ones are in the report.
  @override
  Future<List<CoffeeOrder>> getOrders() async {
    final shopId = _shopId;
    if (shopId == null) return [];
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day).toUtc();
    final rows = await _client
        .from('orders')
        .select('*, order_lines(*)')
        .eq('shop_id', shopId)
        .or('status.eq.open,updated_at.gte.${today.toIso8601String()}')
        .order('created_at', ascending: true);
    return rows.map(_orderFromRow).toList();
  }

  @override
  Future<String> addLine(
    OrderLine line, {
    String? orderId,
    int? tableNumber,
    String? tableName,
  }) async {
    final id = await _client.rpc<String>(
      'add_line',
      params: {
        'p_shop_id': _shopId,
        'p_order_id': orderId,
        'p_table_number': tableNumber,
        'p_product_id': line.product.id,
        'p_quantity': line.quantity,
        'p_extra_price': line.options?.extraPrice ?? 0,
        'p_options': line.options?.toJson(),
        'p_note': line.note,
      },
    );
    await _reload();
    return id;
  }

  @override
  Future<void> changeQuantity(
    String orderId,
    String lineId,
    int quantity,
  ) async {
    if (quantity > 0) {
      await _client
          .from('order_lines')
          .update({'quantity': quantity}).eq('id', lineId);
    } else {
      await _client.rpc<void>('remove_line', params: {'p_line_id': lineId});
    }
    await _reload();
  }

  @override
  Future<void> sendToBar(String orderId) async {
    await _client
        .from('order_lines')
        .update({'status': OrderLineStatus.preparing.name})
        .eq('order_id', orderId)
        .eq('status', OrderLineStatus.draft.name);
    await _reload();
  }

  @override
  Future<void> completeLines(String orderId, {String? lineId}) async {
    var update = _client
        .from('order_lines')
        .update({'status': OrderLineStatus.done.name})
        .eq('order_id', orderId)
        .eq('status', OrderLineStatus.preparing.name);
    if (lineId != null) update = update.eq('id', lineId);
    await update;
    await _reload();
  }

  @override
  Future<void> pay(
    String orderId, {
    required PaymentMethod method,
    int? cashReceived,
  }) async {
    await _client.rpc<void>(
      'pay_order',
      params: {
        'p_order_id': orderId,
        'p_method': method.name,
        'p_cash_received': cashReceived,
      },
    );
    await _reload();
  }

  @override
  Future<void> cancel(String orderId) async {
    await _client.rpc<void>('cancel_order', params: {'p_order_id': orderId});
    await _reload();
  }

  @override
  Future<RevenueReport> getReport({
    required DateTime from,
    required DateTime to,
    bool isAllShops = false,
  }) async {
    final fromUtc = from.toUtc().toIso8601String();
    final toUtc = to.toUtc().toIso8601String();
    var orders = _client
        .from('orders')
        .select('*, order_lines(*), shops(name)')
        .eq('status', OrderStatus.paid.name)
        .gte('closed_at', fromUtc)
        .lt('closed_at', toUtc);
    if (!isAllShops) orders = orders.eq('shop_id', _shopId!);

    final (figures, rows) = await (
      _client.rpc<Map<String, dynamic>>(
        'revenue_report',
        params: {
          'p_from': fromUtc,
          'p_to': toUtc,
          'p_shop_id': isAllShops ? null : _shopId,
        },
      ),
      orders.order('closed_at', ascending: false).limit(_recentOrderCount),
    ).wait;
    return RevenueReport(
      orderCount: figures['order_count'],
      revenue: figures['revenue'],
      cashRevenue: figures['cash_revenue'],
      topProducts: [
        for (final product in figures['top_products'])
          ProductSales(
            name: product['name'],
            quantity: product['quantity'],
            revenue: product['revenue'],
          ),
      ],
      shops: [
        if (isAllShops)
          for (final shop in figures['shops'])
            ShopSales(name: shop['name'], revenue: shop['revenue']),
      ],
      recentOrders: [
        for (final row in rows)
          _orderFromRow(row).copyWith(
            shopName: isAllShops ? row['shops']['name'] : null,
          ),
      ],
    );
  }

  CoffeeOrder _orderFromRow(Map<String, dynamic> row) {
    final status = OrderStatus.values.byName(row['status']);
    final method = row['payment_method'] as String?;
    final lines = (row['order_lines'] as List).cast<Map<String, dynamic>>()
      ..sort((a, b) => _time(a, 'created_at')!.compareTo(
            _time(b, 'created_at')!,
          ));
    return CoffeeOrder(
      id: row['id'],
      number: row['number'],
      tableNumber: row['table_number'],
      tableName: row['table_name'],
      createdAt: _time(row, 'created_at')!,
      status: status,
      paymentMethod:
          method == null ? null : PaymentMethod.values.byName(method),
      cashReceived: row['cash_received'],
      paidAt: status == OrderStatus.paid ? _time(row, 'closed_at') : null,
      lines: lines.map(_lineFromRow).toList(),
    );
  }

  OrderLine _lineFromRow(Map<String, dynamic> row) {
    final options = row['options'] as Map<String, dynamic>?;
    return OrderLine(
      id: row['id'],
      product: Product(
        id: row['product_id'],
        name: row['product_name'],
        category: ProductCategory.values.byName(row['product_category']),
        price: row['product_price'],
      ),
      options: options == null ? null : DrinkOptions.fromJson(options),
      note: row['note'],
      quantity: row['quantity'],
      status: OrderLineStatus.values.byName(row['status']),
      sentAt: _time(row, 'sent_at'),
    );
  }

  DateTime? _time(Map<String, dynamic> row, String column) {
    final value = row[column] as String?;
    return value == null ? null : DateTime.parse(value).toLocal();
  }
}
