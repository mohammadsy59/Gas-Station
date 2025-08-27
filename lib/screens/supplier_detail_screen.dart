import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:ls/bloc/supplier/supplier_bloc.dart';
import 'package:ls/bloc/supplier/supplier_event.dart';
import 'package:ls/bloc/supplier/supplier_state.dart';
import 'package:ls/bloc/cashbox/cashbox_bloc.dart';
import 'package:ls/bloc/cashbox/cashbox_event.dart';
import 'package:ls/bloc/cashbox/cashbox_state.dart';
import 'package:ls/bloc/tank/tank_bloc.dart';
import 'package:ls/bloc/tank/tank_event.dart';
import 'package:ls/bloc/tank/tank_state.dart';
import 'package:ls/db_helper.dart';
import 'package:ls/models/invoice.dart';
import 'package:ls/models/fuel_purchase.dart';

class SupplierDetailScreen extends StatelessWidget {
  final Map<String, dynamic> supplier;

  const SupplierDetailScreen({Key? key, required this.supplier})
    : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      floatingActionButton: _SupplierFAB(supplier: supplier),
      appBar: AppBar(title: Text('تفاصيل المورد'), centerTitle: true),
      body: BlocBuilder<SupplierBloc, SupplierState>(
        builder: (context, state) {
          if (state.loading) {
            return Center(child: CircularProgressIndicator());
          }
          if (state.error != null) {
            return Center(child: Text('حدث خطأ: ${state.error}'));
          }

          final supplierDebts =
              state.supplierDebts
                  .where((debt) => debt['supplier_id'] == supplier['id'])
                  .toList();
          supplierDebts.sort((a, b) {
            final aDate =
                a['date'] != null ? DateTime.tryParse(a['date']) : null;
            final bDate =
                b['date'] != null ? DateTime.tryParse(b['date']) : null;
            if (aDate == null && bDate == null) return 0;
            if (aDate == null) return 1;
            if (bDate == null) return -1;
            return bDate.compareTo(aDate);
          });

          final latestSupplier = state.suppliers.firstWhere(
            (s) => s['id'] == supplier['id'],
            orElse: () => supplier,
          );

          return Directionality(
            textDirection: TextDirection.rtl,
            child: SingleChildScrollView(
              padding: EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Header with avatar and quick actions
                  _SupplierHeader(supplier: latestSupplier),
                  SizedBox(height: 16),
                  // Supplier Info Card
                  Card(
                    elevation: 2,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Padding(
                      padding: EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(Icons.info, color: Colors.blue),
                              SizedBox(width: 8),
                              Text(
                                'معلومات المورد',
                                style: Theme.of(context).textTheme.titleLarge,
                              ),
                            ],
                          ),
                          SizedBox(height: 16),
                          _InfoRow('الاسم', latestSupplier['name'] ?? ''),
                          _InfoRow('الهاتف', latestSupplier['phone'] ?? ''),
                          _InfoRow('العنوان', latestSupplier['address'] ?? ''),
                          _ExpandableNotes(
                            notes: latestSupplier['notes'] ?? '',
                          ),
                        ],
                      ),
                    ),
                  ),
                  SizedBox(height: 16),
                  // Total Debts Card
                  Card(
                    elevation: 2,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Padding(
                      padding: EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(
                                Icons.account_balance_wallet,
                                color: Colors.orange,
                              ),
                              SizedBox(width: 8),
                              Text(
                                'إجمالي الديون',
                                style: Theme.of(context).textTheme.titleLarge,
                              ),
                            ],
                          ),
                          SizedBox(height: 16),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceAround,
                            children: [
                              _DebtColumn(
                                'USD',
                                latestSupplier['total_debt_usd'] ?? 0,
                              ),
                              _DebtColumn(
                                'TRY',
                                latestSupplier['total_debt_try'] ?? 0,
                              ),
                              _DebtColumn(
                                'SYP',
                                latestSupplier['total_debt_syp'] ?? 0,
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  SizedBox(height: 16),
                  // Debt History Card
                  Card(
                    elevation: 2,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Padding(
                      padding: EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Row(
                                children: [
                                  Icon(Icons.history, color: Colors.purple),
                                  SizedBox(width: 8),
                                  Text(
                                    'سجل الديون',
                                    style:
                                        Theme.of(context).textTheme.titleLarge,
                                  ),
                                ],
                              ),
                              Row(
                                children: [
                                  IconButton(
                                    icon: Icon(Icons.add, color: Colors.red),
                                    tooltip: 'إضافة دين',
                                    onPressed: () async {
                                      await showDialog(
                                        context: context,
                                        builder:
                                            (context) => _DebtDialog(
                                              supplierId: supplier['id'],
                                              type: 'add',
                                              onSave: (
                                                amount,
                                                currency,
                                                notes,
                                              ) {
                                                context
                                                    .read<SupplierBloc>()
                                                    .add(
                                                      AddSupplierDebt(
                                                        supplierId:
                                                            supplier['id'],
                                                        amount: amount,
                                                        currency: currency,
                                                        type: 'add',
                                                        notes: notes,
                                                      ),
                                                    );
                                              },
                                            ),
                                      );
                                    },
                                  ),
                                  IconButton(
                                    icon: Icon(
                                      Icons.payment,
                                      color: Colors.green,
                                    ),
                                    tooltip: 'تسديد دين',
                                    onPressed: () async {
                                      await showDialog(
                                        context: context,
                                        builder:
                                            (context) => _DebtDialog(
                                              supplierId: supplier['id'],
                                              type: 'pay',
                                              onSave: (
                                                amount,
                                                currency,
                                                notes,
                                              ) {
                                                context
                                                    .read<SupplierBloc>()
                                                    .add(
                                                      AddSupplierDebt(
                                                        supplierId:
                                                            supplier['id'],
                                                        amount: amount,
                                                        currency: currency,
                                                        type: 'pay',
                                                        notes: notes,
                                                      ),
                                                    );
                                                // Reload cashbox after paying debt
                                                context.read<CashboxBloc>().add(
                                                  LoadCashbox(),
                                                );
                                              },
                                            ),
                                      );
                                    },
                                  ),
                                ],
                              ),
                            ],
                          ),
                          SizedBox(height: 16),
                          if (supplierDebts.isEmpty)
                            Center(child: Text('لا يوجد سجل ديون'))
                          else
                            ListView.separated(
                              shrinkWrap: true,
                              physics: NeverScrollableScrollPhysics(),
                              itemCount: supplierDebts.length,
                              separatorBuilder: (_, __) => Divider(height: 1),
                              itemBuilder: (context, index) {
                                final debt = supplierDebts[index];
                                final isAdd = debt['type'] == 'add';
                                final color = isAdd ? Colors.red : Colors.green;
                                final icon =
                                    isAdd
                                        ? Icons.arrow_upward
                                        : Icons.arrow_downward;
                                final date =
                                    debt['date'] != null
                                        ? DateTime.tryParse(debt['date'])
                                        : null;

                                return Container(
                                  margin: EdgeInsets.symmetric(vertical: 4),
                                  padding: EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: color.withOpacity(0.05),
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(
                                      color: color.withOpacity(0.2),
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      Container(
                                        padding: EdgeInsets.all(8),
                                        decoration: BoxDecoration(
                                          color: color.withOpacity(0.1),
                                          borderRadius: BorderRadius.circular(
                                            8,
                                          ),
                                        ),
                                        child: Icon(
                                          icon,
                                          color: color,
                                          size: 20,
                                        ),
                                      ),
                                      SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              '${debt['amount']} ${debt['currency']}',
                                              style: TextStyle(
                                                color: color,
                                                fontWeight: FontWeight.bold,
                                                fontSize: 16,
                                              ),
                                            ),
                                            if (debt['notes'] != null &&
                                                debt['notes']
                                                    .toString()
                                                    .isNotEmpty) ...[
                                              SizedBox(height: 4),
                                              Text(
                                                debt['notes'],
                                                style: TextStyle(
                                                  color: Colors.grey[600],
                                                  fontSize: 12,
                                                ),
                                                maxLines: 2,
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                            ],
                                          ],
                                        ),
                                      ),
                                      Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.end,
                                        children: [
                                          Text(
                                            isAdd ? 'إضافة دين' : 'تسديد دين',
                                            style: TextStyle(
                                              color: color,
                                              fontSize: 12,
                                              fontWeight: FontWeight.w500,
                                            ),
                                          ),
                                          SizedBox(height: 4),
                                          Text(
                                            date != null
                                                ? '${date.year}/${date.month.toString().padLeft(2, '0')}/${date.day.toString().padLeft(2, '0')}'
                                                : '',
                                            style: TextStyle(
                                              color: Colors.grey[500],
                                              fontSize: 11,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                );
                              },
                            ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final String label;
  final String value;

  const _InfoRow(this.label, this.value);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 100,
            child: Text(
              label,
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: Colors.grey[600],
              ),
            ),
          ),
          Expanded(
            child: Container(
              padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.grey[50],
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.grey[200]!),
              ),
              child: Text(
                value.isEmpty ? 'غير محدد' : value,
                style: TextStyle(
                  color: value.isEmpty ? Colors.grey[400] : Colors.black87,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DebtColumn extends StatelessWidget {
  final String currency;
  final double amount;

  const _DebtColumn(this.currency, this.amount);

  @override
  Widget build(BuildContext context) {
    IconData currencyIcon;
    Color currencyColor;

    switch (currency) {
      case 'USD':
        currencyIcon = Icons.attach_money;
        currencyColor = Colors.green;
        break;
      case 'TRY':
        currencyIcon = Icons.currency_lira;
        currencyColor = Colors.red;
        break;
      case 'SYP':
        currencyIcon = Icons.currency_pound;
        currencyColor = Colors.blue;
        break;
      default:
        currencyIcon = Icons.attach_money;
        currencyColor = Colors.grey;
    }

    return Container(
      padding: EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: amount > 0 ? Colors.red[50] : Colors.green[50],
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: amount > 0 ? Colors.red[200]! : Colors.green[200]!,
          width: 1,
        ),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(currencyIcon, color: currencyColor, size: 16),
              SizedBox(width: 4),
              Text(
                currency,
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: currencyColor,
                  fontSize: 14,
                ),
              ),
            ],
          ),
          SizedBox(height: 8),
          Text(
            amount.toStringAsFixed(2),
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: amount > 0 ? Colors.red : Colors.green,
            ),
          ),
        ],
      ),
    );
  }
}

