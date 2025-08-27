class FuelPurchase {
  final int? id;
  final int supplierId;
  final int tankId;
  final double quantity;
  final double totalCost;
  final String currency;
  final String purchaseDate;
  final String? notes;

  FuelPurchase({
    this.id,
    required this.supplierId,
    required this.tankId,
    required this.quantity,
    required this.totalCost,
    required this.currency,
    required this.purchaseDate,
    this.notes,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'supplier_id': supplierId,
      'tank_id': tankId,
      'quantity': quantity,
      'total_cost': totalCost,
      'currency': currency,
      'purchase_date': purchaseDate,
      'notes': notes,
    };
  }

  factory FuelPurchase.fromMap(Map<String, dynamic> map) {
    return FuelPurchase(
      id: map['id'] as int?,
      supplierId: map['supplier_id'] as int,
      tankId: map['tank_id'] as int,
      quantity: (map['quantity'] as num).toDouble(),
      totalCost: (map['total_cost'] as num).toDouble(),
      currency: map['currency'] as String,
      purchaseDate: map['purchase_date'] as String,
      notes: map['notes'] as String?,
    );
  }

  FuelPurchase copyWith({
    int? id,
    int? supplierId,
    int? tankId,
    double? quantity,
    double? totalCost,
    String? currency,
    String? purchaseDate,
    String? notes,
  }) {
    return FuelPurchase(
      id: id ?? this.id,
      supplierId: supplierId ?? this.supplierId,
      tankId: tankId ?? this.tankId,
      quantity: quantity ?? this.quantity,
      totalCost: totalCost ?? this.totalCost,
      currency: currency ?? this.currency,
      purchaseDate: purchaseDate ?? this.purchaseDate,
      notes: notes ?? this.notes,
    );
  }
}
