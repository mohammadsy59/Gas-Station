import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';
import '../models/debt.dart';
import '../models/cashbox.dart';
import '../db_helper.dart';
import '../models/customer.dart';
import '../models/customer_debt.dart';

// Events
abstract class DebtsEvent extends Equatable {
  const DebtsEvent();

  @override
  List<Object?> get props => [];
}

class LoadDebtsEvent extends DebtsEvent {}

class AddCustomerEvent extends DebtsEvent {
  final String name;
  final String? phone;
  final String? address;
  final String? notes;

  const AddCustomerEvent({
    required this.name,
    this.phone,
    this.address,
    this.notes,
  });

  @override
  List<Object?> get props => [name, phone, address, notes];
}

class AddCustomerDebtEvent extends DebtsEvent {
  final int customerId;
  final double amount;
  final String currency;
  final String type;
  final String? notes;
  final String? debtType; // 'withdraw' or 'no_withdraw'

  const AddCustomerDebtEvent({
    required this.customerId,
    required this.amount,
    required this.currency,
    required this.type,
    this.notes,
    this.debtType,
  });

  @override
  List<Object?> get props => [
    customerId,
    amount,
    currency,
    type,
    notes,
    debtType,
  ];
}

class UpdateCustomerEvent extends DebtsEvent {
  final Customer customer;

  const UpdateCustomerEvent(this.customer);

  @override
  List<Object?> get props => [customer];
}

class DeleteCustomerEvent extends DebtsEvent {
  final int customerId;

  const DeleteCustomerEvent(this.customerId);

  @override
  List<Object?> get props => [customerId];
}

class LoadCashboxEvent extends DebtsEvent {}

class ExchangeDebtEvent extends DebtsEvent {
  final int customerId;
  final String fromCurrency;
  final double amount;
  final double exchangeRate;
  final String? notes;

  const ExchangeDebtEvent({
    required this.customerId,
    required this.fromCurrency,
    required this.amount,
    required this.exchangeRate,
    this.notes,
  });

  @override
  List<Object?> get props => [
    customerId,
    fromCurrency,
    amount,
    exchangeRate,
    notes,
  ];
}

// States
abstract class DebtsState extends Equatable {
  const DebtsState();

  @override
  List<Object?> get props => [];
}

class DebtsInitial extends DebtsState {}

class DebtsLoading extends DebtsState {}

class DebtsLoaded extends DebtsState {
  final List<Customer> customers;
  final Map<int, List<CustomerDebt>> customerDebts;
  final Cashbox cashbox;

  const DebtsLoaded({
    required this.customers,
    required this.customerDebts,
    required this.cashbox,
  });

  DebtsLoaded copyWith({
    List<Customer>? customers,
    Map<int, List<CustomerDebt>>? customerDebts,
    Cashbox? cashbox,
  }) {
    return DebtsLoaded(
      customers: customers ?? this.customers,
      customerDebts: customerDebts ?? this.customerDebts,
      cashbox: cashbox ?? this.cashbox,
    );
  }

  @override
  List<Object?> get props => [customers, customerDebts, cashbox];
}

class DebtsError extends DebtsState {
  final String message;

  const DebtsError(this.message);

  @override
  List<Object?> get props => [message];
}

class DebtsActionSuccess extends DebtsState {
  final String message;
  final Debt? debt;

  const DebtsActionSuccess(this.message, {this.debt});

  @override
  List<Object?> get props => [message, debt];
}

class DebtsActionFailure extends DebtsState {
  final String message;

  const DebtsActionFailure(this.message);

  @override
  List<Object?> get props => [message];
}

class CashboxLoaded extends DebtsState {
  final Cashbox cashbox;

  const CashboxLoaded(this.cashbox);

  @override
  List<Object?> get props => [cashbox];
}

// Bloc
class DebtsBloc extends Bloc<DebtsEvent, DebtsState> {
  // ignore: unused_field
  final DBHelper _databaseHelper;

  DebtsBloc(this._databaseHelper) : super(DebtsInitial()) {
    on<LoadDebtsEvent>(_onLoadDebts);
    on<AddCustomerEvent>(_onAddCustomer);
    on<AddCustomerDebtEvent>(_onAddCustomerDebt);
    on<UpdateCustomerEvent>(_onUpdateCustomer);
    on<DeleteCustomerEvent>(_onDeleteCustomer);
    on<LoadCashboxEvent>(_onLoadCashbox);
    on<ExchangeDebtEvent>(_onExchangeDebt);
  }

  Future<void> _onLoadDebts(
    LoadDebtsEvent event,
    Emitter<DebtsState> emit,
  ) async {
    emit(DebtsLoading());
    try {
      final db = await DBHelper.database;
      final customers = await db.query('customers');
      final customerList =
          customers.map((map) => Customer.fromMap(map)).toList();

      final debts = await db.query('customer_debts');
      final debtList = debts.map((map) => CustomerDebt.fromMap(map)).toList();

      final customerDebts = <int, List<CustomerDebt>>{};
      for (var debt in debtList) {
        customerDebts.putIfAbsent(debt.customerId, () => []).add(debt);
      }

      final cashboxData = await db.query('cashbox', limit: 1);
      Cashbox? cashbox;
      if (cashboxData.isNotEmpty) {
        cashbox = Cashbox.fromMap(cashboxData.first);
      } else {
        cashbox = const Cashbox(usd: 0, tryCurrency: 0, syp: 0);
      }

      emit(
        DebtsLoaded(
          customers: customerList,
          customerDebts: customerDebts,
          cashbox: cashbox,
        ),
      );
    } catch (e) {
      emit(DebtsError(e.toString()));
    }
  }