class _SupplierDialog extends StatefulWidget {
  final Map<String, dynamic>? initial;
  final void Function(Map<String, dynamic>) onSave;
  const _SupplierDialog({this.initial, required this.onSave});
  @override
  State<_SupplierDialog> createState() => _SupplierDialogState();
}

class _SupplierDialogState extends State<_SupplierDialog> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController nameController;
  late TextEditingController phoneController;
  late TextEditingController addressController;
  late TextEditingController notesController;

  @override
  void initState() {
    super.initState();
    nameController = TextEditingController(text: widget.initial?['name'] ?? '');
    phoneController = TextEditingController(
      text: widget.initial?['phone'] ?? '',
    );
    addressController = TextEditingController(
      text: widget.initial?['address'] ?? '',
    );
    notesController = TextEditingController(
      text: widget.initial?['notes'] ?? '',
    );
  }

  @override
  void dispose() {
    nameController.dispose();
    phoneController.dispose();
    addressController.dispose();
    notesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: Row(
        children: [
          Icon(Icons.person, color: Colors.blue),
          SizedBox(width: 8),
          Text(widget.initial == null ? 'إضافة مورد' : 'تعديل مورد'),
        ],
      ),
      content: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: nameController,
                decoration: InputDecoration(
                  labelText: 'الاسم',
                  prefixIcon: Icon(Icons.person),
                  border: OutlineInputBorder(),
                  hintText: 'أدخل اسم المورد',
                ),
                validator: (v) => v == null || v.isEmpty ? 'مطلوب' : null,
              ),
              SizedBox(height: 12),
              TextFormField(
                controller: phoneController,
                decoration: InputDecoration(
                  labelText: 'الهاتف',
                  prefixIcon: Icon(Icons.phone),
                  border: OutlineInputBorder(),
                  hintText: 'أدخل رقم الهاتف',
                ),
                keyboardType: TextInputType.phone,
              ),
              SizedBox(height: 12),
              TextFormField(
                controller: addressController,
                decoration: InputDecoration(
                  labelText: 'العنوان',
                  prefixIcon: Icon(Icons.location_on),
                  border: OutlineInputBorder(),
                  hintText: 'أدخل العنوان',
                ),
              ),
              SizedBox(height: 12),
              TextFormField(
                controller: notesController,
                decoration: InputDecoration(
                  labelText: 'ملاحظات',
                  prefixIcon: Icon(Icons.sticky_note_2),
                  border: OutlineInputBorder(),
                  hintText: 'أدخل ملاحظات إضافية',
                ),
                maxLines: 2,
              ),
            ],
          ),
        ),
      ),
      actionsPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text('إلغاء'),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.blue,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
          onPressed: () {
            if (_formKey.currentState!.validate()) {
              widget.onSave({
                'name': nameController.text,
                'phone': phoneController.text,
                'address': addressController.text,
                'notes': notesController.text,
              });
              Navigator.pop(context);
            }
            context.read<CashboxBloc>().add(LoadCashbox());
          },
          child: Text('حفظ'),
        ),
      ],
    );
  }
}

