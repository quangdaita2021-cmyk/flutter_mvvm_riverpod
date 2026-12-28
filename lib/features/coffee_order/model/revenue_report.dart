import 'package:collection/collection.dart';

import 'coffee_order.dart';

class ProductSales {
  const ProductSales({
    required this.name,
    required this.quantity,
    required this.revenue,
  });

  final String name;
  final int quantity;
  final int revenue;
}

/// Sales figures of the orders paid from [from] until just before [to].
class RevenueReport {
  RevenueReport._({
    required this.orders,
    required this.revenue,
    required this.cashRevenue,
    required this.topProducts,
  });

  factory RevenueReport.fromOrders(
    Iterable<CoffeeOrder> allOrders, {
    required DateTime from,
    required DateTime to,
  }) {
    final orders = allOrders.where((order) {
      final paidAt = order.paidAt;
      return order.isPaid &&
          paidAt != null &&
          !paidAt.isBefore(from) &&
          paidAt.isBefore(to);
    }).sorted((a, b) => b.paidAt!.compareTo(a.paidAt!));

    final linesByProduct = orders
        .expand((order) => order.lines)
        .groupListsBy((line) => line.product.id);

    return RevenueReport._(
      orders: orders,
      revenue: orders.map((order) => order.total).sum,
      cashRevenue: orders
          .where((order) => order.paymentMethod == PaymentMethod.cash)
          .map((order) => order.total)
          .sum,
      topProducts: linesByProduct.values
          .map(
            (lines) => ProductSales(
              name: lines.first.product.name,
              quantity: lines.map((line) => line.quantity).sum,
              revenue: lines.map((line) => line.total).sum,
            ),
          )
          .sorted((a, b) => b.quantity.compareTo(a.quantity)),
    );
  }

  /// Newest first.
  final List<CoffeeOrder> orders;
  final int revenue;
  final int cashRevenue;

  /// Best seller first.
  final List<ProductSales> topProducts;

  int get transferRevenue => revenue - cashRevenue;

  int get averageOrder =>
      orders.isEmpty ? 0 : (revenue / orders.length).round();
}
