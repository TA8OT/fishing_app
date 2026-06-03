class Expense {
  final int? id;
  final int tripId;
  final int totalAmount;
  final String? details; // JSON string
  final String? createdAt;

  Expense({
    this.id,
    required this.tripId,
    required this.totalAmount,
    this.details,
    this.createdAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'trip_id': tripId,
      'total_amount': totalAmount,
      'details': details,
      'created_at': createdAt,
    };
  }

  factory Expense.fromMap(Map<String, dynamic> map) {
    return Expense(
      id: map['id'],
      tripId: map['trip_id'],
      totalAmount: map['total_amount'],
      details: map['details'],
      createdAt: map['created_at'],
    );
  }
}
