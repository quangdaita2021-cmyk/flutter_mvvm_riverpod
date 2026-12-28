import 'package:collection/collection.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../extensions/build_context_extension.dart';
import '../../../extensions/date_time_extension.dart';
import '../../../generated/locale_keys.g.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_theme.dart';
import '../../common/ui/widgets/material_ink_well.dart';
import '../../common/ui/widgets/primary_button.dart';
import '../model/coffee_order.dart';
import '../model/order_line.dart';
import 'view_model/coffee_order_view_model.dart';
import 'widgets/empty_message.dart';
import 'widgets/order_label.dart';
import 'widgets/screen_header.dart';
import 'widgets/surface_card.dart';

/// What the bar has to make, oldest order first.
class BarScreen extends ConsumerWidget {
  const BarScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final queue = ref.watch(coffeeOrderViewModelProvider).value?.barQueue ?? [];
    final viewModel = ref.read(coffeeOrderViewModelProvider.notifier);
    return Scaffold(
      backgroundColor: context.secondaryBackgroundColor,
      body: Column(
        children: [
          ScreenHeader(
            title: context.tr(LocaleKeys.menuBar),
            subtitle: context.tr(
              LocaleKeys.barQueue,
              args: ['${queue.length}'],
            ),
          ),
          Expanded(
            child: queue.isEmpty
                ? EmptyMessage(
                    iconData: Icons.done_all,
                    text: context.tr(LocaleKeys.barEmpty),
                  )
                : SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final order in queue)
                          ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 360),
                            child: _BarTicket(
                              order: order,
                              onLineDone: (line) => viewModel
                                  .completeLines(order.id, lineId: line.id),
                              onAllDone: () =>
                                  viewModel.completeLines(order.id),
                            ),
                          ),
                      ],
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

class _BarTicket extends StatelessWidget {
  const _BarTicket({
    required this.order,
    required this.onLineDone,
    required this.onAllDone,
  });

  final CoffeeOrder order;
  final ValueChanged<OrderLine> onLineDone;
  final VoidCallback onAllDone;

  @override
  Widget build(BuildContext context) {
    final lines = order.preparingLines;
    return SurfaceCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  context.orderLabel(order),
                  style: AppTheme.title18.copyWith(
                    color: context.primaryTextColor,
                  ),
                ),
              ),
              Text(
                lines.map((line) => line.sentAt!).min.toHHmm(),
                style: AppTheme.title14.copyWith(
                  color: context.secondaryTextColor,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          for (final line in lines)
            _BarLine(line: line, onDone: () => onLineDone(line)),
          const SizedBox(height: 8),
          PrimaryButton(
            text: context.tr(LocaleKeys.completeAll),
            backgroundColor: AppColors.watermelon100,
            onPressed: onAllDone,
          ),
        ],
      ),
    );
  }
}

class _BarLine extends StatelessWidget {
  const _BarLine({required this.line, required this.onDone});

  final OrderLine line;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    final options = line.options;
    return MaterialInkWell(
      radius: 8,
      onTap: onDone,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${line.quantity} × ${line.product.name}',
                    style: AppTheme.title16.copyWith(
                      color: context.primaryTextColor,
                    ),
                  ),
                  if (options != null)
                    Text(
                      context.optionsLabel(options),
                      style: AppTheme.body14.copyWith(
                        color: context.secondaryTextColor,
                      ),
                    ),
                  if (line.note.isNotEmpty)
                    Text(
                      line.note,
                      style: AppTheme.title14.copyWith(
                        color: AppColors.rambutan100,
                      ),
                    ),
                ],
              ),
            ),
            Icon(
              Icons.check_circle_outline,
              color: AppColors.watermelon100,
              semanticLabel: context.tr(LocaleKeys.lineDone),
            ),
          ],
        ),
      ),
    );
  }
}
