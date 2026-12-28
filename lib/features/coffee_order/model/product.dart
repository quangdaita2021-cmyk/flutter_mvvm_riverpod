import 'package:flutter/material.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

import '../../../generated/locale_keys.g.dart';
import '../../../theme/app_colors.dart';

part 'product.freezed.dart';
part 'product.g.dart';

enum ProductCategory {
  coffee(LocaleKeys.categoryCoffee, Icons.coffee, AppColors.cempedak20),
  tea(
    LocaleKeys.categoryTea,
    Icons.emoji_food_beverage,
    AppColors.watermelon20,
  ),
  blended(LocaleKeys.categoryBlended, Icons.local_drink, AppColors.rambutan20),
  cake(LocaleKeys.categoryCake, Icons.cake, AppColors.blueberry20);

  const ProductCategory(this.labelKey, this.iconData, this.color);

  final String labelKey;
  final IconData iconData;
  final Color color;

  /// Cakes are sold as they are: no size, sugar, ice or topping.
  bool get isDrink => this != cake;
}

@freezed
abstract class Product with _$Product {
  const factory Product({
    required String id,
    required String name,
    required ProductCategory category,
    required int price,

    /// An asset path, or a data URI for a picture the shop added.
    String? image,

    /// False when sold out: shown, but cannot be ordered.
    @Default(true) bool isAvailable,
  }) = _Product;

  factory Product.fromJson(Map<String, dynamic> json) =>
      _$ProductFromJson(json);
}

@freezed
abstract class Topping with _$Topping {
  const factory Topping({
    required String id,
    required String name,
    required int price,
  }) = _Topping;

  factory Topping.fromJson(Map<String, dynamic> json) =>
      _$ToppingFromJson(json);
}
