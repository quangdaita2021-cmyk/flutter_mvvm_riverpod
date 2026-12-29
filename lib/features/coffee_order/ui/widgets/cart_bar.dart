import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../../../../extensions/build_context_extension.dart';
import '../../../../extensions/currency_extension.dart';
import '../../../../generated/locale_keys.g.dart';
import '../../../../theme/app_colors.dart';
import '../../../../theme/app_theme.dart';
import 'cafe_icon.dart';
import 'surface_card.dart';

/// Sums up the open order and leads to it.
class CartBar extends StatelessWidget {
  const CartBar({
    super.key,
    required this.itemCount,
    required this.total,
    required this.onTap,
    this.place,
    this.onClose,
  });

  final int itemCount;
  final int total;
  final VoidCallback onTap;

  /// Whose order it is, when the screen does not show that already.
  final String? place;
  final VoidCallback? onClose;

  @override
  Widget build(BuildContext context) {
    final place = this.place;
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          spacing: 8,
          children: [
            Expanded(
              child: SurfaceCard(
                color: AppColors.brick100,
                onTap: onTap,
                child: Row(
                  spacing: 16,
                  children: [
                    const CafeIcon(
                      CafeSymbol.glass,
                      color: AppColors.mono0,
                      isFilled: true,
                      size: 32,
                    ),
                    Expanded(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            [
                              if (place != null) place,
                              context.tr(
                                LocaleKeys.itemCount,
                                args: ['$itemCount'],
                              ),
                            ].join(' • '),
                            style: AppTheme.label12.copyWith(
                              color: AppColors.mono0,
                            ),
                          ),
                          Text(
                            total.toVnd(),
                            style: AppTheme.title24.copyWith(
                              color: AppColors.mono0,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      context.tr(LocaleKeys.viewCart),
                      style: AppTheme.title14.copyWith(color: AppColors.mono0),
                    ),
                  ],
                ),
              ),
            ),
            if (onClose != null)
              IconButton.filled(
                style: IconButton.styleFrom(
                  backgroundColor: context.secondaryWidgetColor,
                  foregroundColor: context.primaryTextColor,
                ),
                tooltip: context.tr(LocaleKeys.otherPlace),
                onPressed: onClose,
                icon: const Icon(Icons.close),
              ),
          ],
        ),
      ),
    );
  }
}
