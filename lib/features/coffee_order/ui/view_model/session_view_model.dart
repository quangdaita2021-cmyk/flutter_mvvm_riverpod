import 'package:collection/collection.dart';
import 'package:flutter/foundation.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../constants/constants.dart';
import '../../model/shop.dart';
import '../../repository/session_repository.dart';
import '../state/session_state.dart';

part 'session_view_model.g.dart';

enum SignInResult { signedIn, wrongPassword, failed }

@Riverpod(keepAlive: true)
class SessionViewModel extends _$SessionViewModel {
  late SessionRepository _repository;

  @override
  Future<SessionState> build() async {
    final client = ref.watch(shopClientProvider);
    if (client == null) return const SessionState();

    _repository = SessionRepository(client);
    final userId = _repository.userId;
    // Also covers a session that the server ended.
    final subscription = _repository.userIdChanges.listen((newUserId) {
      if (newUserId != userId) ref.invalidateSelf();
    }, onError: (Object error) => debugPrint('${Constants.tag} $error'));
    ref.onDispose(subscription.cancel);
    if (userId == null) return const SessionState();

    final shops = await _repository.getShops();
    final savedId = await _repository.getCurrentShopId();
    return SessionState(
      isSignedIn: true,
      shops: shops,
      shop:
          shops.firstWhereOrNull((it) => it.id == savedId) ?? shops.firstOrNull,
    );
  }

  Future<SignInResult> signIn(String email, String password) async {
    try {
      await _repository.signIn(email, password);
      return SignInResult.signedIn;
    } catch (error) {
      if (error is AuthException && error.code == 'invalid_credentials') {
        return SignInResult.wrongPassword;
      }
      debugPrint('${Constants.tag} [SessionViewModel.signIn] Error: $error');
      return SignInResult.failed;
    }
  }

  Future<void> signOut() => _repository.signOut();

  Future<void> selectShop(Shop shop) async {
    final current = await future;
    state = AsyncData(
      SessionState(isSignedIn: true, shops: current.shops, shop: shop),
    );
    await _repository.saveCurrentShopId(shop.id);
  }
}

/// The shop being worked in; null while each device keeps its own data.
@riverpod
Shop? currentShop(Ref ref) => ref.watch(sessionViewModelProvider).value?.shop;
