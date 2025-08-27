import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:ls/bloc/worker/worker_event.dart';
import 'package:ls/bloc/worker/worker_state.dart';
import 'package:ls/bloc/cashbox/cashbox_bloc.dart';
import 'package:ls/bloc/cashbox/cashbox_event.dart';
import 'package:ls/db_helper.dart';
import 'package:ls/models/worker.dart';
import 'package:ls/models/worker_transaction.dart';
import 'package:ls/models/invoice.dart';

class WorkerBloc extends Bloc<WorkerEvent, WorkerState> {
  WorkerBloc() : super(WorkerInitial()) {
    on<LoadWorkers>(_onLoadWorkers);
    on<AddWorker>(_onAddWorker);
    on<UpdateWorker>(_onUpdateWorker);
    on<DeleteWorker>(_onDeleteWorker);
    on<PaySalary>(_onPaySalary);
    on<AddAdvance>(_onAddAdvance);
    on<AddDiscount>(_onAddDiscount);
    on<LoadWorkerTransactions>(_onLoadWorkerTransactions);
    on<ClearWorkerAdvances>(_onClearWorkerAdvances);
    on<ClearWorkerDiscounts>(_onClearWorkerDiscounts);
  }

  Future<void> _onLoadWorkers(
    LoadWorkers event,
    Emitter<WorkerState> emit,
  ) async {
    try {
      emit(WorkerLoading());
      final workers = await DBHelper.getWorkers();
      final transactions = await DBHelper.getWorkerTransactions();

      // Group transactions by worker ID
      final Map<int, List<WorkerTransaction>> workerTransactions = {};
      for (final transaction in transactions) {
        if (!workerTransactions.containsKey(transaction.workerId)) {
          workerTransactions[transaction.workerId] = [];
        }
        workerTransactions[transaction.workerId]!.add(transaction);
      }

      emit(
        WorkerLoaded(workers: workers, workerTransactions: workerTransactions),
      );
    } catch (e) {
      emit(WorkerError('فشل في تحميل العمال: $e'));
    }
  }

  Future<void> _onAddWorker(AddWorker event, Emitter<WorkerState> emit) async {
    try {
      final currentState = state;
      if (currentState is WorkerLoaded) {
        final newWorker = await DBHelper.addWorker(event.worker);
        final updatedWorkers = [...currentState.workers, newWorker];
        emit(currentState.copyWith(workers: updatedWorkers));
      }
    } catch (e) {
      emit(WorkerError('فشل في إضافة العامل: $e'));
    }
  }

  Future<void> _onUpdateWorker(
    UpdateWorker event,
    Emitter<WorkerState> emit,
  ) async {
    try {
      final currentState = state;
      if (currentState is WorkerLoaded) {
        await DBHelper.updateWorker(event.id, event.data);
        final updatedWorkers =
            currentState.workers.map((worker) {
              if (worker.id == event.id) {
                return worker.copyWith(
                  name: event.data['name'] ?? worker.name,
                  phone: event.data['phone'] ?? worker.phone,
                  address: event.data['address'] ?? worker.address,
                  notes: event.data['notes'] ?? worker.notes,
                  salaryUsd:
                      (event.data['salary_usd'] ?? worker.salaryUsd).toDouble(),
                  salaryTry:
                      (event.data['salary_try'] ?? worker.salaryTry).toDouble(),
                  salarySyp:
                      (event.data['salary_syp'] ?? worker.salarySyp).toDouble(),
                );
              }
              return worker;
            }).toList();
        emit(currentState.copyWith(workers: updatedWorkers));
      }
    } catch (e) {
      emit(WorkerError('فشل في تحديث العامل: $e'));
    }
  }

  Future<void> _onDeleteWorker(
    DeleteWorker event,
    Emitter<WorkerState> emit,
  ) async {
    try {
      final currentState = state;
      if (currentState is WorkerLoaded) {
        await DBHelper.deleteWorker(event.id);
        final updatedWorkers =
            currentState.workers
                .where((worker) => worker.id != event.id)
                .toList();
        emit(currentState.copyWith(workers: updatedWorkers));
      }
    } catch (e) {
      emit(WorkerError('فشل في حذف العامل: $e'));
    }
  }

