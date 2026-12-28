import 'package:flutter/material.dart';

import '../../../generated/locale_keys.g.dart';

enum MainTab {
  menu(Icons.menu_book, LocaleKeys.menuProducts),
  tables(Icons.table_restaurant, LocaleKeys.menuTables),
  bar(Icons.coffee_maker, LocaleKeys.menuBar),
  report(Icons.bar_chart, LocaleKeys.menuReport);

  const MainTab(this.iconData, this.labelKey);

  final IconData iconData;
  final String labelKey;
}
