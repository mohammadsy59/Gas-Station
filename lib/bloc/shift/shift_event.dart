import 'package:equatable/equatable.dart';

abstract class ShiftEvent extends Equatable {
  const ShiftEvent();

  @override
  List<Object?> get props => [];
}

class LoadShiftData extends ShiftEvent {}

class UpdatePumpCounter extends ShiftEvent {
  final int pumpId;
  final double newCounter;

  const UpdatePumpCounter({required this.pumpId, required this.newCounter});

  @override
  List<Object?> get props => [pumpId, newCounter];
}

class UpdateCurrency extends ShiftEvent {
  final String currency;

  const UpdateCurrency(this.currency);

  @override
  List<Object?> get props => [currency];
}

class UpdateDiscount extends ShiftEvent {
  final double discount;

  const UpdateDiscount(this.discount);

  @override
  List<Object?> get props => [discount];
}

class SelectWorker extends ShiftEvent {
  final int workerId;

  const SelectWorker(this.workerId);

  @override
  List<Object?> get props => [workerId];
}

class SubmitShift extends ShiftEvent {
  final String workerName;
  final double discount;
  final String currency;

  const SubmitShift({
    required this.workerName,
    required this.discount,
    required this.currency,
  });

  @override
  List<Object?> get props => [workerName, discount, currency];
}
