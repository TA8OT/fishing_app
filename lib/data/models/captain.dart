class Captain {
  final int? id;
  final String name;
  final double bonusPercent; // 0.5 = 50%
  final String? createdAt;

  Captain({
    this.id,
    required this.name,
    required this.bonusPercent,
    this.createdAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'bonus_percent': bonusPercent,
      'created_at': createdAt,
    };
  }

  factory Captain.fromMap(Map<String, dynamic> map) {
    return Captain(
      id: map['id'],
      name: map['name'],
      bonusPercent: map['bonus_percent'] is double
          ? map['bonus_percent']
          : (map['bonus_percent'] as int).toDouble(),
      createdAt: map['created_at'],
    );
  }
}
