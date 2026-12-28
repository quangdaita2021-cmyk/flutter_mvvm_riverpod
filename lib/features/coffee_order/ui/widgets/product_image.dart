import 'package:flutter/material.dart';

import '../../../../theme/app_colors.dart';
import '../../model/product.dart';

/// The product's picture, or its category icon when it has none.
class ProductImage extends StatelessWidget {
  const ProductImage({super.key, required this.product});

  final Product product;

  @override
  Widget build(BuildContext context) {
    final image = product.image;
    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: ColoredBox(
        color: product.category.color,
        child: SizedBox.expand(
          child: image == null
              ? _CategoryIcon(category: product.category)
              : Image.asset(
                  image,
                  fit: BoxFit.cover,
                  excludeFromSemantics: true,
                  errorBuilder: (context, error, stackTrace) =>
                      _CategoryIcon(category: product.category),
                ),
        ),
      ),
    );
  }
}

class _CategoryIcon extends StatelessWidget {
  const _CategoryIcon({required this.category});

  final ProductCategory category;

  @override
  Widget build(BuildContext context) {
    return Icon(category.iconData, size: 40, color: AppColors.mono90);
  }
}
