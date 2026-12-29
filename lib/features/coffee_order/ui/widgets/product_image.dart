import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../../../theme/app_colors.dart';
import '../../model/product.dart';

/// The product's picture, or its category icon when it has none.
class ProductImage extends StatelessWidget {
  const ProductImage({
    super.key,
    required this.product,
    this.borderRadius = const BorderRadius.all(Radius.circular(8)),
  });

  final Product product;
  final BorderRadius borderRadius;

  @override
  Widget build(BuildContext context) {
    final image = product.image;
    return ClipRRect(
      borderRadius: borderRadius,
      child: ColoredBox(
        color: product.category.color,
        child: SizedBox.expand(
          child: image == null
              ? _CategoryIcon(category: product.category)
              : _Picture(image: image, category: product.category),
        ),
      ),
    );
  }
}

class _Picture extends StatefulWidget {
  const _Picture({required this.image, required this.category});

  final String image;
  final ProductCategory category;

  @override
  State<_Picture> createState() => _PictureState();
}

class _PictureState extends State<_Picture> {
  late ImageProvider _provider = _createProvider();

  @override
  void didUpdateWidget(_Picture oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Kept between builds, or an added picture would be decoded every time.
    if (oldWidget.image != widget.image) _provider = _createProvider();
  }

  ImageProvider _createProvider() {
    final data = Uri.tryParse(widget.image)?.data;
    return data == null
        ? AssetImage(widget.image)
        : MemoryImage(Uint8List.fromList(data.contentAsBytes()));
  }

  @override
  Widget build(BuildContext context) {
    return Image(
      image: _provider,
      fit: BoxFit.cover,
      excludeFromSemantics: true,
      errorBuilder: (context, error, stackTrace) =>
          _CategoryIcon(category: widget.category),
    );
  }
}

class _CategoryIcon extends StatelessWidget {
  const _CategoryIcon({required this.category});

  final ProductCategory category;

  @override
  Widget build(BuildContext context) {
    return Icon(category.iconData, size: 40, color: AppColors.roast90);
  }
}
