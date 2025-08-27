import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';
import '../../db_helper.dart';
import '../../models/invoice.dart';
import '../../models/fuel_sale.dart';
import '../../models/fuel_purchase.dart';

// Events
abstract class ReportsEvent extends Equatable {
  const ReportsEvent();

  @override
  List<Object?> get props => [];
}

class LoadReports extends ReportsEvent {
  final DateTime startDate;
  final DateTime endDate;
  final String period; // 'day', 'month', 'year'

  const LoadReports({
    required this.startDate,
    required this.endDate,
    required this.period,
  });

  @override
  List<Object?> get props => [startDate, endDate, period];
}

// States
abstract class ReportsState extends Equatable {
  const ReportsState();

  @override
  List<Object?> get props => [];
}

class ReportsInitial extends ReportsState {}

class ReportsLoading extends ReportsState {}

class ReportsLoaded extends ReportsState {
  final DateTime startDate;
  final DateTime endDate;
  final String period;

  // Sales data
  final Map<String, Map<String, double>>
  fuelSalesByType; // fuelType -> currency -> amount
  final Map<String, double> totalSalesByCurrency; // currency -> total amount
  final Map<String, double> totalLitresByType; // fuelType -> total litres
  final Map<String, Map<String, double>>
  averageSellPriceByType; // fuelType -> currency -> average sell price

  // Purchase data
  final Map<String, Map<String, double>>
  fuelPurchasesByType; // fuelType -> currency -> amount
  final Map<String, double>
  totalPurchasesByCurrency; // currency -> total amount
  final Map<String, double>
  totalPurchaseLitresByType; // fuelType -> total litres
  final Map<String, Map<String, double>>
  averagePurchasePriceByType; // fuelType -> currency -> average price

  // Profit/Loss data
  final Map<String, double> profitByCurrency; // currency -> profit amount
  final Map<String, double> lossByCurrency; // currency -> loss amount
  final Map<String, double>
  netProfitByCurrency; // currency -> net profit (profit - loss)

  // Debt data
  final Map<String, double> supplierDebtsByCurrency; // currency -> total debt
  final Map<String, double> customerDebtsByCurrency; // currency -> total debt

  // Expenses data
  final Map<String, Map<String, double>>
  expensesByCategory; // category -> currency -> amount
  final Map<String, double>
  totalExpensesByCurrency; // currency -> total expenses
  final Map<String, double> totalDepositByCurrency; // currency -> total deposit

  const ReportsLoaded({
    required this.startDate,
    required this.endDate,
    required this.period,
    required this.fuelSalesByType,
    required this.totalSalesByCurrency,
    required this.totalLitresByType,
    required this.averageSellPriceByType,
    required this.fuelPurchasesByType,
    required this.totalPurchasesByCurrency,
    required this.totalPurchaseLitresByType,
    required this.averagePurchasePriceByType,
    required this.profitByCurrency,
    required this.lossByCurrency,
    required this.netProfitByCurrency,
    required this.supplierDebtsByCurrency,
    required this.customerDebtsByCurrency,
    required this.expensesByCategory,
    required this.totalExpensesByCurrency,
    required this.totalDepositByCurrency,
  });

  @override
  List<Object?> get props => [
    startDate,
    endDate,
    period,
    fuelSalesByType,
    totalSalesByCurrency,
    totalLitresByType,
    averageSellPriceByType,
    fuelPurchasesByType,
    totalPurchasesByCurrency,
    totalPurchaseLitresByType,
    averagePurchasePriceByType,
    profitByCurrency,
    lossByCurrency,
    netProfitByCurrency,
    supplierDebtsByCurrency,
    customerDebtsByCurrency,
    expensesByCategory,
    totalExpensesByCurrency,
    totalDepositByCurrency,
  ];
}

class ReportsError extends ReportsState {
  final String message;

  const ReportsError(this.message);

  @override
  List<Object?> get props => [message];
}

