class Worker {
  final int? id;
  final String name;
  final bool isActive;
  final String? createdAt;

  Worker({this.id, required this.name, this.isActive = true, this.createdAt});

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'is_active': isActive ? 1 : 0,
      'created_at': createdAt,
    };
  }

  factory Worker.fromMap(Map<String, dynamic> map) {
    return Worker(
      id: map['id'],
      name: map['name'],
      isActive: map['is_active'] == 1,
      createdAt: map['created_at'],
    );
  }
}
