import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:uuid/uuid.dart';

import '../../../../extensions/build_context_extension.dart';
import '../../../../generated/locale_keys.g.dart';
import '../../../../theme/app_colors.dart';
import '../../../../theme/app_theme.dart';
import '../../../common/ui/widgets/primary_button.dart';
import '../../../common/ui/widgets/secondary_button.dart';
import '../../model/product.dart';
import 'selectable_chip.dart';

typedef ProductEdit = ({Product product, bool isRemoved});

/// Edits [product], or a new one when null. Pops with the [ProductEdit], or
/// null when dismissed.
class ProductEditSheet extends StatefulWidget {
  const ProductEditSheet({super.key, this.product});

  final Product? product;

  @override
  State<ProductEditSheet> createState() => _ProductEditSheetState();
}

class _ProductEditSheetState extends State<ProductEditSheet> {
  late final _nameController =
      TextEditingController(text: widget.product?.name);
  late final _priceController =
      TextEditingController(text: widget.product?.price.toString());
  late ProductCategory _category =
      widget.product?.category ?? ProductCategory.coffee;
  late bool _isAvailable = widget.product?.isAvailable ?? true;

  String get _name => _nameController.text.trim();

  int get _price => int.tryParse(_priceController.text) ?? 0;

  @override
  void dispose() {
    _nameController.dispose();
    _priceController.dispose();
    super.dispose();
  }

  void _save() {
    final product = widget.product ??
        Product(
          id: const Uuid().v4(),
          name: _name,
          category: _category,
          price: _price,
        );
    Navigator.pop<ProductEdit>(
      context,
      (
        product: product.copyWith(
          name: _name,
          category: _category,
          price: _price,
          isAvailable: _isAvailable,
        ),
        isRemoved: false,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final product = widget.product;
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        16,
        24,
        16,
        MediaQuery.viewInsetsOf(context).bottom +
            MediaQuery.paddingOf(context).bottom +
            16,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 16,
        children: [
          Text(
            context.tr(
              product == null ? LocaleKeys.addProduct : LocaleKeys.editProduct,
            ),
            style: AppTheme.title20.copyWith(color: context.primaryTextColor),
          ),
          _buildField(_nameController, LocaleKeys.productName),
          _buildField(
            _priceController,
            LocaleKeys.productPrice,
            keyboardType: TextInputType.number,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(9),
            ],
          ),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final category in ProductCategory.values)
                SelectableChip(
                  label: context.tr(category.labelKey),
                  isSelected: category == _category,
                  onTap: () => setState(() => _category = category),
                ),
            ],
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            activeTrackColor: AppColors.blueberry100,
            title: Text(
              context.tr(LocaleKeys.productAvailable),
              style: AppTheme.title14.copyWith(color: context.primaryTextColor),
            ),
            value: _isAvailable,
            onChanged: (value) => setState(() => _isAvailable = value),
          ),
          Row(
            spacing: 8,
            children: [
              if (product != null)
                Expanded(
                  child: SecondaryButton(
                    text: context.tr(LocaleKeys.removeProduct),
                    textColor: AppColors.rambutan100,
                    onPressed: () => Navigator.pop<ProductEdit>(
                      context,
                      (product: product, isRemoved: true),
                    ),
                  ),
                ),
              Expanded(
                child: PrimaryButton(
                  text: context.tr(LocaleKeys.saveProduct),
                  isEnable: _name.isNotEmpty && _price > 0,
                  onPressed: _save,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildField(
    TextEditingController controller,
    String labelKey, {
    TextInputType? keyboardType,
    List<TextInputFormatter>? inputFormatters,
  }) =>
      TextField(
        controller: controller,
        keyboardType: keyboardType,
        inputFormatters: inputFormatters,
        style: AppTheme.body14.copyWith(color: context.primaryTextColor),
        onChanged: (_) => setState(() {}),
        decoration: InputDecoration(
          labelText: context.tr(labelKey),
          labelStyle: AppTheme.body14,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
        ),
      );
}