class ReportsBloc extends Bloc<ReportsEvent, ReportsState> {
  ReportsBloc() : super(ReportsInitial()) {
    on<LoadReports>(_onLoadReports);
  }

  Future<void> _onLoadReports(
    LoadReports event,
    Emitter<ReportsState> emit,
  ) async {
    try {
      emit(ReportsLoading());

      final startDate = event.startDate;
      final endDate = event.endDate;

      // Get all invoices in the date range
      final invoices = await _getInvoicesInDateRange(startDate, endDate);
      final totalDepositByCurrency = await _calculateTotalDepositByCurrency(
        invoices,
      );

      // Get tanks for fuel type mapping
      final tanks = await DBHelper.queryAll('tanks');

      // Get fuel sales data from fuel_sales table
      final fuelSales = await _getFuelSalesInDateRange(startDate, endDate);

      // Calculate fuel sales by type and currency
      final fuelSalesByType = await _calculateFuelSalesByType(fuelSales, tanks);
      final totalSalesByCurrency = _calculateTotalByCurrency(fuelSalesByType);
      final totalLitresByType = await _calculateTotalLitresByType(
        fuelSales,
        tanks,
      );
      final averageSellPriceByType = await _calculateAverageSellPriceByType(
        fuelSales,
        tanks,
      );

      // Get fuel purchases data from fuel_purchases table
      final fuelPurchases = await _getFuelPurchasesInDateRange(
        startDate,
        endDate,
      );

      // Calculate fuel purchases by type and currency
      final fuelPurchasesByType = await _calculateFuelPurchasesByType(
        fuelPurchases,
        tanks,
      );
      final totalPurchasesByCurrency = _calculateTotalByCurrency(
        fuelPurchasesByType,
      );
      final totalPurchaseLitresByType =
          await _calculateTotalPurchaseLitresByType(fuelPurchases, tanks);
      final averagePurchasePriceByType =
          await _calculateAveragePurchasePriceByType(fuelPurchases, tanks);

      // Calculate expenses
      final expensesByCategory = await _calculateExpensesByCategory(invoices);
      final totalExpensesByCurrency = _calculateTotalByCurrency(
        expensesByCategory,
      );

      // Calculate profit/loss
      final profitByCurrency = <String, double>{};
      final lossByCurrency = <String, double>{};
      final netProfitByCurrency = <String, double>{};

      for (final currency in ['USD', 'TRY', 'SYP']) {
        final sales = totalSalesByCurrency[currency] ?? 0.0;
        final purchases = totalPurchasesByCurrency[currency] ?? 0.0;
        final expenses = totalExpensesByCurrency[currency] ?? 0.0;

        final grossProfit = sales - purchases;
        final netProfit = grossProfit - expenses;

        profitByCurrency[currency] = grossProfit > 0 ? grossProfit : 0.0;
        lossByCurrency[currency] = grossProfit < 0 ? grossProfit.abs() : 0.0;
        netProfitByCurrency[currency] = netProfit;
      }

      // Calculate debts
      final supplierDebtsByCurrency = await _calculateSupplierDebts();
      final customerDebtsByCurrency = await _calculateCustomerDebts();

      emit(
        ReportsLoaded(
          startDate: startDate,
          endDate: endDate,
          period: event.period,
          fuelSalesByType: fuelSalesByType,
          totalSalesByCurrency: totalSalesByCurrency,
          totalLitresByType: totalLitresByType,
          averageSellPriceByType: averageSellPriceByType,
          fuelPurchasesByType: fuelPurchasesByType,
          totalPurchasesByCurrency: totalPurchasesByCurrency,
          totalPurchaseLitresByType: totalPurchaseLitresByType,
          averagePurchasePriceByType: averagePurchasePriceByType,
          profitByCurrency: profitByCurrency,
          lossByCurrency: lossByCurrency,
          netProfitByCurrency: netProfitByCurrency,
          supplierDebtsByCurrency: supplierDebtsByCurrency,
          customerDebtsByCurrency: customerDebtsByCurrency,
          expensesByCategory: expensesByCategory,
          totalExpensesByCurrency: totalExpensesByCurrency,
          totalDepositByCurrency: totalDepositByCurrency,
        ),
      );
    } catch (e) {
      emit(ReportsError('فشل في تحميل التقارير: $e'));
    }
  }

