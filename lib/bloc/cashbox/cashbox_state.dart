import 'package:equatable/equatable.dart';

class CashboxState extends Equatable {
  final double usd;
  final double tryAmount;
  final double syp;
  final bool loading;
  final String? error; // Add this field

  const CashboxState({
    this.usd = 0.0,
    this.tryAmount = 0.0,
    this.syp = 0.0,
    this.loading = false,
    this.error, // Initialize it
  });

  CashboxState copyWith({
    double? usd,
    double? tryAmount,
    double? syp,
    bool? loading,
    String? error, // Add this parameter
  }) {
    return CashboxState(
      usd: usd ?? this.usd,
      tryAmount: tryAmount ?? this.tryAmount,
      syp: syp ?? this.syp,
      loading: loading ?? this.loading,
      error: error, // Pass it to the constructor
    );
  }

  @override
  List<Object?> get props => [usd, tryAmount, syp, loading, error]; // Include in props
}

class CashboxLoaded extends CashboxState {
  final Map<String, dynamic> cashbox;

  CashboxLoaded(this.cashbox)
      : super(
          usd: cashbox['usd'] ?? 0,
          tryAmount: cashbox['try'] ?? 0,
          syp: cashbox['syp'] ?? 0,
          loading: false,
        );

  @override
  List<Object?> get props => [usd, tryAmount, syp, loading, cashbox];
}