class _DebtDialog extends StatefulWidget {
  final int supplierId;
  final String type; // 'add' or 'pay'
  final void Function(double, String, String?) onSave;
  const _DebtDialog({
    required this.supplierId,
    required this.type,
    required this.onSave,
  });
  @override
  State<_DebtDialog> createState() => _DebtDialogState();
}

class _DebtDialogState extends State<_DebtDialog> {
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  String _currency = 'USD';
  final _notesController = TextEditingController();

  @override
  void dispose() {
    _amountController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: Row(
        children: [
          Icon(
            widget.type == 'add' ? Icons.add_circle : Icons.payment,
            color: widget.type == 'add' ? Colors.red : Colors.green,
          ),
          SizedBox(width: 8),
          Text(widget.type == 'add' ? 'إضافة دين' : 'تسديد دين'),
        ],
      ),
      content: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _amountController,
                decoration: InputDecoration(
                  labelText: 'المبلغ',
                  prefixIcon: Icon(Icons.attach_money),
                  border: OutlineInputBorder(),
                  hintText: 'أدخل المبلغ',
                ),
                keyboardType: TextInputType.numberWithOptions(decimal: true),
                validator: (v) => v == null || v.isEmpty ? 'مطلوب' : null,
              ),
              SizedBox(height: 12),
              DropdownButtonFormField<String>(
                value: _currency,
                items:
                    ['USD', 'TRY', 'SYP']
                        .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                        .toList(),
                onChanged: (v) => setState(() => _currency = v ?? 'USD'),
                decoration: InputDecoration(
                  labelText: 'العملة',
                  prefixIcon: Icon(Icons.currency_exchange),
                  border: OutlineInputBorder(),
                ),
              ),
              SizedBox(height: 12),
              TextFormField(
                controller: _notesController,
                decoration: InputDecoration(
                  labelText: 'ملاحظات',
                  prefixIcon: Icon(Icons.sticky_note_2),
                  border: OutlineInputBorder(),
                  hintText: 'أدخل ملاحظات إضافية',
                ),
                maxLines: 2,
              ),
            ],
          ),
        ),
      ),
      actionsPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text('إلغاء'),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: widget.type == 'add' ? Colors.red : Colors.green,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
          onPressed: () {
            if (_formKey.currentState!.validate()) {
              widget.onSave(
                double.tryParse(_amountController.text) ?? 0.0,
                _currency,
                _notesController.text,
              );
              Navigator.pop(context);
            }
            context.read<CashboxBloc>().add(LoadCashbox());
          },
          child: Text('حفظ'),
        ),
      ],
    );
  }
}

