import 'package:freezed_annotation/freezed_annotation.dart';

part 'owner_state.freezed.dart';

@freezed
abstract class OwnerState with _$OwnerState {
  const factory OwnerState({
    required bool hasPin,

    /// False for staff, which is how the app always starts.
    @Default(false) bool isOwner,
  }) = _OwnerState;
}
