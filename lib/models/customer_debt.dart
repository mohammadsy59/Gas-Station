class CustomerDebt {
  final int? id;
  final int customerId;
  final double amount;
  final String currency;
  final DateTime date;
  final String type; // 'add' or 'deposit'
  final String? notes;

  const CustomerDebt({
    this.id,
    required this.customerId,
    required this.amount,
    required this.currency,
    required this.date,
    required this.type,
    this.notes,
  });

  factory CustomerDebt.fromMap(Map<String, dynamic> map) {
    return CustomerDebt(
      id: map['id'] as int?,
      customerId: map['customer_id'] as int,
      amount: (map['amount'] as num).toDouble(),
      currency: map['currency'] as String,
      date: DateTime.parse(map['date'] as String),
      type: map['type'] as String,
      notes: map['notes'] as String?,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'customer_id': customerId,
      'amount': amount,
      'currency': currency,
      'date': date.toIso8601String(),
      'type': type,
      'notes': notes,
    };
  }

  CustomerDebt copyWith({
    int? id,
    int? customerId,
    double? amount,
    String? currency,
    DateTime? date,
    String? type,
    String? notes,
  }) {
    return CustomerDebt(
      id: id ?? this.id,
      customerId: customerId ?? this.customerId,
      amount: amount ?? this.amount,
      currency: currency ?? this.currency,
      date: date ?? this.date,
      type: type ?? this.type,
      notes: notes ?? this.notes,
    );
  }
}
