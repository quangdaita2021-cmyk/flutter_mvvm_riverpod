import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';

import '../../../../extensions/build_context_extension.dart';
import '../../../../extensions/currency_extension.dart';
import '../../../../generated/locale_keys.g.dart';
import '../../../../theme/app_theme.dart';
import '../../../common/ui/widgets/material_ink_well.dart';
import '../../../common/ui/widgets/primary_button.dart';
import '../../model/drink_options.dart';
import '../../model/order_line.dart';
import '../../model/product.dart';
import 'phin_glass.dart';
import 'product_image.dart';
import 'quantity_stepper.dart';
import 'selectable_chip.dart';

/// Pops with the [OrderLine] to add, or null when dismissed.
class ProductOptionsSheet extends StatefulWidget {
  const ProductOptionsSheet({
    super.key,
    required this.product,
    required this.toppings,
  });

  final Product product;
  final List<Topping> toppings;

  @override
  State<ProductOptionsSheet> createState() => _ProductOptionsSheetState();
}

class _ProductOptionsSheetState extends State<ProductOptionsSheet> {
  final _noteController = TextEditingController();
  late OrderLine _line = OrderLine(
    id: const Uuid().v4(),
    product: widget.product,
    options: widget.product.category.isDrink ? const DrinkOptions() : null,
  );

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  void _setOptions(DrinkOptions options) =>
      setState(() => _line = _line.copyWith(options: options));

  @override
  Widget build(BuildContext context) {
    final options = _line.options;
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 16,
                children: [
                  Row(
                    spacing: 16,
                    children: [
                      SizedBox(
                        width: 128,
                        height: 96,
                        child: ProductImage(product: widget.product),
                      ),
                      Expanded(
                        child: Text(
                          widget.product.name,
                          style: AppTheme.title24.copyWith(
                            color: context.primaryTextColor,
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (options != null) ..._buildOptions(options),
                  TextField(
                    controller: _noteController,
                    style: AppTheme.body14.copyWith(
                      color: context.primaryTextColor,
                    ),
                    decoration: InputDecoration(
                      labelText: context.tr(LocaleKeys.note),
                      labelStyle: AppTheme.body14,
                      hintText: context.tr(LocaleKeys.noteHint),
                      hintStyle: AppTheme.body14,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                QuantityStepper(
                  quantity: _line.quantity,
                  min: 1,
                  onChanged: (quantity) => setState(
                    () => _line = _line.copyWith(quantity: quantity),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: PrimaryButton(
                    text: context.tr(
                      LocaleKeys.addToCart,
                      args: [_line.total.toVnd()],
                    ),
                    onPressed: () => Navigator.pop(
                      context,
                      _line.copyWith(note: _noteController.text.trim()),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _buildOptions(DrinkOptions options) => [
        _OptionGroup(
          title: context.tr(LocaleKeys.size),
          children: [
            for (final size in DrinkSize.values)
              _SizeButton(
                size: size,
                isSelected: options.size == size,
                onTap: () => _setOptions(options.copyWith(size: size)),
              ),
          ],
        ),
        _OptionGroup(
          title: context.tr(LocaleKeys.sugar),
          children: [
            for (final sugar in SugarLevel.values)
              SelectableChip(
                label: context.tr(sugar.labelKey),
                isSelected: options.sugar == sugar,
                onTap: () => _setOptions(options.copyWith(sugar: sugar)),
              ),
          ],
        ),
        _OptionGroup(
          title: context.tr(LocaleKeys.ice),
          children: [
            for (final ice in IceLevel.values)
              SelectableChip(
                label: context.tr(ice.labelKey),
                isSelected: options.ice == ice,
                onTap: () => _setOptions(options.copyWith(ice: ice)),
              ),
          ],
        ),
        _OptionGroup(
          title: context.tr(LocaleKeys.topping),
          children: [
            for (final topping in widget.toppings)
              SelectableChip(
                label: _withPrice(topping.name, topping.price),
                isSelected: options.toppings.contains(topping),
                onTap: () => _toggleTopping(options, topping),
              ),
          ],
        ),
      ];

  /// Keeps the toppings in menu order, so that the same drink always compares
  /// equal whatever order its toppings were tapped in.
  void _toggleTopping(DrinkOptions options, Topping tapped) => _setOptions(
        options.copyWith(
          toppings: widget.toppings
              .where(
                (it) => options.toppings.contains(it) != (it == tapped),
              )
              .toList(),
        ),
      );

  String _withPrice(String label, int price) =>
      price == 0 ? label : '$label +${price.toVnd()}';
}

class _OptionGroup extends StatelessWidget {
  const _OptionGroup({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: AppTheme.subtitle14.copyWith(
            color: context.secondaryTextColor,
          ),
        ),
        const SizedBox(height: 8),
        Wrap(spacing: 8, runSpacing: 8, children: children),
      ],
    );
  }
}

/// A glass as big as the size it stands for.
class _SizeButton extends StatelessWidget {
  const _SizeButton({
    required this.size,
    required this.isSelected,
    required this.onTap,
  });

  final DrinkSize size;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = isSelected ? context.accentTextColor : context.dividerColor;
    return Semantics(
      selected: isSelected,
      child: Ink(
        width: 96,
        height: 112,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: color, width: isSelected ? 2 : 1),
        ),
        child: MaterialInkWell(
          radius: 8,
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(8),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                PhinGlass(
                  level: isSelected ? 0.85 : 0,
                  hasPhin: false,
                  height: 32 + size.index * 8,
                ),
                Text(
                  size.label,
                  style: AppTheme.title20.copyWith(
                    color: context.primaryTextColor,
                  ),
                ),
                Text(
                  size.extraPrice == 0 ? '' : '+${size.extraPrice.toVnd()}',
                  style: AppTheme.body12.copyWith(
                    color: context.secondaryTextColor,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
