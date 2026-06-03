class Boat {
  final int? id;
  final String name;
  final String ownerName;
  final String? createdAt;

  Boat({this.id, required this.name, required this.ownerName, this.createdAt});

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'owner_name': ownerName,
      'created_at': createdAt,
    };
  }

  factory Boat.fromMap(Map<String, dynamic> map) {
    return Boat(
      id: map['id'],
      name: map['name'],
      ownerName: map['owner_name'],
      createdAt: map['created_at'],
    );
  }
}