class _BuyFuelDialog extends StatefulWidget {
  final int supplierId;
  const _BuyFuelDialog({required this.supplierId});
  @override
  State<_BuyFuelDialog> createState() => _BuyFuelDialogState();
}

class _BuyFuelDialogState extends State<_BuyFuelDialog> {
  int? selectedTankId;
  String selectedCurrency = 'USD';
  double? pricePerLitre;
  final quantityController = TextEditingController();
  final priceController = TextEditingController();
  final notesController = TextEditingController();
  bool submitting = false;
  String? error;
  int buyMode = 0; // 0: cash, 1: debt

  @override
  void dispose() {
    quantityController.dispose();
    priceController.dispose();
    notesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<TankBloc, TankState>(
      builder: (context, tankState) {
        final tanks = tankState.tanks;
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: Row(
            children: [
              Icon(Icons.local_gas_station, color: Colors.orange),
              SizedBox(width: 8),
              Text('شراء وقود'),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Buy mode toggle
                Container(
                  decoration: BoxDecoration(
                    color: Colors.grey[200],
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: TextButton(
                          style: TextButton.styleFrom(
                            backgroundColor:
                                buyMode == 0
                                    ? Colors.orange[100]
                                    : Colors.transparent,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                          onPressed: () => setState(() => buyMode = 0),
                          child: Text(
                            'شراء نقدي',
                            style: TextStyle(
                              color:
                                  buyMode == 0 ? Colors.orange : Colors.black,
                            ),
                          ),
                        ),
                      ),
                      Expanded(
                        child: TextButton(
                          style: TextButton.styleFrom(
                            backgroundColor:
                                buyMode == 1
                                    ? Colors.blue[100]
                                    : Colors.transparent,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                          onPressed: () => setState(() => buyMode = 1),
                          child: Text(
                            'شراء بالدين',
                            style: TextStyle(
                              color: buyMode == 1 ? Colors.blue : Colors.black,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(height: 16),
                DropdownButtonFormField<int>(
                  value: selectedTankId,
                  items:
                      tanks
                          .map(
                            (tank) => DropdownMenuItem(
                              value: tank.id,
                              child: Text(
                                '${tank.fuelType} (المتوفر: ${tank.currentQuantity.toStringAsFixed(2)} لتر)',
                              ),
                            ),
                          )
                          .toList(),
                  onChanged: (v) {
                    setState(() {
                      selectedTankId = v;
                      final tank = tanks.firstWhere((t) => t.id == v);
                      switch (selectedCurrency) {
                        case 'USD':
                          pricePerLitre = tank.pricePerLitreUSD;
                          break;
                        case 'TRY':
                          pricePerLitre = tank.pricePerLitreTRY;
                          break;
                        case 'SYP':
                          pricePerLitre = tank.pricePerLitreSYP;
                          break;
                      }
                      priceController.text = pricePerLitre?.toString() ?? '';
                    });
                  },
                  decoration: InputDecoration(
                    labelText: 'الخزان',
                    prefixIcon: Icon(Icons.storage),
                    border: OutlineInputBorder(),
                  ),
                ),
                SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: selectedCurrency,
                  items:
                      ['USD', 'TRY', 'SYP']
                          .map(
                            (c) => DropdownMenuItem(value: c, child: Text(c)),
                          )
                          .toList(),
                  onChanged: (v) {
                    setState(() {
                      selectedCurrency = v!;
                      if (selectedTankId != null) {
                        final tank = tanks.firstWhere(
                          (t) => t.id == selectedTankId,
                        );
                        switch (selectedCurrency) {
                          case 'USD':
                            pricePerLitre = tank.pricePerLitreUSD;
                            break;
                          case 'TRY':
                            pricePerLitre = tank.pricePerLitreTRY;
                            break;
                          case 'SYP':
                            pricePerLitre = tank.pricePerLitreSYP;
                            break;
                        }
                        priceController.text = pricePerLitre?.toString() ?? '';
                      }
                    });
                  },
                  decoration: InputDecoration(
                    labelText: 'العملة',
                    prefixIcon: Icon(Icons.currency_exchange),
                    border: OutlineInputBorder(),
                  ),
                ),
                SizedBox(height: 12),
                TextFormField(
                  controller: quantityController,
                  keyboardType: TextInputType.numberWithOptions(decimal: true),
                  decoration: InputDecoration(
                    labelText: 'الكمية (لتر)',
                    prefixIcon: Icon(Icons.local_gas_station),
                    border: OutlineInputBorder(),
                    hintText: 'أدخل الكمية باللتر',
                  ),
                ),
                SizedBox(height: 12),
                TextFormField(
                  controller: priceController,
                  keyboardType: TextInputType.numberWithOptions(decimal: true),
                  decoration: InputDecoration(
                    labelText: 'السعر لكل لتر',
                    prefixIcon: Icon(Icons.price_change),
                    border: OutlineInputBorder(),
                    hintText: 'أدخل سعر اللتر',
                  ),
                ),
                SizedBox(height: 12),
                TextFormField(
                  controller: notesController,
                  decoration: InputDecoration(
                    labelText: 'ملاحظات (اختياري)',
                    prefixIcon: Icon(Icons.note),
                    border: OutlineInputBorder(),
                  ),
                  maxLines: 2,
                ),
                if (error != null) ...[
                  SizedBox(height: 12),
                  Text(error!, style: TextStyle(color: Colors.red)),
                ],
              ],
            ),
          ),
          actionsPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text('إلغاء'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: buyMode == 0 ? Colors.orange : Colors.blue,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              onPressed:
                  submitting
                      ? null
                      : () async {
                        // Prevent multiple rapid taps
                        if (submitting) return;
                        setState(() {
                          submitting = true;
                          error = null;
                        });
                        if (selectedTankId == null) {
                          setState(() {
                            error = 'يرجى اختيار خزان';
                            submitting = false;
                          });
                          return;
                        }
                        final quantity =
                            double.tryParse(quantityController.text) ?? 0.0;
                        final price =
                            double.tryParse(priceController.text) ?? 0.0;
                        if (quantity <= 0 || price <= 0) {
                          setState(() {
                            error = 'يرجى إدخال كمية وسعر صالحين';
                            submitting = false;
                          });
                          return;
                        }
                        final total = quantity * price;
                        final notes = notesController.text.trim();
                        // Update tank in DB
                        final tank = tanks.firstWhere(
                          (t) => t.id == selectedTankId,
                        );
                        await DBHelper.update(
                          'tanks',
                          {'currentQuantity': tank.currentQuantity + quantity},
                          where: 'id = ?',
                          whereArgs: [tank.id],
                        );
                        // Insert into fuel_purchases
                        final fuelPurchase = FuelPurchase(
                          supplierId: widget.supplierId,
                          tankId: selectedTankId!,
                          quantity: quantity,
                          totalCost: total,
                          currency: selectedCurrency,
                          purchaseDate: DateTime.now().toIso8601String(),
                          notes:
                              notes.isNotEmpty
                                  ? notes
                                  : (buyMode == 0
                                      ? 'شراء نقدي'
                                      : 'شراء بالدين'),
                        );
                        await DBHelper.addFuelPurchase(fuelPurchase);
                        
                        if (buyMode == 0) {
                          // Cash buy: Handle cashbox and invoice
                          // Cash buy: Withdraw from cashbox and create invoice
                          final cashboxMaps = await DBHelper.queryAll(
                            'cashbox',
                          );
                          if (cashboxMaps.isNotEmpty) {
                            final cashbox = cashboxMaps.first;
                            final updatedCashbox = Map<String, dynamic>.from(
                              cashbox,
                            );
                            double available = 0.0;
                            switch (selectedCurrency) {
                              case 'USD':
                                available =
                                    (cashbox['usd'] as num?)?.toDouble() ?? 0.0;
                                updatedCashbox['usd'] = available - total;
                                break;
                              case 'TRY':
                                available =
                                    (cashbox['try'] as num?)?.toDouble() ?? 0.0;
                                updatedCashbox['try'] = available - total;
                                break;
                              case 'SYP':
                                available =
                                    (cashbox['syp'] as num?)?.toDouble() ?? 0.0;
                                updatedCashbox['syp'] = available - total;
                                break;
                            }
                            if (available < total) {
                              setState(() {
                                error = 'الرصيد غير كاف في الصندوق';
                                submitting = false;
                              });
                              return;
                            }
                            await DBHelper.update('cashbox', updatedCashbox);
                          }
                          // Create invoice
                          final invoiceData = {
                            'type': 'withdraw',
                            'category': 'fuel_purchase',
                            'amount': total,
                            'currency': selectedCurrency,
                            'customer_name': '',
                            'notes':
                                notes.isNotEmpty ? notes : 'شراء وقود نقدي',
                            'timestamp': DateTime.now().toIso8601String(),
                          };
                          await DBHelper.insert('Invoice', invoiceData);
                        } else {
                          // Debt buy: Only add supplier debt (no cashbox deduction or separate invoice)
                          // The AddSupplierDebt event will handle the debt record and invoice creation
                          context.read<SupplierBloc>().add(
                            AddSupplierDebt(
                              supplierId: widget.supplierId,
                              amount: total,
                              currency: selectedCurrency,
                              type: 'add',
                              notes:
                                  notes.isNotEmpty ? notes : 'شراء وقود بالدين',
                            ),
                          );
                        }
                        if (mounted) {
                          Navigator.pop(context);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                buyMode == 0
                                    ? 'تم شراء الوقود نقداً وتسجيله بنجاح'
                                    : 'تم شراء الوقود بالدين وتسجيله بنجاح',
                              ),
                            ),
                          );
                        }
                      },
              child:
                  submitting
                      ? CircularProgressIndicator()
                      : Text(buyMode == 0 ? 'شراء نقدي' : 'شراء بالدين'),
            ),
          ],
        );
      },
    );
  }
}