  Future<void> _onAddCustomer(
    AddCustomerEvent event,
    Emitter<DebtsState> emit,
  ) async {
    try {
      final db = await DBHelper.database;
      await db.insert('customers', {
        'name': event.name,
        'phone': event.phone,
        'address': event.address,
        'notes': event.notes,
        'total_debt_usd': 0.0,
        'total_debt_try': 0.0,
        'total_debt_syp': 0.0,
      });

      add(LoadDebtsEvent());
    } catch (e) {
      emit(DebtsError(e.toString()));
    }
  }

  Future<void> _recalculateAndUpdateCustomerSummary(int customerId) async {
    final db = await DBHelper.database;
    final debts = await db.query(
      'customer_debts',
      where: 'customer_id = ?',
      whereArgs: [customerId],
    );
    double usd = 0.0, tryAmount = 0.0, syp = 0.0;
    for (final debt in debts) {
      final amount = (debt['amount'] as num?)?.toDouble() ?? 0.0;
      final type = debt['type'] as String?;
      final currency = debt['currency'] as String?;
      final sign = type == 'add' ? 1 : -1;
      switch (currency) {
        case 'USD':
          usd += sign * amount;
          break;
        case 'TRY':
          tryAmount += sign * amount;
          break;
        case 'SYP':
          syp += sign * amount;
          break;
      }
    }
    await db.update(
      'customers',
      {
        'total_debt_usd': usd,
        'total_debt_try': tryAmount,
        'total_debt_syp': syp,
      },
      where: 'id = ?',
      whereArgs: [customerId],
    );
  }

  Future<void> _onAddCustomerDebt(
    AddCustomerDebtEvent event,
    Emitter<DebtsState> emit,
  ) async {
    try {
      final db = await DBHelper.database;

      // Insert debt record
      await db.insert('customer_debts', {
        'customer_id': event.customerId,
        'amount': event.amount,
        'currency': event.currency,
        'date': DateTime.now().toIso8601String(),
        'type': event.type,
        'notes': event.notes,
      });

      // Update customer's total debt
      final customer = await db.query(
        'customers',
        where: 'id = ?',
        whereArgs: [event.customerId],
      );

      if (customer.isNotEmpty) {
        final currentCustomer = Customer.fromMap(customer.first);
        final multiplier = event.type == 'add' ? 1 : -1;
        final amount = event.amount * multiplier;

        Map<String, dynamic> updates = {};
        switch (event.currency) {
          case 'USD':
            updates['total_debt_usd'] = currentCustomer.totalDebtUsd + amount;
            break;
          case 'TRY':
            updates['total_debt_try'] = currentCustomer.totalDebtTry + amount;
            break;
          case 'SYP':
            updates['total_debt_syp'] = currentCustomer.totalDebtSyp + amount;
            break;
        }

        await db.update(
          'customers',
          updates,
          where: 'id = ?',
          whereArgs: [event.customerId],
        );

        // Only update cashbox if debtType is 'withdraw' and type is 'add'
        if (event.type == 'add' && event.debtType == 'withdraw') {
          final cashboxData = await db.query('cashbox', limit: 1);
          if (cashboxData.isNotEmpty) {
            final currentCashbox = Cashbox.fromMap(cashboxData.first);
            double newUsd = currentCashbox.usd;
            double newTry = currentCashbox.tryCurrency;
            double newSyp = currentCashbox.syp;
            switch (event.currency) {
              case 'USD':
                newUsd -= event.amount;
                break;
              case 'TRY':
                newTry -= event.amount;
                break;
              case 'SYP':
                newSyp -= event.amount;
                break;
            }
            await db.update(
              'cashbox',
              {'usd': newUsd, 'try': newTry, 'syp': newSyp},
              where: 'id = ?',
              whereArgs: [currentCashbox.id],
            );
            // Add withdrawal invoice
            await db.insert('Invoice', {
              'type': 'withdraw',
              'category': 'customer debt',
              'amount': event.amount,
              'currency': event.currency,
              'notes': event.notes ?? 'سحب دين نقدي للعميل',
              'timestamp': DateTime.now().toIso8601String(),
            });
          }
        }
        // If customer pays debt, add to cashbox and create deposit invoice
        if (event.type == 'pay') {
          final cashboxData = await db.query('cashbox', limit: 1);
          if (cashboxData.isNotEmpty) {
            final currentCashbox = Cashbox.fromMap(cashboxData.first);
            double newUsd = currentCashbox.usd;
            double newTry = currentCashbox.tryCurrency;
            double newSyp = currentCashbox.syp;
            switch (event.currency) {
              case 'USD':
                newUsd += event.amount;
                break;
              case 'TRY':
                newTry += event.amount;
                break;
              case 'SYP':
                newSyp += event.amount;
                break;
            }
            await db.update(
              'cashbox',
              {'usd': newUsd, 'try': newTry, 'syp': newSyp},
              where: 'id = ?',
              whereArgs: [currentCashbox.id],
            );
            // Add deposit invoice with customer name and notes
            await db.insert('Invoice', {
              'type': 'deposit',
              'category': 'customer debt',
              'amount': event.amount,
              'currency': event.currency,
              'customer_name': currentCustomer.name,
              'notes':
                  (event.notes != null && event.notes!.isNotEmpty)
                      ? event.notes
                      : 'تسديد دين من العميل: ${currentCustomer.name}',
              'timestamp': DateTime.now().toIso8601String(),
            });
          }
        }
      }

      add(LoadDebtsEvent());
      await _recalculateAndUpdateCustomerSummary(event.customerId);
    } catch (e) {
      emit(DebtsError(e.toString()));
    }
  }

