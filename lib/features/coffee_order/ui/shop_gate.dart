import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../extensions/build_context_extension.dart';
import '../../../generated/locale_keys.g.dart';
import '../../common/ui/widgets/loading.dart';
import '../../common/ui/widgets/secondary_button.dart';
import '../repository/session_repository.dart';
import 'shop_sign_in_screen.dart';
import 'view_model/session_view_model.dart';
import 'widgets/empty_message.dart';

/// Shows [child] once it is known which shop the person works at. Without a
/// project to sign in to, that is right away.
class ShopGate extends ConsumerWidget {
  const ShopGate({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (ref.watch(shopClientProvider) == null) return child;

    return ref.watch(sessionViewModelProvider).when(
          data: (session) {
            if (!session.isSignedIn) return const ShopSignInScreen();
            final shop = session.shop;
            if (shop == null) {
              return _Notice(
                iconData: Icons.storefront,
                textKey: LocaleKeys.noShop,
                buttonKey: LocaleKeys.logOut,
                onPressed: ref.read(sessionViewModelProvider.notifier).signOut,
              );
            }
            // Another shop starts over, so nothing of the last one stays open.
            return KeyedSubtree(key: ValueKey(shop.id), child: child);
          },
          loading: () => const Scaffold(body: Center(child: Loading())),
          error: (_, __) => _Notice(
            iconData: Icons.cloud_off,
            textKey: LocaleKeys.connectionFailed,
            buttonKey: LocaleKeys.tryAgain,
            onPressed: () => ref.invalidate(sessionViewModelProvider),
          ),
        );
  }
}

class _Notice extends StatelessWidget {
  const _Notice({
    required this.iconData,
    required this.textKey,
    required this.buttonKey,
    required this.onPressed,
  });

  final IconData iconData;
  final String textKey;
  final String buttonKey;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.secondaryBackgroundColor,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              Expanded(
                child: EmptyMessage(
                  iconData: iconData,
                  text: context.tr(textKey),
                ),
              ),
              SecondaryButton(
                text: context.tr(buttonKey),
                onPressed: onPressed,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
