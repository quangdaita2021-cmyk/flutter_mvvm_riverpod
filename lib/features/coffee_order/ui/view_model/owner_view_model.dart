import 'package:flutter/foundation.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../../constants/constants.dart';
import '../../repository/owner_pin_repository.dart';
import '../state/owner_state.dart';

part 'owner_view_model.g.dart';

enum UnlockResult { unlocked, wrongPin, tooManyAttempts }

/// Whether the owner's screens and buttons are shown.
@riverpod
bool isOwner(Ref ref) =>
    ref.watch(ownerViewModelProvider).value?.isOwner ?? false;

@Riverpod(keepAlive: true)
class OwnerViewModel extends _$OwnerViewModel {
  static const _maxAttempts = 5;
  static const _pause = Duration(seconds: 30);

  late OwnerPinRepository _repository;
  int _failedAttempts = 0;
  DateTime? _pausedUntil;

  @override
  Future<OwnerState> build() async {
    _repository = ref.watch(ownerPinRepositoryProvider);
    return OwnerState(hasPin: await _repository.hasPin());
  }

  /// Sets the first PIN, or changes it once unlocked. Returns whether it was
  /// saved.
  Future<bool> setPin(String pin) async {
    final current = await future;
    if (current.hasPin && !current.isOwner) return false;
    try {
      await _repository.savePin(pin);
      state = const AsyncData(OwnerState(hasPin: true, isOwner: true));
      return true;
    } catch (error) {
      debugPrint('${Constants.tag} [OwnerViewModel.setPin] Error: $error');
      return false;
    }
  }

  Future<UnlockResult> unlock(String pin) async {
    if (_pausedUntil?.isAfter(DateTime.now()) ?? false) {
      return UnlockResult.tooManyAttempts;
    }
    if (await _repository.isCorrect(pin)) {
      _failedAttempts = 0;
      state = const AsyncData(OwnerState(hasPin: true, isOwner: true));
      return UnlockResult.unlocked;
    }
    if (++_failedAttempts < _maxAttempts) return UnlockResult.wrongPin;
    _failedAttempts = 0;
    _pausedUntil = DateTime.now().add(_pause);
    return UnlockResult.tooManyAttempts;
  }

  void lock() {
    final current = state.value;
    if (current != null) state = AsyncData(current.copyWith(isOwner: false));
  }
}
