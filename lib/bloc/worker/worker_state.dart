import 'package:equatable/equatable.dart';
import 'package:ls/models/worker.dart';
import 'package:ls/models/worker_transaction.dart';

abstract class WorkerState extends Equatable {
  const WorkerState();

  @override
  List<Object?> get props => [];
}

class WorkerInitial extends WorkerState {}

class WorkerLoading extends WorkerState {}

class WorkerLoaded extends WorkerState {
  final List<Worker> workers;
  final Map<int, List<WorkerTransaction>> workerTransactions;

  const WorkerLoaded({required this.workers, required this.workerTransactions});

  @override
  List<Object?> get props => [workers, workerTransactions];

  WorkerLoaded copyWith({
    List<Worker>? workers,
    Map<int, List<WorkerTransaction>>? workerTransactions,
  }) {
    return WorkerLoaded(
      workers: workers ?? this.workers,
      workerTransactions: workerTransactions ?? this.workerTransactions,
    );
  }
}

class WorkerError extends WorkerState {
  final String message;

  const WorkerError(this.message);

  @override
  List<Object?> get props => [message];
}
