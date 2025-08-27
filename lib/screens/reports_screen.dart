import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:ls/bloc/reports/reports_bloc.dart';
import 'package:intl/intl.dart';
import 'package:fl_chart/fl_chart.dart';
import 'sales_report_screen.dart';
import 'fuel_purchases_summary_screen.dart';
import '../models/fuel_sale.dart';
import '../db_helper.dart';

class ReportsScreen extends StatefulWidget {
  const ReportsScreen({Key? key}) : super(key: key);

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen>
    with TickerProviderStateMixin {
  late TabController _tabController;
  DateTime _startDate = DateTime(2020, 1, 1);
  DateTime _endDate = DateTime.now();
  String _salesDateGrouping = 'all'; // 'all', 'daily', 'monthly', 'yearly'
  List<FuelSale> _fuelSales = [];
  Map<int, String> _tankIdToFuelType = {};

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 6, vsync: this);
    _loadReports();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  void _loadReports() {
    context.read<ReportsBloc>().add(
      LoadReports(startDate: _startDate, endDate: _endDate, period: 'all'),
    );
    _loadFuelSalesData();
  }

  Future<void> _loadFuelSalesData() async {
    try {
      final fuelSales = await DBHelper.getFuelSales(
        startDate: _startDate.toIso8601String(),
        endDate: _endDate.toIso8601String(),
      );
      final tanks = await DBHelper.getTanks();
      final tankMap = {for (var t in tanks) t.id!: t.fuelType};

      setState(() {
        _fuelSales = fuelSales;
        _tankIdToFuelType = tankMap;
      });
    } catch (e) {
      print('Error loading fuel sales data: $e');
    }
  }

  String _formatCurrency(double amount, String currency) {
    final formatter = NumberFormat.currency(
      locale: 'ar',
      symbol: currency,
      decimalDigits: 2,
    );
    return formatter.format(amount);
  }

