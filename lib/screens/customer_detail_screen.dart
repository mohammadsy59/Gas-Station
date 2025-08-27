import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:ls/bloc/debts_bloc.dart';
import 'package:ls/models/customer.dart';
import 'package:ls/models/customer_debt.dart';

class CustomerDetailScreen extends StatelessWidget {
  final Customer customer;

  const CustomerDetailScreen({super.key, required this.customer});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('تفاصيل العميل'), centerTitle: true),
      body: BlocBuilder<DebtsBloc, DebtsState>(
        builder: (context, state) {
          if (state is DebtsLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          if (state is DebtsError) {
            return Center(child: Text(state.message));
          }

          if (state is DebtsLoaded) {
            final debts = state.customerDebts[customer.id] ?? [];

            // Get updated customer data from state
            final updatedCustomer = state.customers.firstWhere(
              (c) => c.id == customer.id,
              orElse: () => customer,
            );

            // Get debt totals directly from updated customer data
            final totalDebtUsd = updatedCustomer.totalDebtUsd;
            final totalDebtTry = updatedCustomer.totalDebtTry;
            final totalDebtSyp = updatedCustomer.totalDebtSyp;

            final hasDebt =
                totalDebtUsd > 0 || totalDebtTry > 0 || totalDebtSyp > 0;

            return Directionality(
              textDirection: TextDirection.rtl,
              child: SingleChildScrollView(
                padding: EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Header with avatar and quick actions
                    _CustomerHeader(customer: updatedCustomer, hasDebt: hasDebt),
                    SizedBox(height: 16),

                    // Customer Info Card
                    Card(
                      elevation: 3,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Padding(
                        padding: EdgeInsets.all(20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(Icons.info, color: Colors.blue[600]),
                                SizedBox(width: 8),
                                Text(
                                  'معلومات العميل',
                                  style: Theme.of(
                                    context,
                                  ).textTheme.titleLarge?.copyWith(
                                    fontWeight: FontWeight.bold,
                                    color: Colors.blue[700],
                                  ),
                                ),
                                Spacer(),
                                // Action buttons
                                Row(
                                  children: [
                                    _ActionButton(
                                      icon: Icons.add,
                                      label: 'إضافة دين',
                                      color: Colors.red,
                                      onPressed:
                                          () => _showAddDebtDialog(context, updatedCustomer),
                                    ),
                                    SizedBox(width: 8),
                                    _ActionButton(
                                      icon: Icons.payment,
                                      label: 'تسديد دين',
                                      color: Colors.green,
                                      onPressed:
                                          () => _showPayDebtDialog(context, updatedCustomer),
                                    ),
                                    SizedBox(width: 8),
                                    _ActionButton(
                                      icon: Icons.currency_exchange,
                                      label: 'تحويل الدين',
                                      color: Colors.blue,
                                      onPressed:
                                          () =>
                                              _showExchangeDebtDialog(context, updatedCustomer),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                            SizedBox(height: 20),
                            Container(
                              padding: EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: Colors.blue[50],
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: Colors.blue[200]!),
                              ),
                              child: Column(
                                children: [
                                  _InfoRow('الاسم', updatedCustomer.name),
                                if (updatedCustomer.phone != null &&
                                    updatedCustomer.phone!.isNotEmpty)
                                  _InfoRow('الهاتف', updatedCustomer.phone!),
                                if (updatedCustomer.address != null &&
                                    updatedCustomer.address!.isNotEmpty)
                                  _InfoRow('العنوان', updatedCustomer.address!),
                                if (updatedCustomer.notes != null &&
                                    updatedCustomer.notes!.isNotEmpty)
                                  _ExpandableNotes(notes: updatedCustomer.notes!),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    SizedBox(height: 16),

                    // Total Debts Card
                    Card(
                      elevation: 3,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Padding(
                        padding: EdgeInsets.all(20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(
                                  Icons.account_balance_wallet,
                                  color: Colors.orange[600],
                                ),
                                SizedBox(width: 8),
                                Text(
                                  'إجمالي الديون',
                                  style: Theme.of(
                                    context,
                                  ).textTheme.titleLarge?.copyWith(
                                    fontWeight: FontWeight.bold,
                                    color: Colors.orange[700],
                                  ),
                                ),
                              ],
                            ),
                            SizedBox(height: 20),
                            Container(
                              padding: EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: Colors.orange[50],
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: Colors.orange[200]!),
                              ),
                              child: Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceAround,
                                children: [
                                  _DebtColumn('USD', totalDebtUsd),
                                  _DebtColumn('TRY', totalDebtTry),
                                  _DebtColumn('SYP', totalDebtSyp),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    SizedBox(height: 16),

                    // Debt History Card
                    Card(
                      elevation: 3,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Padding(
                        padding: EdgeInsets.all(20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(Icons.history, color: Colors.purple[600]),
                                SizedBox(width: 8),
                                Text(
                                  'سجل الديون',
                                  style: Theme.of(
                                    context,
                                  ).textTheme.titleLarge?.copyWith(
                                    fontWeight: FontWeight.bold,
                                    color: Colors.purple[700],
                                  ),
                                ),
                              ],
                            ),
                            SizedBox(height: 20),
                            Container(
                              padding: EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: Colors.purple[50],
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: Colors.purple[200]!),
                              ),
                              child: Column(
                                children: [
                                  if (debts.isEmpty)
                                    Center(
                                      child: Padding(
                                        padding: EdgeInsets.all(20),
                                        child: Column(
                                          children: [
                                            Icon(
                                              Icons.history,
                                              size: 48,
                                              color: Colors.purple[300],
                                            ),
                                            SizedBox(height: 8),
                                            Text(
                                              'لا يوجد سجل ديون',
                                              style: TextStyle(
                                                color: Colors.purple[600],
                                                fontSize: 16,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    )
                                  else
                                    ListView.separated(
                                      shrinkWrap: true,
                                      physics: NeverScrollableScrollPhysics(),
                                      itemCount: debts.length,
                                      separatorBuilder:
                                          (_, __) => Divider(height: 1),
                                      itemBuilder: (context, index) {
                                        final debt = debts[index];
                                        final isAdd = debt.type == 'add';
                                        final color =
                                            isAdd ? Colors.red : Colors.green;
                                        final icon =
                                            isAdd
                                                ? Icons.arrow_upward
                                                : Icons.arrow_downward;
                                        return ListTile(
                                          leading: Icon(icon, color: color),
                                          title: Text(
                                            '${debt.amount} ${debt.currency}',
                                            style: TextStyle(
                                              color: color,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                          subtitle:
                                              debt.notes != null &&
                                                      debt.notes!.isNotEmpty
                                                  ? Text(debt.notes!)
                                                  : null,
                                          trailing: Text(
                                            debt.date.toString().split('.')[0],
                                            style: TextStyle(
                                              color: Colors.grey,
                                            ),
                                          ),
                                        );
                                      },
                                    ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          }

          return const Center(child: Text('لا يوجد بيانات'));
        },
      ),
    );
  }

  void _showAddDebtDialog(BuildContext context, Customer customer) {
    final amountController = TextEditingController();
    final notesController = TextEditingController();
    String selectedCurrency = 'USD';
    String debtType =
        'withdraw'; // 'withdraw' (مع سحب) or 'no_withdraw' (بدون سحب)

    showDialog(
      context: context,
      builder:
          (context) => StatefulBuilder(
            builder:
                (context, setState) => AlertDialog(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                  title: Row(
                    children: [
                      Icon(Icons.add_circle, color: Colors.red),
                      SizedBox(width: 8),
                      Text('إضافة دين'),
                    ],
                  ),
                  content: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TextField(
                        controller: amountController,
                        decoration: InputDecoration(
                          labelText: 'المبلغ',
                          prefixIcon: Icon(Icons.attach_money),
                          border: OutlineInputBorder(),
                          hintText: 'أدخل المبلغ',
                        ),
                        keyboardType: TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                      ),
                      SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        value: selectedCurrency,
                        items:
                            ['USD', 'TRY', 'SYP']
                                .map(
                                  (c) => DropdownMenuItem(
                                    value: c,
                                    child: Text(c),
                                  ),
                                )
                                .toList(),
                        onChanged: (v) => selectedCurrency = v ?? 'USD',
                        decoration: InputDecoration(
                          labelText: 'العملة',
                          prefixIcon: Icon(Icons.currency_exchange),
                          border: OutlineInputBorder(),
                        ),
                      ),
                      SizedBox(height: 12),
                      // Debt type radio group
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'نوع الدين:',
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                          RadioListTile<String>(
                            value: 'withdraw',
                            groupValue: debtType,
                            onChanged: (val) => setState(() => debtType = val!),
                            title: Text('دين مع سحب من الصندوق'),
                          ),
                          RadioListTile<String>(
                            value: 'no_withdraw',
                            groupValue: debtType,
                            onChanged: (val) => setState(() => debtType = val!),
                            title: Text('دين بدون سحب من الصندوق'),
                          ),
                        ],
                      ),
                      SizedBox(height: 12),
                      TextField(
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
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: Text('إلغاء'),
                    ),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.red,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      onPressed: () {
                        if (amountController.text.isNotEmpty) {
                          context.read<DebtsBloc>().add(
                            AddCustomerDebtEvent(
                              customerId: customer.id!,
                              amount: double.parse(amountController.text),
                              currency: selectedCurrency,
                              type: 'add',
                              notes: notesController.text,
                              debtType: debtType, // pass the selected type
                            ),
                          );
                          Navigator.pop(context);
                        }
                      },
                      child: Text('إضافة'),
                    ),
                  ],
                ),
          ),
    );
  }

  void _showPayDebtDialog(BuildContext context, Customer customer) {
    final amountController = TextEditingController();
    final notesController = TextEditingController();
    String selectedCurrency = 'USD';

    showDialog(
      context: context,
      builder:
          (context) => AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            title: Row(
              children: [
                Icon(Icons.payment, color: Colors.green),
                SizedBox(width: 8),
                Text('تسديد دين'),
              ],
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: amountController,
                  decoration: InputDecoration(
                    labelText: 'المبلغ',
                    prefixIcon: Icon(Icons.attach_money),
                    border: OutlineInputBorder(),
                    hintText: 'أدخل المبلغ',
                  ),
                  keyboardType: TextInputType.numberWithOptions(decimal: true),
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
                  onChanged: (v) => selectedCurrency = v ?? 'USD',
                  decoration: InputDecoration(
                    labelText: 'العملة',
                    prefixIcon: Icon(Icons.currency_exchange),
                    border: OutlineInputBorder(),
                  ),
                ),
                SizedBox(height: 12),
                TextField(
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
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text('إلغاء'),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.green,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                onPressed: () {
                  if (amountController.text.isNotEmpty) {
                    context.read<DebtsBloc>().add(
                        AddCustomerDebtEvent(
                          customerId: customer.id!,
                        amount: double.parse(amountController.text),
                        currency: selectedCurrency,
                        type: 'pay',
                        notes: notesController.text,
                      ),
                    );
                    Navigator.pop(context);
                  }
                },
                child: Text('تسديد'),
              ),
            ],
          ),
    );
  }

  void _showExchangeDebtDialog(BuildContext context, Customer customer) {
    final amountController = TextEditingController();
    final exchangeRateController = TextEditingController();
    final notesController = TextEditingController();
    String selectedCurrency = 'TRY';

    void updateExchangeRate() {
      switch (selectedCurrency) {
        case 'TRY':
          exchangeRateController.text = '31.5';
          break;
        case 'SYP':
          exchangeRateController.text = '13500.0';
          break;
      }
    }

    showDialog(
      context: context,
      builder:
          (context) => StatefulBuilder(
            builder:
                (context, setState) => AlertDialog(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                  title: Row(
                    children: [
                      Icon(Icons.currency_exchange, color: Colors.blue),
                      SizedBox(width: 8),
                      Text('تحويل الدين إلى دولار'),
                    ],
                  ),
                  content: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      DropdownButtonFormField<String>(
                        value: selectedCurrency,
                        items:
                            ['TRY', 'SYP']
                                .map(
                                  (c) => DropdownMenuItem(
                                    value: c,
                                    child: Text(c),
                                  ),
                                )
                                .toList(),
                        onChanged: (value) {
                          setState(() {
                            selectedCurrency = value!;
                            updateExchangeRate();
                          });
                        },
                        decoration: InputDecoration(
                          labelText: 'العملة',
                          prefixIcon: Icon(Icons.currency_exchange),
                          border: OutlineInputBorder(),
                        ),
                      ),
                      SizedBox(height: 12),
                      TextField(
                        controller: amountController,
                        decoration: InputDecoration(
                          labelText: 'المبلغ (${selectedCurrency})',
                          prefixIcon: Icon(Icons.attach_money),
                          border: OutlineInputBorder(),
                          hintText: 'أدخل المبلغ المراد تحويله',
                        ),
                        keyboardType: TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                      ),
                      SizedBox(height: 12),
                      TextField(
                        controller: exchangeRateController,
                        decoration: InputDecoration(
                          labelText: 'سعر الصرف',
                          prefixIcon: Icon(Icons.trending_up),
                          border: OutlineInputBorder(),
                          hintText: 'أدخل سعر الصرف مقابل الدولار',
                        ),
                        keyboardType: TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                      ),
                      SizedBox(height: 12),
                      TextField(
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
                        if (amountController.text.isNotEmpty &&
                            exchangeRateController.text.isNotEmpty) {
                          final amount = double.parse(amountController.text);
                          final exchangeRate = double.parse(
                            exchangeRateController.text,
                          );

                          double currentDebt = 0.0;
                          switch (selectedCurrency) {
                            case 'TRY':
                              currentDebt = customer.totalDebtTry;
                              break;
                            case 'SYP':
                              currentDebt = customer.totalDebtSyp;
                              break;
                          }

                          if (currentDebt < amount) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  'المبلغ المراد تحويله أكبر من الدين الموجود',
                                ),
                              ),
                            );
                            return;
                          }

                          if (exchangeRate <= 0) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  'سعر الصرف يجب أن يكون أكبر من صفر',
                                ),
                              ),
                            );
                            return;
                          }

                          context.read<DebtsBloc>().add(
                            ExchangeDebtEvent(
                              customerId: customer.id!,
                              fromCurrency: selectedCurrency,
                              amount: amount,
                              exchangeRate: exchangeRate,
                              notes: notesController.text,
                            ),
                          );
                          Navigator.pop(context);
                        }
                      },
                      child: Text('تحويل'),
                    ),
                  ],
                ),
          ),
    );

    updateExchangeRate();
  }
}

// Header with avatar and quick actions
class _CustomerHeader extends StatelessWidget {
  final Customer customer;
  final bool hasDebt;

  const _CustomerHeader({required this.customer, required this.hasDebt});

  @override
  Widget build(BuildContext context) {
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
                customer.name.isNotEmpty ? customer.name[0] : '?',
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
                          customer.name,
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
                  if (customer.phone != null && customer.phone!.isNotEmpty) ...[
                    SizedBox(height: 8),
                    Row(
                      children: [
                        Icon(Icons.phone, size: 16, color: Colors.grey),
                        SizedBox(width: 4),
                        Text(customer.phone!),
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
                  if (customer.address != null &&
                      customer.address!.isNotEmpty) ...[
                    SizedBox(height: 8),
                    Row(
                      children: [
                        Icon(Icons.location_on, size: 16, color: Colors.grey),
                        SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            customer.address!,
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

// Helper widgets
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
                color: Colors.blue[700],
                fontSize: 14,
              ),
            ),
          ),
          Expanded(
            child: Container(
              padding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.blue[300]!),
              ),
              child: Text(
                value.isEmpty ? 'غير محدد' : value,
                style: TextStyle(
                  color: value.isEmpty ? Colors.grey[400] : Colors.blue[800],
                  fontWeight: FontWeight.w500,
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

class _ActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onPressed;

  const _ActionButton({
    required this.icon,
    required this.label,
    required this.color,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return TextButton(
      onPressed: onPressed,
      child: Row(
        children: [
          Icon(icon, color: color),
          SizedBox(width: 8),
          Text(
            label,
            style: TextStyle(color: color, fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }
}
