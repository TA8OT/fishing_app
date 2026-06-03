class FishType {
  final int? id;
  final String name;
  final int defaultPrice;
  final String? createdAt;

  FishType({
    this.id,
    required this.name,
    required this.defaultPrice,
    this.createdAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'default_price': defaultPrice,
      'created_at': createdAt,
    };
  }

  factory FishType.fromMap(Map<String, dynamic> map) {
    return FishType(
      id: map['id'],
      name: map['name'],
      defaultPrice: map['default_price'],
      createdAt: map['created_at'],
    );
  }
}
