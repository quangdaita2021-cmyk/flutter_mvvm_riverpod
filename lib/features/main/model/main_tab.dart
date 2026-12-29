import '../../../generated/locale_keys.g.dart';
import '../../coffee_order/ui/widgets/cafe_icon.dart';

enum MainTab {
  menu(CafeSymbol.glass, LocaleKeys.menuProducts),
  tables(CafeSymbol.stool, LocaleKeys.menuTables),
  bar(CafeSymbol.phin, LocaleKeys.menuBar),
  report(CafeSymbol.can, LocaleKeys.menuReport, isForOwner: true);

  const MainTab(this.symbol, this.labelKey, {this.isForOwner = false});

  final CafeSymbol symbol;
  final String labelKey;

  /// Hidden from staff.
  final bool isForOwner;
}