// Header with avatar and quick actions
class _SupplierHeader extends StatelessWidget {
  final Map<String, dynamic> supplier;
  const _SupplierHeader({required this.supplier});
  @override
  Widget build(BuildContext context) {
    final phone = supplier['phone'] ?? '';
    final address = supplier['address'] ?? '';
    final hasDebt =
        (supplier['total_debt_usd'] ?? 0) > 0 ||
        (supplier['total_debt_try'] ?? 0) > 0 ||
        (supplier['total_debt_syp'] ?? 0) > 0;

    return Card(
      elevation: 3,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: EdgeInsets.all(20),
        child: Row(
          children: [
            CircleAvatar(
              radius: 32,
              backgroundColor: hasDebt ? Colors.red[100] : Colors.blue[100],
              child: Text(
                (supplier['name'] ?? '').isNotEmpty
                    ? (supplier['name'] ?? '')[0]
                    : '?',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 24,
                  color: hasDebt ? Colors.red : Colors.blue,
                ),
              ),
            ),
            SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          supplier['name'] ?? '',
                          style: Theme.of(context).textTheme.titleLarge
                              ?.copyWith(fontWeight: FontWeight.bold),
                        ),
                      ),
                      if (hasDebt)
                        Container(
                          margin: EdgeInsets.only(right: 6),
                          padding: EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.red[50],
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Row(
                            children: [
                              Icon(Icons.warning, color: Colors.red, size: 16),
                              SizedBox(width: 4),
                              Text(
                                'عليه دين',
                                style: TextStyle(
                                  color: Colors.red,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                  if (phone.isNotEmpty) ...[
                    SizedBox(height: 8),
                    Row(
                      children: [
                        Icon(Icons.phone, size: 16, color: Colors.grey),
                        SizedBox(width: 4),
                        Text(phone),
                        Spacer(),
                        IconButton(
                          icon: Icon(Icons.call, color: Colors.green),
                          tooltip: 'اتصال',
                          onPressed: () {
                            // Implement call action if needed
                          },
                        ),
                        IconButton(
                          icon: Icon(Icons.message, color: Colors.blue),
                          tooltip: 'رسالة',
                          onPressed: () {
                            // Implement message action if needed
                          },
                        ),
                      ],
                    ),
                  ],
                  if (address.isNotEmpty) ...[
                    SizedBox(height: 8),
                    Row(
                      children: [
                        Icon(Icons.location_on, size: 16, color: Colors.grey),
                        SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            address,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// Expandable notes widget
class _ExpandableNotes extends StatefulWidget {
  final String notes;
  const _ExpandableNotes({required this.notes});
  @override
  State<_ExpandableNotes> createState() => _ExpandableNotesState();
}

class _ExpandableNotesState extends State<_ExpandableNotes> {
  bool expanded = false;
  @override
  Widget build(BuildContext context) {
    if (widget.notes.isEmpty) return SizedBox();
    final isLong = widget.notes.length > 40;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(Icons.sticky_note_2, color: Colors.amber),
            SizedBox(width: 8),
            Text('ملاحظات', style: TextStyle(fontWeight: FontWeight.bold)),
          ],
        ),
        SizedBox(height: 8),
        GestureDetector(
          onTap: isLong ? () => setState(() => expanded = !expanded) : null,
          child: Text(
            expanded || !isLong
                ? widget.notes
                : widget.notes.substring(0, 40) + '... عرض المزيد',
            style: TextStyle(color: Colors.black87),
          ),
        ),
      ],
    );
  }
}

// Floating action button group for edit and buy fuel
class _SupplierFAB extends StatelessWidget {
  final Map<String, dynamic> supplier;
  const _SupplierFAB({required this.supplier});
  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        FloatingActionButton(
          heroTag: 'edit',
          backgroundColor: Colors.blue,
          child: Icon(Icons.edit, color: Colors.white),
          tooltip: 'تعديل المورد',
          onPressed: () async {
            await showDialog(
              context: context,
              builder:
                  (context) => _SupplierDialog(
                    initial: supplier,
                    onSave: (data) {
                      context.read<SupplierBloc>().add(
                        UpdateSupplier(supplier['id'], data),
                      );
                    },
                  ),
            );
          },
        ),
        SizedBox(height: 12),
        FloatingActionButton(
          heroTag: 'add_debt',
          backgroundColor: Colors.red,
          child: Icon(Icons.add, color: Colors.white),
          tooltip: 'إضافة دين',
          onPressed: () async {
            await showDialog(
              context: context,
              builder:
                  (context) => _DebtDialog(
                    supplierId: supplier['id'],
                    type: 'add',
                    onSave: (amount, currency, notes) {
                      context.read<SupplierBloc>().add(
                        AddSupplierDebt(
                          supplierId: supplier['id'],
                          amount: amount,
                          currency: currency,
                          type: 'add',
                          notes: notes,
                        ),
                      );
                    },
                  ),
            );
          },
        ),
        SizedBox(height: 12),
        FloatingActionButton(
          heroTag: 'pay_debt',
          backgroundColor: Colors.green,
          child: Icon(Icons.payment, color: Colors.white),
          tooltip: 'تسديد دين',
          onPressed: () async {
            await showDialog(
              context: context,
              builder:
                  (context) => _DebtDialog(
                    supplierId: supplier['id'],
                    type: 'pay',
                    onSave: (amount, currency, notes) {
                      context.read<SupplierBloc>().add(
                        AddSupplierDebt(
                          supplierId: supplier['id'],
                          amount: amount,
                          currency: currency,
                          type: 'pay',
                          notes: notes,
                        ),
                      );
                      // Reload cashbox after paying debt
                      context.read<CashboxBloc>().add(LoadCashbox());
                    },
                  ),
            );
          },
        ),
        SizedBox(height: 12),
        FloatingActionButton(
          heroTag: 'buy_fuel',
          backgroundColor: Colors.orange,
          child: Icon(Icons.local_gas_station, color: Colors.white),
          tooltip: 'شراء وقود',
          onPressed: () async {
            await showDialog(
              context: context,
              builder:
                  (context) => BlocProvider<TankBloc>(
                    create: (_) => TankBloc()..add(LoadTanks()),
                    child: _BuyFuelDialog(supplierId: supplier['id']),
                  ),
            );
          },
        ),
      ],
    );
  }
}
