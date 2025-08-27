class FuelSale {
  final int? id;
  final int tankId;
  final int? pumpId;
  final double liters;
  final double totalPrice;
  final String currency;
  final int? shiftId;
  final int? workerId;
  final String saleDate;

  FuelSale({
    this.id,
    required this.tankId,
    this.pumpId,
    required this.liters,
    required this.totalPrice,
    required this.currency,
    this.shiftId,
    this.workerId,
    required this.saleDate,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'tank_id': tankId,
      'pump_id': pumpId,
      'liters': liters,
      'total_price': totalPrice,
      'currency': currency,
      'shift_id': shiftId,
      'worker_id': workerId,
      'sale_date': saleDate,
    };
  }

  factory FuelSale.fromMap(Map<String, dynamic> map) {
    return FuelSale(
      id: map['id'] as int?,
      tankId: map['tank_id'] as int,
      pumpId: map['pump_id'] as int?,
      liters: (map['liters'] as num).toDouble(),
      totalPrice: (map['total_price'] as num).toDouble(),
      currency: map['currency'] as String,
      shiftId: map['shift_id'] as int?,
      workerId: map['worker_id'] as int?,
      saleDate: map['sale_date'] as String,
    );
  }

  FuelSale copyWith({
    int? id,
    int? tankId,
    int? pumpId,
    double? liters,
    double? totalPrice,
    String? currency,
    int? shiftId,
    int? workerId,
    String? saleDate,
  }) {
    return FuelSale(
      id: id ?? this.id,
      tankId: tankId ?? this.tankId,
      pumpId: pumpId ?? this.pumpId,
      liters: liters ?? this.liters,
      totalPrice: totalPrice ?? this.totalPrice,
      currency: currency ?? this.currency,
      shiftId: shiftId ?? this.shiftId,
      workerId: workerId ?? this.workerId,
      saleDate: saleDate ?? this.saleDate,
    );
  }
}
