import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../extensions/build_context_extension.dart';
import '../../../generated/locale_keys.g.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_theme.dart';
import '../../coffee_order/repository/session_repository.dart';
import '../../coffee_order/ui/bar_screen.dart';
import '../../coffee_order/ui/menu_screen.dart';
import '../../coffee_order/ui/report_screen.dart';
import '../../coffee_order/ui/tables_screen.dart';
import '../../coffee_order/ui/view_model/coffee_order_view_model.dart';
import '../../coffee_order/ui/view_model/owner_view_model.dart';
import '../../coffee_order/ui/widgets/cafe_icon.dart';
import '../../common/ui/widgets/material_ink_well.dart';
import '../model/main_tab.dart';

const List<Widget> _screens = [
  MenuScreen(),
  TablesScreen(),
  BarScreen(),
  ReportScreen(),
];

class MainScreen extends ConsumerStatefulWidget {
  const MainScreen({super.key});

  @override
  ConsumerState createState() => _MainScreenState();
}

class _MainScreenState extends ConsumerState<MainScreen> {
  MainTab _currentTab = MainTab.menu;

  @override
  Widget build(BuildContext context) {
    final isOwner = ref.watch(isOwnerProvider);
    final barCount = ref.watch(
      coffeeOrderViewModelProvider.select((it) => it.value?.barQueue.length),
    );
    ref.listen(
      coffeeOrderViewModelProvider.select((it) => it.value?.isSaveFailed),
      (_, isSaveFailed) {
        if (isSaveFailed == true) {
          context.showErrorSnackBar(context.tr(
              ref.read(shopClientProvider) == null
                  ? LocaleKeys.saveFailed
                  : LocaleKeys.sendFailed));
        }
      },
    );

    return Scaffold(
      body: IndexedStack(
        index: _currentTab.index,
        children: [
          for (final tab in MainTab.values)
            isOwner || !tab.isForOwner
                ? _screens[tab.index]
                : const SizedBox.shrink(),
        ],
      ),
      bottomNavigationBar: Container(
        color: context.secondaryWidgetColor,
        padding: EdgeInsets.only(
          top: 8,
          bottom: MediaQuery.paddingOf(context).bottom + 8,
        ),
        child: Row(
          children: [
            for (final tab in MainTab.values)
              if (isOwner || !tab.isForOwner)
                Expanded(
                  child: _buildNavItem(
                    tab,
                    badge: tab == MainTab.bar ? barCount ?? 0 : 0,
                  ),
                ),
          ],
        ),
      ),
    );
  }

  Widget _buildNavItem(MainTab tab, {required int badge}) {
    final isCurrent = _currentTab == tab;
    final color =
        isCurrent ? context.accentTextColor : context.secondaryTextColor;
    return MaterialInkWell(
      radius: 8,
      onTap: () {
        setState(() {
          _currentTab = tab;
        });
      },
      child: Padding(
        padding: const EdgeInsets.all(8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Badge(
              backgroundColor: AppColors.brick100,
              textColor: AppColors.mono0,
              isLabelVisible: badge > 0,
              label: Text('$badge', style: AppTheme.title10),
              child: CafeIcon(
                tab.symbol,
                color: color,
                isFilled: isCurrent,
                size: 32,
              ),
            ),
            Text(
              context.tr(tab.labelKey),
              style: AppTheme.title12.copyWith(color: color),
            ),
          ],
        ),
      ),
    );
  }
}
