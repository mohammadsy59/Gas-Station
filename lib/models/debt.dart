class Debt {
  final int? id;
  final String customerName;
  final double totalDebt;
  final String currency;
  final DateTime date;
  final String status;
  final String? notes;

  Debt({
    this.id,
    required this.customerName,
    required this.totalDebt,
    required this.currency,
    required this.date,
    required this.status,
    this.notes,
  });

  factory Debt.fromMap(Map<String, dynamic> map) {
    return Debt(
      id: map['id'] as int?,
      customerName: map['customerName'] as String,
      totalDebt: (map['totalDebt'] as num).toDouble(),
      currency: map['currency'] as String,
      date: DateTime.parse(map['date'] as String),
      status: map['status'] as String,
      notes: map['notes'] as String?,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'customerName': customerName,
      'totalDebt': totalDebt,
      'currency': currency,
      'date': date.toIso8601String(),
      'status': status,
      'notes': notes,
    };
  }

  Debt copyWith({
    int? id,
    String? customerName,
    double? totalDebt,
    String? currency,
    DateTime? date,
    String? status,
    String? notes,
  }) {
    return Debt(
      id: id ?? this.id,
      customerName: customerName ?? this.customerName,
      totalDebt: totalDebt ?? this.totalDebt,
      currency: currency ?? this.currency,
      date: date ?? this.date,
      status: status ?? this.status,
      notes: notes ?? this.notes,
    );
  }
}
