import 'dart:async';
import 'dart:math';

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
import 'widgets/paper_ticket.dart';
import 'widgets/phin_glass.dart';
import 'widgets/screen_header.dart';

/// What the bar has to make, oldest order first.
class BarScreen extends ConsumerStatefulWidget {
  const BarScreen({super.key});

  @override
  ConsumerState createState() => _BarScreenState();
}

class _BarScreenState extends ConsumerState<BarScreen> {
  /// Keeps the waiting times going.
  late final Timer _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(
      const Duration(seconds: 20),
      (_) => setState(() {}),
    );
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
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
                    text: context.tr(LocaleKeys.barEmpty),
                  )
                : SingleChildScrollView(
                    padding: const EdgeInsets.all(16),
                    child: SizedBox(
                      width: double.infinity,
                      child: Wrap(
                        spacing: 16,
                        runSpacing: 16,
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

  /// After this long the glass is full, and the guests notice.
  static const _longWait = Duration(minutes: 10);

  @override
  Widget build(BuildContext context) {
    final lines = order.preparingLines;
    final sentAt = lines.map((line) => line.sentAt!).min;
    final waited = DateTime.now().difference(sentAt);
    final isLate = waited >= _longWait;
    return PaperTicket(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              spacing: 16,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        context.placeLabel(order.tableNumber, order.tableName),
                        style: AppTheme.title32.copyWith(
                          color: context.primaryTextColor,
                        ),
                      ),
                      Text(
                        '${order.code} • ${sentAt.toHHmm()}',
                        style: AppTheme.label14.copyWith(
                          color: context.secondaryTextColor,
                        ),
                      ),
                    ],
                  ),
                ),
                Text(
                  context.tr(
                    LocaleKeys.waitedMinutes,
                    args: ['${max(0, waited.inMinutes)}'],
                  ),
                  style: AppTheme.price20.copyWith(
                    color: isLate
                        ? context.alertTextColor
                        : context.primaryTextColor,
                  ),
                ),
                PhinGlass(
                  level: waited.inSeconds / _longWait.inSeconds,
                  coffeeColor: isLate ? AppColors.brick100 : null,
                ),
              ],
            ),
          ),
          const DashedLine(),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Column(
              children: [
                for (final line in lines)
                  _BarLine(line: line, onDone: () => onLineDone(line)),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: PrimaryButton(
              text: context.tr(LocaleKeys.completeAll),
              backgroundColor: AppColors.jade100,
              onPressed: onAllDone,
            ),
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
      onTap: onDone,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 8,
          children: [
            SizedBox(
              width: 32,
              child: Text(
                '${line.quantity}',
                style: AppTheme.title24.copyWith(
                  color: context.accentTextColor,
                ),
              ),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    line.product.name,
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
                        color: context.alertTextColor,
                      ),
                    ),
                ],
              ),
            ),
            Icon(
              Icons.check_circle_outline,
              size: 32,
              color: context.accentTextColor,
              semanticLabel: context.tr(LocaleKeys.lineDone),
            ),
          ],
        ),
      ),
    );
  }
}
