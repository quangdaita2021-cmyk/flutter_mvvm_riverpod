import 'package:flutter/material.dart';

import '../../../../theme/app_colors.dart';
import '../../../../theme/app_theme.dart';
import 'bean_tile.dart';

/// The tiled wall on top of every screen of the shop.
class ScreenHeader extends StatelessWidget {
  const ScreenHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.leading,
    this.action,
    this.bottom,
  });

  final String title;
  final String? subtitle;
  final Widget? leading;
  final Widget? action;

  /// Below the title, over the full width.
  final Widget? bottom;

  @override
  Widget build(BuildContext context) {
    final leading = this.leading;
    final subtitle = this.subtitle;
    final action = this.action;
    final bottom = this.bottom;
    return TileWall(
      child: Padding(
        padding: EdgeInsets.only(
          top: MediaQuery.paddingOf(context).top + 16,
          bottom: 16,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 16,
          children: [
            Padding(
              padding: EdgeInsets.only(
                left: leading == null ? 16 : 4,
                right: 8,
              ),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 56),
                child: Row(
                  children: [
                    if (leading != null) leading,
                    Expanded(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTheme.title32.copyWith(
                              color: AppColors.mono0,
                            ),
                          ),
                          if (subtitle != null)
                            Text(
                              subtitle,
                              style: AppTheme.label14.copyWith(
                                color: AppColors.jade20,
                              ),
                            ),
                        ],
                      ),
                    ),
                    if (action != null) action,
                  ],
                ),
              ),
            ),
            if (bottom != null) bottom,
          ],
        ),
      ),
    );
  }
}

/// A quiet button on the tiled wall.
class HeaderIconButton extends StatelessWidget {
  const HeaderIconButton({
    super.key,
    required this.iconData,
    required this.tooltip,
    required this.onPressed,
  });

  final IconData iconData;
  final String tooltip;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => IconButton(
        tooltip: tooltip,
        color: AppColors.mono0,
        onPressed: onPressed,
        icon: Icon(iconData),
      );
}

/// Ends an editing mode.
class HeaderTextButton extends StatelessWidget {
  const HeaderTextButton({
    super.key,
    required this.label,
    required this.onPressed,
  });

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => TextButton(
        style: TextButton.styleFrom(foregroundColor: AppColors.mono0),
        onPressed: onPressed,
        child: Text(label, style: AppTheme.title14),
      );
}
