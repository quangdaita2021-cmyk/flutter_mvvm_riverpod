import 'dart:ui' show instantiateImageCodec;

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:uuid/uuid.dart';

import '../../../../constants/constants.dart';
import '../../../../extensions/build_context_extension.dart';
import '../../../../generated/locale_keys.g.dart';
import '../../../../theme/app_colors.dart';
import '../../../../theme/app_theme.dart';
import '../../../common/ui/widgets/primary_button.dart';
import '../../../common/ui/widgets/secondary_button.dart';
import '../../model/product.dart';
import 'product_image.dart';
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
  /// Pictures are saved with the menu, so they have to be small.
  static const _maxImageSide = 480.0;
  static const _maxImageBytes = 700 * 1024;

  late final String _id = widget.product?.id ?? const Uuid().v4();
  late String? _image = widget.product?.image;
  bool _isImageFailed = false;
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

  Product get _edited => Product(
        id: _id,
        name: _name,
        category: _category,
        price: _price,
        image: _image,
        isAvailable: _isAvailable,
      );

  void _save() => Navigator.pop<ProductEdit>(
        context,
        (product: _edited, isRemoved: false),
      );

  Future<void> _pickImage() async {
    String? image;
    var isFailed = false;
    try {
      final file = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: _maxImageSide,
        maxHeight: _maxImageSide,
        imageQuality: 80,
      );
      if (file == null) return;
      final bytes = await file.readAsBytes();
      // Fails for a file that is not a picture.
      (await instantiateImageCodec(bytes)).dispose();
      isFailed = bytes.length > _maxImageBytes;
      image = Uri.dataFromBytes(bytes, mimeType: 'image/*').toString();
    } catch (error) {
      debugPrint('${Constants.tag} [ProductEditSheet._pickImage] $error');
      isFailed = true;
    }
    if (!mounted) return;
    setState(() {
      _isImageFailed = isFailed;
      if (!isFailed) _image = image;
    });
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
          _buildImageRow(),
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

  Widget _buildImageRow() => Row(
        spacing: 16,
        children: [
          SizedBox.square(
            dimension: 96,
            child: ProductImage(product: _edited),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextButton.icon(
                  onPressed: _pickImage,
                  icon: const Icon(Icons.add_photo_alternate),
                  label: Text(
                    context.tr(
                      _image == null
                          ? LocaleKeys.addImage
                          : LocaleKeys.changeImage,
                    ),
                    style: AppTheme.title14,
                  ),
                ),
                if (_image != null)
                  TextButton.icon(
                    onPressed: () => setState(() => _image = null),
                    icon: const Icon(Icons.hide_image),
                    label: Text(
                      context.tr(LocaleKeys.removeImage),
                      style: AppTheme.title14,
                    ),
                  ),
                if (_isImageFailed)
                  Text(
                    context.tr(LocaleKeys.imageFailed),
                    style: AppTheme.body12.copyWith(
                      color: AppColors.rambutan100,
                    ),
                  ),
              ],
            ),
          ),
        ],
      );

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
