import 'package:flutter/material.dart';
import 'package:ls/db_helper.dart';
import 'package:ls/models/fuel_sale.dart';
import 'package:ls/models/tank.dart';
import 'package:ls/models/worker.dart';
import 'package:intl/intl.dart';

class SalesReportScreen extends StatefulWidget {
  const SalesReportScreen({Key? key}) : super(key: key);

  @override
  State<SalesReportScreen> createState() => _SalesReportScreenState();
}

class _SalesReportScreenState extends State<SalesReportScreen>
    with TickerProviderStateMixin {
  late TabController _tabController;
  List<FuelSale> _fuelSales = [];
  List<Tank> _tanks = [];
  List<Worker> _workers = [];
  bool _loading = true;
  String? _error;

  // Date filtering
  DateTime _startDate = DateTime.now().subtract(const Duration(days: 30));
  DateTime _endDate = DateTime.now();
  String _selectedPeriod = 'month';

  // Filters
  int? _selectedTankId;
  int? _selectedWorkerId;
  String? _selectedCurrency;

  // Data maps
  Map<int, String> _tankIdToFuelType = {};
  Map<int, String> _workerIdToName = {};

  final DateFormat _dateFormatter = DateFormat('yyyy/MM/dd HH:mm', 'ar');
  final DateFormat _dayFormatter = DateFormat('yyyy/MM/dd', 'ar');

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    _loadData();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      // Load all data
      final fuelSales = await DBHelper.getFuelSales(
        startDate: _startDate.toIso8601String(),
        endDate: _endDate.toIso8601String(),
      );
      final tanks = await DBHelper.getTanks();
      final workers = await DBHelper.getWorkers();

      // Build maps
      final tankMap = {for (var t in tanks) t.id!: t.fuelType};
      final workerMap = {for (var w in workers) w.id!: w.name};

      setState(() {
        _fuelSales = fuelSales;
        _tanks = tanks;
        _workers = workers;
        _tankIdToFuelType = tankMap;
        _workerIdToName = workerMap;
        _loading = false;
      });
    } catch (e) {
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  List<FuelSale> get _filteredSales {
    return _fuelSales.where((sale) {
      if (_selectedTankId != null && sale.tankId != _selectedTankId) {
        return false;
      }
      if (_selectedWorkerId != null && sale.workerId != _selectedWorkerId) {
        return false;
      }
      if (_selectedCurrency != null && sale.currency != _selectedCurrency) {
        return false;
      }
      return true;
    }).toList();
  }

  void _setPeriod(String period) {
    setState(() {
      _selectedPeriod = period;
      final now = DateTime.now();
      switch (period) {
        case 'day':
          _startDate = DateTime(now.year, now.month, now.day);
          _endDate = now;
          break;
        case 'week':
          _startDate = now.subtract(const Duration(days: 7));
          _endDate = now;
          break;
        case 'month':
          _startDate = DateTime(now.year, now.month, 1);
          _endDate = now;
          break;
        case 'year':
          _startDate = DateTime(now.year, 1, 1);
          _endDate = now;
          break;
      }
    });
    _loadData();
  }

  Future<void> _selectDateRange() async {
    final picked = await showDateRangePicker(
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
        _selectedPeriod = 'custom';
      });
      _loadData();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('تقرير المبيعات الشامل'),
        backgroundColor: Colors.blue[700],
        foregroundColor: Colors.white,
        bottom: TabBar(
          controller: _tabController,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white70,
          indicatorColor: Colors.white,
          tabs: const [
            Tab(text: 'التفاصيل', icon: Icon(Icons.list)),
            Tab(text: 'الملخص', icon: Icon(Icons.summarize)),
            Tab(text: 'الإحصائيات', icon: Icon(Icons.analytics)),
            Tab(text: 'الرسوم البيانية', icon: Icon(Icons.bar_chart)),
          ],
        ),
      ),
      body: Column(
        children: [
          _buildFiltersSection(),
          Expanded(
            child:
                _loading
                    ? const Center(child: CircularProgressIndicator())
                    : _error != null
                    ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.error, size: 64, color: Colors.red),
                          const SizedBox(height: 16),
                          Text(_error!, style: TextStyle(color: Colors.red)),
                          const SizedBox(height: 16),
                          ElevatedButton(
                            onPressed: _loadData,
                            child: const Text('إعادة المحاولة'),
                          ),
                        ],
                      ),
                    )
                    : TabBarView(
                      controller: _tabController,
                      children: [
                        _buildDetailsTab(),
                        _buildSummaryTab(),
                        _buildStatisticsTab(),
                        _buildChartsTab(),
                      ],
                    ),
          ),
        ],
      ),
    );
  }

  Widget _buildFiltersSection() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.grey[50],
        border: Border(bottom: BorderSide(color: Colors.grey[300]!)),
      ),
      child: Column(
        children: [
          // Period selector
          Row(
            children: [
              const Text(
                'الفترة: ',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(width: 8),
              ...['day', 'week', 'month', 'year', 'custom'].map((period) {
                final labels = {
                  'day': 'اليوم',
                  'week': 'الأسبوع',
                  'month': 'الشهر',
                  'year': 'السنة',
                  'custom': 'مخصص',
                };
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: FilterChip(
                    label: Text(labels[period]!),
                    selected: _selectedPeriod == period,
                    onSelected: (selected) {
                      if (period == 'custom') {
                        _selectDateRange();
                      } else {
                        _setPeriod(period);
                      }
                    },
                  ),
                );
              }).toList(),
            ],
          ),
          const SizedBox(height: 12),
          // Date range display
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.blue[50],
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Colors.blue[200]!),
            ),
            child: Row(
              children: [
                const Icon(Icons.date_range, color: Colors.blue),
                const SizedBox(width: 8),
                Text(
                  'من ${_dayFormatter.format(_startDate)} إلى ${_dayFormatter.format(_endDate)}',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                const Spacer(),
                if (_selectedPeriod == 'custom')
                  TextButton(
                    onPressed: _selectDateRange,
                    child: const Text('تغيير'),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          // Filters row
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                // Tank filter
                Container(
                  margin: const EdgeInsets.only(right: 8),
                  child: DropdownButton<int?>(
                    hint: const Text('نوع الوقود'),
                    value: _selectedTankId,
                    items: [
                      const DropdownMenuItem<int?>(
                        value: null,
                        child: Text('جميع الأنواع'),
                      ),
                      ..._tanks.map(
                        (tank) => DropdownMenuItem<int?>(
                          value: tank.id,
                          child: Text(tank.fuelType),
                        ),
                      ),
                    ],
                    onChanged: (value) {
                      setState(() {
                        _selectedTankId = value;
                      });
                    },
                  ),
                ),
                // Worker filter
                Container(
                  margin: const EdgeInsets.only(right: 8),
                  child: DropdownButton<int?>(
                    hint: const Text('العامل'),
                    value: _selectedWorkerId,
                    items: [
                      const DropdownMenuItem<int?>(
                        value: null,
                        child: Text('جميع العمال'),
                      ),
                      ..._workers.map(
                        (worker) => DropdownMenuItem<int?>(
                          value: worker.id,
                          child: Text(worker.name),
                        ),
                      ),
                    ],
                    onChanged: (value) {
                      setState(() {
                        _selectedWorkerId = value;
                      });
                    },
                  ),
                ),
                // Currency filter
                Container(
                  margin: const EdgeInsets.only(right: 8),
                  child: DropdownButton<String?>(
                    hint: const Text('العملة'),
                    value: _selectedCurrency,
                    items: const [
                      DropdownMenuItem<String?>(
                        value: null,
                        child: Text('جميع العملات'),
                      ),
                      DropdownMenuItem<String?>(
                        value: 'USD',
                        child: Text('USD'),
                      ),
                      DropdownMenuItem<String?>(
                        value: 'TRY',
                        child: Text('TRY'),
                      ),
                      DropdownMenuItem<String?>(
                        value: 'SYP',
                        child: Text('SYP'),
                      ),
                    ],
                    onChanged: (value) {
                      setState(() {
                        _selectedCurrency = value;
                      });
                    },
                  ),
                ),
                // Clear filters button
                ElevatedButton.icon(
                  onPressed: () {
                    setState(() {
                      _selectedTankId = null;
                      _selectedWorkerId = null;
                      _selectedCurrency = null;
                    });
                  },
                  icon: const Icon(Icons.clear),
                  label: const Text('مسح الفلاتر'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.grey[600],
                    foregroundColor: Colors.white,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailsTab() {
    final filteredSales = _filteredSales;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Summary cards
          Row(
            children: [
              Expanded(
                child: _buildSummaryCard(
                  'إجمالي المبيعات',
                  '${filteredSales.length}',
                  Icons.receipt,
                  Colors.blue,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildSummaryCard(
                  'إجمالي اللترات',
                  '${filteredSales.fold<double>(0, (sum, sale) => sum + sale.liters).toStringAsFixed(2)}',
                  Icons.local_gas_station,
                  Colors.green,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          // Data table
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'تفاصيل المبيعات',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 16),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: DataTable(
                      columns: const [
                        DataColumn(label: Text('التاريخ')),
                        DataColumn(label: Text('نوع الوقود')),
                        DataColumn(label: Text('المضخة')),
                        DataColumn(label: Text('الكمية (لتر)')),
                        DataColumn(label: Text('السعر الكلي')),
                        DataColumn(label: Text('سعر اللتر')),
                        DataColumn(label: Text('العملة')),
                        DataColumn(label: Text('العامل')),
                        DataColumn(label: Text('الوردية')),
                      ],
                      rows:
                          filteredSales.map((sale) {
                            final date = DateTime.parse(sale.saleDate);
                            final fuelType =
                                _tankIdToFuelType[sale.tankId] ?? 'غير محدد';
                            final workerName =
                                sale.workerId != null
                                    ? (_workerIdToName[sale.workerId!] ??
                                        'غير محدد')
                                    : 'غير محدد';
                            final pricePerLiter = (sale.totalPrice /
                                    sale.liters)
                                .toStringAsFixed(2);

                            return DataRow(
                              cells: [
                                DataCell(Text(_dateFormatter.format(date))),
                                DataCell(Text(fuelType)),
                                DataCell(Text(sale.pumpId?.toString() ?? '-')),
                                DataCell(Text(sale.liters.toStringAsFixed(2))),
                                DataCell(
                                  Text(sale.totalPrice.toStringAsFixed(2)),
                                ),
                                DataCell(Text(pricePerLiter)),
                                DataCell(Text(sale.currency)),
                                DataCell(Text(workerName)),
                                DataCell(Text(sale.shiftId?.toString() ?? '-')),
                              ],
                            );
                          }).toList(),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryTab() {
    final filteredSales = _filteredSales;

    // Calculate summaries
    final summaryByCurrency = <String, Map<String, double>>{};
    final summaryByFuelType = <String, Map<String, double>>{};
    final summaryByWorker = <String, Map<String, double>>{};

    for (final sale in filteredSales) {
      final currency = sale.currency;
      final fuelType = _tankIdToFuelType[sale.tankId] ?? 'غير محدد';
      final workerName =
          sale.workerId != null
              ? (_workerIdToName[sale.workerId!] ?? 'غير محدد')
              : 'غير محدد';

      // By currency
      summaryByCurrency.putIfAbsent(currency, () => {'liters': 0, 'amount': 0});
      summaryByCurrency[currency]!['liters'] =
          (summaryByCurrency[currency]!['liters'] ?? 0) + sale.liters;
      summaryByCurrency[currency]!['amount'] =
          (summaryByCurrency[currency]!['amount'] ?? 0) + sale.totalPrice;

      // By fuel type
      summaryByFuelType.putIfAbsent(fuelType, () => {'liters': 0, 'amount': 0});
      summaryByFuelType[fuelType]!['liters'] =
          (summaryByFuelType[fuelType]!['liters'] ?? 0) + sale.liters;
      summaryByFuelType[fuelType]!['amount'] =
          (summaryByFuelType[fuelType]!['amount'] ?? 0) + sale.totalPrice;

      // By worker
      summaryByWorker.putIfAbsent(workerName, () => {'liters': 0, 'amount': 0});
      summaryByWorker[workerName]!['liters'] =
          (summaryByWorker[workerName]!['liters'] ?? 0) + sale.liters;
      summaryByWorker[workerName]!['amount'] =
          (summaryByWorker[workerName]!['amount'] ?? 0) + sale.totalPrice;
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSummarySection('ملخص حسب العملة', summaryByCurrency),
          const SizedBox(height: 24),
          _buildSummarySection('ملخص حسب نوع الوقود', summaryByFuelType),
          const SizedBox(height: 24),
          _buildSummarySection('ملخص حسب العامل', summaryByWorker),
        ],
      ),
    );
  }

  Widget _buildStatisticsTab() {
    final filteredSales = _filteredSales;

    if (filteredSales.isEmpty) {
      return const Center(child: Text('لا توجد بيانات للعرض'));
    }

    // Calculate statistics
    final totalSales = filteredSales.length;
    final totalLiters = filteredSales.fold<double>(
      0,
      (sum, sale) => sum + sale.liters,
    );
    final totalAmount = filteredSales.fold<double>(
      0,
      (sum, sale) => sum + sale.totalPrice,
    );
    final averagePerSale = totalAmount / totalSales;
    final averagePricePerLiter = totalAmount / totalLiters;

    // Most active worker
    final workerSales = <String, int>{};
    for (final sale in filteredSales) {
      final workerName =
          sale.workerId != null
              ? (_workerIdToName[sale.workerId!] ?? 'غير محدد')
              : 'غير محدد';
      workerSales[workerName] = (workerSales[workerName] ?? 0) + 1;
    }
    final mostActiveWorker = workerSales.entries.reduce(
      (a, b) => a.value > b.value ? a : b,
    );

    // Most sold fuel type
    final fuelTypeSales = <String, double>{};
    for (final sale in filteredSales) {
      final fuelType = _tankIdToFuelType[sale.tankId] ?? 'غير محدد';
      fuelTypeSales[fuelType] = (fuelTypeSales[fuelType] ?? 0) + sale.liters;
    }
    final mostSoldFuelType = fuelTypeSales.entries.reduce(
      (a, b) => a.value > b.value ? a : b,
    );

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          _buildStatCard(
            'إجمالي المبيعات',
            totalSales.toString(),
            Icons.receipt,
            Colors.blue,
          ),
          const SizedBox(height: 12),
          _buildStatCard(
            'إجمالي اللترات',
            '${totalLiters.toStringAsFixed(2)} لتر',
            Icons.local_gas_station,
            Colors.green,
          ),
          const SizedBox(height: 12),
          _buildStatCard(
            'إجمالي المبلغ',
            '${totalAmount.toStringAsFixed(2)}',
            Icons.attach_money,
            Colors.orange,
          ),
          const SizedBox(height: 12),
          _buildStatCard(
            'متوسط قيمة البيع',
            '${averagePerSale.toStringAsFixed(2)}',
            Icons.trending_up,
            Colors.purple,
          ),
          const SizedBox(height: 12),
          _buildStatCard(
            'متوسط سعر اللتر',
            '${averagePricePerLiter.toStringAsFixed(2)}',
            Icons.speed,
            Colors.red,
          ),
          const SizedBox(height: 12),
          _buildStatCard(
            'أكثر عامل نشاطاً',
            '${mostActiveWorker.key} (${mostActiveWorker.value} مبيعة)',
            Icons.person,
            Colors.teal,
          ),
          const SizedBox(height: 12),
          _buildStatCard(
            'أكثر وقود مبيعاً',
            '${mostSoldFuelType.key} (${mostSoldFuelType.value.toStringAsFixed(2)} لتر)',
            Icons.local_gas_station,
            Colors.indigo,
          ),
        ],
      ),
    );
  }

  Widget _buildChartsTab() {
    return const Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.bar_chart, size: 64, color: Colors.grey),
          SizedBox(height: 16),
          Text(
            'الرسوم البيانية',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          SizedBox(height: 8),
          Text(
            'سيتم إضافة الرسوم البيانية في التحديث القادم',
            style: TextStyle(color: Colors.grey),
          ),
        ],
      ),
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
                fontSize: 18,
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

  Widget _buildSummarySection(
    String title,
    Map<String, Map<String, double>> data,
  ) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            ...data.entries.map((entry) {
              final key = entry.key;
              final liters = entry.value['liters'] ?? 0;
              final amount = entry.value['amount'] ?? 0;

              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Row(
                  children: [
                    Expanded(
                      flex: 2,
                      child: Text(
                        key,
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                    Expanded(
                      child: Text(
                        '${liters.toStringAsFixed(2)} لتر',
                        textAlign: TextAlign.center,
                      ),
                    ),
                    Expanded(
                      child: Text(
                        amount.toStringAsFixed(2),
                        textAlign: TextAlign.end,
                        style: const TextStyle(fontWeight: FontWeight.bold),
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

  Widget _buildStatCard(
    String title,
    String value,
    IconData icon,
    Color color,
  ) {
    return Card(
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: color.withOpacity(0.1),
          child: Icon(icon, color: color),
        ),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Text(
          value,
          style: TextStyle(
            fontSize: 16,
            color: color,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }
}
