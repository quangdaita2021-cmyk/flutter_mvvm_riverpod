import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../../../../extensions/build_context_extension.dart';
import '../../../../extensions/currency_extension.dart';
import '../../../../generated/locale_keys.g.dart';
import '../../../../theme/app_colors.dart';
import '../../../../theme/app_theme.dart';
import '../../model/product.dart';
import 'product_image.dart';
import 'surface_card.dart';

class ProductCard extends StatelessWidget {
  const ProductCard({super.key, required this.product, required this.onTap});

  final Product product;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return SurfaceCard(
      padding: const EdgeInsets.all(8),
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Opacity(
              opacity: product.isAvailable ? 1 : 0.4,
              child: ProductImage(product: product),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            product.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTheme.title14.copyWith(color: context.primaryTextColor),
          ),
          Text(
            product.isAvailable
                ? product.price.toVnd()
                : context.tr(LocaleKeys.soldOut),
            style: AppTheme.body14.copyWith(
              color: product.isAvailable
                  ? context.secondaryTextColor
                  : AppColors.rambutan100,
            ),
          ),
        ],
      ),
    );
  }
}
