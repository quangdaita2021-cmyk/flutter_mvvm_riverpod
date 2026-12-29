import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../generated/locale_keys.g.dart';
import '../../../../theme/app_colors.dart';
import '../../../../theme/app_theme.dart';
import '../view_model/owner_view_model.dart';
import 'pin_sheet.dart';

/// Lets the owner in, and out again.
class OwnerButton extends ConsumerWidget {
  const OwnerButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(ownerViewModelProvider).value;
    if (state == null || !state.isOwner) {
      return TextButton.icon(
        style: TextButton.styleFrom(foregroundColor: AppColors.mono0),
        onPressed: state == null
            ? null
            : () => PinSheet.show(context, isNew: !state.hasPin),
        icon: const Icon(Icons.lock_outline),
        label: Text(context.tr(LocaleKeys.owner), style: AppTheme.title14),
      );
    }
    return PopupMenuButton<VoidCallback>(
      tooltip: context.tr(LocaleKeys.owner),
      icon: const Icon(Icons.lock_open, color: AppColors.mono0),
      onSelected: (action) => action(),
      itemBuilder: (_) => [
        PopupMenuItem(
          value: ref.read(ownerViewModelProvider.notifier).lock,
          child: Text(
            context.tr(LocaleKeys.ownerLock),
            style: AppTheme.title14,
          ),
        ),
        PopupMenuItem(
          value: () => PinSheet.show(context, isNew: true),
          child: Text(
            context.tr(LocaleKeys.pinChange),
            style: AppTheme.title14,
          ),
        ),
      ],
    );
  }
}
