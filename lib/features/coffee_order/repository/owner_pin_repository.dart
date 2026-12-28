import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../constants/constants.dart';

part 'owner_pin_repository.g.dart';

@riverpod
OwnerPinRepository ownerPinRepository(Ref ref) => OwnerPinRepository();

/// Keeps the owner's PIN on this device, salted and hashed. It keeps staff out
/// of the owner's screens; it does not protect the data from someone who can
/// read the device's storage.
class OwnerPinRepository {
  Future<bool> hasPin() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.containsKey(Constants.ownerPinKey);
  }

  Future<void> savePin(String pin) async {
    final random = Random.secure();
    final salt =
        base64Encode([for (var i = 0; i < 16; i++) random.nextInt(256)]);
    final prefs = await SharedPreferences.getInstance();
    final isSaved = await prefs.setString(
      Constants.ownerPinKey,
      '$salt:${_hash(salt, pin)}',
    );
    if (!isSaved) throw Exception('Failed to save PIN');
  }

  Future<bool> isCorrect(String pin) async {
    final prefs = await SharedPreferences.getInstance();
    final parts = prefs.getString(Constants.ownerPinKey)?.split(':');
    return parts != null &&
        parts.length == 2 &&
        parts[1] == _hash(parts[0], pin);
  }

  String _hash(String salt, String pin) =>
      sha256.convert(utf8.encode('$salt$pin')).toString();
}
