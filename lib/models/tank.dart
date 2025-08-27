class Tank {
  final int? id;
  final double maxQuantity;
  final double currentQuantity;
  final double pricePerLitreUSD; // Base price in USD
  final double pricePerLitreSYP; // Price in Syrian Pounds
  final double pricePerLitreTRY; // Price in Turkish Lira
  final String fuelType;

  Tank({
    this.id,
    required this.maxQuantity,
    required this.currentQuantity,
    required this.pricePerLitreUSD,
    required this.pricePerLitreSYP,
    required this.pricePerLitreTRY,
    required this.fuelType,
  });

  // Create a Tank from a map (for database operations)
  factory Tank.fromMap(Map<String, dynamic> map) {
    return Tank(
      id: map['id'],
      maxQuantity: map['maxQuantity'] ?? 0.0,
      currentQuantity: map['currentQuantity'] ?? 0.0,
      pricePerLitreUSD: map['pricePerLitreUSD'] ?? 0.0,
      pricePerLitreSYP: map['pricePerLitreSYP'] ?? 0.0,
      pricePerLitreTRY: map['pricePerLitreTRY'] ?? 0.0,
      fuelType: map['fuelType'] ?? '',
    );
  }

  // Convert a Tank to a map (for database operations)
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'maxQuantity': maxQuantity,
      'currentQuantity': currentQuantity,
      'pricePerLitreUSD': pricePerLitreUSD,
      'pricePerLitreSYP': pricePerLitreSYP,
      'pricePerLitreTRY': pricePerLitreTRY,
      'fuelType': fuelType,
    };
  }

  // Create a copy of this Tank with the given field values changed
  Tank copyWith({
    int? id,
    double? maxQuantity,
    double? currentQuantity,
    double? pricePerLitreUSD,
    double? pricePerLitreSYP,
    double? pricePerLitreTRY,
    String? fuelType,
  }) {
    return Tank(
      id: id ?? this.id,
      maxQuantity: maxQuantity ?? this.maxQuantity,
      currentQuantity: currentQuantity ?? this.currentQuantity,
      pricePerLitreUSD: pricePerLitreUSD ?? this.pricePerLitreUSD,
      pricePerLitreSYP: pricePerLitreSYP ?? this.pricePerLitreSYP,
      pricePerLitreTRY: pricePerLitreTRY ?? this.pricePerLitreTRY,
      fuelType: fuelType ?? this.fuelType,
    );
  }
}