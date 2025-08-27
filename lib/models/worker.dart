class Worker {
  final int? id;
  final String name;
  final String? phone;
  final String? address;
  final String? notes;
  final double salaryUsd;
  final double salaryTry;
  final double salarySyp;
  final double totalAdvanceUsd;
  final double totalAdvanceTry;
  final double totalAdvanceSyp;
  final double totalDiscountUsd;
  final double totalDiscountTry;
  final double totalDiscountSyp;
  final DateTime? lastSalaryDate;
  final DateTime createdAt;

  Worker({
    this.id,
    required this.name,
    this.phone,
    this.address,
    this.notes,
    this.salaryUsd = 0.0,
    this.salaryTry = 0.0,
    this.salarySyp = 0.0,
    this.totalAdvanceUsd = 0.0,
    this.totalAdvanceTry = 0.0,
    this.totalAdvanceSyp = 0.0,
    this.totalDiscountUsd = 0.0,
    this.totalDiscountTry = 0.0,
    this.totalDiscountSyp = 0.0,
    this.lastSalaryDate,
    required this.createdAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'phone': phone,
      'address': address,
      'notes': notes,
      'salary_usd': salaryUsd,
      'salary_try': salaryTry,
      'salary_syp': salarySyp,
      'total_advance_usd': totalAdvanceUsd,
      'total_advance_try': totalAdvanceTry,
      'total_advance_syp': totalAdvanceSyp,
      'total_discount_usd': totalDiscountUsd,
      'total_discount_try': totalDiscountTry,
      'total_discount_syp': totalDiscountSyp,
      'last_salary_date': lastSalaryDate?.toIso8601String(),
      'created_at': createdAt.toIso8601String(),
    };
  }

  factory Worker.fromMap(Map<String, dynamic> map) {
    return Worker(
      id: map['id'],
      name: map['name'] ?? '',
      phone: map['phone'],
      address: map['address'],
      notes: map['notes'],
      salaryUsd: (map['salary_usd'] ?? 0.0).toDouble(),
      salaryTry: (map['salary_try'] ?? 0.0).toDouble(),
      salarySyp: (map['salary_syp'] ?? 0.0).toDouble(),
      totalAdvanceUsd: (map['total_advance_usd'] ?? 0.0).toDouble(),
      totalAdvanceTry: (map['total_advance_try'] ?? 0.0).toDouble(),
      totalAdvanceSyp: (map['total_advance_syp'] ?? 0.0).toDouble(),
      totalDiscountUsd: (map['total_discount_usd'] ?? 0.0).toDouble(),
      totalDiscountTry: (map['total_discount_try'] ?? 0.0).toDouble(),
      totalDiscountSyp: (map['total_discount_syp'] ?? 0.0).toDouble(),
      lastSalaryDate:
          map['last_salary_date'] != null
              ? DateTime.tryParse(map['last_salary_date'])
              : null,
      createdAt: DateTime.tryParse(map['created_at']) ?? DateTime.now(),
    );
  }

  Worker copyWith({
    int? id,
    String? name,
    String? phone,
    String? address,
    String? notes,
    double? salaryUsd,
    double? salaryTry,
    double? salarySyp,
    double? totalAdvanceUsd,
    double? totalAdvanceTry,
    double? totalAdvanceSyp,
    double? totalDiscountUsd,
    double? totalDiscountTry,
    double? totalDiscountSyp,
    DateTime? lastSalaryDate,
    DateTime? createdAt,
  }) {
    return Worker(
      id: id ?? this.id,
      name: name ?? this.name,
      phone: phone ?? this.phone,
      address: address ?? this.address,
      notes: notes ?? this.notes,
      salaryUsd: salaryUsd ?? this.salaryUsd,
      salaryTry: salaryTry ?? this.salaryTry,
      salarySyp: salarySyp ?? this.salarySyp,
      totalAdvanceUsd: totalAdvanceUsd ?? this.totalAdvanceUsd,
      totalAdvanceTry: totalAdvanceTry ?? this.totalAdvanceTry,
      totalAdvanceSyp: totalAdvanceSyp ?? this.totalAdvanceSyp,
      totalDiscountUsd: totalDiscountUsd ?? this.totalDiscountUsd,
      totalDiscountTry: totalDiscountTry ?? this.totalDiscountTry,
      totalDiscountSyp: totalDiscountSyp ?? this.totalDiscountSyp,
      lastSalaryDate: lastSalaryDate ?? this.lastSalaryDate,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
