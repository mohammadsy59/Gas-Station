import 'package:equatable/equatable.dart';

abstract class CashboxEvent extends Equatable {
  @override
  List<Object?> get props => [];
}

class LoadCashbox extends CashboxEvent {}

class UpdateCashbox extends CashboxEvent {
  final double usd;
  final double tryAmount;
  final double syp;

  UpdateCashbox({
    required this.usd,
    required this.tryAmount,
    required this.syp,
  });

  @override
  List<Object?> get props => [usd, tryAmount, syp];
}

// Add this new event class to your existing events
class ExchangeMoney extends CashboxEvent {
  final String fromCurrency;
  final String toCurrency;
  final double amount;

  ExchangeMoney(this.fromCurrency, this.toCurrency, this.amount);

  @override
  List<Object?> get props => [fromCurrency, toCurrency, amount];
}

class LoadCashboxAfterDispense extends CashboxEvent {}
