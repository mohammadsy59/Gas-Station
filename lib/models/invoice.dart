class Invoice {
  final int? id;
  final String type; // 'withdraw' or 'deposit'
  final String category; // 'exchange', 'sell_fuel', etc.
  final double amount;
  final String currency; // 'USD', 'TRY', 'SYP'
  final String? customerName;
  final String? notes;
  final DateTime? timestamp;

  Invoice({
    this.id,
    required this.type,
    required this.category,
    required this.amount,
    required this.currency,
    this.customerName,
    this.notes,
    this.timestamp,
  });

  factory Invoice.fromMap(Map<String, dynamic> map) {
    return Invoice(
      id: map['id'],
      type: map['type'],
      category: map['category'],
      amount: map['amount'],
      currency: map['currency'],
      customerName: map['customer_name'],
      notes: map['notes'],
      timestamp:
          map['timestamp'] != null ? DateTime.parse(map['timestamp']) : null,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'type': type,
      'category': category,
      'amount': amount,
      'currency': currency,
      'customer_name': customerName,
      'notes': notes,
      'timestamp': timestamp?.toIso8601String(),
    };
  }
}
