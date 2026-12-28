import '../../model/shop.dart';

class SessionState {
  const SessionState(
      {this.isSignedIn = false, this.shops = const [], this.shop});

  final bool isSignedIn;

  /// All shops of the signed-in person.
  final List<Shop> shops;

  /// The shop being worked in.
  final Shop? shop;
}
