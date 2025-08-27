import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:ls/db_helper.dart';
import 'package:ls/models/fuel_purchase.dart';
import 'package:ls/screens/fuel_purchases_screen.dart';
import 'package:ls/screens/fuel_purchases_summary_screen.dart';
import 'package:intl/intl.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:ls/bloc/cashbox/cashbox_bloc.dart';
import 'package:ls/bloc/cashbox/cashbox_event.dart';

class FuelPurchaseScreen extends StatefulWidget {
  const FuelPurchaseScreen({Key? key}) : super(key: key);

  @override
  State<FuelPurchaseScreen> createState() => _FuelPurchaseScreenState();
}

class _FuelPurchaseScreenState extends State<FuelPurchaseScreen> {
  final _formKey = GlobalKey<FormState>();
  final _quantityController = TextEditingController();
  final _totalCostController = TextEditingController();
  final _notesController = TextEditingController();

  List<Map<String, dynamic>> _suppliers = [];
  List<Map<String, dynamic>> _tanks = [];
  int? _selectedSupplierId;
  int? _selectedTankId;
  String _selectedCurrency = 'USD';
  DateTime _selectedDate = DateTime.now();
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  @override
  void dispose() {
    _quantityController.dispose();
    _totalCostController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    setState(() => _loading = true);
    try {
      final suppliers = await DBHelper.getSuppliers();
      final tanks = await DBHelper.queryAll('tanks');

      setState(() {
        _suppliers = suppliers;
        _tanks = tanks;
        _loading = false;
      });
    } catch (e) {
      setState(() => _loading = false);
      _showErrorSnackBar('فشل في تحميل البيانات: $e');
    }
  }

