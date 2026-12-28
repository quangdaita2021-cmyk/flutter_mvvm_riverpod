import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../extensions/build_context_extension.dart';
import '../../../extensions/currency_extension.dart';
import '../../../extensions/date_time_extension.dart';
import '../../../generated/locale_keys.g.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_theme.dart';
import '../model/revenue_report.dart';
import 'view_model/coffee_order_view_model.dart';
import 'widgets/empty_message.dart';
import 'widgets/order_label.dart';
import 'widgets/receipt_dialog.dart';
import 'widgets/screen_header.dart';
import 'widgets/selectable_chip.dart';
import 'widgets/surface_card.dart';
import 'widgets/total_row.dart';

enum _Period {
  today(1, LocaleKeys.today),
  last7Days(7, LocaleKeys.last7Days);

  const _Period(this.days, this.labelKey);

  final int days;
  final String labelKey;
}

class ReportScreen extends ConsumerStatefulWidget {
  const ReportScreen({super.key});

  @override
  ConsumerState createState() => _ReportScreenState();
}

class _ReportScreenState extends ConsumerState<ReportScreen> {
  static const _topProductCount = 5;

  _Period _period = _Period.today;

  @override
  Widget build(BuildContext context) {
    final orders = ref.watch(coffeeOrderViewModelProvider).value?.orders ?? [];
    final now = DateTime.now();
    final report = RevenueReport.fromOrders(
      orders,
      from: DateTime(now.year, now.month, now.day - _period.days + 1),
      to: DateTime(now.year, now.month, now.day + 1),
    );
    return Scaffold(
      backgroundColor: context.secondaryBackgroundColor,
      body: Column(
        children: [
          ScreenHeader(
            title: context.tr(LocaleKeys.menuReport),
            action: Row(
              spacing: 8,
              children: [
                for (final period in _Period.values)
                  SelectableChip(
                    label: context.tr(period.labelKey),
                    isSelected: period == _period,
                    onTap: () => setState(() => _period = period),
                  ),
              ],
            ),
          ),
          Expanded(
            child: report.orders.isEmpty
                ? EmptyMessage(
                    iconData: Icons.bar_chart,
                    text: context.tr(LocaleKeys.reportEmpty),
                  )
                : _buildReport(report),
          ),
        ],
      ),
    );
  }

  Widget _buildReport(RevenueReport report) {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 720),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          children: [
            SurfaceCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 8,
                children: [
                  Text(
                    report.revenue.toVnd(),
                    style: AppTheme.title32.copyWith(
                      color: AppColors.blueberry100,
                    ),
                  ),
                  Text(
                    '${context.tr(LocaleKeys.orderCount)}: '
                    '${report.orders.length}',
                    style: AppTheme.body14.copyWith(
                      color: context.secondaryTextColor,
                    ),
                  ),
                  TotalRow(
                    label: context.tr(LocaleKeys.averageOrder),
                    amount: report.averageOrder,
                  ),
                  TotalRow(
                    label: context.tr(LocaleKeys.paymentCash),
                    amount: report.cashRevenue,
                  ),
                  TotalRow(
                    label: context.tr(LocaleKeys.paymentTransfer),
                    amount: report.transferRevenue,
                  ),
                ],
              ),
            ),
            _buildSectionTitle(LocaleKeys.topProducts),
            SurfaceCard(
              child: Column(
                spacing: 8,
                children: [
                  for (final sales in report.topProducts.take(_topProductCount))
                    TotalRow(
                      label: '${sales.quantity} × ${sales.name}',
                      amount: sales.revenue,
                    ),
                ],
              ),
            ),
            _buildSectionTitle(LocaleKeys.recentOrders),
            for (final order in report.orders)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: SurfaceCard(
                  onTap: () => showDialog<void>(
                    context: context,
                    builder: (_) => ReceiptDialog(order: order),
                  ),
                  child: TotalRow(
                    label: '${order.paidAt!.toHHmm()} • '
                        '${context.orderLabel(order)}',
                    amount: order.total,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String labelKey) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 16),
        child: Text(
          context.tr(labelKey),
          style: AppTheme.title18.copyWith(color: context.primaryTextColor),
        ),
      );
}
