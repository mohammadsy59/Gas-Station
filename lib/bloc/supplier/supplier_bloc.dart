import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:ls/db_helper.dart';
import 'supplier_event.dart';
import 'supplier_state.dart';

class SupplierBloc extends Bloc<SupplierEvent, SupplierState> {
  SupplierBloc() : super(const SupplierState()) {
    on<LoadSuppliers>(_onLoadSuppliers);
    on<SearchSuppliers>(_onSearchSuppliers);
    on<AddSupplier>(_onAddSupplier);
    on<UpdateSupplier>(_onUpdateSupplier);
    on<DeleteSupplier>(_onDeleteSupplier);
    on<AddSupplierDebt>(_onAddSupplierDebt);
    on<LoadSupplierDebts>(_onLoadSupplierDebts);
  }

  Future<void> _onLoadSuppliers(
    LoadSuppliers event,
    Emitter<SupplierState> emit,
  ) async {
    emit(state.copyWith(loading: true));
    try {
      final suppliers = await DBHelper.queryAll('suppliers');
      final supplierDebts = await DBHelper.queryAll('supplier_debts');
      emit(
        state.copyWith(
          loading: false,
          suppliers: suppliers,
          supplierDebts: supplierDebts,
        ),
      );
    } catch (e) {
      emit(state.copyWith(loading: false, error: e.toString()));
    }
  }

  Future<void> _onSearchSuppliers(
    SearchSuppliers event,
    Emitter<SupplierState> emit,
  ) async {
    emit(state.copyWith(loading: true, searchQuery: event.query));
    final suppliers = await DBHelper.getSuppliers(search: event.query);
    emit(state.copyWith(loading: false, suppliers: suppliers));
  }

  Future<void> _onAddSupplier(
    AddSupplier event,
    Emitter<SupplierState> emit,
  ) async {
    emit(state.copyWith(loading: true));
    try {
      final supplierData = {
        ...event.data,
        'total_debt_usd': 0.0,
        'total_debt_try': 0.0,
        'total_debt_syp': 0.0,
      };
      await DBHelper.insert('suppliers', supplierData);
      add(LoadSuppliers());
    } catch (e) {
      emit(state.copyWith(loading: false, error: e.toString()));
    }
  }

  Future<void> _onUpdateSupplier(
    UpdateSupplier event,
    Emitter<SupplierState> emit,
  ) async {
    emit(state.copyWith(loading: true));
    try {
      await DBHelper.update(
        'suppliers',
        event.data,
        where: 'id = ?',
        whereArgs: [event.supplierId],
      );
      add(LoadSuppliers());
    } catch (e) {
      emit(state.copyWith(loading: false, error: e.toString()));
    }
  }

  Future<void> _onDeleteSupplier(
    DeleteSupplier event,
    Emitter<SupplierState> emit,
  ) async {
    emit(state.copyWith(loading: true));
    try {
      await DBHelper.delete(
        'suppliers',
        where: 'id = ?',
        whereArgs: [event.supplierId],
      );
      await DBHelper.delete(
        'supplier_debts',
        where: 'supplier_id = ?',
        whereArgs: [event.supplierId],
      );
      add(LoadSuppliers());
    } catch (e) {
      emit(state.copyWith(loading: false, error: e.toString()));
    }
  }

  Future<void> _onAddSupplierDebt(
    AddSupplierDebt event,
    Emitter<SupplierState> emit,
  ) async {
    emit(state.copyWith(loading: true));
    try {
      // 1. Add debt record
      final debtData = {
        'supplier_id': event.supplierId,
        'amount': event.amount,
        'currency': event.currency,
        'type': event.type,
        'notes': event.notes,
        'date': DateTime.now().toIso8601String(),
      };
      await DBHelper.insert('supplier_debts', debtData);

      // 2. Update supplier total debt
      final supplier =
          (await DBHelper.queryAll(
            'suppliers',
            where: 'id = ?',
            whereArgs: [event.supplierId],
          )).first;
      final updatedSupplier = Map<String, dynamic>.from(supplier);

      switch (event.currency) {
        case 'USD':
          updatedSupplier['total_debt_usd'] =
              ((supplier['total_debt_usd'] as num?)?.toDouble() ?? 0.0) +
              (event.type == 'add' ? event.amount : -event.amount);
          break;
        case 'TRY':
          updatedSupplier['total_debt_try'] =
              ((supplier['total_debt_try'] as num?)?.toDouble() ?? 0.0) +
              (event.type == 'add' ? event.amount : -event.amount);
          break;
        case 'SYP':
          updatedSupplier['total_debt_syp'] =
              ((supplier['total_debt_syp'] as num?)?.toDouble() ?? 0.0) +
              (event.type == 'add' ? event.amount : -event.amount);
          break;
      }

      await DBHelper.update(
        'suppliers',
        updatedSupplier,
        where: 'id = ?',
        whereArgs: [event.supplierId],
      );

      // 3. Update cashbox ONLY if paying debt (not when adding debt)
      if (event.type == 'pay') {
        final cashbox = (await DBHelper.queryAll('cashbox')).first;
        final updatedCashbox = Map<String, dynamic>.from(cashbox);

        switch (event.currency) {
          case 'USD':
            updatedCashbox['usd'] =
                ((cashbox['usd'] as num?)?.toDouble() ?? 0.0) - event.amount;
            break;
          case 'TRY':
            updatedCashbox['try'] =
                ((cashbox['try'] as num?)?.toDouble() ?? 0.0) - event.amount;
            break;
          case 'SYP':
            updatedCashbox['syp'] =
                ((cashbox['syp'] as num?)?.toDouble() ?? 0.0) - event.amount;
            break;
        }

        await DBHelper.update('cashbox', updatedCashbox);
        // NOTE: You must trigger context.read<CashboxBloc>().add(LoadCashbox()) from the UI after AddSupplierDebt for the UI to update.
      }

      // 4. Create invoice ONLY when paying debt (not when adding debt)
      if (event.type == 'pay') {
        final invoiceData = {
          'type': 'withdraw',
          'category': 'supplier',
          'amount': event.amount,
          'currency': event.currency,
          'notes': event.notes ?? 'دفعة مورد',
          'timestamp': DateTime.now().toIso8601String(),
        };
        await DBHelper.insert('Invoice', invoiceData);
      }

      add(LoadSuppliers());
    } catch (e) {
      emit(state.copyWith(loading: false, error: e.toString()));
    }
    add(LoadSupplierDebts(event.supplierId));
  }

  Future<void> _onLoadSupplierDebts(
    LoadSupplierDebts event,
    Emitter<SupplierState> emit,
  ) async {
    emit(state.copyWith(loading: true));
    final debts = await DBHelper.getSupplierDebts(event.supplierId);
    emit(state.copyWith(loading: false, supplierDebts: debts));
  }
}
