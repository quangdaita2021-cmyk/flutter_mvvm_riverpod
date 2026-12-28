import 'package:flutter/material.dart';

import '../../../../extensions/build_context_extension.dart';
import '../../../../extensions/currency_extension.dart';
import '../../../../theme/app_colors.dart';
import '../../../../theme/app_theme.dart';
import '../../model/product.dart';
import 'surface_card.dart';

class ProductCard extends StatelessWidget {
  const ProductCard({super.key, required this.product, required this.onTap});

  final Product product;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SurfaceCard(
      padding: const EdgeInsets.all(8),
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Container(
              width: double.infinity,
              decoration: BoxDecoration(
                color: product.category.color,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(
                product.category.iconData,
                size: 40,
                color: AppColors.mono90,
              ),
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
            product.price.toVnd(),
            style: AppTheme.body14.copyWith(color: context.secondaryTextColor),
          ),
        ],
      ),
    );
  }
}
