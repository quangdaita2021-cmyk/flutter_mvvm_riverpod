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

class ShopSales {
  const ShopSales({required this.name, required this.revenue});

  final String name;
  final int revenue;
}

/// Sales figures of a period.
class RevenueReport {
  const RevenueReport({
    required this.orderCount,
    required this.revenue,
    required this.cashRevenue,
    required this.topProducts,
    required this.recentOrders,
    this.shops = const [],
  });

  /// Counts the orders paid from [from] until just before [to].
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

    return RevenueReport(
      orderCount: orders.length,
      recentOrders: orders,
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

  final int orderCount;
  final int revenue;
  final int cashRevenue;

  /// Best seller first.
  final List<ProductSales> topProducts;

  /// Newest first.
  final List<CoffeeOrder> recentOrders;

  /// Every shop's share, only when the report covers several.
  final List<ShopSales> shops;

  int get transferRevenue => revenue - cashRevenue;

  int get averageOrder => orderCount == 0 ? 0 : (revenue / orderCount).round();
}
