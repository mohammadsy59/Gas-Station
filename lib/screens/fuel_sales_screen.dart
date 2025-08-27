import 'package:flutter/material.dart';
import 'package:ls/db_helper.dart';
import 'package:ls/models/fuel_sale.dart';
import 'package:intl/intl.dart';

class FuelSalesScreen extends StatefulWidget {
  const FuelSalesScreen({Key? key}) : super(key: key);

  @override
  State<FuelSalesScreen> createState() => _FuelSalesScreenState();
}

class _FuelSalesScreenState extends State<FuelSalesScreen> {
  List<FuelSale> _fuelSales = [];
  bool _loading = true;
  String? _error;
  final DateFormat _dateFormatter = DateFormat('yyyy/MM/dd HH:mm', 'ar');

  // New: period and pump selection
  String _selectedPeriod = 'day'; // 'day', 'month', 'year'
  int? _selectedPumpId; // null means all pumps
  List<int?> _pumpIds = [];

  // New: tankId -> fuelType, workerId -> workerName
  Map<int, String> _tankIdToFuelType = {};
  Map<int, String> _workerIdToName = {};

  @override
  void initState() {
    super.initState();
    _loadFuelSales();
  }

  Future<void> _loadFuelSales() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final fuelSales = await DBHelper.getFuelSales();
      // Collect unique pump IDs
      final pumpIds = fuelSales.map((s) => s.pumpId).toSet().toList();
      pumpIds.sort((a, b) => (a ?? 0).compareTo(b ?? 0));
      // Fetch tanks and build tankId -> fuelType map
      final tanks = await DBHelper.getTanks();
      final tankMap = {for (var t in tanks) t.id!: t.fuelType};
      // Fetch workers and build workerId -> name map
      final workers = await DBHelper.getWorkers();
      final workerMap = {for (var w in workers) w.id!: w.name};
      setState(() {
        _fuelSales = fuelSales;
        _pumpIds = [null, ...pumpIds.where((id) => id != null)];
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

  // New: filter and group sales
  List<MapEntry<String, List<FuelSale>>> _getGroupedSales() {
    // Filter by pump
    final filtered =
        _selectedPumpId == null
            ? _fuelSales
            : _fuelSales.where((s) => s.pumpId == _selectedPumpId).toList();
    // Group by period
    Map<String, List<FuelSale>> grouped = {};
    for (var sale in filtered) {
      final date = DateTime.parse(sale.saleDate);
      String key;
      if (_selectedPeriod == 'day') {
        key = DateFormat('yyyy/MM/dd', 'ar').format(date);
      } else if (_selectedPeriod == 'month') {
        key = DateFormat('yyyy/MM', 'ar').format(date);
      } else {
        key = DateFormat('yyyy', 'ar').format(date);
      }
      grouped.putIfAbsent(key, () => []).add(sale);
    }
    // Sort groups descending (latest first)
    final entries = grouped.entries.toList();
    entries.sort((a, b) => b.key.compareTo(a.key));
    return entries;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('سجل مبيعات الوقود'),
        backgroundColor: Colors.blue[700],
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadFuelSales,
            tooltip: 'تحديث',
          ),
        ],
      ),
      body: Column(
        children: [_buildFilterBar(), Expanded(child: _buildBody())],
      ),
    );
  }

  // New: filter bar
  Widget _buildFilterBar() {
    return Container(
      color: Colors.grey[100],
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Row(
        children: [
          // Period selector
          ToggleButtons(
            isSelected: [
              _selectedPeriod == 'day',
              _selectedPeriod == 'month',
              _selectedPeriod == 'year',
            ],
            onPressed: (i) {
              setState(() {
                _selectedPeriod = ['day', 'month', 'year'][i];
              });
            },
            borderRadius: BorderRadius.circular(8),
            selectedColor: Colors.white,
            fillColor: Colors.blue[700],
            color: Colors.blue[700],
            children: const [
              Padding(
                padding: EdgeInsets.symmetric(horizontal: 12),
                child: Text('اليوم'),
              ),
              Padding(
                padding: EdgeInsets.symmetric(horizontal: 12),
                child: Text('الشهر'),
              ),
              Padding(
                padding: EdgeInsets.symmetric(horizontal: 12),
                child: Text('السنة'),
              ),
            ],
          ),
          const SizedBox(width: 16),
          // Pump selector
          DropdownButton<int?>(
            value: _selectedPumpId,
            onChanged: (val) {
              setState(() {
                _selectedPumpId = val;
              });
            },
            items:
                _pumpIds
                    .map(
                      (id) => DropdownMenuItem<int?>(
                        value: id,
                        child: Text(id == null ? 'كل المضخات' : 'مضخة $id'),
                      ),
                    )
                    .toList(),
            underline: Container(),
            style: TextStyle(
              color: Colors.blue[900],
              fontWeight: FontWeight.bold,
            ),
            dropdownColor: Colors.white,
          ),
        ],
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
            Icon(Icons.error_outline, size: 64, color: Colors.red[400]),
            const SizedBox(height: 16),
            Text(
              'حدث خطأ',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Colors.red[700],
              ),
            ),
            const SizedBox(height: 8),
            Text(
              _error!,
              style: TextStyle(color: Colors.red[600]),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: _loadFuelSales,
              icon: const Icon(Icons.refresh),
              label: const Text('إعادة المحاولة'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red[600],
                foregroundColor: Colors.white,
              ),
            ),
          ],
        ),
      );
    }

    final grouped = _getGroupedSales();
    if (grouped.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.local_gas_station, size: 64, color: Colors.grey[400]),
            const SizedBox(height: 16),
            Text(
              'لا توجد مبيعات وقود',
              style: TextStyle(fontSize: 18, color: Colors.grey[600]),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: grouped.length,
      itemBuilder: (context, groupIdx) {
        final group = grouped[groupIdx];
        final sales = group.value;
        // Calculate summary
        final totalLiters = sales.fold<double>(0, (sum, s) => sum + s.liters);
        final totalPrice = sales.fold<double>(
          0,
          (sum, s) => sum + s.totalPrice,
        );
        final isDaily = _selectedPeriod == 'day';
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Text(
                _selectedPeriod == 'day'
                    ? 'اليوم: ${group.key}'
                    : _selectedPeriod == 'month'
                    ? 'الشهر: ${group.key}'
                    : 'السنة: ${group.key}',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                  color: Colors.blue[800],
                ),
              ),
            ),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: DataTable(
                columns: const [
                  DataColumn(
                    label: Text(
                      'التاريخ',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                  DataColumn(
                    label: Text(
                      'المضخة',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                  DataColumn(
                    label: Text(
                      'نوع الوقود',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                  DataColumn(
                    label: Text(
                      'الكمية (لتر)',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                  DataColumn(
                    label: Text(
                      'السعر الكلي',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                  DataColumn(
                    label: Text(
                      'سعر اللتر',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                  DataColumn(
                    label: Text(
                      'العملة',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                  DataColumn(
                    label: Text(
                      'رقم الوردية',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                  DataColumn(
                    label: Text(
                      'رقم العامل',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                  DataColumn(
                    label: Text(
                      'اسم العامل',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
                rows: [
                  if (isDaily)
                    ...sales.map((sale) {
                      final date = DateTime.parse(sale.saleDate);
                      final pricePerLiter = (sale.totalPrice / sale.liters)
                          .toStringAsFixed(2);
                      final fuelType = _tankIdToFuelType[sale.tankId] ?? '-';
                      final workerName =
                          sale.workerId != null
                              ? (_workerIdToName[sale.workerId!] ?? '-')
                              : '-';
                      return DataRow(
                        cells: [
                          DataCell(Text(_dateFormatter.format(date))),
                          DataCell(Text(sale.pumpId?.toString() ?? '-')),
                          DataCell(Text(fuelType)),
                          DataCell(Text(sale.liters.toStringAsFixed(2))),
                          DataCell(Text(sale.totalPrice.toStringAsFixed(2))),
                          DataCell(Text(pricePerLiter)),
                          DataCell(Text(sale.currency)),
                          DataCell(Text(sale.shiftId?.toString() ?? '-')),
                          DataCell(Text(sale.workerId?.toString() ?? '-')),
                          DataCell(Text(workerName)),
                        ],
                      );
                    }),
                  // Summary row (always shown)
                  if (!isDaily)
                    DataRow(
                      color: MaterialStateProperty.resolveWith<Color?>(
                        (states) => Colors.blue[50],
                      ),
                      cells: [
                        const DataCell(Text('-')),
                        const DataCell(Text('-')),
                        const DataCell(Text('-')),
                        DataCell(
                          Text(
                            totalLiters.toStringAsFixed(2),
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ),
                        DataCell(
                          Text(
                            totalPrice.toStringAsFixed(2),
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ),
                        const DataCell(Text('-')),
                        const DataCell(Text('-')),
                        const DataCell(Text('-')),
                        const DataCell(Text('-')),
                        const DataCell(Text('-')),
                      ],
                    ),
                  if (isDaily)
                    DataRow(
                      color: MaterialStateProperty.resolveWith<Color?>(
                        (states) => Colors.blue[50],
                      ),
                      cells: [
                        const DataCell(
                          Text(
                            'المجموع',
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ),
                        const DataCell(Text('-')),
                        const DataCell(Text('-')),
                        DataCell(
                          Text(
                            totalLiters.toStringAsFixed(2),
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ),
                        DataCell(
                          Text(
                            totalPrice.toStringAsFixed(2),
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ),
                        const DataCell(Text('-')),
                        const DataCell(Text('-')),
                        const DataCell(Text('-')),
                        const DataCell(Text('-')),
                        const DataCell(Text('-')),
                      ],
                    ),
                ],
              ),
            ),
            const SizedBox(height: 24),
          ],
        );
      },
    );
  }

  Widget _buildFuelSaleCard(FuelSale sale) {
    final pricePerLiter = (sale.totalPrice / sale.liters).toStringAsFixed(2);
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header: Pump and Date
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Tooltip(
                      message: 'مضخة',
                      child: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.blue[50],
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Icon(
                          Icons.local_gas_station,
                          color: Colors.blue[700],
                          size: 20,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'مضخة رقم ${sale.pumpId ?? 'غير محدد'}',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                        Text(
                          _dateFormatter.format(DateTime.parse(sale.saleDate)),
                          style: TextStyle(
                            color: Colors.grey[600],
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                // Total Price
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Row(
                      children: [
                        Text(
                          sale.totalPrice.toStringAsFixed(2),
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 18,
                            color: Colors.green[700],
                          ),
                        ),
                        const SizedBox(width: 4),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.green[50],
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: Colors.green[200]!),
                          ),
                          child: Text(
                            sale.currency,
                            style: TextStyle(
                              color: Colors.green[700],
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${sale.liters.toStringAsFixed(2)} لتر',
                      style: TextStyle(
                        color: Colors.blue[700],
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 12),
            Divider(height: 24, thickness: 1, color: Colors.grey),
            // Info grid
            Wrap(
              spacing: 12,
              runSpacing: 8,
              children: [
                Tooltip(
                  message: 'سعر اللتر',
                  child: Chip(
                    avatar: Icon(
                      Icons.attach_money,
                      color: Colors.orange,
                      size: 18,
                    ),
                    label: Text('سعر اللتر: $pricePerLiter ${sale.currency}'),
                    backgroundColor: Colors.orange[50],
                    labelStyle: TextStyle(
                      color: Colors.orange[900],
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                if (sale.shiftId != null)
                  Tooltip(
                    message: 'رقم الوردية',
                    child: Chip(
                      avatar: Icon(Icons.work, color: Colors.purple, size: 18),
                      label: Text('وردية: ${sale.shiftId}'),
                      backgroundColor: Colors.purple[50],
                      labelStyle: TextStyle(
                        color: Colors.purple[900],
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                if (sale.workerId != null)
                  Tooltip(
                    message: 'رقم العامل',
                    child: Chip(
                      avatar: Icon(
                        Icons.person,
                        color: Colors.indigo,
                        size: 18,
                      ),
                      label: Text('عامل: ${sale.workerId}'),
                      backgroundColor: Colors.indigo[50],
                      labelStyle: TextStyle(
                        color: Colors.indigo[900],
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoItem(
    String label,
    String value,
    IconData icon,
    Color color,
  ) {
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Row(
        children: [
          Icon(icon, size: 16, color: color),
          const SizedBox(width: 6),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(fontSize: 10, color: color.withOpacity(0.7)),
                ),
                Text(
                  value,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: color,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
