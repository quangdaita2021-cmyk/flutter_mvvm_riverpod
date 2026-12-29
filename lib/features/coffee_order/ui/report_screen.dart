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
import 'view_model/revenue_report_provider.dart';
import 'view_model/session_view_model.dart';
import 'widgets/empty_message.dart';
import 'widgets/order_label.dart';
import 'widgets/phin_glass.dart';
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
  bool _isAllShops = true;

  @override
  Widget build(BuildContext context) {
    final canCompareShops =
        (ref.watch(sessionViewModelProvider).value?.shops ?? [])
                .where((shop) => shop.isOwner)
                .length >
            1;
    final report = ref.watch(
      revenueReportProvider(
        days: _period.days,
        isAllShops: canCompareShops && _isAllShops,
      ),
    );
    return Scaffold(
      backgroundColor: context.secondaryBackgroundColor,
      body: Column(
        children: [
          ScreenHeader(
            title: context.tr(LocaleKeys.menuReport),
            bottom: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final period in _Period.values)
                    SelectableChip(
                      label: context.tr(period.labelKey),
                      isOnWall: true,
                      isSelected: period == _period,
                      onTap: () => setState(() => _period = period),
                    ),
                  if (canCompareShops) ...[
                    const SizedBox(width: 8),
                    ..._buildShopChips(),
                  ],
                ],
              ),
            ),
          ),
          Expanded(
            child: report.when(
              skipLoadingOnReload: true,
              data: (report) => report.orderCount == 0
                  ? EmptyMessage(
                      text: context.tr(LocaleKeys.reportEmpty),
                    )
                  : _buildReport(report),
              loading: () => const PhinLoading(),
              error: (_, __) => EmptyMessage(
                text: context.tr(LocaleKeys.connectionFailed),
              ),
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _buildShopChips() => [
        SelectableChip(
          label: context.tr(LocaleKeys.allShops),
          isOnWall: true,
          isSelected: _isAllShops,
          onTap: () => setState(() => _isAllShops = true),
        ),
        SelectableChip(
          label: ref.watch(currentShopProvider)?.name ?? '',
          isOnWall: true,
          isSelected: !_isAllShops,
          onTap: () => setState(() => _isAllShops = false),
        ),
      ];

  Widget _buildReport(RevenueReport report) {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 720),
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _RevenueCard(report: report),
            if (report.shops.isNotEmpty) ...[
              _buildSectionTitle(LocaleKeys.revenueByShop),
              _ShopGlasses(shops: report.shops),
            ],
            _buildSectionTitle(LocaleKeys.topProducts),
            SurfaceCard(
              child: Column(
                spacing: 16,
                children: [
                  for (final sales in report.topProducts.take(_topProductCount))
                    _ProductBar(
                      sales: sales,
                      share: sales.quantity / report.topProducts.first.quantity,
                    ),
                ],
              ),
            ),
            _buildSectionTitle(LocaleKeys.recentOrders),
            for (final order in report.recentOrders)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: SurfaceCard(
                  onTap: () => showDialog<void>(
                    context: context,
                    builder: (_) => ReceiptDialog(order: order),
                  ),
                  child: TotalRow(
                    label: [
                      order.paidAt!.toHHmm(),
                      if (order.shopName != null) order.shopName,
                      context.orderLabel(order),
                    ].join(' • '),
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
          style: AppTheme.title24.copyWith(color: context.primaryTextColor),
        ),
      );
}

/// The takings, and how much of them came in cash.
class _RevenueCard extends StatelessWidget {
  const _RevenueCard({required this.report});

  final RevenueReport report;

  @override
  Widget build(BuildContext context) {
    final share = report.revenue == 0 ? 0 : report.cashRevenue / report.revenue;
    return SurfaceCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 16,
        children: [
          FittedBox(
            child: Text(
              report.revenue.toVnd(),
              style: AppTheme.display48.copyWith(
                color: context.accentTextColor,
              ),
            ),
          ),
          Text(
            '${context.tr(LocaleKeys.orderCount)}: ${report.orderCount}  •  '
            '${context.tr(LocaleKeys.averageOrder)}: '
            '${report.averageOrder.toVnd()}',
            style: AppTheme.label14.copyWith(color: context.secondaryTextColor),
          ),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: SizedBox(
              height: 16,
              child: Row(
                spacing: 2,
                children: [
                  if (share > 0)
                    Expanded(
                      flex: (share * 1000).ceil(),
                      child: const ColoredBox(
                        color: AppColors.turmeric100,
                        child: SizedBox.expand(),
                      ),
                    ),
                  if (share < 1)
                    Expanded(
                      flex: ((1 - share) * 1000).ceil(),
                      child: const ColoredBox(
                        color: AppColors.jade80,
                        child: SizedBox.expand(),
                      ),
                    ),
                ],
              ),
            ),
          ),
          Row(
            spacing: 16,
            children: [
              Expanded(
                child: _MethodAmount(
                  color: AppColors.turmeric100,
                  labelKey: LocaleKeys.paymentCash,
                  amount: report.cashRevenue,
                ),
              ),
              Expanded(
                child: _MethodAmount(
                  color: AppColors.jade80,
                  labelKey: LocaleKeys.paymentTransfer,
                  amount: report.transferRevenue,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MethodAmount extends StatelessWidget {
  const _MethodAmount({
    required this.color,
    required this.labelKey,
    required this.amount,
  });

  final Color color;
  final String labelKey;
  final int amount;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 8,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 4),
          child: ColoredBox(
            color: color,
            child: const SizedBox.square(dimension: 8),
          ),
        ),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                context.tr(labelKey),
                style: AppTheme.body12.copyWith(
                  color: context.secondaryTextColor,
                ),
              ),
              Text(
                amount.toVnd(),
                style: AppTheme.price20.copyWith(
                  color: context.primaryTextColor,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// One glass per shop, the best seller's the fullest.
class _ShopGlasses extends StatelessWidget {
  const _ShopGlasses({required this.shops});

  /// Best first.
  final List<ShopSales> shops;

  @override
  Widget build(BuildContext context) {
    final best = shops.first.revenue;
    return SurfaceCard(
      child: SizedBox(
        width: double.infinity,
        child: Wrap(
          spacing: 8,
          runSpacing: 16,
          alignment: WrapAlignment.spaceEvenly,
          children: [
            for (final shop in shops)
              SizedBox(
                width: 128,
                child: Column(
                  children: [
                    PhinGlass(
                      level: best == 0 ? 0 : shop.revenue / best,
                      hasPhin: false,
                      height: 72,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      shop.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTheme.label14.copyWith(
                        color: context.secondaryTextColor,
                      ),
                    ),
                    Text(
                      shop.revenue.toVnd(),
                      style: AppTheme.price20.copyWith(
                        color: context.primaryTextColor,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _ProductBar extends StatelessWidget {
  const _ProductBar({required this.sales, required this.share});

  final ProductSales sales;

  /// Of what the best seller sold.
  final double share;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 8,
      children: [
        TotalRow(
          label: '${sales.quantity} × ${sales.name}',
          amount: sales.revenue,
        ),
        FractionallySizedBox(
          widthFactor: share,
          child: ColoredBox(
            color: context.isDarkMode ? AppColors.brick60 : AppColors.brick100,
            child: const SizedBox(height: 8, width: double.infinity),
          ),
        ),
      ],
    );
  }
}
