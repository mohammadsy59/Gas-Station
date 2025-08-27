import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:ls/db_helper.dart';
import 'package:ls/models/pump.dart';
import 'package:ls/models/fuel_sale.dart';
import 'package:ls/utils/pump_counter_utils.dart';
import 'shift_event.dart';
import 'shift_state.dart';

class ShiftBloc extends Bloc<ShiftEvent, ShiftState> {
  ShiftBloc() : super(const ShiftState()) {
    on<LoadShiftData>(_onLoadShiftData);
    on<UpdatePumpCounter>(_onUpdatePumpCounter);
    on<UpdateCurrency>(_onUpdateCurrency);
    on<UpdateDiscount>(_onUpdateDiscount);
    on<SelectWorker>(_onSelectWorker);
    on<SubmitShift>(_onSubmitShift);
  }

  Future<void> _onLoadShiftData(
    LoadShiftData event,
    Emitter<ShiftState> emit,
  ) async {
    emit(state.copyWith(loading: true));
    try {
      // Normalize pump field names
      final pumpsRaw = await DBHelper.queryAll('pumps');
      final pumps =
          pumpsRaw.map((pump) {
            return {
              ...pump,
              'connectedTankId':
                  pump['connectedTankId'] ?? pump['connected_tankID'],
            };
          }).toList();
      final workers = await DBHelper.queryAll('workers');
      final tanks = await DBHelper.queryAll('tanks');

      // Initialize previous counters
      final previousCounters = {
        for (var pump in pumps)
          (pump['id'] as num?)?.toInt() ?? 0:
              (pump['digital_counter'] as num?)?.toDouble() ?? 0.0,
      };

      // Initialize current counters with previous values
      final currentCounters = Map<int, double>.from(previousCounters);

      // Initialize fuel prices based on selected currency
      final fuelPrices = {
        for (var tank in tanks)
          (tank['id'] as num?)?.toInt() ?? 0: _getFuelPriceForCurrency(
            tank,
            state.selectedCurrency,
          ),
      };

      emit(
        state.copyWith(
          loading: false,
          pumps: pumps,
          workers: workers,
          tanks: tanks,
          previousCounters: previousCounters,
          currentCounters: currentCounters,
          fuelPrices: fuelPrices,
          discount: 0.0, // Reset discount when loading shift data
        ),
      );

      _calculateSales(emit);
    } catch (e) {
      emit(state.copyWith(loading: false, error: e.toString()));
    }
  }

  Future<void> _onUpdatePumpCounter(
    UpdatePumpCounter event,
    Emitter<ShiftState> emit,
  ) async {
    final newCounters = Map<int, double>.from(state.currentCounters);
    newCounters[event.pumpId] = event.newCounter;

    emit(state.copyWith(currentCounters: newCounters));
    _calculateSales(emit);
  }

  Future<void> _onUpdateCurrency(
    UpdateCurrency event,
    Emitter<ShiftState> emit,
  ) async {
    final fuelPrices = {
      for (var tank in state.tanks)
        (tank['id'] as num?)?.toInt() ?? 0: _getFuelPriceForCurrency(
          tank,
          event.currency,
        ),
    };

    emit(
      state.copyWith(selectedCurrency: event.currency, fuelPrices: fuelPrices),
    );

    _calculateSales(emit);
  }

  Future<void> _onUpdateDiscount(
    UpdateDiscount event,
    Emitter<ShiftState> emit,
  ) async {
    emit(state.copyWith(discount: event.discount));
    _calculateSales(emit);
  }

  Future<void> _onSelectWorker(
    SelectWorker event,
    Emitter<ShiftState> emit,
  ) async {
    // Validate worker selection
    final workerExists = state.workers.any(
      (worker) => worker['id'] == event.workerId,
    );

    if (!workerExists) {
      emit(
        state.copyWith(
          selectedWorkerId: event.workerId,
          isWorkerValid: false,
          workerValidationError: 'العامل المحدد غير موجود',
        ),
      );
      return;
    }

    // Check if worker is active (assuming there's an 'active' field)
    final selectedWorker = state.workers.firstWhere(
      (worker) => worker['id'] == event.workerId,
    );

    final isActive =
        selectedWorker['active'] ?? true; // Default to true if no active field

    if (!isActive) {
      emit(
        state.copyWith(
          selectedWorkerId: event.workerId,
          isWorkerValid: false,
          workerValidationError: 'العامل غير نشط',
        ),
      );
      return;
    }

    // Worker is valid
    emit(
      state.copyWith(
        selectedWorkerId: event.workerId,
        isWorkerValid: true,
        workerValidationError: null,
      ),
    );
  }

