class Customer {
  final int? id;
  final String name;
  final String? phone;
  final String? address;
  final String? notes;
  final double totalDebtUsd;
  final double totalDebtTry;
  final double totalDebtSyp;

  const Customer({
    this.id,
    required this.name,
    this.phone,
    this.address,
    this.notes,
    this.totalDebtUsd = 0.0,
    this.totalDebtTry = 0.0,
    this.totalDebtSyp = 0.0,
  });

  factory Customer.fromMap(Map<String, dynamic> map) {
    return Customer(
      id: map['id'] as int?,
      name: map['name'] as String,
      phone: map['phone'] as String?,
      address: map['address'] as String?,
      notes: map['notes'] as String?,
      totalDebtUsd: (map['total_debt_usd'] as num?)?.toDouble() ?? 0.0,
      totalDebtTry: (map['total_debt_try'] as num?)?.toDouble() ?? 0.0,
      totalDebtSyp: (map['total_debt_syp'] as num?)?.toDouble() ?? 0.0,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'phone': phone,
      'address': address,
      'notes': notes,
      'total_debt_usd': totalDebtUsd,
      'total_debt_try': totalDebtTry,
      'total_debt_syp': totalDebtSyp,
    };
  }

  Customer copyWith({
    int? id,
    String? name,
    String? phone,
    String? address,
    String? notes,
    double? totalDebtUsd,
    double? totalDebtTry,
    double? totalDebtSyp,
  }) {
    return Customer(
      id: id ?? this.id,
      name: name ?? this.name,
      phone: phone ?? this.phone,
      address: address ?? this.address,
      notes: notes ?? this.notes,
      totalDebtUsd: totalDebtUsd ?? this.totalDebtUsd,
      totalDebtTry: totalDebtTry ?? this.totalDebtTry,
      totalDebtSyp: totalDebtSyp ?? this.totalDebtSyp,
    );
  }
}
