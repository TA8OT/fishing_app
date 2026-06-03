class Trip {
  final int? id;
  final int boatId;
  final int captainId;
  final String startDate;
  final String endDate;
  final String? notes;
  final String? createdAt;

  Trip({
    this.id,
    required this.boatId,
    required this.captainId,
    required this.startDate,
    required this.endDate,
    this.notes,
    this.createdAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'boat_id': boatId,
      'captain_id': captainId,
      'start_date': startDate,
      'end_date': endDate,
      'notes': notes,
      'created_at': createdAt,
    };
  }

  factory Trip.fromMap(Map<String, dynamic> map) {
    return Trip(
      id: map['id'],
      boatId: map['boat_id'],
      captainId: map['captain_id'],
      startDate: map['start_date'],
      endDate: map['end_date'],
      notes: map['notes'],
      createdAt: map['created_at'],
    );
  }
}
