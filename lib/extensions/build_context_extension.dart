import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../features/common/ui/widgets/custom_snack_bar.dart';
import '../theme/app_colors.dart';

extension ThemeModeExtension on BuildContext {
  bool get isDarkMode => Theme.of(this).brightness == Brightness.dark;

  Color get primaryBackgroundColor =>
      isDarkMode ? AppColors.roast90 : AppColors.mono0;

  Color get secondaryBackgroundColor =>
      isDarkMode ? AppColors.roast100 : AppColors.porcelain;

  Color get secondaryWidgetColor =>
      isDarkMode ? AppColors.roast90 : AppColors.mono0;

  Color get primaryTextColor =>
      isDarkMode ? AppColors.porcelain : AppColors.roast100;

  Color get secondaryTextColor =>
      isDarkMode ? AppColors.roast60 : AppColors.roast70;

  Color get dividerColor => isDarkMode ? AppColors.roast80 : AppColors.jade20;

  /// Text and icons in the shop's green, readable on any background here.
  Color get accentTextColor =>
      isDarkMode ? AppColors.turmeric100 : AppColors.jade100;

  /// Warnings, sold out, removing.
  Color get alertTextColor =>
      isDarkMode ? AppColors.brick60 : AppColors.brick100;

  ThemeData get lightTheme => _buildTheme(
        ColorScheme.fromSeed(
          seedColor: AppColors.jade100,
          primary: AppColors.jade100,
          error: AppColors.brick100,
          surface: AppColors.mono0,
          surfaceContainer: AppColors.mono0,
          surfaceContainerLow: AppColors.mono0,
          onSurface: AppColors.roast100,
        ),
      );

  ThemeData get darkTheme => _buildTheme(
        ColorScheme.fromSeed(
          seedColor: AppColors.jade100,
          brightness: Brightness.dark,
          primary: AppColors.turmeric100,
          error: AppColors.brick60,
          surface: AppColors.roast90,
          surfaceContainer: AppColors.roast90,
          surfaceContainerLow: AppColors.roast90,
          onSurface: AppColors.porcelain,
        ),
      );

  ThemeData _buildTheme(ColorScheme colorScheme) => ThemeData(
        colorScheme: colorScheme,
        scaffoldBackgroundColor: colorScheme.surface,
        bottomSheetTheme: const BottomSheetThemeData(
          clipBehavior: Clip.antiAlias,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
          ),
        ),
      );

  void showSuccessSnackBar(String text, {SnackBarAction? action}) {
    ScaffoldMessenger.of(this).showSnackBar(
      CustomSnackBar.success(text: text, action: action),
    );
  }

  void showInfoSnackBar(String text, {SnackBarAction? action}) {
    ScaffoldMessenger.of(this).showSnackBar(
      CustomSnackBar.info(text: text, action: action),
    );
  }

  void showWarningSnackBar(String text, {SnackBarAction? action}) {
    ScaffoldMessenger.of(this).showSnackBar(
      CustomSnackBar.warning(text: text, action: action),
    );
  }

  void showErrorSnackBar(String text, {SnackBarAction? action}) {
    ScaffoldMessenger.of(this).showSnackBar(
      CustomSnackBar.error(text: text, action: action),
    );
  }

  void hideKeyboard() {
    FocusScope.of(this).unfocus();
  }

  void tryLaunchUrl(String url) async {
    try {
      await launchUrl(Uri.parse(url));
    } catch (e) {
      if (mounted) {
        showErrorSnackBar('Can not open url: $url');
      }
    }
  }
}
