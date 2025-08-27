class Cashbox {
  final int? id;
  final double usd;
  final double tryCurrency;
  final double syp;

  const Cashbox({
    this.id,
    required this.usd,
    required this.tryCurrency,
    required this.syp,
  });

  factory Cashbox.fromMap(Map<String, dynamic> map) {
    return Cashbox(
      id: map['id'] as int?,
      usd: (map['usd'] as num).toDouble(),
      tryCurrency: (map['try'] as num).toDouble(),
      syp: (map['syp'] as num).toDouble(),
    );
  }

  Map<String, dynamic> toMap() {
    return {'id': id, 'usd': usd, 'try': tryCurrency, 'syp': syp};
  }

  Cashbox copyWith({int? id, double? usd, double? tryCurrency, double? syp}) {
    return Cashbox(
      id: id ?? this.id,
      usd: usd ?? this.usd,
      tryCurrency: tryCurrency ?? this.tryCurrency,
      syp: syp ?? this.syp,
    );
  }
}
