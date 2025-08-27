import 'package:equatable/equatable.dart';

class ShiftState extends Equatable {
  final bool loading;
  final String? error;
  final List<Map<String, dynamic>> pumps;
  final List<Map<String, dynamic>> workers;
  final List<Map<String, dynamic>> tanks;
  final Map<int, double> currentCounters;
  final Map<int, double> previousCounters;
  final Map<int, double> soldFuel;
  final Map<int, double> fuelPrices;
  final String selectedCurrency;
  final double discount;
  final int? selectedWorkerId;
  final double totalSoldAmount;
  final double finalAmount;
  final bool isWorkerValid;
  final String? workerValidationError;

  const ShiftState({
    this.loading = false,
    this.error,
    this.pumps = const [],
    this.workers = const [],
    this.tanks = const [],
    this.currentCounters = const {},
    this.previousCounters = const {},
    this.soldFuel = const {},
    this.fuelPrices = const {},
    this.selectedCurrency = 'USD',
    this.discount = 0.0,
    this.selectedWorkerId,
    this.totalSoldAmount = 0.0,
    this.finalAmount = 0.0,
    this.isWorkerValid = false,
    this.workerValidationError,
  });

  ShiftState copyWith({
    bool? loading,
    String? error,
    List<Map<String, dynamic>>? pumps,
    List<Map<String, dynamic>>? workers,
    List<Map<String, dynamic>>? tanks,
    Map<int, double>? currentCounters,
    Map<int, double>? previousCounters,
    Map<int, double>? soldFuel,
    Map<int, double>? fuelPrices,
    String? selectedCurrency,
    double? discount,
    int? selectedWorkerId,
    double? totalSoldAmount,
    double? finalAmount,
    bool? isWorkerValid,
    String? workerValidationError,
  }) {
    return ShiftState(
      loading: loading ?? this.loading,
      error: error,
      pumps: pumps ?? this.pumps,
      workers: workers ?? this.workers,
      tanks: tanks ?? this.tanks,
      currentCounters: currentCounters ?? this.currentCounters,
      previousCounters: previousCounters ?? this.previousCounters,
      soldFuel: soldFuel ?? this.soldFuel,
      fuelPrices: fuelPrices ?? this.fuelPrices,
      selectedCurrency: selectedCurrency ?? this.selectedCurrency,
      discount: discount ?? this.discount,
      selectedWorkerId: selectedWorkerId ?? this.selectedWorkerId,
      totalSoldAmount: totalSoldAmount ?? this.totalSoldAmount,
      finalAmount: finalAmount ?? this.finalAmount,
      isWorkerValid: isWorkerValid ?? this.isWorkerValid,
      workerValidationError: workerValidationError,
    );
  }

  @override
  List<Object?> get props => [
    loading,
    error,
    pumps,
    workers,
    tanks,
    currentCounters,
    previousCounters,
    soldFuel,
    fuelPrices,
    selectedCurrency,
    discount,
    selectedWorkerId,
    totalSoldAmount,
    finalAmount,
    isWorkerValid,
    workerValidationError,
  ];
}
