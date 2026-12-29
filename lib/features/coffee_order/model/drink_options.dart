import 'package:freezed_annotation/freezed_annotation.dart';

import '../../../generated/locale_keys.g.dart';
import 'product.dart';

part 'drink_options.freezed.dart';
part 'drink_options.g.dart';

enum DrinkSize {
  small('S', 0),
  medium('M', 5000),
  large('L', 10000);

  const DrinkSize(this.label, this.extraPrice);

  final String label;
  final int extraPrice;
}

enum SugarLevel {
  none(LocaleKeys.sugarNone),
  less(LocaleKeys.sugarLess),
  normal(LocaleKeys.sugarNormal);

  const SugarLevel(this.labelKey);

  final String labelKey;
}

enum IceLevel {
  none(LocaleKeys.iceNone),
  less(LocaleKeys.iceLess),
  normal(LocaleKeys.iceNormal);

  const IceLevel(this.labelKey);

  final String labelKey;
}

@freezed
abstract class DrinkOptions with _$DrinkOptions {
  const DrinkOptions._();

  const factory DrinkOptions({
    @Default(DrinkSize.small) DrinkSize size,
    @Default(SugarLevel.normal) SugarLevel sugar,
    @Default(IceLevel.normal) IceLevel ice,
    @Default([]) List<Topping> toppings,
  }) = _DrinkOptions;

  factory DrinkOptions.fromJson(Map<String, dynamic> json) =>
      _$DrinkOptionsFromJson(json);

  int get extraPrice => toppings.fold(
        size.extraPrice,
        (total, topping) => total + topping.price,
      );
}
