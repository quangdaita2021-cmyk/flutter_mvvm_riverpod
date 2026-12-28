import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../extensions/build_context_extension.dart';
import '../../../../generated/locale_keys.g.dart';
import '../../../../theme/app_theme.dart';
import '../view_model/session_view_model.dart';

/// Switches between the person's shops and signs out.
class AccountButton extends ConsumerWidget {
  const AccountButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(sessionViewModelProvider).value;
    final viewModel = ref.read(sessionViewModelProvider.notifier);
    if (session == null) return const SizedBox.shrink();
    return PopupMenuButton<VoidCallback>(
      tooltip: context.tr(LocaleKeys.account),
      icon: Icon(Icons.storefront, color: context.primaryTextColor),
      onSelected: (action) => action(),
      itemBuilder: (_) => [
        for (final shop in session.shops)
          CheckedPopupMenuItem(
            checked: shop.id == session.shop?.id,
            value: () => viewModel.selectShop(shop),
            child: Text(shop.name, style: AppTheme.title14),
          ),
        const PopupMenuDivider(),
        PopupMenuItem(
          value: viewModel.signOut,
          child: Text(context.tr(LocaleKeys.logOut), style: AppTheme.title14),
        ),
      ],
    );
  }
}
