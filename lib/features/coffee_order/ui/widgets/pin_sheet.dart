import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pinput/pinput.dart';

import '../../../../extensions/build_context_extension.dart';
import '../../../../generated/locale_keys.g.dart';
import '../../../../theme/app_colors.dart';
import '../../../../theme/app_theme.dart';
import '../view_model/owner_view_model.dart';

/// Asks for the owner's PIN, or for a new one typed twice when [isNew]. Closes
/// itself once the owner is in.
class PinSheet extends ConsumerStatefulWidget {
  const PinSheet({super.key, required this.isNew});

  final bool isNew;

  static Future<void> show(BuildContext context, {required bool isNew}) =>
      showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        backgroundColor: context.primaryBackgroundColor,
        builder: (_) => PinSheet(isNew: isNew),
      );

  @override
  ConsumerState createState() => _PinSheetState();
}

class _PinSheetState extends ConsumerState<PinSheet> {
  final _controller = TextEditingController();
  final _focusNode = FocusNode();

  /// The new PIN, waiting to be typed again.
  String? _firstEntry;
  String? _errorKey;

  OwnerViewModel get _viewModel => ref.read(ownerViewModelProvider.notifier);

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  Future<void> _onCompleted(String pin) async {
    if (widget.isNew && _firstEntry == null) {
      _firstEntry = pin;
      _reset(null);
      return;
    }
    final errorKey = widget.isNew ? await _create(pin) : await _unlock(pin);
    if (!mounted) return;
    if (errorKey == null) {
      Navigator.pop(context);
    } else {
      _reset(errorKey);
    }
  }

  Future<String?> _create(String pin) async {
    final isSame = pin == _firstEntry;
    _firstEntry = null;
    if (!isSame) return LocaleKeys.pinMismatch;
    return await _viewModel.setPin(pin) ? null : LocaleKeys.pinSaveFailed;
  }

  Future<String?> _unlock(String pin) async =>
      switch (await _viewModel.unlock(pin)) {
        UnlockResult.unlocked => null,
        UnlockResult.wrongPin => LocaleKeys.pinWrong,
        UnlockResult.tooManyAttempts => LocaleKeys.pinPaused,
      };

  void _reset(String? errorKey) {
    setState(() => _errorKey = errorKey);
    _controller.clear();
    _focusNode.requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    final errorKey = _errorKey;
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        16,
        24,
        16,
        MediaQuery.viewInsetsOf(context).bottom +
            MediaQuery.paddingOf(context).bottom +
            24,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 16,
        children: [
          Text(
            context.tr(
              !widget.isNew
                  ? LocaleKeys.pinEnter
                  : _firstEntry == null
                      ? LocaleKeys.pinCreate
                      : LocaleKeys.pinRepeat,
            ),
            textAlign: TextAlign.center,
            style: AppTheme.title20.copyWith(color: context.primaryTextColor),
          ),
          if (widget.isNew)
            Text(
              context.tr(LocaleKeys.pinCreateHint),
              textAlign: TextAlign.center,
              style: AppTheme.body14.copyWith(
                color: context.secondaryTextColor,
              ),
            ),
          Center(
              child: Pinput(
            controller: _controller,
            focusNode: _focusNode,
            autofocus: true,
            obscureText: true,
            // The PIN may have to be typed again.
            closeKeyboardWhenCompleted: false,
            onCompleted: _onCompleted,
            defaultPinTheme: PinTheme(
              width: 56,
              height: 56,
              textStyle: AppTheme.title24.copyWith(
                color: context.primaryTextColor,
              ),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: context.secondaryTextColor),
              ),
            ),
          )),
          if (errorKey != null)
            Text(
              context.tr(errorKey),
              textAlign: TextAlign.center,
              style: AppTheme.title14.copyWith(color: AppColors.rambutan100),
            ),
        ],
      ),
    );
  }
}