  Future<void> _onUpdateCustomer(
    UpdateCustomerEvent event,
    Emitter<DebtsState> emit,
  ) async {
    try {
      final db = await DBHelper.database;
      await db.update(
        'customers',
        event.customer.toMap(),
        where: 'id = ?',
        whereArgs: [event.customer.id],
      );

      add(LoadDebtsEvent());
    } catch (e) {
      emit(DebtsError(e.toString()));
    }
  }

  Future<void> _onDeleteCustomer(
    DeleteCustomerEvent event,
    Emitter<DebtsState> emit,
  ) async {
    try {
      final db = await DBHelper.database;
      await db.delete(
        'customers',
        where: 'id = ?',
        whereArgs: [event.customerId],
      );

      await db.delete(
        'customer_debts',
        where: 'customer_id = ?',
        whereArgs: [event.customerId],
      );

      add(LoadDebtsEvent());
    } catch (e) {
      emit(DebtsError(e.toString()));
    }
  }

  Future<void> _onLoadCashbox(
    LoadCashboxEvent event,
    Emitter<DebtsState> emit,
  ) async {
    try {
      final db = await DBHelper.database;
      final cashboxData = await db.query('cashbox');

      if (cashboxData.isEmpty) {
        emit(DebtsError('لم يتم العثور على بيانات الصندوق'));
        return;
      }

      final cashbox = Cashbox.fromMap(cashboxData.first);

      // If we already have a loaded state, update it with the cashbox
      if (state is DebtsLoaded) {
        final currentState = state as DebtsLoaded;
        emit(currentState.copyWith(cashbox: cashbox));
      } else {
        emit(CashboxLoaded(cashbox));
      }
    } catch (e) {
      emit(DebtsError('Failed to load cashbox: $e'));
    }
  }

  Future<void> _onExchangeDebt(
    ExchangeDebtEvent event,
    Emitter<DebtsState> emit,
  ) async {
    try {
      final db = await DBHelper.database;
      final usdAmount = event.amount / event.exchangeRate;

      // Start a transaction
      await db.transaction((txn) async {
        // Get customer's current debt
        final customer = await txn.query(
          'customers',
          where: 'id = ?',
          whereArgs: [event.customerId],
        );

        if (customer.isEmpty) {
          throw Exception('Customer not found');
        }

        final currentCustomer = Customer.fromMap(customer.first);
        double currentDebt = 0.0;
        String debtColumn = '';

        // Get current debt in the source currency
        switch (event.fromCurrency) {
          case 'USD':
            currentDebt = currentCustomer.totalDebtUsd;
            debtColumn = 'total_debt_usd';
            break;
          case 'TRY':
            currentDebt = currentCustomer.totalDebtTry;
            debtColumn = 'total_debt_try';
            break;
          case 'SYP':
            currentDebt = currentCustomer.totalDebtSyp;
            debtColumn = 'total_debt_syp';
            break;
        }

        // Check if customer has enough debt to exchange
        if (currentDebt < event.amount) {
          throw Exception('Insufficient debt to exchange');
        }

        // Record the exchange transaction
        await txn.insert('customer_debts', {
          'customer_id': event.customerId,
          'amount': event.amount,
          'currency': event.fromCurrency,
          'date': DateTime.now().toIso8601String(),
          'type': 'exchange',
          'notes':
              event.notes ??
              'تم تحويل الدين من ${event.amount} ${event.fromCurrency} إلى ${usdAmount.toStringAsFixed(2)} USD (سعر الصرف: ${event.exchangeRate})',
        });

        // Update customer's total debts
        final updates = {
          debtColumn: currentDebt - event.amount,
          'total_debt_usd': currentCustomer.totalDebtUsd + usdAmount,
        };

        await txn.update(
          'customers',
          updates,
          where: 'id = ?',
          whereArgs: [event.customerId],
        );
      });

      add(LoadDebtsEvent());
    } catch (e) {
      emit(DebtsError(e.toString()));
    }
  }
}