  Future<void> _onSubmitShift(
    SubmitShift event,
    Emitter<ShiftState> emit,
  ) async {
    // Validate worker selection before submitting
    if (state.selectedWorkerId == null) {
      emit(
        state.copyWith(
          loading: false,
          error: 'يرجى اختيار عامل قبل تسجيل الوردية',
        ),
      );
      return;
    }

    if (!state.isWorkerValid) {
      emit(
        state.copyWith(
          loading: false,
          error: state.workerValidationError ?? 'العامل المحدد غير صالح',
        ),
      );
      return;
    }

    emit(state.copyWith(loading: true));
    try {
      // 1. Create shift record first to get shift ID
      final shiftData = {
        'workerName': event.workerName,
        'date': DateTime.now().toIso8601String(),
        'previousCounters': state.previousCounters.toString(),
        'currentCounters': state.currentCounters.toString(),
        'totalSoldAmount': state.totalSoldAmount,
        'discount': event.discount,
        'finalAmount': state.finalAmount,
        'currency': event.currency,
      };
      final shiftId = await DBHelper.insert('shifts', shiftData);

      // 2. Record individual fuel sales
      final fuelSales = <FuelSale>[];
      final now = DateTime.now().toIso8601String();

      for (var pump in state.pumps) {
        final pumpId = (pump['id'] as num?)?.toInt() ?? 0;
        final previousCounter = state.previousCounters[pumpId] ?? 0.0;
        final currentCounter = state.currentCounters[pumpId] ?? 0.0;
        final soldLiters = PumpCounterUtils.calculateSoldFuel(
          previousCounter,
          currentCounter,
        );

        if (soldLiters > 0) {
          final tankId = (pump['connectedTankId'] as num?)?.toInt() ?? 0;
          final pricePerLitre = state.fuelPrices[tankId] ?? 0.0;
          final totalPrice = soldLiters * pricePerLitre;

          final fuelSale = FuelSale(
            tankId: tankId,
            pumpId: pumpId,
            liters: soldLiters,
            totalPrice: totalPrice,
            currency: event.currency,
            shiftId: shiftId,
            workerId: state.selectedWorkerId,
            saleDate: now,
          );
          fuelSales.add(fuelSale);
        }

        // Update pump counters
        final oldMechanical =
            (pump['mechanical_counter'] as num?)?.toDouble() ?? 0.0;
        await DBHelper.updatePump(
          Pump(
            id: pumpId,
            connectedTankID: pump['connectedTankId'],
            mechanicalCounter: oldMechanical + soldLiters,
            digitalCounter: currentCounter,
          ),
        );
      }

      // 3. Insert all fuel sales
      if (fuelSales.isNotEmpty) {
        await DBHelper.addFuelSales(fuelSales);
      }

      // 4. Create invoice for the shift
      final invoiceData = {
        'type': 'deposit',
        'category': 'shift_sale',
        'amount': state.finalAmount,
        'currency': event.currency,
        'notes': 'Shift sale by ${event.workerName}',
        'timestamp': now,
      };
      await DBHelper.insert('Invoice', invoiceData);

      // 5. Update cashbox
      final cashboxMaps = await DBHelper.queryAll('cashbox');
      if (cashboxMaps.isNotEmpty) {
        final cashbox = cashboxMaps.first;
        final updatedCashbox = Map<String, dynamic>.from(cashbox);

        final finalAmount = state.totalSoldAmount - event.discount;
        switch (event.currency) {
          case 'USD':
            updatedCashbox['usd'] =
                ((cashbox['usd'] as num?)?.toDouble() ?? 0.0) + finalAmount;
            break;
          case 'TRY':
            updatedCashbox['try'] =
                ((cashbox['try'] as num?)?.toDouble() ?? 0.0) + finalAmount;
            break;
          case 'SYP':
            updatedCashbox['syp'] =
                ((cashbox['syp'] as num?)?.toDouble() ?? 0.0) + finalAmount;
            break;
        }

        await DBHelper.update('cashbox', updatedCashbox);
      }

      emit(state.copyWith(loading: false));
      add(LoadShiftData());
    } catch (e) {
      emit(state.copyWith(loading: false, error: e.toString()));
    }
  }

  void _calculateSales(Emitter<ShiftState> emit) {
    final soldFuel = <int, double>{};
    double totalSoldAmount = 0.0;

    for (var pump in state.pumps) {
      final pumpId = (pump['id'] as num?)?.toInt() ?? 0;
      final previousCounter = state.previousCounters[pumpId] ?? 0.0;
      final currentCounter = state.currentCounters[pumpId] ?? 0.0;

      // Calculate sold fuel considering counter reset
      final sold = PumpCounterUtils.calculateSoldFuel(
        previousCounter,
        currentCounter,
      );

      soldFuel[pumpId] = sold;

      // Calculate amount based on fuel price
      final tankId = (pump['connectedTankId'] as num?)?.toInt() ?? 0;
      final price = state.fuelPrices[tankId] ?? 0.0;
      totalSoldAmount += sold * price;
    }

    final finalAmount = totalSoldAmount - state.discount;

    emit(
      state.copyWith(
        soldFuel: soldFuel,
        totalSoldAmount: totalSoldAmount,
        finalAmount: finalAmount,
      ),
    );
  }

  double _getFuelPriceForCurrency(Map<String, dynamic> tank, String currency) {
    switch (currency) {
      case 'USD':
        return (tank['pricePerLitreUSD'] as num?)?.toDouble() ?? 0.0;
      case 'TRY':
        return (tank['pricePerLitreTRY'] as num?)?.toDouble() ?? 0.0;
      case 'SYP':
        return (tank['pricePerLitreSYP'] as num?)?.toDouble() ?? 0.0;
      default:
        return (tank['pricePerLitreUSD'] as num?)?.toDouble() ?? 0.0;
    }
  }
}