  Future<void> _onPaySalary(PaySalary event, Emitter<WorkerState> emit) async {
    try {
      final currentState = state;
      if (currentState is WorkerLoaded) {
        // Check cashbox balance
        final cashboxState = await _getCashboxState();
        double available = 0.0;
        switch (event.currency) {
          case 'USD':
            available = cashboxState['usd'] ?? 0.0;
            break;
          case 'TRY':
            available = cashboxState['tryAmount'] ?? 0.0;
            break;
          case 'SYP':
            available = cashboxState['syp'] ?? 0.0;
            break;
        }

        if (available < event.amount) {
          emit(WorkerError('الرصيد غير كاف في الصندوق'));
          return;
        }

        // Create transaction
        final transaction = WorkerTransaction(
          workerId: event.workerId,
          type: 'salary',
          amount: event.amount,
          currency: event.currency,
          notes: event.notes,
          date: DateTime.now(),
        );

        await DBHelper.addWorkerTransaction(transaction);

        // Update worker's last salary date
        final worker = currentState.workers.firstWhere(
          (w) => w.id == event.workerId,
        );
        await DBHelper.updateWorker(event.workerId, {
          'last_salary_date': DateTime.now().toIso8601String(),
        });

        // Remove money from cashbox
        await DBHelper.removeMoney(event.currency, event.amount);

        // Add invoice for salary payment
        await DBHelper.addinvoice(
          Invoice(
            type: 'withdraw',
            category: 'worker salary',
            amount: event.amount,
            currency: event.currency,
            notes: 'دفع راتب للعامل: ${worker.name}',
            timestamp: DateTime.now(),
          ),
        );

        // Reload workers and transactions
        add(LoadWorkers());
      }
    } catch (e) {
      emit(WorkerError('فشل في دفع الراتب: $e'));
    }
  }

  Future<void> _onAddAdvance(
    AddAdvance event,
    Emitter<WorkerState> emit,
  ) async {
    try {
      final currentState = state;
      if (currentState is WorkerLoaded) {
        // Check cashbox balance
        final cashboxState = await _getCashboxState();
        double available = 0.0;
        switch (event.currency) {
          case 'USD':
            available = cashboxState['usd'] ?? 0.0;
            break;
          case 'TRY':
            available = cashboxState['tryAmount'] ?? 0.0;
            break;
          case 'SYP':
            available = cashboxState['syp'] ?? 0.0;
            break;
        }

        if (available < event.amount) {
          emit(WorkerError('الرصيد غير كاف في الصندوق'));
          return;
        }

        // Create transaction
        final transaction = WorkerTransaction(
          workerId: event.workerId,
          type: 'advance',
          amount: event.amount,
          currency: event.currency,
          reason: event.reason,
          notes: event.notes,
          date: DateTime.now(),
        );

        await DBHelper.addWorkerTransaction(transaction);

        // Update worker's total advance
        final worker = currentState.workers.firstWhere(
          (w) => w.id == event.workerId,
        );
        double newTotalAdvance = 0.0;
        switch (event.currency) {
          case 'USD':
            newTotalAdvance = worker.totalAdvanceUsd + event.amount;
            await DBHelper.updateWorker(event.workerId, {
              'total_advance_usd': newTotalAdvance,
            });
            break;
          case 'TRY':
            newTotalAdvance = worker.totalAdvanceTry + event.amount;
            await DBHelper.updateWorker(event.workerId, {
              'total_advance_try': newTotalAdvance,
            });
            break;
          case 'SYP':
            newTotalAdvance = worker.totalAdvanceSyp + event.amount;
            await DBHelper.updateWorker(event.workerId, {
              'total_advance_syp': newTotalAdvance,
            });
            break;
        }

        // Remove money from cashbox
        await DBHelper.removeMoney(event.currency, event.amount);

        // Add invoice for advance payment
        await DBHelper.addinvoice(
          Invoice(
            type: 'advance_payment',
            category: 'worker',
            amount: event.amount,
            currency: event.currency,
            notes: 'سلفة للعامل: ${worker.name} - ${event.reason ?? ''}',
            timestamp: DateTime.now(),
          ),
        );

        // Reload workers and transactions
        add(LoadWorkers());
      }
    } catch (e) {
      emit(WorkerError('فشل في إضافة السلفة: $e'));
    }
  }

