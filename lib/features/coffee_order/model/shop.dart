/// A shop the signed-in person works at.
class Shop {
  const Shop({required this.id, required this.name, required this.isOwner});

  final String id;
  final String name;
  final bool isOwner;
}
