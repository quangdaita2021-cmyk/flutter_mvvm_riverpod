import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../../../../extensions/build_context_extension.dart';
import '../../../../generated/locale_keys.g.dart';
import '../../../../theme/app_colors.dart';
import '../../../../theme/app_theme.dart';
import '../../../common/ui/widgets/primary_button.dart';
import '../../../common/ui/widgets/secondary_button.dart';
import '../../model/cafe_table.dart';
import 'order_label.dart';

typedef TableEdit = ({CafeTable table, bool isRemoved});

/// Names [table]. Pops with the [TableEdit], or null when dismissed.
class TableEditSheet extends StatefulWidget {
  const TableEditSheet({
    super.key,
    required this.table,
    required this.isNew,
    required this.takenNames,
  });

  final CafeTable table;
  final bool isNew;

  /// Names of the other tables, which this one cannot have too.
  final Set<String> takenNames;

  @override
  State<TableEditSheet> createState() => _TableEditSheetState();
}

class _TableEditSheetState extends State<TableEditSheet> {
  late final _controller = TextEditingController(
    text: context.placeLabel(widget.table.number, widget.table.name),
  );

  String get _name => _controller.text.trim();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _pop({required bool isRemoved}) {
    final isDefaultName = _name == context.placeLabel(widget.table.number);
    Navigator.pop<TableEdit>(
      context,
      (
        table: widget.table.copyWith(name: isDefaultName ? null : _name),
        isRemoved: isRemoved,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isTaken = widget.takenNames.contains(_name);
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
              widget.isNew ? LocaleKeys.addTable : LocaleKeys.editTable,
            ),
            style: AppTheme.title20.copyWith(color: context.primaryTextColor),
          ),
          TextField(
            controller: _controller,
            maxLength: 24,
            style: AppTheme.body14.copyWith(color: context.primaryTextColor),
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              labelText: context.tr(LocaleKeys.tableNameLabel),
              labelStyle: AppTheme.body14,
              errorText: isTaken ? context.tr(LocaleKeys.tableNameTaken) : null,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
          ),
          Row(
            spacing: 8,
            children: [
              if (!widget.isNew)
                Expanded(
                  child: SecondaryButton(
                    text: context.tr(LocaleKeys.removeTable),
                    textColor: AppColors.rambutan100,
                    onPressed: () => _pop(isRemoved: true),
                  ),
                ),
              Expanded(
                child: PrimaryButton(
                  text: context.tr(LocaleKeys.saveProduct),
                  isEnable: _name.isNotEmpty && !isTaken,
                  onPressed: () => _pop(isRemoved: false),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