  Future<List<Invoice>> _getInvoicesInDateRange(
    DateTime startDate,
    DateTime endDate,
  ) async {
    final db = await DBHelper.database;
    final List<Map<String, dynamic>> maps = await db.query(
      'Invoice',
      where: 'timestamp BETWEEN ? AND ?',
      whereArgs: [startDate.toIso8601String(), endDate.toIso8601String()],
    );
    return List.generate(maps.length, (i) => Invoice.fromMap(maps[i]));
  }

  Future<List<FuelSale>> _getFuelSalesInDateRange(
    DateTime startDate,
    DateTime endDate,
  ) async {
    return await DBHelper.getFuelSales(
      startDate: startDate.toIso8601String(),
      endDate: endDate.toIso8601String(),
    );
  }

  Future<List<FuelPurchase>> _getFuelPurchasesInDateRange(
    DateTime startDate,
    DateTime endDate,
  ) async {
    return await DBHelper.getFuelPurchases(
      startDate: startDate.toIso8601String(),
      endDate: endDate.toIso8601String(),
    );
  }

  Future<Map<String, Map<String, double>>> _calculateFuelSalesByType(
    List<FuelSale> fuelSales,
    List<Map<String, dynamic>> tanks,
  ) async {
    final fuelSalesByType = <String, Map<String, double>>{};
    final tankMap = {for (var tank in tanks) tank['id']: tank};

    for (final sale in fuelSales) {
      final tank = tankMap[sale.tankId];
      if (tank != null) {
        final fuelType = tank['fuelType'] as String? ?? 'Unknown';
        if (!fuelSalesByType.containsKey(fuelType)) {
          fuelSalesByType[fuelType] = {'USD': 0.0, 'TRY': 0.0, 'SYP': 0.0};
        }
        fuelSalesByType[fuelType]![sale.currency] =
            (fuelSalesByType[fuelType]![sale.currency] ?? 0.0) +
            sale.totalPrice;
      }
    }

    return fuelSalesByType;
  }

  Future<Map<String, double>> _calculateTotalLitresByType(
    List<FuelSale> fuelSales,
    List<Map<String, dynamic>> tanks,
  ) async {
    final totalLitresByType = <String, double>{};
    final tankMap = {for (var tank in tanks) tank['id']: tank};

    for (final sale in fuelSales) {
      final tank = tankMap[sale.tankId];
      if (tank != null) {
        final fuelType = tank['fuelType'] as String? ?? 'Unknown';
        if (!totalLitresByType.containsKey(fuelType)) {
          totalLitresByType[fuelType] = 0.0;
        }
        totalLitresByType[fuelType] =
            (totalLitresByType[fuelType] ?? 0.0) + sale.liters;
      }
    }

    return totalLitresByType;
  }

  Future<Map<String, Map<String, double>>> _calculateAverageSellPriceByType(
    List<FuelSale> fuelSales,
    List<Map<String, dynamic>> tanks,
  ) async {
    final saleTotals = <String, Map<String, double>>{};
    final saleQuantities = <String, Map<String, double>>{};
    final tankMap = {for (var tank in tanks) tank['id']: tank};

    // Initialize maps for each fuel type and currency
    for (final sale in fuelSales) {
      final tank = tankMap[sale.tankId];
      if (tank != null) {
        final fuelType = tank['fuelType'] as String? ?? 'Unknown';
        if (!saleTotals.containsKey(fuelType)) {
          saleTotals[fuelType] = {'USD': 0.0, 'TRY': 0.0, 'SYP': 0.0};
          saleQuantities[fuelType] = {'USD': 0.0, 'TRY': 0.0, 'SYP': 0.0};
        }
        saleTotals[fuelType]![sale.currency] =
            (saleTotals[fuelType]![sale.currency] ?? 0.0) + sale.totalPrice;
        saleQuantities[fuelType]![sale.currency] =
            (saleQuantities[fuelType]![sale.currency] ?? 0.0) + sale.liters;
      }
    }

    final averagePrices = <String, Map<String, double>>{};
    for (final fuelType in saleTotals.keys) {
      averagePrices[fuelType] = {'USD': 0.0, 'TRY': 0.0, 'SYP': 0.0};
      for (final currency in ['USD', 'TRY', 'SYP']) {
        final total = saleTotals[fuelType]![currency] ?? 0.0;
        final quantity = saleQuantities[fuelType]![currency] ?? 1.0;
        averagePrices[fuelType]![currency] = total / quantity;
      }
    }

    return averagePrices;
  }

