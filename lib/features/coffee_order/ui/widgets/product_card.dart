import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../../../../extensions/build_context_extension.dart';
import '../../../../extensions/currency_extension.dart';
import '../../../../generated/locale_keys.g.dart';
import '../../../../theme/app_theme.dart';
import '../../model/product.dart';
import 'product_image.dart';
import 'rubber_stamp.dart';
import 'surface_card.dart';

class ProductCard extends StatelessWidget {
  const ProductCard({super.key, required this.product, required this.onTap});

  final Product product;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return SurfaceCard(
      padding: EdgeInsets.zero,
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Stack(
              alignment: Alignment.center,
              fit: StackFit.expand,
              children: [
                Opacity(
                  opacity: product.isAvailable ? 1 : 0.4,
                  child: ProductImage(
                    product: product,
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(8),
                    ),
                  ),
                ),
                if (!product.isAvailable)
                  Center(
                    child: RubberStamp(
                      text: context.tr(LocaleKeys.soldOut),
                      color: context.alertTextColor,
                      backgroundColor: context.secondaryWidgetColor,
                    ),
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  product.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTheme.subtitle14.copyWith(
                    color: context.primaryTextColor,
                  ),
                ),
                Text(
                  product.price.toVnd(),
                  style: AppTheme.price20.copyWith(
                    color: context.accentTextColor,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
