import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../model/revenue_report.dart';
import '../../repository/order_repository.dart';

part 'revenue_report_provider.g.dart';

/// Sales of the last [days] days, today included.
@riverpod
Future<RevenueReport> revenueReport(
  Ref ref, {
  required int days,
  required bool isAllShops,
}) {
  final repository = ref.watch(orderRepositoryProvider);
  // Not the order state: that stays the same when another shop sells something.
  final subscription = repository.changes.listen((_) => ref.invalidateSelf());
  ref.onDispose(subscription.cancel);

  final now = DateTime.now();
  return repository.getReport(
    from: DateTime(now.year, now.month, now.day - days + 1),
    to: DateTime(now.year, now.month, now.day + 1),
    isAllShops: isAllShops,
  );
}