  Future<Map<String, Map<String, double>>> _calculateFuelPurchasesByType(
    List<FuelPurchase> fuelPurchases,
    List<Map<String, dynamic>> tanks,
  ) async {
    final fuelPurchasesByType = <String, Map<String, double>>{};
    final tankMap = {for (var tank in tanks) tank['id']: tank};

    for (final purchase in fuelPurchases) {
      final tank = tankMap[purchase.tankId];
      if (tank != null) {
        final fuelType = tank['fuelType'] as String? ?? 'Unknown';
        if (!fuelPurchasesByType.containsKey(fuelType)) {
          fuelPurchasesByType[fuelType] = {'USD': 0.0, 'TRY': 0.0, 'SYP': 0.0};
        }
        fuelPurchasesByType[fuelType]![purchase.currency] =
            (fuelPurchasesByType[fuelType]![purchase.currency] ?? 0.0) +
            purchase.totalCost;
      }
    }

    return fuelPurchasesByType;
  }

  Future<Map<String, double>> _calculateTotalPurchaseLitresByType(
    List<FuelPurchase> fuelPurchases,
    List<Map<String, dynamic>> tanks,
  ) async {
    final totalPurchaseLitresByType = <String, double>{};
    final tankMap = {for (var tank in tanks) tank['id']: tank};

    for (final purchase in fuelPurchases) {
      final tank = tankMap[purchase.tankId];
      if (tank != null) {
        final fuelType = tank['fuelType'] as String? ?? 'Unknown';
        if (!totalPurchaseLitresByType.containsKey(fuelType)) {
          totalPurchaseLitresByType[fuelType] = 0.0;
        }
        totalPurchaseLitresByType[fuelType] =
            (totalPurchaseLitresByType[fuelType] ?? 0.0) + purchase.quantity;
      }
    }

    return totalPurchaseLitresByType;
  }

  Future<Map<String, Map<String, double>>> _calculateAveragePurchasePriceByType(
    List<FuelPurchase> fuelPurchases,
    List<Map<String, dynamic>> tanks,
  ) async {
    final purchaseTotals = <String, Map<String, double>>{};
    final purchaseQuantities = <String, Map<String, double>>{};
    final tankMap = {for (var tank in tanks) tank['id']: tank};

    // Initialize maps for each fuel type and currency
    for (final purchase in fuelPurchases) {
      final tank = tankMap[purchase.tankId];
      if (tank != null) {
        final fuelType = tank['fuelType'] as String? ?? 'Unknown';
        if (!purchaseTotals.containsKey(fuelType)) {
          purchaseTotals[fuelType] = {'USD': 0.0, 'TRY': 0.0, 'SYP': 0.0};
          purchaseQuantities[fuelType] = {'USD': 0.0, 'TRY': 0.0, 'SYP': 0.0};
        }
        purchaseTotals[fuelType]![purchase.currency] =
            (purchaseTotals[fuelType]![purchase.currency] ?? 0.0) +
            purchase.totalCost;
        purchaseQuantities[fuelType]![purchase.currency] =
            (purchaseQuantities[fuelType]![purchase.currency] ?? 0.0) +
            purchase.quantity;
      }
    }

    final averagePrices = <String, Map<String, double>>{};
    for (final fuelType in purchaseTotals.keys) {
      averagePrices[fuelType] = {'USD': 0.0, 'TRY': 0.0, 'SYP': 0.0};
      for (final currency in ['USD', 'TRY', 'SYP']) {
        final total = purchaseTotals[fuelType]![currency] ?? 0.0;
        final quantity = purchaseQuantities[fuelType]![currency] ?? 1.0;
        averagePrices[fuelType]![currency] = total / quantity;
      }
    }

    return averagePrices;
  }

