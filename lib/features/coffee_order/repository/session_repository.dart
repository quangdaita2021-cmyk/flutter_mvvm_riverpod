import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../constants/constants.dart';
import '../../../environment/env.dart';
import '../model/shop.dart';

part 'session_repository.g.dart';

/// The project that connects the shops' devices, or null when each device keeps
/// its own data.
@Riverpod(keepAlive: true)
SupabaseClient? shopClient(Ref ref) =>
    Env.supabaseUrl.isEmpty ? null : Supabase.instance.client;

/// Who is signed in, and where they work.
class SessionRepository {
  const SessionRepository(this._client);

  final SupabaseClient _client;

  String? get userId => _client.auth.currentUser?.id;

  Stream<String?> get userIdChanges =>
      _client.auth.onAuthStateChange.map((it) => it.session?.user.id);

  Future<void> signIn(String email, String password) =>
      _client.auth.signInWithPassword(email: email, password: password);

  Future<void> signOut() => _client.auth.signOut(scope: SignOutScope.local);

  Future<List<Shop>> getShops() async {
    final rows = await _client
        .from('shop_members')
        .select('role, shops(id, name)')
        .eq('user_id', userId!);
    return [
      for (final row in rows)
        Shop(
          id: row['shops']['id'],
          name: row['shops']['name'],
          isOwner: row['role'] == 'owner',
        ),
    ]..sort((a, b) => a.name.compareTo(b.name));
  }

  Future<String?> getCurrentShopId() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(Constants.currentShopKey);
  }

  Future<void> saveCurrentShopId(String id) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(Constants.currentShopKey, id);
  }
}
