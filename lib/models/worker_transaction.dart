class WorkerTransaction {
  final int? id;
  final int workerId;
  final String type; // 'salary', 'advance', 'discount'
  final double amount;
  final String currency;
  final String? reason;
  final String? notes;
  final DateTime date;

  WorkerTransaction({
    this.id,
    required this.workerId,
    required this.type,
    required this.amount,
    required this.currency,
    this.reason,
    this.notes,
    required this.date,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'worker_id': workerId,
      'type': type,
      'amount': amount,
      'currency': currency,
      'reason': reason,
      'notes': notes,
      'date': date.toIso8601String(),
    };
  }

  factory WorkerTransaction.fromMap(Map<String, dynamic> map) {
    return WorkerTransaction(
      id: map['id'],
      workerId: map['worker_id'],
      type: map['type'] ?? '',
      amount: (map['amount'] ?? 0.0).toDouble(),
      currency: map['currency'] ?? '',
      reason: map['reason'],
      notes: map['notes'],
      date: DateTime.tryParse(map['date']) ?? DateTime.now(),
    );
  }

  WorkerTransaction copyWith({
    int? id,
    int? workerId,
    String? type,
    double? amount,
    String? currency,
    String? reason,
    String? notes,
    DateTime? date,
  }) {
    return WorkerTransaction(
      id: id ?? this.id,
      workerId: workerId ?? this.workerId,
      type: type ?? this.type,
      amount: amount ?? this.amount,
      currency: currency ?? this.currency,
      reason: reason ?? this.reason,
      notes: notes ?? this.notes,
      date: date ?? this.date,
    );
  }
}
