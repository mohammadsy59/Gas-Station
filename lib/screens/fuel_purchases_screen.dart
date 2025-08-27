import 'package:flutter/material.dart';
import 'package:ls/db_helper.dart';
import 'package:ls/models/fuel_purchase.dart';
import 'package:ls/screens/fuel_purchases_summary_screen.dart';
import 'package:intl/intl.dart';

class FuelPurchasesScreen extends StatefulWidget {
  const FuelPurchasesScreen({Key? key}) : super(key: key);

  @override
  State<FuelPurchasesScreen> createState() => _FuelPurchasesScreenState();
}

class _FuelPurchasesScreenState extends State<FuelPurchasesScreen> {
  List<FuelPurchase> _fuelPurchases = [];
  List<Map<String, dynamic>> _suppliers = [];
  List<Map<String, dynamic>> _tanks = [];
  bool _loading = true;
  String? _error;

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
      final purchases = await DBHelper.getFuelPurchases();
      final suppliers = await DBHelper.getSuppliers();
      final tanks = await DBHelper.queryAll('tanks');

      setState(() {
        _fuelPurchases = purchases;
        _suppliers = suppliers;
        _tanks = tanks;
        _loading = false;
      });
    } catch (e) {
      setState(() {
        _error = 'فشل في تحميل البيانات: $e';
        _loading = false;
      });
    }
  }

  String _getSupplierName(int supplierId) {
    try {
      final supplier = _suppliers.firstWhere((s) => s['id'] == supplierId);
      return supplier['name'] as String;
    } catch (e) {
      return 'مورد غير معروف';
    }
  }

  String _getTankInfo(int tankId) {
    try {
      final tank = _tanks.firstWhere((t) => t['id'] == tankId);
      return tank['fuelType'] as String;
    } catch (e) {
      return 'خزان غير معروف';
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
        title: const Text('سجل مشتريات الوقود'),
        backgroundColor: Colors.blue[700],
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.analytics),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const FuelPurchasesSummaryScreen(),
                ),
              );
            },
            tooltip: 'ملخص المشتريات',
          ),
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadData,
            tooltip: 'تحديث',
          ),
        ],
      ),
      body: _buildBody(),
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
            Icon(Icons.inventory_2_outlined, size: 64, color: Colors.grey[400]),
            const SizedBox(height: 16),
            Text(
              'لا توجد مشتريات مسجلة',
              style: TextStyle(
                fontSize: 18,
                color: Colors.grey[600],
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'قم بتسجيل مشتريات جديدة من شاشة شراء الوقود',
              style: TextStyle(fontSize: 14, color: Colors.grey[500]),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadData,
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: _fuelPurchases.length,
        itemBuilder: (context, index) {
          final purchase = _fuelPurchases[index];
          return _buildPurchaseCard(purchase);
        },
      ),
    );
  }

  Widget _buildPurchaseCard(FuelPurchase purchase) {
    final purchaseDate = DateTime.parse(purchase.purchaseDate);
    final formattedDate = DateFormat('yyyy/MM/dd', 'ar').format(purchaseDate);
    final formattedTime = DateFormat('HH:mm', 'ar').format(purchaseDate);

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _getSupplierName(purchase.supplierId),
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Colors.black87,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _getTankInfo(purchase.tankId),
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.blue[600],
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      _formatCurrency(purchase.totalCost, purchase.currency),
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.green[700],
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _formatQuantity(purchase.quantity),
                      style: TextStyle(fontSize: 14, color: Colors.grey[600]),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Icon(Icons.calendar_today, size: 16, color: Colors.grey[600]),
                const SizedBox(width: 8),
                Text(
                  '$formattedDate - $formattedTime',
                  style: TextStyle(fontSize: 14, color: Colors.grey[600]),
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.blue[50],
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.blue[200]!),
                  ),
                  child: Text(
                    purchase.currency,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: Colors.blue[700],
                    ),
                  ),
                ),
              ],
            ),
            if (purchase.notes != null && purchase.notes!.isNotEmpty) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.grey[50],
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.grey[200]!),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.note, size: 16, color: Colors.grey[600]),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        purchase.notes!,
                        style: TextStyle(fontSize: 14, color: Colors.grey[700]),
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
}