  Future<Map<String, Map<String, double>>> _calculateExpensesByCategory(
    List<Invoice> invoices,
  ) async {
    final expensesByCategory = <String, Map<String, double>>{};

    for (final invoice in invoices) {
      if (invoice.type == 'withdraw') {
        final category = invoice.category;
        final currency = invoice.currency;
        final amount = invoice.amount;

        if (!expensesByCategory.containsKey(category)) {
          expensesByCategory[category] = {'USD': 0.0, 'TRY': 0.0, 'SYP': 0.0};
        }
        expensesByCategory[category]![currency] =
            (expensesByCategory[category]![currency] ?? 0.0) + amount;
      }
    }

    return expensesByCategory;
  }

  Future<Map<String, double>> _calculateSupplierDebts() async {
    final db = await DBHelper.database;
    final suppliers = await db.query('suppliers');

    final supplierDebts = <String, double>{'USD': 0.0, 'TRY': 0.0, 'SYP': 0.0};

    for (final supplier in suppliers) {
      supplierDebts['USD'] =
          (supplierDebts['USD'] ?? 0.0) +
          ((supplier['total_debt_usd'] as num?)?.toDouble() ?? 0.0);
      supplierDebts['TRY'] =
          (supplierDebts['TRY'] ?? 0.0) +
          ((supplier['total_debt_try'] as num?)?.toDouble() ?? 0.0);
      supplierDebts['SYP'] =
          (supplierDebts['SYP'] ?? 0.0) +
          ((supplier['total_debt_syp'] as num?)?.toDouble() ?? 0.0);
    }

    return supplierDebts;
  }

  Future<Map<String, double>> _calculateCustomerDebts() async {
    final db = await DBHelper.database;
    final customers = await db.query('customers');

    final customerDebts = <String, double>{'USD': 0.0, 'TRY': 0.0, 'SYP': 0.0};

    for (final customer in customers) {
      customerDebts['USD'] =
          (customerDebts['USD'] ?? 0.0) +
          ((customer['total_debt_usd'] as num?)?.toDouble() ?? 0.0);
      customerDebts['TRY'] =
          (customerDebts['TRY'] ?? 0.0) +
          ((customer['total_debt_try'] as num?)?.toDouble() ?? 0.0);
      customerDebts['SYP'] =
          (customerDebts['SYP'] ?? 0.0) +
          ((customer['total_debt_syp'] as num?)?.toDouble() ?? 0.0);
    }

    return customerDebts;
  }

  Future<Map<String, double>> _calculateTotalDepositByCurrency(
    List<Invoice> invoices,
  ) async {
    final depositByCurrency = <String, double>{
      'USD': 0.0,
      'TRY': 0.0,
      'SYP': 0.0,
    };
    for (final invoice in invoices) {
      if (invoice.type == 'deposit') {
        depositByCurrency[invoice.currency] =
            (depositByCurrency[invoice.currency] ?? 0.0) + invoice.amount;
      }
    }
    return depositByCurrency;
  }

  Map<String, double> _calculateTotalByCurrency(
    Map<String, Map<String, double>> data,
  ) {
    final totals = <String, double>{'USD': 0.0, 'TRY': 0.0, 'SYP': 0.0};

    for (final categoryData in data.values) {
      for (final currency in totals.keys) {
        totals[currency] =
            (totals[currency] ?? 0.0) + (categoryData[currency] ?? 0.0);
      }
    }

    return totals;
  }
}
