import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../extensions/build_context_extension.dart';
import '../../../generated/locale_keys.g.dart';
import '../../../theme/app_theme.dart';
import '../../common/ui/widgets/primary_button.dart';
import 'view_model/session_view_model.dart';
import 'widgets/bean_tile.dart';
import 'widgets/paper_ticket.dart';
import 'widgets/phin_glass.dart';

/// Signs in with the account that the shop's owner handed out.
class ShopSignInScreen extends ConsumerStatefulWidget {
  const ShopSignInScreen({super.key});

  @override
  ConsumerState createState() => _ShopSignInScreenState();
}

class _ShopSignInScreenState extends ConsumerState<ShopSignInScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _isBusy = false;
  String? _errorKey;

  bool get _canSignIn =>
      !_isBusy &&
      _emailController.text.trim().isNotEmpty &&
      _passwordController.text.isNotEmpty;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _signIn() async {
    if (!_canSignIn) return;
    setState(() {
      _isBusy = true;
      _errorKey = null;
    });
    final result = await ref
        .read(sessionViewModelProvider.notifier)
        .signIn(_emailController.text.trim(), _passwordController.text);
    if (!mounted) return;
    setState(() {
      _isBusy = false;
      _errorKey = switch (result) {
        SignInResult.signedIn => null,
        SignInResult.wrongPassword => LocaleKeys.signInWrong,
        SignInResult.failed => LocaleKeys.connectionFailed,
      };
    });
  }

  @override
  Widget build(BuildContext context) {
    final errorKey = _errorKey;
    return Scaffold(
      body: TileWall(
        tileSize: 96,
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 400),
              child: PaperTicket(
                isTornOnTop: true,
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: AutofillGroup(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: 16,
                      children: [
                        const Center(
                          child: PhinGlass(level: 0.6, height: 112),
                        ),
                        Text(
                          context.tr(LocaleKeys.signIn),
                          textAlign: TextAlign.center,
                          style: AppTheme.title32.copyWith(
                            color: context.primaryTextColor,
                          ),
                        ),
                        _buildField(
                          _emailController,
                          LocaleKeys.email,
                          autofillHint: AutofillHints.username,
                          keyboardType: TextInputType.emailAddress,
                        ),
                        _buildField(
                          _passwordController,
                          LocaleKeys.password,
                          autofillHint: AutofillHints.password,
                          isPassword: true,
                        ),
                        if (errorKey != null)
                          Text(
                            context.tr(errorKey),
                            style: AppTheme.title14.copyWith(
                              color: context.alertTextColor,
                            ),
                          ),
                        PrimaryButton(
                          text: context.tr(LocaleKeys.signIn),
                          isEnable: _canSignIn,
                          onPressed: _signIn,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildField(
    TextEditingController controller,
    String labelKey, {
    required String autofillHint,
    TextInputType? keyboardType,
    bool isPassword = false,
  }) =>
      TextField(
        controller: controller,
        obscureText: isPassword,
        autocorrect: false,
        keyboardType: keyboardType,
        autofillHints: [autofillHint],
        textInputAction:
            isPassword ? TextInputAction.done : TextInputAction.next,
        style: AppTheme.body14.copyWith(color: context.primaryTextColor),
        onChanged: (_) => setState(() {}),
        onSubmitted: isPassword ? (_) => _signIn() : null,
        decoration: InputDecoration(
          labelText: context.tr(labelKey),
          labelStyle: AppTheme.body14,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
        ),
      );
}