  String _formatQuantity(double quantity) {
    return '${quantity.toStringAsFixed(2)} لتر';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('التقارير المالية'),
        backgroundColor: Colors.blue[700],
        foregroundColor: Colors.white,
        bottom: TabBar(
          controller: _tabController,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white70,
          indicatorColor: Colors.white,
          isScrollable: true,
          tabs: const [
            Tab(text: 'المبيعات', icon: Icon(Icons.point_of_sale)),
            Tab(text: 'مشتريات الوقود', icon: Icon(Icons.shopping_cart)),
            Tab(text: 'مخزون الوقود', icon: Icon(Icons.local_gas_station)),
            Tab(text: 'الديون', icon: Icon(Icons.account_balance)),
            Tab(text: 'المصروفات', icon: Icon(Icons.receipt_long)),
            Tab(text: 'الملخص', icon: Icon(Icons.summarize)),
          ],
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: BlocBuilder<ReportsBloc, ReportsState>(
              builder: (context, state) {
                if (state is ReportsLoading) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (state is ReportsError) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.error_outline,
                          size: 64,
                          color: Colors.red[400],
                        ),
                        const SizedBox(height: 16),
                        Text(
                          state.message,
                          style: TextStyle(color: Colors.red[600]),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 16),
                        ElevatedButton(
                          onPressed: _loadReports,
                          child: const Text('إعادة المحاولة'),
                        ),
                      ],
                    ),
                  );
                }
                if (state is ReportsLoaded) {
                  return TabBarView(
                    controller: _tabController,
                    children: [
                      _buildSalesTab(state),
                      _buildFuelPurchasesTab(),
                      _buildFuelInventoryTab(),
                      _buildDebtsTab(state),
                      _buildDispensesTab(),
                      _buildSummaryTab(state),
                    ],
                  );
                }
                return const Center(child: Text('لا توجد بيانات'));
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSalesTab(ReportsLoaded state) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSectionHeader('ملخص المبيعات', fontSize: 24),
          const SizedBox(height: 20),
          _buildSalesSummaryCards(state),
          const SizedBox(height: 32),
          _buildSectionHeader('تجميع البيانات', fontSize: 20),
          const SizedBox(height: 16),
          _buildDateGroupingSelector(),
          const SizedBox(height: 32),
          _buildSectionHeader('تفاصيل مبيعات الوقود', fontSize: 20),
          const SizedBox(height: 16),
          _buildFuelSalesTable(state),
        ],
      ),
    );
  }

  Widget _buildPurchasesTab(ReportsLoaded state) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSectionHeader('إجمالي اللترات المشتراة حسب نوع الوقود'),
          const SizedBox(height: 16),
          _buildTotalPurchaseLitresCard(state.totalPurchaseLitresByType),
          const SizedBox(height: 24),
          _buildSectionHeader('متوسط سعر الشراء حسب نوع الوقود'),
          const SizedBox(height: 16),
          ...state.averagePurchasePriceByType.entries.map((entry) {
            return _buildAveragePurchasePriceCard(entry.key, entry.value);
          }).toList(),
          const SizedBox(height: 24),
          _buildSectionHeader('إجمالي المشتريات حسب نوع الوقود'),
          const SizedBox(height: 16),
          ...state.fuelPurchasesByType.entries.map((entry) {
            final fuelType = entry.key;
            final purchasesByCurrency = entry.value;
            return _buildFuelTypeCard(
              fuelType,
              purchasesByCurrency,
              Colors.orange,
              Icons.shopping_cart,
              'المشتريات',
            );
          }).toList(),
          const SizedBox(height: 24),
          _buildSectionHeader('إجمالي المشتريات حسب العملة'),
          const SizedBox(height: 16),
          _buildCurrencySummaryCard(
            state.totalPurchasesByCurrency,
            Colors.orange,
          ),
        ],
      ),
    );
  }

  Widget _buildDepositWithdrawProfitTable(
    Map<String, double> deposit,
    Map<String, double> withdraw,
    Map<String, double> profit,
  ) {
    final currencies = ['USD', 'TRY', 'SYP'];
    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: DataTable(
          columns: const [
            DataColumn(
              label: Text(
                'العملة',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
            DataColumn(
              label: Text(
                'الإيداع الكلي',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
            DataColumn(
              label: Text(
                'السحب الكلي',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
            DataColumn(
              label: Text(
                'الربح / الخسارة',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
          ],
          rows:
              currencies.map((c) {
                final p = profit[c] ?? 0.0;
                return DataRow(
                  cells: [
                    DataCell(Text(c)),
                    DataCell(
                      Text(
                        _formatCurrency(deposit[c] ?? 0.0, c),
                        style: const TextStyle(color: Colors.green),
                      ),
                    ),
                    DataCell(
                      Text(
                        _formatCurrency(withdraw[c] ?? 0.0, c),
                        style: const TextStyle(color: Colors.red),
                      ),
                    ),
                    DataCell(
                      Text(
                        _formatCurrency(p, c),
                        style: TextStyle(
                          color: p >= 0 ? Colors.green[700] : Colors.red[700],
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                );
              }).toList(),
        ),
      ),
    );
  }

  Widget _buildWithdrawalsByCategoryTable(
    Map<String, Map<String, double>> expensesByCategory,
  ) {
    final currencies = ['USD', 'TRY', 'SYP'];
    final categories = expensesByCategory.keys.toList();
    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: DataTable(
          columns: [
            const DataColumn(
              label: Text(
                'الفئة',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
            ...currencies.map(
              (c) => DataColumn(
                label: Text(
                  c,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            ),
          ],
          rows:
              categories.map((cat) {
                final row = [
                  DataCell(Text(cat)),
                  ...currencies.map(
                    (c) => DataCell(
                      Text(
                        _formatCurrency(expensesByCategory[cat]?[c] ?? 0.0, c),
                        style: const TextStyle(color: Colors.red),
                      ),
                    ),
                  ),
                ];
                return DataRow(cells: row);
              }).toList(),
        ),
      ),
    );
  }

  Widget _buildDebtsTab(ReportsLoaded state) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSectionHeader('إدارة الديون', fontSize: 24),
          const SizedBox(height: 32),

          // Supplier Debts Section
          _buildDebtSection(
            'ديون الموردين',
            state.supplierDebtsByCurrency,
            Colors.red[600]!,
            Icons.business,
            'المبالغ المستحقة للموردين',
          ),

          const SizedBox(height: 40),

          // Customer Debts Section
          _buildDebtSection(
            'ديون العملاء',
            state.customerDebtsByCurrency,
            Colors.orange[600]!,
            Icons.people,
            'المبالغ المستحقة من العملاء',
          ),
        ],
      ),
    );
  }

  Widget _buildDetailsTab(ReportsLoaded state) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSectionHeader('تفاصيل المصاريف'),
          const SizedBox(height: 16),
          ...state.expensesByCategory.entries.map((entry) {
            final category = entry.key;
            final expensesByCurrency = entry.value;
            return _buildExpenseCard(category, expensesByCurrency);
          }).toList(),
          const SizedBox(height: 24),
          _buildSectionHeader('إجمالي المصاريف'),
          const SizedBox(height: 16),
          _buildCurrencySummaryCard(state.totalExpensesByCurrency, Colors.red),
        ],
      ),
    );
  }

  Widget _buildSummaryTab(ReportsLoaded state) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSectionHeader('جدول شامل للمبيعات والمشتريات'),
          const SizedBox(height: 16),
          _buildComprehensiveTable(state),
          const SizedBox(height: 24),
          _buildSectionHeader('ملخص مالي شامل'),
          const SizedBox(height: 16),
          _buildSummaryCard(state),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(String title, {double fontSize = 20}) {
    return Text(
      title,
      style: TextStyle(
        fontSize: fontSize,
        fontWeight: FontWeight.bold,
        color: Colors.blue[700],
      ),
    );
  }

  Widget _buildFuelTypeCard(
    String fuelType,
    Map<String, double> dataByCurrency,
    Color color,
    IconData icon,
    String label,
  ) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: color, size: 24),
                const SizedBox(width: 8),
                Text(
                  fuelType,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    label,
                    style: TextStyle(
                      color: color,
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            // Show total litres if available (for sales)
            if (label == 'المبيعات') ...[
              Builder(
                builder: (context) {
                  final state = context.read<ReportsBloc>().state;
                  if (state is ReportsLoaded) {
                    final totalLitres =
                        state.totalLitresByType[fuelType] ?? 0.0;
                    final avgPrices =
                        state.averageSellPriceByType[fuelType] ??
                        {'USD': 0.0, 'TRY': 0.0, 'SYP': 0.0};
                    final avgPrice =
                        avgPrices['USD'] ?? 0.0; // Show USD as default
                    return Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text('إجمالي اللترات'),
                            Text(
                              _formatQuantity(totalLitres),
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: Colors.blue[600],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text('متوسط سعر البيع'),
                            Text(
                              '${avgPrice.toStringAsFixed(2)}',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: Colors.green[600],
                              ),
                            ),
                          ],
                        ),
                        const Divider(),
                      ],
                    );
                  }
                  return const SizedBox.shrink();
                },
              ),
            ],
            // Show total litres if available (for purchases)
            if (label == 'المشتريات') ...[
              Builder(
                builder: (context) {
                  final state = context.read<ReportsBloc>().state;
                  if (state is ReportsLoaded) {
                    final totalLitres =
                        state.totalPurchaseLitresByType[fuelType] ?? 0.0;
                    final avgPrices =
                        state.averagePurchasePriceByType[fuelType] ??
                        {'USD': 0.0, 'TRY': 0.0, 'SYP': 0.0};
                    final avgPrice =
                        avgPrices['USD'] ?? 0.0; // Show USD as default
                    return Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text('إجمالي اللترات'),
                            Text(
                              _formatQuantity(totalLitres),
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: Colors.orange[600],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text('متوسط سعر الشراء'),
                            Text(
                              '${avgPrice.toStringAsFixed(2)}',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: Colors.orange[600],
                              ),
                            ),
                          ],
                        ),
                        const Divider(),
                      ],
                    );
                  }
                  return const SizedBox.shrink();
                },
              ),
            ],
            ...dataByCurrency.entries.map((entry) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(entry.key),
                    Text(
                      _formatCurrency(entry.value, entry.key),
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: color,
                      ),
                    ),
                  ],
                ),
              );
            }).toList(),
          ],
        ),
      ),
    );
  }

  Widget _buildCurrencySummaryCard(Map<String, double> data, Color color) {
    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            ...data.entries.map((entry) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      entry.key,
                      style: const TextStyle(fontWeight: FontWeight.w500),
                    ),
                    Text(
                      _formatCurrency(entry.value, entry.key),
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: color,
                        fontSize: 16,
                      ),
                    ),
                  ],
                ),
              );
            }).toList(),
          ],
        ),
      ),
    );
  }

  Widget _buildTotalLitresCard(Map<String, double> totalLitresByType) {
    return Card(
      elevation: 3,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.water_drop, color: Colors.blue[600], size: 24),
                const SizedBox(width: 8),
                const Text(
                  'إجمالي اللترات المباعة',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const SizedBox(height: 16),
            ...totalLitresByType.entries.map((entry) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      entry.key,
                      style: const TextStyle(fontWeight: FontWeight.w500),
                    ),
                    Text(
                      _formatQuantity(entry.value),
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: Colors.blue[600],
                        fontSize: 16,
                      ),
                    ),
                  ],
                ),
              );
            }).toList(),
          ],
        ),
      ),
    );
  }

  Widget _buildTotalPurchaseLitresCard(
    Map<String, double> totalPurchaseLitresByType,
  ) {
    return Card(
      elevation: 3,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.shopping_cart, color: Colors.orange[600], size: 24),
                const SizedBox(width: 8),
                const Text(
                  'إجمالي اللترات المشتراة',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const SizedBox(height: 16),
            ...totalPurchaseLitresByType.entries.map((entry) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      entry.key,
                      style: const TextStyle(fontWeight: FontWeight.w500),
                    ),
                    Text(
                      _formatQuantity(entry.value),
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: Colors.orange[600],
                        fontSize: 16,
                      ),
                    ),
                  ],
                ),
              );
            }).toList(),
          ],
        ),
      ),
    );
  }

  Widget _buildAveragePurchasePriceCard(
    String fuelType,
    Map<String, double> averagePrices,
  ) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.analytics, color: Colors.orange[600]),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        fuelType,
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      Text(
                        'متوسط سعر الشراء',
                        style: TextStyle(color: Colors.grey[600], fontSize: 12),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCurrencyPieChart(
    String currency,
    Map<String, double> categoryData,
    Map<String, Color> categoryColors,
    Map<String, IconData> categoryIcons,
    Color currencyColor,
  ) {
    if (categoryData.isEmpty ||
        categoryData.values.every((value) => value == 0)) {
      return Column(
        children: [
          Text(
            currency,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: currencyColor,
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                border: Border.all(color: Colors.grey[300]!),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Center(
                child: Text(
                  'لا توجد بيانات',
                  style: TextStyle(fontSize: 12, color: Colors.grey),
                ),
              ),
            ),
          ),
        ],
      );
    }

    final total = categoryData.values.fold(0.0, (sum, value) => sum + value);
    final sections =
        categoryData.entries.map((entry) {
          final percentage = (entry.value / total) * 100;
          return PieChartSectionData(
            color: categoryColors[entry.key] ?? Colors.grey,
            value: entry.value,
            title: percentage > 10 ? '${percentage.toStringAsFixed(0)}%' : '',
            radius: 50,
            titleStyle: const TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          );
        }).toList();

    return Column(
      children: [
        Text(
          currency,
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: currencyColor,
          ),
        ),
        Text(
          total.toStringAsFixed(0),
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: currencyColor,
          ),
        ),
        const SizedBox(height: 8),
        Expanded(
          flex: 3,
          child: PieChart(
            PieChartData(
              sections: sections,
              centerSpaceRadius: 25,
              sectionsSpace: 2,
              borderData: FlBorderData(show: false),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Expanded(
          flex: 2,
          child: SingleChildScrollView(
            child: Column(
              children:
                  categoryData.entries.map((entry) {
                    final percentage = (entry.value / total) * 100;
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 2),
                      child: Row(
                        children: [
                          Container(
                            width: 8,
                            height: 8,
                            decoration: BoxDecoration(
                              color: categoryColors[entry.key] ?? Colors.grey,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              entry.key,
                              style: const TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w500,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildPricesTable(Map<String, dynamic> data) {
    final averagePrices =
        data['averagePrices'] as Map<String, double>? ?? <String, double>{};
    final tankToName =
        data['tankToName'] as Map<int, String>? ?? <int, String>{};
    final tankToFuelType =
        data['tankToFuelType'] as Map<int, String>? ?? <int, String>{};

    if (averagePrices.isEmpty) {
      return Card(
        elevation: 4,
        margin: EdgeInsets.zero,
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              Icon(Icons.info_outline, size: 64, color: Colors.grey[400]),
              const SizedBox(height: 16),
              Text(
                'لا توجد بيانات أسعار متاحة',
                style: TextStyle(
                  fontSize: 18,
                  color: Colors.grey[600],
                  fontWeight: FontWeight.w500,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      );
    }

    // Create a structured data table
    final Map<String, Map<String, Map<String, double>>> tableData = {};

    // Process average prices and profit margins to create table structure
    for (final entry in averagePrices.entries) {
      final parts = entry.key.split(' - ');
      if (parts.length >= 2) {
        final tankName = parts[0];
        final operation = parts[1];

        // Extract currency from operation
        final currencyMatch = RegExp(r'\(([^)]+)\)').firstMatch(operation);
        final currency = currencyMatch?.group(1) ?? 'غير محدد';
        final operationType = operation.replaceAll(RegExp(r'\s*\([^)]+\)'), '');

        tableData.putIfAbsent(tankName, () => {});
        tableData[tankName]!.putIfAbsent(currency, () => {});
        tableData[tankName]![currency]![operationType] = entry.value;
      }
    }

    return Card(
      elevation: 4,
      margin: EdgeInsets.zero,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.analytics_outlined,
                  color: Colors.blue[600],
                  size: 28,
                ),
                const SizedBox(width: 12),
                const Text(
                  'تحليل الأسعار حسب الخزان',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Colors.black87,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            Container(
              decoration: BoxDecoration(
                border: Border.all(color: Colors.grey[300]!),
                borderRadius: BorderRadius.circular(8),
              ),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: DataTable(
                  columnSpacing: 24,
                  dataRowHeight: 80,
                  headingRowHeight: 70,
                  headingRowColor: MaterialStateProperty.all(Colors.blue[50]),
                  border: TableBorder.all(color: Colors.grey[300]!, width: 1),
                  columns: const [
                    DataColumn(
                      label: Text(
                        'الخزان',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                          color: Colors.black87,
                        ),
                      ),
                    ),
                    DataColumn(
                      label: Text(
                        'نوع الوقود',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                          color: Colors.black87,
                        ),
                      ),
                    ),
                    DataColumn(
                      label: Text(
                        'USD\nبيع | شراء | ربح%',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                          color: Colors.green,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      numeric: true,
                    ),
                    DataColumn(
                      label: Text(
                        'TRY\nبيع | شراء | ربح%',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                          color: Colors.red,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      numeric: true,
                    ),
                    DataColumn(
                      label: Text(
                        'SYP\nبيع | شراء | ربح%',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                          color: Colors.blue,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      numeric: true,
                    ),
                  ],
                  rows:
                      tableData.entries.map((tankEntry) {
                        final tankName = tankEntry.key;
                        final tankData = tankEntry.value;

                        // Get fuel type for this tank
                        final tankId =
                            tankToName.entries
                                .firstWhere(
                                  (entry) => entry.value == tankName,
                                  orElse: () => const MapEntry(0, ''),
                                )
                                .key;
                        final fuelType = tankToFuelType[tankId] ?? 'غير محدد';

                        // Extract data for each currency
                        final usdData = tankData['USD'] ?? {};
                        final tryData = tankData['TRY'] ?? {};
                        final sypData = tankData['SYP'] ?? {};

                        Widget buildCurrencyCell(
                          Map<String, double> currencyData,
                          Color color,
                        ) {
                          final sellPrice =
                              currencyData['متوسط سعر البيع'] ?? 0.0;
                          final buyPrice =
                              currencyData['متوسط سعر الشراء'] ?? 0.0;
                          final profitMargin =
                              currencyData['هامش الربح'] ?? 0.0;

                          return Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              Text(
                                sellPrice > 0
                                    ? sellPrice.toStringAsFixed(1)
                                    : '-',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  color:
                                      sellPrice > 0
                                          ? Colors.green[700]
                                          : Colors.grey,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                buyPrice > 0
                                    ? buyPrice.toStringAsFixed(1)
                                    : '-',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  color:
                                      buyPrice > 0
                                          ? Colors.orange[700]
                                          : Colors.grey,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color:
                                      profitMargin > 0
                                          ? Colors.green[100]
                                          : profitMargin < 0
                                          ? Colors.red[100]
                                          : Colors.grey[100],
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  profitMargin != 0
                                      ? '${profitMargin.toStringAsFixed(1)}%'
                                      : '-',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.bold,
                                    color:
                                        profitMargin > 0
                                            ? Colors.green[800]
                                            : profitMargin < 0
                                            ? Colors.red[800]
                                            : Colors.grey[600],
                                  ),
                                ),
                              ),
                            ],
                          );
                        }

                        return DataRow(
                          cells: [
                            DataCell(
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 8,
                                ),
                                child: Text(
                                  tankName,
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.black87,
                                  ),
                                ),
                              ),
                            ),
                            DataCell(
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.blue[100],
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  fuelType,
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w500,
                                    color: Colors.blue[800],
                                  ),
                                ),
                              ),
                            ),
                            DataCell(buildCurrencyCell(usdData, Colors.green)),
                            DataCell(buildCurrencyCell(tryData, Colors.red)),
                            DataCell(buildCurrencyCell(sypData, Colors.blue)),
                          ],
                        );
                      }).toList(),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAverageSellPriceCard(
    String fuelType,
    Map<String, double> averagePrices,
  ) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.attach_money, color: Colors.green[600]),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        fuelType,
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      Text(
                        'متوسط سعر البيع',
                        style: TextStyle(color: Colors.grey[600], fontSize: 12),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ...averagePrices.entries.map((entry) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(entry.key),
                    Text(
                      '${(entry.value as double).toStringAsFixed(2)}',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: Colors.green[600],
                      ),
                    ),
                  ],
                ),
              );
            }).toList(),
          ],
        ),
      ),
    );
  }

  Widget _buildAveragePriceCard(String fuelType, double averagePrice) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Icon(Icons.analytics, color: Colors.blue[600]),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    fuelType,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  Text(
                    'متوسط سعر الشراء',
                    style: TextStyle(color: Colors.grey[600], fontSize: 12),
                  ),
                ],
              ),
            ),
            Text(
              '${averagePrice.toStringAsFixed(2)}',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: Colors.blue[600],
                fontSize: 16,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProfitabilityAnalysis(ReportsLoaded state) {
    final currencies = ['USD', 'TRY', 'SYP'];
    final analysis = <Widget>[];

    for (final currency in currencies) {
      final sales = state.totalSalesByCurrency[currency] ?? 0.0;
      final purchases = state.totalPurchasesByCurrency[currency] ?? 0.0;
      final expenses = state.totalExpensesByCurrency[currency] ?? 0.0;
      final grossProfit = sales - purchases;
      final netProfit = grossProfit - expenses;
      final grossMargin = sales > 0 ? (grossProfit / sales) * 100 : 0.0;
      final netMargin = sales > 0 ? (netProfit / sales) * 100 : 0.0;

      analysis.add(
        Card(
          margin: const EdgeInsets.only(bottom: 12),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'تحليل الربحية - $currency',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
                const SizedBox(height: 12),
                _buildAnalysisRow('المبيعات', sales, currency),
                _buildAnalysisRow('المشتريات', purchases, currency),
                _buildAnalysisRow('المصاريف', expenses, currency),
                _buildAnalysisRow('إجمالي الربح', grossProfit, currency),
                _buildAnalysisRow('صافي الربح', netProfit, currency),
                _buildAnalysisRow(
                  'هامش الربح الإجمالي',
                  grossMargin,
                  '$currency%',
                ),
                _buildAnalysisRow('هامش الربح الصافي', netMargin, '$currency%'),
              ],
            ),
          ),
        ),
      );
    }

    return Column(children: analysis);
  }

  Widget _buildAnalysisRow(String label, double value, String suffix) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label),
          Text(
            suffix.contains('%')
                ? '${value.toStringAsFixed(2)}%'
                : _formatCurrency(value, suffix),
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }

  Widget _buildExpenseCard(
    String category,
    Map<String, double> expensesByCurrency,
  ) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.receipt, color: Colors.red[600]),
                const SizedBox(width: 8),
                Text(
                  category,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ...expensesByCurrency.entries.map((entry) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(entry.key),
                    Text(
                      _formatCurrency(entry.value, entry.key),
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: Colors.red[600],
                      ),
                    ),
                  ],
                ),
              );
            }).toList(),
          ],
        ),
      ),
    );
  }

  Widget _buildSummaryCard(ReportsLoaded state) {
    final currencies = ['USD', 'TRY', 'SYP'];
    final summaryItems = <Widget>[];

    for (final currency in currencies) {
      final sales = state.totalSalesByCurrency[currency] ?? 0.0;
      final purchases = state.totalPurchasesByCurrency[currency] ?? 0.0;
      final expenses = state.totalExpensesByCurrency[currency] ?? 0.0;
      final netProfit = state.netProfitByCurrency[currency] ?? 0.0;
      final supplierDebts = state.supplierDebtsByCurrency[currency] ?? 0.0;
      final customerDebts = state.customerDebtsByCurrency[currency] ?? 0.0;

      summaryItems.add(
        Card(
          margin: const EdgeInsets.only(bottom: 16),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'ملخص $currency',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 18,
                  ),
                ),
                const SizedBox(height: 12),
                _buildSummaryRow('إجمالي المبيعات', sales, Colors.green),
                _buildSummaryRow('إجمالي المشتريات', purchases, Colors.orange),
                _buildSummaryRow('إجمالي المصاريف', expenses, Colors.red),
                _buildSummaryRow(
                  'صافي الربح',
                  netProfit,
                  netProfit >= 0 ? Colors.green : Colors.red,
                ),
                _buildSummaryRow('ديون الموردين', supplierDebts, Colors.red),
                _buildSummaryRow('ديون العملاء', customerDebts, Colors.purple),
              ],
            ),
          ),
        ),
      );
    }

    return Column(children: summaryItems);
  }

  Widget _buildSummaryRow(String label, double value, Color color) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label),
          Text(
            _formatCurrency(value, ''),
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: color,
              fontSize: 16,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildComprehensiveTable(ReportsLoaded state) {
    return Card(
      elevation: 3,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: DataTable(
          columnSpacing: 24,
          dataRowMinHeight: 72,
          dataRowMaxHeight: 80,
          columns: const [
            DataColumn(
              label: Text(
                'نوع الوقود',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
            DataColumn(
              label: Text(
                'اللترات المشتراة',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
            DataColumn(
              label: Text(
                'اللترات المباعة',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
            DataColumn(
              label: Text(
                'المخزون المتبقي',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
            DataColumn(
              label: Text(
                'قيمة المخزون',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
            DataColumn(
              label: Text(
                'متوسط سعر الشراء',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
            DataColumn(
              label: Text(
                'متوسط سعر البيع',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
            DataColumn(
              label: Text(
                'إجمالي الشراء',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
            DataColumn(
              label: Text(
                'إجمالي البيع',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
            DataColumn(
              label: Text(
                'الربح',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
          ],
          rows: _buildCompactTableRows(state),
        ),
      ),
    );
  }

  List<DataRow> _buildCompactTableRows(ReportsLoaded state) {
    final allFuelTypes = <String>{};
    allFuelTypes.addAll(state.fuelSalesByType.keys);
    allFuelTypes.addAll(state.fuelPurchasesByType.keys);

    String formatVal(num? v) =>
        (v == null || v.isNaN) ? '—' : v.toStringAsFixed(2);
    String formatCur(num? v, String c) =>
        (v == null || v.isNaN) ? '—' : _formatCurrency(v.toDouble(), c);

    Widget currencyStack(Map<String, double> map, Color color) => Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Text('USD: ${formatVal(map['USD'])}', style: TextStyle(color: color)),
        Text('TRY: ${formatVal(map['TRY'])}', style: TextStyle(color: color)),
        Text('SYP: ${formatVal(map['SYP'])}', style: TextStyle(color: color)),
      ],
    );
    Widget currencyStackCur(Map<String, double> map, Color color) => Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Text(formatCur(map['USD'], 'USD'), style: TextStyle(color: color)),
        Text(formatCur(map['TRY'], 'TRY'), style: TextStyle(color: color)),
        Text(formatCur(map['SYP'], 'SYP'), style: TextStyle(color: color)),
      ],
    );
    Widget profitStack(Map<String, double> map) => Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Text(
          formatCur(map['USD'], 'USD'),
          style: TextStyle(
            color:
                (map['USD'] ?? 0) >= 0 ? Colors.green[600]! : Colors.red[600]!,
            fontWeight: FontWeight.bold,
          ),
        ),
        Text(
          formatCur(map['TRY'], 'TRY'),
          style: TextStyle(
            color:
                (map['TRY'] ?? 0) >= 0 ? Colors.green[600]! : Colors.red[600]!,
            fontWeight: FontWeight.bold,
          ),
        ),
        Text(
          formatCur(map['SYP'], 'SYP'),
          style: TextStyle(
            color:
                (map['SYP'] ?? 0) >= 0 ? Colors.green[600]! : Colors.red[600]!,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
    Widget stockValueStack(
      Map<String, double> avgBuyPrices,
      double unsoldLitres,
    ) => Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Text(
          formatCur((avgBuyPrices['USD'] ?? 0.0) * unsoldLitres, 'USD'),
          style: TextStyle(color: Colors.orange[600]!),
        ),
        Text(
          formatCur((avgBuyPrices['TRY'] ?? 0.0) * unsoldLitres, 'TRY'),
          style: TextStyle(color: Colors.orange[600]!),
        ),
        Text(
          formatCur((avgBuyPrices['SYP'] ?? 0.0) * unsoldLitres, 'SYP'),
          style: TextStyle(color: Colors.orange[600]!),
        ),
      ],
    );

    return allFuelTypes.map((fuelType) {
      final totalSoldLitres = state.totalLitresByType[fuelType] ?? 0.0;
      final totalBoughtLitres =
          state.totalPurchaseLitresByType[fuelType] ?? 0.0;
      final unsoldLitres = totalBoughtLitres - totalSoldLitres;
      final avgSellPrices =
          state.averageSellPriceByType[fuelType] ??
          {'USD': 0.0, 'TRY': 0.0, 'SYP': 0.0};
      final avgBuyPrices =
          state.averagePurchasePriceByType[fuelType] ??
          {'USD': 0.0, 'TRY': 0.0, 'SYP': 0.0};
      final totalSales =
          state.fuelSalesByType[fuelType] ??
          {'USD': 0.0, 'TRY': 0.0, 'SYP': 0.0};
      final totalPurchases =
          state.fuelPurchasesByType[fuelType] ??
          {'USD': 0.0, 'TRY': 0.0, 'SYP': 0.0};
      // Stock value per currency
      final stockValue = <String, double>{
        'USD': (avgBuyPrices['USD'] ?? 0.0) * unsoldLitres,
        'TRY': (avgBuyPrices['TRY'] ?? 0.0) * unsoldLitres,
        'SYP': (avgBuyPrices['SYP'] ?? 0.0) * unsoldLitres,
      };
      // Profit = (Total Sales) - (Total Purchases - Stock Value)
      final profits = <String, double>{};
      for (final currency in ['USD', 'TRY', 'SYP']) {
        final sales = totalSales[currency] ?? 0.0;
        final purchases = totalPurchases[currency] ?? 0.0;
        final stock = stockValue[currency] ?? 0.0;
        profits[currency] = sales - (purchases - stock);
      }
      return DataRow(
        cells: [
          DataCell(
            Text(fuelType, style: const TextStyle(fontWeight: FontWeight.bold)),
          ),
          DataCell(
            Text(
              _formatQuantity(totalBoughtLitres),
              style: TextStyle(
                color: Colors.orange[600],
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          DataCell(
            Text(
              _formatQuantity(totalSoldLitres),
              style: TextStyle(
                color: Colors.blue[600],
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          DataCell(
            Text(
              _formatQuantity(unsoldLitres),
              style: TextStyle(
                color: Colors.purple[600],
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          DataCell(stockValueStack(avgBuyPrices, unsoldLitres)),
          DataCell(currencyStack(avgBuyPrices, Colors.orange[600]!)),
          DataCell(currencyStack(avgSellPrices, Colors.green[600]!)),
          DataCell(currencyStackCur(totalPurchases, Colors.orange[600]!)),
          DataCell(currencyStackCur(totalSales, Colors.green[600]!)),
          DataCell(profitStack(profits)),
        ],
      );
    }).toList();
  }

  Widget _buildFuelPurchasesTab() {
    return const FuelPurchasesSummaryScreen();
  }

  Widget _buildDateGroupingSelector() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'تجميع البيانات حسب:',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _buildGroupingButton('each_sale', 'كل عملية بيع'),
                _buildGroupingButton('shift', 'الوردية'),
                _buildGroupingButton('daily', 'يومي'),
                _buildGroupingButton('monthly', 'شهري'),
                _buildGroupingButton('yearly', 'سنوي'),
                _buildGroupingButton('all_time', 'كامل الفترة'),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGroupingButton(String value, String label) {
    final isSelected = _salesDateGrouping == value;
    return ElevatedButton(
      onPressed: () {
        setState(() {
          _salesDateGrouping = value;
        });
      },
      style: ElevatedButton.styleFrom(
        backgroundColor: isSelected ? Colors.blue[700] : Colors.grey[300],
        foregroundColor: isSelected ? Colors.white : Colors.black87,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
      child: Text(label),
    );
  }

  Widget _buildFuelSalesTable(ReportsLoaded state) {
    if (_fuelSales.isEmpty) {
      return Card(
        elevation: 2,
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Center(
            child: Text(
              'لا توجد مبيعات في الفترة المحددة',
              style: const TextStyle(fontSize: 16),
            ),
          ),
        ),
      );
    }

    final groupedData = _groupSalesData(_fuelSales);

    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: DataTable(
                dataRowHeight: 60,
                headingRowHeight: 60,
                columns: _buildTableColumns(),
                rows: _buildTableRows(groupedData),
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<DataColumn> _buildTableColumns() {
    switch (_salesDateGrouping) {
      case 'each_sale':
        return const [
          DataColumn(
            label: Text(
              'التاريخ والوقت',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
          ),
          DataColumn(
            label: Text(
              'نوع الوقود',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
          ),
          DataColumn(
            label: Text(
              'الكمية (لتر)',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
          ),
          DataColumn(
            label: Text(
              'سعر اللتر (USD)',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
          ),
          DataColumn(
            label: Text(
              'سعر اللتر (TRY)',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
          ),
          DataColumn(
            label: Text(
              'سعر اللتر (SYP)',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
          ),
          DataColumn(
            label: Text(
              'المجموع (USD)',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
          ),
          DataColumn(
            label: Text(
              'المجموع (TRY)',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
          ),
          DataColumn(
            label: Text(
              'المجموع (SYP)',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
          ),
        ];
      default:
        return const [
          DataColumn(
            label: Text(
              'الفترة',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
          ),
          DataColumn(
            label: Text(
              'نوع الوقود',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
          ),
          DataColumn(
            label: Text(
              'الكمية (لتر)',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
          ),
          DataColumn(
            label: Text(
              'متوسط سعر اللتر (USD)',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
          ),
          DataColumn(
            label: Text(
              'متوسط سعر اللتر (TRY)',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
          ),
          DataColumn(
            label: Text(
              'متوسط سعر اللتر (SYP)',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
          ),
          DataColumn(
            label: Text(
              'المجموع (USD)',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
          ),
          DataColumn(
            label: Text(
              'المجموع (TRY)',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
          ),
          DataColumn(
            label: Text(
              'المجموع (SYP)',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
          ),
        ];
    }
  }

  Map<String, Map<String, Map<String, double>>> _groupSalesData(
    List<FuelSale> sales,
  ) {
    final grouped = <String, Map<String, Map<String, double>>>{};

    for (final sale in sales) {
      final fuelType = _tankIdToFuelType[sale.tankId] ?? 'غير محدد';
      final periodKey = _getPeriodKey(sale.saleDate);

      grouped.putIfAbsent(periodKey, () => {});
      grouped[periodKey]!.putIfAbsent(
        fuelType,
        () => {
          'liters': 0.0,
          'totalUSD': 0.0,
          'totalTRY': 0.0,
          'totalSYP': 0.0,
          'countUSD': 0.0,
          'countTRY': 0.0,
          'countSYP': 0.0,
        },
      );

      final data = grouped[periodKey]![fuelType]!;
      data['liters'] = data['liters']! + sale.liters;

      switch (sale.currency) {
        case 'USD':
          data['totalUSD'] = data['totalUSD']! + sale.totalPrice;
          data['countUSD'] = data['countUSD']! + sale.liters;
          break;
        case 'TRY':
          data['totalTRY'] = data['totalTRY']! + sale.totalPrice;
          data['countTRY'] = data['countTRY']! + sale.liters;
          break;
        case 'SYP':
          data['totalSYP'] = data['totalSYP']! + sale.totalPrice;
          data['countSYP'] = data['countSYP']! + sale.liters;
          break;
      }
    }

    return grouped;
  }

  String _getPeriodKey(String saleDate) {
    final date = DateTime.parse(saleDate);

    switch (_salesDateGrouping) {
      case 'each_sale':
        return DateFormat('yyyy/MM/dd HH:mm', 'ar').format(date);
      case 'shift':
        // For now, group by date since we don't have shift info in this context
        return DateFormat('yyyy/MM/dd', 'ar').format(date);
      case 'daily':
        return DateFormat('yyyy/MM/dd', 'ar').format(date);
      case 'monthly':
        return DateFormat('yyyy/MM', 'ar').format(date);
      case 'yearly':
        return DateFormat('yyyy', 'ar').format(date);
      case 'all_time':
        return 'كامل الفترة';
      default:
        return DateFormat('yyyy/MM/dd', 'ar').format(date);
    }
  }

  List<DataRow> _buildTableRows(
    Map<String, Map<String, Map<String, double>>> groupedData,
  ) {
    final rows = <DataRow>[];

    for (final periodEntry in groupedData.entries) {
      final period = periodEntry.key;
      final fuelData = periodEntry.value;

      for (final fuelEntry in fuelData.entries) {
        final fuelType = fuelEntry.key;
        final data = fuelEntry.value;

        final liters = data['liters']!;
        final avgPriceUSD =
            data['countUSD']! > 0 ? data['totalUSD']! / data['countUSD']! : 0.0;
        final avgPriceTRY =
            data['countTRY']! > 0 ? data['totalTRY']! / data['countTRY']! : 0.0;
        final avgPriceSYP =
            data['countSYP']! > 0 ? data['totalSYP']! / data['countSYP']! : 0.0;

        if (_salesDateGrouping == 'each_sale') {
          // For individual sales, show actual price per liter
          rows.add(
            DataRow(
              cells: [
                DataCell(Text(period, style: const TextStyle(fontSize: 15))),
                DataCell(Text(fuelType, style: const TextStyle(fontSize: 15))),
                DataCell(
                  Text(
                    liters.toStringAsFixed(2),
                    style: const TextStyle(fontSize: 15),
                  ),
                ),
                DataCell(
                  Text(
                    avgPriceUSD > 0 ? avgPriceUSD.toStringAsFixed(2) : '-',
                    style: const TextStyle(fontSize: 15),
                  ),
                ),
                DataCell(
                  Text(
                    avgPriceTRY > 0 ? avgPriceTRY.toStringAsFixed(2) : '-',
                    style: const TextStyle(fontSize: 15),
                  ),
                ),
                DataCell(
                  Text(
                    avgPriceSYP > 0 ? avgPriceSYP.toStringAsFixed(2) : '-',
                    style: const TextStyle(fontSize: 15),
                  ),
                ),
                DataCell(
                  Text(
                    data['totalUSD']! > 0
                        ? data['totalUSD']!.toStringAsFixed(2)
                        : '-',
                    style: const TextStyle(fontSize: 15),
                  ),
                ),
                DataCell(
                  Text(
                    data['totalTRY']! > 0
                        ? data['totalTRY']!.toStringAsFixed(2)
                        : '-',
                    style: const TextStyle(fontSize: 15),
                  ),
                ),
                DataCell(
                  Text(
                    data['totalSYP']! > 0
                        ? data['totalSYP']!.toStringAsFixed(2)
                        : '-',
                    style: const TextStyle(fontSize: 15),
                  ),
                ),
              ],
            ),
          );
        } else {
          rows.add(
            DataRow(
              cells: [
                DataCell(Text(period, style: const TextStyle(fontSize: 15))),
                DataCell(Text(fuelType, style: const TextStyle(fontSize: 15))),
                DataCell(
                  Text(
                    liters.toStringAsFixed(2),
                    style: const TextStyle(fontSize: 15),
                  ),
                ),
                DataCell(
                  Text(
                    avgPriceUSD > 0 ? avgPriceUSD.toStringAsFixed(2) : '-',
                    style: const TextStyle(fontSize: 15),
                  ),
                ),
                DataCell(
                  Text(
                    avgPriceTRY > 0 ? avgPriceTRY.toStringAsFixed(2) : '-',
                    style: const TextStyle(fontSize: 15),
                  ),
                ),
                DataCell(
                  Text(
                    avgPriceSYP > 0 ? avgPriceSYP.toStringAsFixed(2) : '-',
                    style: const TextStyle(fontSize: 15),
                  ),
                ),
                DataCell(
                  Text(
                    data['totalUSD']! > 0
                        ? data['totalUSD']!.toStringAsFixed(2)
                        : '-',
                    style: const TextStyle(fontSize: 15),
                  ),
                ),
                DataCell(
                  Text(
                    data['totalTRY']! > 0
                        ? data['totalTRY']!.toStringAsFixed(2)
                        : '-',
                    style: const TextStyle(fontSize: 15),
                  ),
                ),
                DataCell(
                  Text(
                    data['totalSYP']! > 0
                        ? data['totalSYP']!.toStringAsFixed(2)
                        : '-',
                    style: const TextStyle(fontSize: 15),
                  ),
                ),
              ],
            ),
          );
        }
      }
    }

    return rows;
  }

  Widget _buildSalesSummaryCards(ReportsLoaded state) {
    final totalSoldByPeriod = _calculateTotalSoldInPeriod();
    final avgPriceByPeriod = _calculateAveragePriceInPeriod();

    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _buildSalesStatCard(
                'إجمالي المبيعات',
                '${_fuelSales.length} عملية',
                Icons.receipt,
                Colors.blue,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildSalesStatCard(
                'إجمالي اللترات',
                '${_fuelSales.fold<double>(0, (sum, sale) => sum + sale.liters).toStringAsFixed(2)} لتر',
                Icons.local_gas_station,
                Colors.green,
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),
        _buildCurrencySummaryCard(state.totalSalesByCurrency, Colors.green),
        const SizedBox(height: 20),
        _buildAveragePricesCard(state.averageSellPriceByType),
      ],
    );
  }

  Widget _buildSalesStatCard(
    String title,
    String value,
    IconData icon,
    Color color,
  ) {
    return Card(
      elevation: 4,
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            Icon(icon, size: 48, color: color),
            const SizedBox(height: 12),
            Text(
              title,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              value,
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: color,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Map<String, double> _calculateTotalSoldInPeriod() {
    final totals = <String, double>{'USD': 0.0, 'TRY': 0.0, 'SYP': 0.0};
    for (final sale in _fuelSales) {
      totals[sale.currency] = (totals[sale.currency] ?? 0.0) + sale.totalPrice;
    }
    return totals;
  }

  Map<String, double> _calculateAveragePriceInPeriod() {
    final totals = <String, double>{'USD': 0.0, 'TRY': 0.0, 'SYP': 0.0};
    final counts = <String, double>{'USD': 0.0, 'TRY': 0.0, 'SYP': 0.0};

    for (final sale in _fuelSales) {
      totals[sale.currency] = (totals[sale.currency] ?? 0.0) + sale.totalPrice;
      counts[sale.currency] = (counts[sale.currency] ?? 0.0) + sale.liters;
    }

    final averages = <String, double>{};
    for (final currency in ['USD', 'TRY', 'SYP']) {
      averages[currency] =
          counts[currency]! > 0 ? totals[currency]! / counts[currency]! : 0.0;
    }

    return averages;
  }

  Widget _buildAveragePricesCard(
    Map<String, Map<String, double>> averagePrices,
  ) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'متوسط أسعار البيع حسب نوع الوقود',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            ...averagePrices.entries.map((entry) {
              final fuelType = entry.key;
              final prices = entry.value;
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  children: [
                    Expanded(
                      flex: 2,
                      child: Text(
                        fuelType,
                        style: const TextStyle(fontWeight: FontWeight.w500),
                      ),
                    ),
                    Expanded(
                      child: Text(
                        'USD: ${prices['USD']?.toStringAsFixed(2) ?? '0.00'}',
                      ),
                    ),
                    Expanded(
                      child: Text(
                        'TRY: ${prices['TRY']?.toStringAsFixed(2) ?? '0.00'}',
                      ),
                    ),
                    Expanded(
                      child: Text(
                        'SYP: ${prices['SYP']?.toStringAsFixed(2) ?? '0.00'}',
                      ),
                    ),
                  ],
                ),
              );
            }).toList(),
          ],
        ),
      ),
    );
  }

  Widget _buildFuelInventoryTab() {
    return FutureBuilder<Map<String, dynamic>>(
      future: _loadFuelInventoryData(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (snapshot.hasError) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.error_outline, size: 64, color: Colors.red[300]),
                const SizedBox(height: 16),
                Text(
                  'خطأ في تحميل البيانات: ${snapshot.error}',
                  style: TextStyle(fontSize: 16, color: Colors.red[600]),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          );
        }

        final data = snapshot.data!;
        return SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildSectionHeader('ملخص القيم المالية', fontSize: 24),
              const SizedBox(height: 20),
              _buildInventoryValueCards(data),
              const SizedBox(height: 40),
              _buildSectionHeader('مخزون الوقود الحالي', fontSize: 22),
              const SizedBox(height: 20),
              _buildFuelInventoryTable(data['tanks']),
              const SizedBox(height: 40),
              _buildSectionHeader('متوسط الأسعار', fontSize: 22),
              const SizedBox(height: 20),
              _buildPricesTable(data),
            ],
          ),
        );
      },
    );
  }

  Future<Map<String, dynamic>> _loadFuelInventoryData() async {
    try {
      // Load tanks with current fuel levels
      final tanks = await DBHelper.queryAll('tanks');

      // Load all fuel sales and purchases for calculations
      final sales = await DBHelper.getFuelSales(
        startDate: DateTime(2020, 1, 1).toIso8601String(),
        endDate: DateTime.now().toIso8601String(),
      );

      final purchases = await DBHelper.getFuelPurchases(
        startDate: DateTime(2020, 1, 1).toIso8601String(),
        endDate: DateTime.now().toIso8601String(),
      );

      // Calculate average prices and profit margins
      final averagePrices = <String, double>{};
      final profitMargins = <String, double>{};

      // Create maps for tank information
      final Map<int, String> tankToName = {};
      final Map<int, String> tankToFuelType = {};
      for (final tank in tanks) {
        final tankId = tank['id'] as int;
        tankToName[tankId] = 'خزان $tankId';
        tankToFuelType[tankId] = tank['fuelType'] as String? ?? 'غير محدد';
      }

      // Group sales and purchases by tank and currency
      final Map<String, Map<String, List<double>>> salesByTankCurrency = {};
      final Map<String, Map<String, List<double>>> purchasesByTankCurrency = {};

      for (final sale in sales) {
        final tankName = tankToName[sale.tankId] ?? 'خزان ${sale.tankId}';
        final currency = sale.currency;
        final pricePerLiter = sale.totalPrice / sale.liters;

        salesByTankCurrency.putIfAbsent(tankName, () => {});
        salesByTankCurrency[tankName]!
            .putIfAbsent(currency, () => [])
            .add(pricePerLiter);
      }

      for (final purchase in purchases) {
        final tankName =
            tankToName[purchase.tankId] ?? 'خزان ${purchase.tankId}';
        final currency = purchase.currency;
        final pricePerLiter = purchase.totalCost / purchase.quantity;

        purchasesByTankCurrency.putIfAbsent(tankName, () => {});
        purchasesByTankCurrency[tankName]!
            .putIfAbsent(currency, () => [])
            .add(pricePerLiter);
      }

      // Calculate average sell prices for each tank and currency
      for (final tankEntry in salesByTankCurrency.entries) {
        final tankName = tankEntry.key;
        final currencyData = tankEntry.value;

        for (final currencyEntry in currencyData.entries) {
          final currency = currencyEntry.key;
          final prices = currencyEntry.value;
          if (prices.isNotEmpty) {
            final avgPrice = prices.reduce((a, b) => a + b) / prices.length;
            averagePrices['$tankName - متوسط سعر البيع ($currency)'] = avgPrice;
          }
        }
      }

      // Calculate average purchase prices for each tank and currency
      for (final tankEntry in purchasesByTankCurrency.entries) {
        final tankName = tankEntry.key;
        final currencyData = tankEntry.value;

        for (final currencyEntry in currencyData.entries) {
          final currency = currencyEntry.key;
          final prices = currencyEntry.value;
          if (prices.isNotEmpty) {
            final avgPrice = prices.reduce((a, b) => a + b) / prices.length;
            averagePrices['$tankName - متوسط سعر الشراء ($currency)'] =
                avgPrice;
          }
        }
      }

      // Calculate profit margins for each tank and currency
      for (final tankName in salesByTankCurrency.keys) {
        if (purchasesByTankCurrency.containsKey(tankName)) {
          final salesCurrencies = salesByTankCurrency[tankName]!;
          final purchasesCurrencies = purchasesByTankCurrency[tankName]!;

          for (final currency in salesCurrencies.keys) {
            if (purchasesCurrencies.containsKey(currency)) {
              final avgSellPrice =
                  salesCurrencies[currency]!.reduce((a, b) => a + b) /
                  salesCurrencies[currency]!.length;
              final avgPurchasePrice =
                  purchasesCurrencies[currency]!.reduce((a, b) => a + b) /
                  purchasesCurrencies[currency]!.length;

              if (avgPurchasePrice > 0) {
                final profitMargin =
                    ((avgSellPrice - avgPurchasePrice) / avgPurchasePrice) *
                    100;
                profitMargins['$tankName - هامش الربح ($currency)'] =
                    profitMargin;
              }
            }
          }
        }
      }

      return {
        'tanks': tanks,
        'sales': sales,
        'purchases': purchases,
        'averagePrices': averagePrices,
        'profitMargins': profitMargins,
        'tankToName': tankToName,
        'tankToFuelType': tankToFuelType,
      };
    } catch (e) {
      throw Exception('فشل في تحميل بيانات المخزون: $e');
    }
  }

  Widget _buildFuelInventoryTable(List<Map<String, dynamic>> tanks) {
    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: DataTable(
          dataRowHeight: 60,
          headingRowHeight: 60,
          columns: const [
            DataColumn(
              label: Text(
                'الخزان',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
            ),
            DataColumn(
              label: Text(
                'نوع الوقود',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
            ),
            DataColumn(
              label: Text(
                'الكمية الحالية (لتر)',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
            ),
            DataColumn(
              label: Text(
                'السعة الكاملة (لتر)',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
            ),
            DataColumn(
              label: Text(
                'نسبة الامتلاء',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
            ),
          ],
          rows:
              tanks.map((tank) {
                final currentLevel = tank['currentQuantity'] as double? ?? 0.0;
                final capacity = tank['maxQuantity'] as double? ?? 1.0;
                final fillPercentage = (currentLevel / capacity * 100).clamp(
                  0,
                  100,
                );

                return DataRow(
                  cells: [
                    DataCell(
                      Text(
                        'خزان ${tank['id'] ?? 'غير محدد'}',
                        style: const TextStyle(fontSize: 15),
                      ),
                    ),
                    DataCell(
                      Text(
                        tank['fuelType'] ?? 'غير محدد',
                        style: const TextStyle(fontSize: 15),
                      ),
                    ),
                    DataCell(
                      Text(
                        _formatQuantity(currentLevel),
                        style: const TextStyle(fontSize: 15),
                      ),
                    ),
                    DataCell(
                      Text(
                        _formatQuantity(capacity),
                        style: const TextStyle(fontSize: 15),
                      ),
                    ),
                    DataCell(
                      Row(
                        children: [
                          Text(
                            '${fillPercentage.toStringAsFixed(1)}%',
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: LinearProgressIndicator(
                              value: fillPercentage / 100,
                              backgroundColor: Colors.grey[300],
                              valueColor: AlwaysStoppedAnimation<Color>(
                                fillPercentage > 75
                                    ? Colors.green
                                    : fillPercentage > 25
                                    ? Colors.orange
                                    : Colors.red,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                );
              }).toList(),
        ),
      ),
    );
  }

  Widget _buildInventoryValueCards(Map<String, dynamic> data) {
    final tanks = data['tanks'] as List<Map<String, dynamic>>;
    final purchases = data['purchases'] as List;

    // Calculate inventory values by currency
    final inventoryValues = <String, double>{
      'USD': 0.0,
      'TRY': 0.0,
      'SYP': 0.0,
    };

    for (final tank in tanks) {
      final currentLevel = tank['currentQuantity'] as double? ?? 0.0;
      final tankId = tank['id'] as int;

      // Find latest purchase price for this tank
      final tankPurchases = purchases.where((p) => p.tankId == tankId).toList();
      if (tankPurchases.isNotEmpty) {
        // Group by currency and get average price
        final pricesByCurrency = <String, List<double>>{};
        for (final purchase in tankPurchases) {
          final currency = purchase.currency;
          final pricePerLiter = purchase.totalCost / purchase.quantity;
          pricesByCurrency.putIfAbsent(currency, () => []).add(pricePerLiter);
        }

        // Calculate value using average purchase price
        for (final currency in pricesByCurrency.keys) {
          final avgPrice =
              pricesByCurrency[currency]!.reduce((a, b) => a + b) /
              pricesByCurrency[currency]!.length;
          inventoryValues[currency] =
              (inventoryValues[currency] ?? 0.0) + (currentLevel * avgPrice);
        }
      }
    }

    return Row(
      children: [
        Expanded(
          child: _buildInventorySummaryCard(
            'قيمة المخزون USD',
            _formatCurrency(inventoryValues['USD'] ?? 0.0, 'USD'),
            Icons.attach_money,
            Colors.green,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _buildInventorySummaryCard(
            'قيمة المخزون TRY',
            _formatCurrency(inventoryValues['TRY'] ?? 0.0, 'TRY'),
            Icons.currency_lira,
            Colors.blue,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _buildInventorySummaryCard(
            'قيمة المخزون SYP',
            _formatCurrency(inventoryValues['SYP'] ?? 0.0, 'SYP'),
            Icons.currency_exchange,
            Colors.orange,
          ),
        ),
      ],
    );
  }

  Widget _buildInventorySummaryCard(
    String title,
    String value,
    IconData icon,
    Color color,
  ) {
    return Card(
      elevation: 4,
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            Icon(icon, size: 48, color: color),
            const SizedBox(height: 12),
            Text(
              title,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              value,
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: color,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDebtSection(
    String title,
    Map<String, double> debts,
    Color color,
    IconData icon,
    String description,
  ) {
    final totalDebt = debts.values.fold<double>(0.0, (sum, debt) => sum + debt);

    return Card(
      elevation: 4,
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(icon, size: 32, color: color),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: color,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        description,
                        style: TextStyle(fontSize: 14, color: Colors.grey[600]),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            if (totalDebt > 0) ...[
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.05),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: color.withOpacity(0.2)),
                ),
                child: Column(
                  children:
                      debts.entries.map((entry) {
                        if (entry.value <= 0) return const SizedBox.shrink();
                        return Padding(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    width: 8,
                                    height: 8,
                                    decoration: BoxDecoration(
                                      color: color,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Text(
                                    entry.key,
                                    style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ],
                              ),
                              Text(
                                _formatCurrency(entry.value, entry.key),
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  color: color,
                                ),
                              ),
                            ],
                          ),
                        );
                      }).toList(),
                ),
              ),
            ] else ...[
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.green.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.green.withOpacity(0.3)),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.check_circle,
                      color: Colors.green[600],
                      size: 24,
                    ),
                    const SizedBox(width: 12),
                    Text(
                      'لا توجد ديون مستحقة',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                        color: Colors.green[700],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildDispensesTab() {
    return StatefulBuilder(
      builder: (context, setState) {
        return FutureBuilder<List<Map<String, dynamic>>>(
          future: DBHelper.getDispensesWithDetails(
            startDate: _startDate.toIso8601String(),
            endDate: _endDate.toIso8601String(),
          ),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }

            if (snapshot.hasError) {
              return Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.error_outline, size: 64, color: Colors.red[400]),
                    const SizedBox(height: 16),
                    Text(
                      'خطأ في تحميل البيانات: ${snapshot.error}',
                      style: TextStyle(color: Colors.red[600]),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              );
            }

            final dispenses = snapshot.data ?? [];

            return _buildDispensesContent(dispenses, setState);
          },
        );
      },
    );
  }

  Widget _buildDispensesContent(
    List<Map<String, dynamic>> dispenses,
    StateSetter setState,
  ) {
    // Group dispenses by period
    // No grouping needed for table format

    return SingleChildScrollView(
      child: Column(
        children: [
          // Filters section
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.grey[50],
              border: Border(bottom: BorderSide(color: Colors.grey[300]!)),
            ),
            child: Column(
              children: [
                // Period grouping buttons
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _buildDispenseGroupingButton('all', 'الكل'),
                    _buildDispenseGroupingButton('daily', 'يومي'),
                    _buildDispenseGroupingButton('monthly', 'شهري'),
                    _buildDispenseGroupingButton('yearly', 'سنوي'),
                  ],
                ),
              ],
            ),
          ),

          // Summary cards and pie chart
          Container(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                // Summary cards row
                Row(
                  children: [
                    Expanded(
                      child: _buildDispenseSummaryCard(
                        'USD',
                        _calculateTotalByCurrency(dispenses, 'USD'),
                        Colors.green,
                        Icons.attach_money,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _buildDispenseSummaryCard(
                        'TRY',
                        _calculateTotalByCurrency(dispenses, 'TRY'),
                        Colors.red,
                        Icons.currency_lira,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _buildDispenseSummaryCard(
                        'SYP',
                        _calculateTotalByCurrency(dispenses, 'SYP'),
                        Colors.blue,
                        Icons.currency_exchange,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                // Pie chart
                _buildDispensePieChart(dispenses),
              ],
            ),
          ),

          // Category totals table
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 16),
            child: _buildCategoryTotalsTable(dispenses),
          ),
          const SizedBox(height: 16),

          // Dispenses table
          dispenses.isEmpty
              ? Container(
                height: 200,
                child: const Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.receipt_long, size: 64, color: Colors.grey),
                      SizedBox(height: 16),
                      Text(
                        'لا توجد مصروفات في هذه الفترة',
                        style: TextStyle(fontSize: 18, color: Colors.grey),
                      ),
                    ],
                  ),
                ),
              )
              : Container(
                margin: const EdgeInsets.all(16),
                child: _buildDispensesTable(dispenses),
              ),
        ],
      ),
    );
  }

  Widget _buildDispenseSummaryCard(
    String currency,
    double amount,
    Color color,
    IconData icon,
  ) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.3)),
        boxShadow: [
          BoxShadow(
            color: color.withOpacity(0.1),
            spreadRadius: 1,
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, color: color, size: 24),
          ),
          const SizedBox(height: 8),
          Text(
            currency,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: Colors.grey[600],
            ),
          ),
          const SizedBox(height: 4),
          Text(
            amount.toStringAsFixed(2),
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  double _calculateTotalByCurrency(
    List<Map<String, dynamic>> dispenses,
    String currency,
  ) {
    return dispenses
        .where((d) => d['currency'] == currency)
        .fold(0.0, (sum, d) => sum + (d['amount'] as num).toDouble());
  }

  Color _getCurrencyColor(String currency) {
    switch (currency) {
      case 'USD':
        return Colors.green;
      case 'TRY':
        return Colors.red;
      case 'SYP':
        return Colors.blue;
      default:
        return Colors.grey;
    }
  }

  IconData _getIconFromString(String? iconString) {
    switch (iconString) {
      case 'attach_money':
        return Icons.attach_money;
      case 'local_gas_station':
        return Icons.local_gas_station;
      case 'build':
        return Icons.build;
      case 'category':
        return Icons.category;
      case 'receipt':
        return Icons.receipt;
      case 'shopping_cart':
        return Icons.shopping_cart;
      case 'restaurant':
        return Icons.restaurant;
      case 'car_repair':
        return Icons.car_repair;
      default:
        return Icons.receipt_long;
    }
  }

  Future<void> _selectDateRange(
    BuildContext context,
    StateSetter setState,
  ) async {
    final DateTimeRange? picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
      initialDateRange: DateTimeRange(start: _startDate, end: _endDate),
      locale: const Locale('ar'),
    );

    if (picked != null) {
      setState(() {
        _startDate = picked.start;
        _endDate = picked.end;
      });
    }
  }

  Widget _buildDispenseGroupingButton(String value, String label) {
    final isSelected = _salesDateGrouping == value;
    return ElevatedButton(
      onPressed: () {
        setState(() {
          _salesDateGrouping = value;
        });
      },
      style: ElevatedButton.styleFrom(
        backgroundColor: isSelected ? Colors.blue[700] : Colors.grey[300],
        foregroundColor: isSelected ? Colors.white : Colors.black87,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
      child: Text(label),
    );
  }

  List<Map<String, dynamic>> _processDispensesByPeriod(
    List<Map<String, dynamic>> dispenses,
  ) {
    if (_salesDateGrouping == 'all') {
      // Return all dispenses sorted by timestamp (newest first)
      final sortedDispenses = List<Map<String, dynamic>>.from(dispenses);
      sortedDispenses.sort(
        (a, b) => DateTime.parse(
          b['timestamp'],
        ).compareTo(DateTime.parse(a['timestamp'])),
      );
      return sortedDispenses
          .map((dispense) => {'dispense': dispense, 'period': null})
          .toList();
    }

    // Group dispenses by period
    final Map<String, List<Map<String, dynamic>>> grouped = {};

    for (final dispense in dispenses) {
      final timestamp = DateTime.parse(dispense['timestamp']);
      String key;

      switch (_salesDateGrouping) {
        case 'daily':
          key = DateFormat('yyyy/MM/dd', 'ar').format(timestamp);
          break;
        case 'monthly':
          key = DateFormat('yyyy/MM', 'ar').format(timestamp);
          break;
        case 'yearly':
          key = DateFormat('yyyy', 'ar').format(timestamp);
          break;
        default:
          key = DateFormat('yyyy/MM/dd', 'ar').format(timestamp);
      }

      grouped.putIfAbsent(key, () => []).add(dispense);
    }

    // Convert grouped data to list format with period info
    final List<Map<String, dynamic>> result = [];
    final sortedKeys =
        grouped.keys.toList()..sort((a, b) => b.compareTo(a)); // Latest first

    for (final key in sortedKeys) {
      final periodDispenses = grouped[key]!;
      // Sort dispenses within each period by timestamp (newest first)
      periodDispenses.sort(
        (a, b) => DateTime.parse(
          b['timestamp'],
        ).compareTo(DateTime.parse(a['timestamp'])),
      );

      for (final dispense in periodDispenses) {
        result.add({'dispense': dispense, 'period': key});
      }
    }

    return result;
  }

  String _getPeriodColumnTitle() {
    switch (_salesDateGrouping) {
      case 'daily':
        return 'اليوم';
      case 'monthly':
        return 'الشهر';
      case 'yearly':
        return 'السنة';
      default:
        return 'الفترة';
    }
  }

  Widget _buildDispensesTable(List<Map<String, dynamic>> dispenses) {
    if (_salesDateGrouping == 'all') {
      return _buildDetailedTable(dispenses);
    } else {
      return _buildSummaryTable(dispenses);
    }
  }

  Widget _buildDetailedTable(List<Map<String, dynamic>> dispenses) {
    // Sort dispenses by timestamp (newest first)
    final sortedDispenses = List<Map<String, dynamic>>.from(dispenses);
    sortedDispenses.sort(
      (a, b) => DateTime.parse(
        b['timestamp'],
      ).compareTo(DateTime.parse(a['timestamp'])),
    );

    if (sortedDispenses.isEmpty) {
      return const Card(
        elevation: 2,
        child: Padding(
          padding: EdgeInsets.all(32),
          child: Center(
            child: Text(
              'لا توجد بيانات للفترة المحددة',
              style: TextStyle(fontSize: 16, color: Colors.grey),
            ),
          ),
        ),
      );
    }

    return Card(
      elevation: 4,
      margin: EdgeInsets.zero,
      child: Container(
        width: double.infinity,
        child: DataTable(
          columnSpacing: 20,
          dataRowHeight: 60,
          headingRowHeight: 65,
          headingRowColor: MaterialStateProperty.all(Colors.blue[50]),
          columns: const [
            DataColumn(
              label: Text(
                'التاريخ',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
            ),
            DataColumn(
              label: Text(
                'الفئة',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
            ),
            DataColumn(
              label: Text(
                'الوصف',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
            ),
            DataColumn(
              label: Text(
                'المبلغ',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
              numeric: true,
            ),
            DataColumn(
              label: Text(
                'العملة',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
            ),
          ],
          rows:
              sortedDispenses.map((dispense) {
                final timestamp = DateTime.parse(dispense['timestamp']);
                final categoryColor =
                    dispense['category_color'] != null
                        ? Color(
                          int.parse(
                            dispense['category_color'].toString().replaceFirst(
                              '#',
                              '0xFF',
                            ),
                          ),
                        )
                        : Colors.grey;
                final currencyColor = _getCurrencyColor(dispense['currency']);

                return DataRow(
                  cells: [
                    DataCell(
                      Text(
                        DateFormat('yyyy/MM/dd HH:mm').format(timestamp),
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                    DataCell(
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(4),
                            decoration: BoxDecoration(
                              color: categoryColor.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Icon(
                              _getIconFromString(dispense['category_icon']),
                              color: categoryColor,
                              size: 20,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Flexible(
                            child: Text(
                              dispense['category_name'] ?? 'غير محدد',
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w500,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                    DataCell(
                      Text(
                        dispense['description'] ?? '',
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w500,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    DataCell(
                      Text(
                        dispense['amount'].toStringAsFixed(2),
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: currencyColor,
                        ),
                      ),
                    ),
                    DataCell(
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: currencyColor.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          dispense['currency'],
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: currencyColor,
                          ),
                        ),
                      ),
                    ),
                  ],
                );
              }).toList(),
        ),
      ),
    );
  }

  Widget _buildDispensePieChart(List<Map<String, dynamic>> dispenses) {
    if (dispenses.isEmpty) {
      return Card(
        elevation: 4,
        child: Container(
          height: 400,
          padding: const EdgeInsets.all(20),
          child: const Center(
            child: Text(
              'لا توجد بيانات للعرض',
              style: TextStyle(fontSize: 18, color: Colors.grey),
            ),
          ),
        ),
      );
    }

    // Group dispenses by currency and category
    final Map<String, Map<String, double>> currencyData = {
      'USD': {},
      'TRY': {},
      'SYP': {},
    };
    final Map<String, Color> categoryColors = {};
    final Map<String, IconData> categoryIcons = {};

    for (final dispense in dispenses) {
      final categoryName = dispense['category_name'] ?? 'غير محدد';
      final amount = (dispense['amount'] ?? 0.0).toDouble();
      final currency = dispense['currency'] ?? 'USD';
      final categoryColor =
          dispense['category_color'] != null
              ? Color(
                int.parse(
                  dispense['category_color'].toString().replaceFirst(
                    '#',
                    '0xFF',
                  ),
                ),
              )
              : Colors.grey;
      final categoryIcon = _getIconFromString(dispense['category_icon']);

      if (currencyData.containsKey(currency)) {
        currencyData[currency]![categoryName] =
            (currencyData[currency]![categoryName] ?? 0.0) + amount;
        categoryColors[categoryName] = categoryColor;
        categoryIcons[categoryName] = categoryIcon;
      }
    }

    return Card(
      elevation: 4,
      child: Container(
        height: 400,
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            const Text(
              'توزيع المصروفات حسب الفئة والعملة',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 20),
            Expanded(
              child: Row(
                children: [
                  // USD Chart
                  Expanded(
                    child: _buildCurrencyPieChart(
                      'USD',
                      currencyData['USD']!,
                      categoryColors,
                      categoryIcons,
                      Colors.green,
                    ),
                  ),
                  const SizedBox(width: 16),
                  // TRY Chart
                  Expanded(
                    child: _buildCurrencyPieChart(
                      'TRY',
                      currencyData['TRY']!,
                      categoryColors,
                      categoryIcons,
                      Colors.red,
                    ),
                  ),
                  const SizedBox(width: 16),
                  // SYP Chart
                  Expanded(
                    child: _buildCurrencyPieChart(
                      'SYP',
                      currencyData['SYP']!,
                      categoryColors,
                      categoryIcons,
                      Colors.blue,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<Map<String, dynamic>> _createSummaryData(
    List<Map<String, dynamic>> dispenses,
  ) {
    final Map<String, Map<String, Map<String, double>>> groupedData = {};

    for (final dispense in dispenses) {
      final timestamp = DateTime.parse(dispense['timestamp']);
      String period;

      switch (_salesDateGrouping) {
        case 'daily':
          period = DateFormat('yyyy/MM/dd').format(timestamp);
          break;
        case 'monthly':
          period = DateFormat('yyyy/MM').format(timestamp);
          break;
        case 'yearly':
          period = DateFormat('yyyy').format(timestamp);
          break;
        default:
          period = 'الكل';
      }

      final categoryName = dispense['category_name'] ?? 'غير محدد';
      final currency = dispense['currency'] ?? 'USD';
      final amount = (dispense['amount'] ?? 0.0).toDouble();

      groupedData.putIfAbsent(period, () => {});
      groupedData[period]!.putIfAbsent(
        categoryName,
        () => {'USD': 0.0, 'TRY': 0.0, 'SYP': 0.0},
      );
      groupedData[period]![categoryName]![currency] =
          (groupedData[period]![categoryName]![currency] ?? 0.0) + amount;
    }

    final List<Map<String, dynamic>> summaryData = [];

    for (final periodEntry in groupedData.entries) {
      final period = periodEntry.key;
      final categoryData = periodEntry.value;

      for (final categoryEntry in categoryData.entries) {
        final categoryName = categoryEntry.key;
        final currencyTotals = categoryEntry.value;

        // Find category details from original dispenses
        final categoryDispense = dispenses.firstWhere(
          (d) => (d['category_name'] ?? 'غير محدد') == categoryName,
          orElse:
              () => {'category_color': '#808080', 'category_icon': 'category'},
        );

        final categoryColor =
            categoryDispense['category_color'] != null
                ? Color(
                  int.parse(
                    categoryDispense['category_color'].toString().replaceFirst(
                      '#',
                      '0xFF',
                    ),
                  ),
                )
                : Colors.grey;
        final categoryIcon = _getIconFromString(
          categoryDispense['category_icon'],
        );

        summaryData.add({
          'period': period,
          'categoryName': categoryName,
          'categoryColor': categoryColor,
          'categoryIcon': categoryIcon,
          'usdTotal': currencyTotals['USD'] ?? 0.0,
          'tryTotal': currencyTotals['TRY'] ?? 0.0,
          'sypTotal': currencyTotals['SYP'] ?? 0.0,
        });
      }
    }

    // Sort by period (newest first) and then by category
    summaryData.sort((a, b) {
      final periodComparison = b['period'].compareTo(
        a['period'],
      ); // Reversed for newest first
      if (periodComparison != 0) return periodComparison;
      return a['categoryName'].compareTo(b['categoryName']);
    });

    return summaryData;
  }

  Widget _buildSummaryTable(List<Map<String, dynamic>> dispenses) {
    final summaryData = _createSummaryData(dispenses);

    if (summaryData.isEmpty) {
      return const Card(
        elevation: 2,
        child: Padding(
          padding: EdgeInsets.all(32),
          child: Center(
            child: Text(
              'لا توجد بيانات للفترة المحددة',
              style: TextStyle(fontSize: 16, color: Colors.grey),
            ),
          ),
        ),
      );
    }

    return Card(
      elevation: 4,
      margin: EdgeInsets.zero,
      child: Container(
        width: double.infinity,
        child: DataTable(
          columnSpacing: 20,
          dataRowHeight: 60,
          headingRowHeight: 65,
          headingRowColor: MaterialStateProperty.all(Colors.blue[50]),
          columns: [
            DataColumn(
              label: Text(
                _getPeriodColumnTitle(),
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
            ),
            const DataColumn(
              label: Text(
                'الفئة',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
            ),
            const DataColumn(
              label: Text(
                'USD',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                  color: Colors.green,
                ),
              ),
              numeric: true,
            ),
            const DataColumn(
              label: Text(
                'TRY',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                  color: Colors.red,
                ),
              ),
              numeric: true,
            ),
            const DataColumn(
              label: Text(
                'SYP',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                  color: Colors.blue,
                ),
              ),
              numeric: true,
            ),
          ],
          rows:
              summaryData.map((item) {
                final period = item['period'] as String;
                final categoryName = item['categoryName'] as String;
                final categoryColor = item['categoryColor'] as Color;
                final categoryIcon = item['categoryIcon'] as IconData;
                final usdTotal = item['usdTotal'] as double;
                final tryTotal = item['tryTotal'] as double;
                final sypTotal = item['sypTotal'] as double;

                return DataRow(
                  cells: [
                    DataCell(
                      Text(
                        period,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    DataCell(
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(4),
                            decoration: BoxDecoration(
                              color: categoryColor.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Icon(
                              categoryIcon,
                              color: categoryColor,
                              size: 20,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Flexible(
                            child: Text(
                              categoryName,
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w500,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                    DataCell(
                      Text(
                        usdTotal > 0 ? usdTotal.toStringAsFixed(2) : '-',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: usdTotal > 0 ? Colors.green : Colors.grey,
                        ),
                      ),
                    ),
                    DataCell(
                      Text(
                        tryTotal > 0 ? tryTotal.toStringAsFixed(2) : '-',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: tryTotal > 0 ? Colors.red : Colors.grey,
                        ),
                      ),
                    ),
                    DataCell(
                      Text(
                        sypTotal > 0 ? sypTotal.toStringAsFixed(2) : '-',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: sypTotal > 0 ? Colors.blue : Colors.grey,
                        ),
                      ),
                    ),
                  ],
                );
              }).toList(),
        ),
      ),
    );
  }

  Widget _buildCategoryTotalsTable(List<Map<String, dynamic>> dispenses) {
    if (dispenses.isEmpty) {
      return const SizedBox.shrink();
    }

    // Group dispenses by category and calculate totals for each currency
    final Map<String, Map<String, double>> categoryTotals = {};
    final Map<String, Color> categoryColors = {};
    final Map<String, IconData> categoryIcons = {};

    for (final dispense in dispenses) {
      final categoryName = dispense['category_name'] ?? 'غير محدد';
      final amount = (dispense['amount'] ?? 0.0).toDouble();
      final currency = dispense['currency'] ?? 'USD';
      final categoryColor =
          dispense['category_color'] != null
              ? Color(
                int.parse(
                  dispense['category_color'].toString().replaceFirst(
                    '#',
                    '0xFF',
                  ),
                ),
              )
              : Colors.grey;
      final categoryIcon = _getIconFromString(dispense['category_icon']);

      categoryTotals.putIfAbsent(
        categoryName,
        () => {'USD': 0.0, 'TRY': 0.0, 'SYP': 0.0},
      );
      categoryTotals[categoryName]![currency] =
          (categoryTotals[categoryName]![currency] ?? 0.0) + amount;
      categoryColors[categoryName] = categoryColor;
      categoryIcons[categoryName] = categoryIcon;
    }

    return Card(
      elevation: 4,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'إجمالي المصروفات حسب الفئة',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            DataTable(
              columnSpacing: 20,
              dataRowHeight: 60,
              headingRowHeight: 65,
              headingRowColor: MaterialStateProperty.all(Colors.blue[50]),
              columns: const [
                DataColumn(
                  label: Text(
                    'الفئة',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                ),
                DataColumn(
                  label: Text(
                    'إجمالي USD',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                  numeric: true,
                ),
                DataColumn(
                  label: Text(
                    'إجمالي TRY',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                  numeric: true,
                ),
                DataColumn(
                  label: Text(
                    'إجمالي SYP',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                  numeric: true,
                ),
              ],
              rows:
                  categoryTotals.entries.map((entry) {
                    final categoryName = entry.key;
                    final totals = entry.value;
                    final usdTotal = totals['USD'] ?? 0.0;
                    final tryTotal = totals['TRY'] ?? 0.0;
                    final sypTotal = totals['SYP'] ?? 0.0;
                    final categoryColor =
                        categoryColors[categoryName] ?? Colors.grey;
                    final categoryIcon =
                        categoryIcons[categoryName] ?? Icons.category;

                    return DataRow(
                      cells: [
                        DataCell(
                          Row(
                            children: [
                              Container(
                                width: 24,
                                height: 24,
                                decoration: BoxDecoration(
                                  color: categoryColor,
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Icon(
                                  categoryIcon,
                                  size: 16,
                                  color: Colors.white,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  categoryName,
                                  style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w500,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ),
                        DataCell(
                          Text(
                            usdTotal > 0 ? usdTotal.toStringAsFixed(2) : '-',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: usdTotal > 0 ? Colors.green : Colors.grey,
                            ),
                          ),
                        ),
                        DataCell(
                          Text(
                            tryTotal > 0 ? tryTotal.toStringAsFixed(2) : '-',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: tryTotal > 0 ? Colors.red : Colors.grey,
                            ),
                          ),
                        ),
                        DataCell(
                          Text(
                            sypTotal > 0 ? sypTotal.toStringAsFixed(2) : '-',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: sypTotal > 0 ? Colors.blue : Colors.grey,
                            ),
                          ),
                        ),
                      ],
                    );
                  }).toList(),
            ),
          ],
        ),
      ),
    );
  }
}
