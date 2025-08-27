import 'package:flutter/material.dart';
import 'package:ls/db_helper.dart';
import 'package:ls/models/fuel_purchase.dart';
import 'package:intl/intl.dart';

class FuelPurchasesSummaryScreen extends StatefulWidget {
  const FuelPurchasesSummaryScreen({Key? key}) : super(key: key);

  @override
  State<FuelPurchasesSummaryScreen> createState() =>
      _FuelPurchasesSummaryScreenState();
}

class _FuelPurchasesSummaryScreenState
    extends State<FuelPurchasesSummaryScreen> {
  List<FuelPurchase> _fuelPurchases = [];
  List<Map<String, dynamic>> _tanks = [];
  Map<int, String> _tankIdToFuelType = {};
  bool _loading = true;
  String? _error;
  DateTime _startDate = DateTime(2020, 1, 1);
  DateTime _endDate = DateTime.now();
  String _selectedGrouping = 'monthly'; // 'daily', 'monthly', 'yearly', 'all'

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      // Load tanks first to get fuel types
      final tanks = await DBHelper.queryAll('tanks');
      _tanks = tanks;
      _tankIdToFuelType = {
        for (var tank in tanks) tank['id'] as int: tank['fuelType'] as String,
      };

      // Load fuel purchases within date range
      final purchases = await DBHelper.getFuelPurchases(
        startDate: _startDate.toIso8601String(),
        endDate: _endDate.toIso8601String(),
      );
      _fuelPurchases = purchases;
    } catch (e) {
      _error = 'فشل في تحميل البيانات: $e';
    } finally {
      setState(() => _loading = false);
    }
  }

  void _setGrouping(String grouping) {
    setState(() {
      _selectedGrouping = grouping;
    });
  }

  Widget _buildGroupingSelector() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.grey[50],
        border: Border(bottom: BorderSide(color: Colors.grey[300]!)),
      ),
      child: Row(
        children: [
          const Text(
            'تجميع البيانات حسب: ',
            style: TextStyle(fontWeight: FontWeight.w600, fontSize: 16),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Wrap(
              spacing: 12,
              children: [
                _buildGroupingButton('يومي', 'daily', Icons.today),
                _buildGroupingButton('شهري', 'monthly', Icons.calendar_month),
                _buildGroupingButton('سنوي', 'yearly', Icons.calendar_today),
                _buildGroupingButton('الكل', 'all', Icons.all_inclusive),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGroupingButton(String label, String grouping, [IconData? icon]) {
    final isSelected = _selectedGrouping == grouping;
    return ElevatedButton.icon(
      onPressed: () => _setGrouping(grouping),
      icon: icon != null ? Icon(icon, size: 16) : const SizedBox.shrink(),
      label: Text(label),
      style: ElevatedButton.styleFrom(
        backgroundColor: isSelected ? Colors.blue[700] : Colors.grey[300],
        foregroundColor: isSelected ? Colors.white : Colors.black87,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
    );
  }

  Map<String, Map<String, dynamic>> _calculateSummaryData() {
    if (_selectedGrouping == 'all') {
      return _calculateSummaryByFuelType();
    } else {
      return _calculateSummaryByTimePeriod();
    }
  }

  Map<String, Map<String, dynamic>> _calculateSummaryByFuelType() {
    final summaryData = <String, Map<String, dynamic>>{};

    for (final purchase in _fuelPurchases) {
      final fuelType = _tankIdToFuelType[purchase.tankId] ?? 'غير محدد';

      if (!summaryData.containsKey(fuelType)) {
        summaryData[fuelType] = {
          'totalLitres': 0.0,
          'totalCostUSD': 0.0,
          'totalCostTRY': 0.0,
          'totalCostSYP': 0.0,
          'countUSD': 0.0,
          'countTRY': 0.0,
          'countSYP': 0.0,
        };
      }

      final data = summaryData[fuelType]!;
      data['totalLitres'] = data['totalLitres'] + purchase.quantity;

      switch (purchase.currency) {
        case 'USD':
          data['totalCostUSD'] = data['totalCostUSD'] + purchase.totalCost;
          data['countUSD'] = data['countUSD'] + purchase.quantity;
          break;
        case 'TRY':
          data['totalCostTRY'] = data['totalCostTRY'] + purchase.totalCost;
          data['countTRY'] = data['countTRY'] + purchase.quantity;
          break;
        case 'SYP':
          data['totalCostSYP'] = data['totalCostSYP'] + purchase.totalCost;
          data['countSYP'] = data['countSYP'] + purchase.quantity;
          break;
      }
    }

    return summaryData;
  }

  Map<String, Map<String, dynamic>> _calculateSummaryByTimePeriod() {
    final summaryData = <String, Map<String, dynamic>>{};

    for (final purchase in _fuelPurchases) {
      final purchaseDate = DateTime.parse(purchase.purchaseDate);
      String periodKey;

      switch (_selectedGrouping) {
        case 'daily':
          periodKey = DateFormat('yyyy-MM-dd', 'ar').format(purchaseDate);
          break;
        case 'monthly':
          periodKey = DateFormat('yyyy-MM', 'ar').format(purchaseDate);
          break;
        case 'yearly':
          periodKey = DateFormat('yyyy', 'ar').format(purchaseDate);
          break;
        default:
          periodKey = 'الكل';
      }

      if (!summaryData.containsKey(periodKey)) {
        summaryData[periodKey] = {
          'totalLitres': 0.0,
          'totalCostUSD': 0.0,
          'totalCostTRY': 0.0,
          'totalCostSYP': 0.0,
          'countUSD': 0.0,
          'countTRY': 0.0,
          'countSYP': 0.0,
        };
      }

      final data = summaryData[periodKey]!;
      data['totalLitres'] = data['totalLitres'] + purchase.quantity;

      switch (purchase.currency) {
        case 'USD':
          data['totalCostUSD'] = data['totalCostUSD'] + purchase.totalCost;
          data['countUSD'] = data['countUSD'] + purchase.quantity;
          break;
        case 'TRY':
          data['totalCostTRY'] = data['totalCostTRY'] + purchase.totalCost;
          data['countTRY'] = data['countTRY'] + purchase.quantity;
          break;
        case 'SYP':
          data['totalCostSYP'] = data['totalCostSYP'] + purchase.totalCost;
          data['countSYP'] = data['countSYP'] + purchase.quantity;
          break;
      }
    }

    return summaryData;
  }

  String _getTableTitle() {
    switch (_selectedGrouping) {
      case 'daily':
        return 'تفصيل المشتريات حسب اليوم';
      case 'monthly':
        return 'تفصيل المشتريات حسب الشهر';
      case 'yearly':
        return 'تفصيل المشتريات حسب السنة';
      case 'all':
        return 'تفصيل المشتريات حسب نوع الوقود';
      default:
        return 'تفصيل المشتريات';
    }
  }

  String _getColumnHeader() {
    switch (_selectedGrouping) {
      case 'daily':
        return 'التاريخ';
      case 'monthly':
        return 'الشهر';
      case 'yearly':
        return 'السنة';
      case 'all':
        return 'نوع الوقود';
      default:
        return 'الفترة';
    }
  }

  String _formatCurrency(double amount, String currency) {
    final formatter = NumberFormat('#,##0.00', 'ar');
    return '${formatter.format(amount)} $currency';
  }

  String _formatQuantity(double quantity) {
    final formatter = NumberFormat('#,##0.00', 'ar');
    return '${formatter.format(quantity)} لتر';
  }

  double _calculateAveragePrice(double totalCost, double totalQuantity) {
    return totalQuantity > 0 ? totalCost / totalQuantity : 0.0;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [_buildGroupingSelector(), Expanded(child: _buildBody())],
      ),
    );
  }

  Widget _buildBody() {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_error != null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.error_outline, size: 64, color: Colors.red[300]),
            const SizedBox(height: 16),
            Text(
              _error!,
              style: TextStyle(fontSize: 16, color: Colors.red[600]),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: _loadData,
              child: const Text('إعادة المحاولة'),
            ),
          ],
        ),
      );
    }

    if (_fuelPurchases.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.inbox_outlined, size: 64, color: Colors.grey[400]),
            const SizedBox(height: 16),
            Text(
              'لا توجد مشتريات وقود في الفترة المحددة',
              style: TextStyle(fontSize: 16, color: Colors.grey[600]),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadData,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildSummaryCards(),
            const SizedBox(height: 24),
            _buildSummaryTable(),
          ],
        ),
      ),
    );
  }

  Widget _buildSummaryCards() {
    final summaryData = _calculateSummaryData();
    final totalLitres = summaryData.values.fold<double>(
      0.0,
      (sum, data) => sum + (data['totalLitres'] as double),
    );
    final totalCostUSD = summaryData.values.fold<double>(
      0.0,
      (sum, data) => sum + (data['totalCostUSD'] as double),
    );
    final totalCostTRY = summaryData.values.fold<double>(
      0.0,
      (sum, data) => sum + (data['totalCostTRY'] as double),
    );
    final totalCostSYP = summaryData.values.fold<double>(
      0.0,
      (sum, data) => sum + (data['totalCostSYP'] as double),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'ملخص إجمالي المشتريات',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: Colors.blue[700],
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _buildSummaryCard(
                'إجمالي اللترات',
                _formatQuantity(totalLitres),
                Icons.local_gas_station,
                Colors.blue,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _buildSummaryCard(
                'عدد العمليات',
                '${_fuelPurchases.length} عملية',
                Icons.receipt,
                Colors.green,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _buildSummaryCard(
                'إجمالي USD',
                _formatCurrency(totalCostUSD, 'USD'),
                Icons.attach_money,
                Colors.green[700]!,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _buildSummaryCard(
                'إجمالي TRY',
                _formatCurrency(totalCostTRY, 'TRY'),
                Icons.currency_lira,
                Colors.red[700]!,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _buildSummaryCard(
                'إجمالي SYP',
                _formatCurrency(totalCostSYP, 'SYP'),
                Icons.currency_exchange,
                Colors.orange[700]!,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildSummaryCard(
    String title,
    String value,
    IconData icon,
    Color color,
  ) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Icon(icon, size: 32, color: color),
            const SizedBox(height: 8),
            Text(
              title,
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 4),
            Text(
              value,
              style: TextStyle(
                fontSize: 16,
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

  Widget _buildSummaryTable() {
    final summaryData = _calculateSummaryData();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          _getTableTitle(),
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: Colors.blue[700],
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: DataTable(
              columns: [
                DataColumn(
                  label: Text(
                    _getColumnHeader(),
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
                DataColumn(
                  label: Text(
                    'إجمالي اللترات',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
                DataColumn(
                  label: Text(
                    'إجمالي USD',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
                DataColumn(
                  label: Text(
                    'متوسط سعر USD',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
                DataColumn(
                  label: Text(
                    'إجمالي TRY',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
                DataColumn(
                  label: Text(
                    'متوسط سعر TRY',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
                DataColumn(
                  label: Text(
                    'إجمالي SYP',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
                DataColumn(
                  label: Text(
                    'متوسط سعر SYP',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
              ],
              rows:
                  summaryData.entries.map((entry) {
                    final fuelType = entry.key;
                    final data = entry.value;
                    final totalLitres = data['totalLitres'] as double;
                    final totalCostUSD = data['totalCostUSD'] as double;
                    final totalCostTRY = data['totalCostTRY'] as double;
                    final totalCostSYP = data['totalCostSYP'] as double;
                    final countUSD = data['countUSD'] as double;
                    final countTRY = data['countTRY'] as double;
                    final countSYP = data['countSYP'] as double;

                    return DataRow(
                      cells: [
                        DataCell(
                          Text(
                            fuelType,
                            style: const TextStyle(fontWeight: FontWeight.w500),
                          ),
                        ),
                        DataCell(Text(_formatQuantity(totalLitres))),
                        DataCell(
                          Text(
                            totalCostUSD > 0
                                ? _formatCurrency(totalCostUSD, 'USD')
                                : '-',
                            style: TextStyle(
                              color:
                                  totalCostUSD > 0
                                      ? Colors.green[700]
                                      : Colors.grey,
                            ),
                          ),
                        ),
                        DataCell(
                          Text(
                            countUSD > 0
                                ? '${_calculateAveragePrice(totalCostUSD, countUSD).toStringAsFixed(2)} USD/لتر'
                                : '-',
                            style: TextStyle(
                              color:
                                  countUSD > 0 ? Colors.blue[700] : Colors.grey,
                            ),
                          ),
                        ),
                        DataCell(
                          Text(
                            totalCostTRY > 0
                                ? _formatCurrency(totalCostTRY, 'TRY')
                                : '-',
                            style: TextStyle(
                              color:
                                  totalCostTRY > 0
                                      ? Colors.red[700]
                                      : Colors.grey,
                            ),
                          ),
                        ),
                        DataCell(
                          Text(
                            countTRY > 0
                                ? '${_calculateAveragePrice(totalCostTRY, countTRY).toStringAsFixed(2)} TRY/لتر'
                                : '-',
                            style: TextStyle(
                              color:
                                  countTRY > 0 ? Colors.blue[700] : Colors.grey,
                            ),
                          ),
                        ),
                        DataCell(
                          Text(
                            totalCostSYP > 0
                                ? _formatCurrency(totalCostSYP, 'SYP')
                                : '-',
                            style: TextStyle(
                              color:
                                  totalCostSYP > 0
                                      ? Colors.orange[700]
                                      : Colors.grey,
                            ),
                          ),
                        ),
                        DataCell(
                          Text(
                            countSYP > 0
                                ? '${_calculateAveragePrice(totalCostSYP, countSYP).toStringAsFixed(2)} SYP/لتر'
                                : '-',
                            style: TextStyle(
                              color:
                                  countSYP > 0 ? Colors.blue[700] : Colors.grey,
                            ),
                          ),
                        ),
                      ],
                    );
                  }).toList(),
            ),
          ),
        ),
      ],
    );
  }
}
