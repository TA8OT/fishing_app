class TripCatch {
  final int? id;
  final int tripId;
  final int fishTypeId;
  final double quantityKg;
  final int pricePerKg;

  TripCatch({
    this.id,
    required this.tripId,
    required this.fishTypeId,
    required this.quantityKg,
    required this.pricePerKg,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'trip_id': tripId,
      'fish_type_id': fishTypeId,
      'quantity_kg': quantityKg,
      'price_per_kg': pricePerKg,
    };
  }

  factory TripCatch.fromMap(Map<String, dynamic> map) {
    return TripCatch(
      id: map['id'],
      tripId: map['trip_id'],
      fishTypeId: map['fish_type_id'],
      quantityKg: map['quantity_kg'] is double
          ? map['quantity_kg']
          : (map['quantity_kg'] as int).toDouble(),
      pricePerKg: map['price_per_kg'],
    );
  }
}
