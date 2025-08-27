import 'package:equatable/equatable.dart';
import 'package:ls/models/worker.dart';
import 'package:ls/models/worker_transaction.dart';

abstract class WorkerEvent extends Equatable {
  const WorkerEvent();

  @override
  List<Object?> get props => [];
}

class LoadWorkers extends WorkerEvent {}

class AddWorker extends WorkerEvent {
  final Worker worker;

  const AddWorker(this.worker);

  @override
  List<Object?> get props => [worker];
}

class UpdateWorker extends WorkerEvent {
  final int id;
  final Map<String, dynamic> data;

  const UpdateWorker(this.id, this.data);

  @override
  List<Object?> get props => [id, data];
}

class DeleteWorker extends WorkerEvent {
  final int id;

  const DeleteWorker(this.id);

  @override
  List<Object?> get props => [id];
}

class PaySalary extends WorkerEvent {
  final int workerId;
  final double amount;
  final String currency;
  final String? notes;

  const PaySalary({
    required this.workerId,
    required this.amount,
    required this.currency,
    this.notes,
  });

  @override
  List<Object?> get props => [workerId, amount, currency, notes];
}

class AddAdvance extends WorkerEvent {
  final int workerId;
  final double amount;
  final String currency;
  final String? reason;
  final String? notes;

  const AddAdvance({
    required this.workerId,
    required this.amount,
    required this.currency,
    this.reason,
    this.notes,
  });

  @override
  List<Object?> get props => [workerId, amount, currency, reason, notes];
}

class AddDiscount extends WorkerEvent {
  final int workerId;
  final double amount;
  final String currency;
  final String reason;
  final String? notes;

  const AddDiscount({
    required this.workerId,
    required this.amount,
    required this.currency,
    required this.reason,
    this.notes,
  });

  @override
  List<Object?> get props => [workerId, amount, currency, reason, notes];
}

class LoadWorkerTransactions extends WorkerEvent {
  final int workerId;

  const LoadWorkerTransactions(this.workerId);

  @override
  List<Object?> get props => [workerId];
}

class ClearWorkerAdvances extends WorkerEvent {
  final int workerId;

  const ClearWorkerAdvances(this.workerId);

  @override
  List<Object?> get props => [workerId];
}

class ClearWorkerDiscounts extends WorkerEvent {
  final int workerId;

  const ClearWorkerDiscounts(this.workerId);

  @override
  List<Object?> get props => [workerId];
}