  Future<void> _onAddDiscount(
    AddDiscount event,
    Emitter<WorkerState> emit,
  ) async {
    try {
      final currentState = state;
      if (currentState is WorkerLoaded) {
        // Create transaction
        final transaction = WorkerTransaction(
          workerId: event.workerId,
          type: 'discount',
          amount: event.amount,
          currency: event.currency,
          reason: event.reason,
          notes: event.notes,
          date: DateTime.now(),
        );

        await DBHelper.addWorkerTransaction(transaction);

        // Update worker's total discount
        final worker = currentState.workers.firstWhere(
          (w) => w.id == event.workerId,
        );
        double newTotalDiscount = 0.0;
        switch (event.currency) {
          case 'USD':
            newTotalDiscount = worker.totalDiscountUsd + event.amount;
            await DBHelper.updateWorker(event.workerId, {
              'total_discount_usd': newTotalDiscount,
            });
            break;
          case 'TRY':
            newTotalDiscount = worker.totalDiscountTry + event.amount;
            await DBHelper.updateWorker(event.workerId, {
              'total_discount_try': newTotalDiscount,
            });
            break;
          case 'SYP':
            newTotalDiscount = worker.totalDiscountSyp + event.amount;
            await DBHelper.updateWorker(event.workerId, {
              'total_discount_syp': newTotalDiscount,
            });
            break;
        }

        // Reload workers and transactions
        add(LoadWorkers());
      }
    } catch (e) {
      emit(WorkerError('فشل في إضافة الخصم: $e'));
    }
  }

  Future<void> _onLoadWorkerTransactions(
    LoadWorkerTransactions event,
    Emitter<WorkerState> emit,
  ) async {
    try {
      final currentState = state;
      if (currentState is WorkerLoaded) {
        final transactions = await DBHelper.getWorkerTransactionsByWorkerId(
          event.workerId,
        );
        final updatedTransactions = Map<int, List<WorkerTransaction>>.from(
          currentState.workerTransactions,
        );
        updatedTransactions[event.workerId] = transactions;
        emit(currentState.copyWith(workerTransactions: updatedTransactions));
      }
    } catch (e) {
      emit(WorkerError('فشل في تحميل معاملات العامل: $e'));
    }
  }

  Future<void> _onClearWorkerAdvances(
    ClearWorkerAdvances event,
    Emitter<WorkerState> emit,
  ) async {
    try {
      final currentState = state;
      if (currentState is WorkerLoaded) {
        // Delete all advance transactions for this worker
        await DBHelper.deleteWorkerTransactionsByType(event.workerId, 'advance');
        
        // Reset worker's total advances to 0
        await DBHelper.updateWorker(event.workerId, {
          'total_advance_usd': 0.0,
          'total_advance_try': 0.0,
          'total_advance_syp': 0.0,
        });
        
        // Reload workers and transactions
        add(LoadWorkers());
      }
    } catch (e) {
      emit(WorkerError('فشل في مسح السلف: \$e'));
    }
  }

  Future<void> _onClearWorkerDiscounts(
    ClearWorkerDiscounts event,
    Emitter<WorkerState> emit,
  ) async {
    try {
      final currentState = state;
      if (currentState is WorkerLoaded) {
        // Delete all discount transactions for this worker
        await DBHelper.deleteWorkerTransactionsByType(event.workerId, 'discount');
        
        // Reset worker's total discounts to 0
        await DBHelper.updateWorker(event.workerId, {
          'total_discount_usd': 0.0,
          'total_discount_try': 0.0,
          'total_discount_syp': 0.0,
        });
        
        // Reload workers and transactions
        add(LoadWorkers());
      }
    } catch (e) {
      emit(WorkerError('فشل في مسح الخصومات: \$e'));
    }
  }

  Future<Map<String, double>> _getCashboxState() async {
    // This would need to be implemented based on your cashbox bloc structure
    // For now, returning a mock state
    return {'usd': 1000.0, 'tryAmount': 5000.0, 'syp': 100000.0};
  }
}
