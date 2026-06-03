class Settlement {
  final int? id;
  final int tripId;
  final int totalRevenue;
  final int totalExpenses;
  final int netRevenue;
  final int halfShare;
  final int captainBaseShare;
  final int captainBonus;
  final int captainTotal;
  final int workerShareEach;
  final int ownerShare;
  final String? calculatedAt;

  Settlement({
    this.id,
    required this.tripId,
    required this.totalRevenue,
    required this.totalExpenses,
    required this.netRevenue,
    required this.halfShare,
    required this.captainBaseShare,
    required this.captainBonus,
    required this.captainTotal,
    required this.workerShareEach,
    required this.ownerShare,
    this.calculatedAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'trip_id': tripId,
      'total_revenue': totalRevenue,
      'total_expenses': totalExpenses,
      'net_revenue': netRevenue,
      'half_share': halfShare,
      'captain_base_share': captainBaseShare,
      'captain_bonus': captainBonus,
      'captain_total': captainTotal,
      'worker_share_each': workerShareEach,
      'owner_share': ownerShare,
      'calculated_at': calculatedAt,
    };
  }

  factory Settlement.fromMap(Map<String, dynamic> map) {
    return Settlement(
      id: map['id'],
      tripId: map['trip_id'],
      totalRevenue: map['total_revenue'],
      totalExpenses: map['total_expenses'],
      netRevenue: map['net_revenue'],
      halfShare: map['half_share'],
      captainBaseShare: map['captain_base_share'],
      captainBonus: map['captain_bonus'],
      captainTotal: map['captain_total'],
      workerShareEach: map['worker_share_each'],
      ownerShare: map['owner_share'],
      calculatedAt: map['calculated_at'],
    );
  }
}
