class Dispense {
  final int? id;
  final int categoryId;
  final double amount;
  final String currency;
  final String? description;
  final String? notes;
  final DateTime timestamp;

  Dispense({
    this.id,
    required this.categoryId,
    required this.amount,
    required this.currency,
    this.description,
    this.notes,
    required this.timestamp,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'category_id': categoryId,
      'amount': amount,
      'currency': currency,
      'description': description,
      'notes': notes,
      'timestamp': timestamp.toIso8601String(),
    };
  }

  factory Dispense.fromMap(Map<String, dynamic> map) {
    return Dispense(
      id: map['id']?.toInt(),
      categoryId: map['category_id']?.toInt() ?? 0,
      amount: map['amount']?.toDouble() ?? 0.0,
      currency: map['currency'] ?? '',
      description: map['description'],
      notes: map['notes'],
      timestamp: DateTime.parse(map['timestamp']),
    );
  }

  Dispense copyWith({
    int? id,
    int? categoryId,
    double? amount,
    String? currency,
    String? description,
    String? notes,
    DateTime? timestamp,
  }) {
    return Dispense(
      id: id ?? this.id,
      categoryId: categoryId ?? this.categoryId,
      amount: amount ?? this.amount,
      currency: currency ?? this.currency,
      description: description ?? this.description,
      notes: notes ?? this.notes,
      timestamp: timestamp ?? this.timestamp,
    );
  }

  @override
  String toString() {
    return 'Dispense(id: $id, categoryId: $categoryId, amount: $amount, currency: $currency, description: $description, notes: $notes, timestamp: $timestamp)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
  
    return other is Dispense &&
      other.id == id &&
      other.categoryId == categoryId &&
      other.amount == amount &&
      other.currency == currency &&
      other.description == description &&
      other.notes == notes &&
      other.timestamp == timestamp;
  }

  @override
  int get hashCode {
    return id.hashCode ^
      categoryId.hashCode ^
      amount.hashCode ^
      currency.hashCode ^
      description.hashCode ^
      notes.hashCode ^
      timestamp.hashCode;
  }
}