  void _showErrorSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red[600],
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _showSuccessSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.green[600],
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _selectDate() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
      locale: const Locale('ar'),
    );
    if (picked != null) {
      setState(() => _selectedDate = picked);
    }
  }

  Future<void> _submitPurchase() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedSupplierId == null || _selectedTankId == null) {
      _showErrorSnackBar('يرجى اختيار المورد والخزان');
      return;
    }

    setState(() => _loading = true);
    try {
      final quantity = double.parse(_quantityController.text);
      final totalCost = double.parse(_totalCostController.text);
      final notes = _notesController.text.trim();

      final fuelPurchase = FuelPurchase(
        supplierId: _selectedSupplierId!,
        tankId: _selectedTankId!,
        quantity: quantity,
        totalCost: totalCost,
        currency: _selectedCurrency,
        purchaseDate: _selectedDate.toIso8601String(),
        notes: notes.isNotEmpty ? notes : null,
      );

      await DBHelper.addFuelPurchase(fuelPurchase);

      // Update tank quantity
      final tank = _tanks.firstWhere((t) => t['id'] == _selectedTankId);
      final currentQuantity = (tank['currentQuantity'] as num).toDouble();
      final newQuantity = currentQuantity + quantity;

      await DBHelper.update(
        'tanks',
        {'currentQuantity': newQuantity},
        where: 'id = ?',
        whereArgs: [_selectedTankId],
      );

      // Create invoice for the purchase
      final invoiceData = {
        'type': 'pay',
        'category': 'fuel_purchase',
        'amount': totalCost,
        'currency': _selectedCurrency,
        'customer_name':
            _suppliers.firstWhere(
              (s) => s['id'] == _selectedSupplierId,
            )['name'],
        'notes':
            'شراء وقود: ${_tanks.firstWhere((t) => t['id'] == _selectedTankId)['fuelType']} - $quantity لتر',
        'timestamp': _selectedDate.toIso8601String(),
      };
      await DBHelper.insert('Invoice', invoiceData);

      // Update cashbox (decrease money)
      final cashboxMaps = await DBHelper.queryAll('cashbox');
      if (cashboxMaps.isNotEmpty) {
        final cashbox = cashboxMaps.first;
        final updatedCashbox = Map<String, dynamic>.from(cashbox);

        switch (_selectedCurrency) {
          case 'USD':
            updatedCashbox['usd'] =
                ((cashbox['usd'] as num?)?.toDouble() ?? 0.0) - totalCost;
            break;
          case 'TRY':
            updatedCashbox['try'] =
                ((cashbox['try'] as num?)?.toDouble() ?? 0.0) - totalCost;
            break;
          case 'SYP':
            updatedCashbox['syp'] =
                ((cashbox['syp'] as num?)?.toDouble() ?? 0.0) - totalCost;
            break;
        }

        await DBHelper.update('cashbox', updatedCashbox);
        // Reload cashbox in UI
        context.read<CashboxBloc>().add(LoadCashbox());
      }

      _showSuccessSnackBar('تم تسجيل عملية الشراء بنجاح');
      _resetForm();
    } catch (e) {
      _showErrorSnackBar('فشل في تسجيل عملية الشراء: $e');
    } finally {
      setState(() => _loading = false);
    }
  }

  void _resetForm() {
    _formKey.currentState!.reset();
    _quantityController.clear();
    _totalCostController.clear();
    _notesController.clear();
    setState(() {
      _selectedSupplierId = null;
      _selectedTankId = null;
      _selectedCurrency = 'USD';
      _selectedDate = DateTime.now();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('شراء الوقود'),
        backgroundColor: Colors.blue[700],
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.history),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const FuelPurchasesScreen(),
                ),
              );
            },
            tooltip: 'سجل المشتريات',
          ),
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
      body:
          _loading && _suppliers.isEmpty
              ? const Center(child: CircularProgressIndicator())
              : Form(
                key: _formKey,
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _buildSupplierSection(),
                      const SizedBox(height: 16),
                      _buildTankSection(),
                      const SizedBox(height: 16),
                      _buildPurchaseDetailsSection(),
                      const SizedBox(height: 16),
                      _buildNotesSection(),
                      const SizedBox(height: 24),
                      _buildSubmitButton(),
                    ],
                  ),
                ),
              ),
    );
  }

  Widget _buildSupplierSection() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'المورد',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.blue[700],
              ),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<int>(
              decoration: const InputDecoration(
                labelText: 'اختر المورد',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.business),
              ),
              value: _selectedSupplierId,
              items:
                  _suppliers.map((supplier) {
                    return DropdownMenuItem<int>(
                      value: supplier['id'] as int,
                      child: Text(supplier['name'] as String),
                    );
                  }).toList(),
              onChanged: (value) {
                setState(() => _selectedSupplierId = value);
              },
              validator: (value) {
                if (value == null) return 'يرجى اختيار المورد';
                return null;
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTankSection() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'الخزان',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.blue[700],
              ),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<int>(
              decoration: const InputDecoration(
                labelText: 'اختر الخزان',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.storage),
              ),
              value: _selectedTankId,
              items:
                  _tanks.map((tank) {
                    final fuelType = tank['fuelType'] as String;
                    final currentQuantity =
                        (tank['currentQuantity'] as num).toDouble();
                    final maxQuantity = (tank['maxQuantity'] as num).toDouble();
                    return DropdownMenuItem<int>(
                      value: tank['id'] as int,
                      child: Text(
                        '$fuelType (${currentQuantity.toStringAsFixed(0)}/${maxQuantity.toStringAsFixed(0)} لتر)',
                      ),
                    );
                  }).toList(),
              onChanged: (value) {
                setState(() => _selectedTankId = value);
              },
              validator: (value) {
                if (value == null) return 'يرجى اختيار الخزان';
                return null;
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPurchaseDetailsSection() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'تفاصيل الشراء',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.blue[700],
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _quantityController,
                    decoration: const InputDecoration(
                      labelText: 'الكمية (لتر)',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.water_drop),
                    ),
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(
                        RegExp(r'^\d*\.?\d{0,2}'),
                      ),
                    ],
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'يرجى إدخال الكمية';
                      }
                      final quantity = double.tryParse(value);
                      if (quantity == null || quantity <= 0) {
                        return 'يرجى إدخال كمية صحيحة';
                      }
                      return null;
                    },
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: TextFormField(
                    controller: _totalCostController,
                    decoration: const InputDecoration(
                      labelText: 'السعر الإجمالي',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.attach_money),
                    ),
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(
                        RegExp(r'^\d*\.?\d{0,2}'),
                      ),
                    ],
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'يرجى إدخال السعر';
                      }
                      final cost = double.tryParse(value);
                      if (cost == null || cost <= 0) {
                        return 'يرجى إدخال سعر صحيح';
                      }
                      return null;
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<String>(
                    decoration: const InputDecoration(
                      labelText: 'العملة',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.currency_exchange),
                    ),
                    value: _selectedCurrency,
                    items: const [
                      DropdownMenuItem(value: 'USD', child: Text('USD')),
                      DropdownMenuItem(value: 'TRY', child: Text('TRY')),
                      DropdownMenuItem(value: 'SYP', child: Text('SYP')),
                    ],
                    onChanged: (value) {
                      if (value != null) {
                        setState(() => _selectedCurrency = value);
                      }
                    },
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: InkWell(
                    onTap: _selectDate,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 16,
                      ),
                      decoration: BoxDecoration(
                        border: Border.all(color: Colors.grey[400]!),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.calendar_today, color: Colors.grey[600]),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              DateFormat(
                                'yyyy/MM/dd',
                                'ar',
                              ).format(_selectedDate),
                              style: TextStyle(color: Colors.grey[700]),
                            ),
                          ),
                        ],
                      ),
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

  Widget _buildNotesSection() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'ملاحظات',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.blue[700],
              ),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _notesController,
              decoration: const InputDecoration(
                labelText: 'ملاحظات إضافية (اختياري)',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.note),
              ),
              maxLines: 3,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSubmitButton() {
    return ElevatedButton(
      onPressed: _loading ? null : _submitPurchase,
      style: ElevatedButton.styleFrom(
        backgroundColor: Colors.green[700],
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(vertical: 16),
        textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
      ),
      child:
          _loading
              ? const SizedBox(
                height: 20,
                width: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                ),
              )
              : const Text('تسجيل عملية الشراء'),
    );
  }
}
