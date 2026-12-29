import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../../../../generated/locale_keys.g.dart';
import '../../model/product.dart';
import 'product_card.dart';
import 'selectable_chip.dart';

/// The menu under the screen's [header], filtered by category.
class ProductGrid extends StatefulWidget {
  const ProductGrid({
    super.key,
    required this.header,
    required this.products,
    required this.onTap,
    this.canTapSoldOut = false,
  });

  /// Builds the header around the categories.
  final Widget Function(Widget categories) header;
  final List<Product> products;
  final ValueChanged<Product> onTap;
  final bool canTapSoldOut;

  @override
  State<ProductGrid> createState() => _ProductGridState();
}

class _ProductGridState extends State<ProductGrid> {
  ProductCategory? _category;

  @override
  Widget build(BuildContext context) {
    final products = widget.products
        .where((it) => _category == null || it.category == _category)
        .toList();
    return Column(
      children: [
        widget.header(
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              spacing: 8,
              children: [
                for (final category in [null, ...ProductCategory.values])
                  SelectableChip(
                    label: context.tr(
                      category?.labelKey ?? LocaleKeys.categoryAll,
                    ),
                    isOnWall: true,
                    isSelected: category == _category,
                    onTap: () => setState(() => _category = category),
                  ),
              ],
            ),
          ),
        ),
        Expanded(
          child: GridView.builder(
            padding: const EdgeInsets.all(16),
            gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
              maxCrossAxisExtent: 200,
              mainAxisExtent: 200,
              mainAxisSpacing: 8,
              crossAxisSpacing: 8,
            ),
            itemCount: products.length,
            itemBuilder: (context, index) {
              final product = products[index];
              return ProductCard(
                product: product,
                onTap: product.isAvailable || widget.canTapSoldOut
                    ? () => widget.onTap(product)
                    : null,
              );
            },
          ),
        ),
      ],
    );
  }
}
