import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:ls/bloc/worker/worker_bloc.dart';
import 'package:ls/bloc/worker/worker_event.dart';
import 'package:ls/bloc/worker/worker_state.dart';
import 'package:ls/models/worker.dart';
import 'package:ls/models/worker_transaction.dart';

class WorkerDetailScreen extends StatelessWidget {
  final Worker worker;

  const WorkerDetailScreen({super.key, required this.worker});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('تفاصيل العامل'), centerTitle: true),
      body: BlocBuilder<WorkerBloc, WorkerState>(
        builder: (context, state) {
          if (state is WorkerLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          if (state is WorkerError) {
            return Center(child: Text(state.message));
          }

          if (state is WorkerLoaded) {
            final transactions = state.workerTransactions[worker.id] ?? [];

            // Calculate totals from transactions
            double totalAdvanceUsd = 0.0,
                totalAdvanceTry = 0.0,
                totalAdvanceSyp = 0.0;
            double totalDiscountUsd = 0.0,
                totalDiscountTry = 0.0,
                totalDiscountSyp = 0.0;
            double totalSalaryUsd = worker.salaryUsd,
                totalSalaryTry = worker.salaryTry,
                totalSalarySyp = worker.salarySyp;

            for (final t in transactions) {
              if (t.type == 'advance') {
                switch (t.currency) {
                  case 'USD':
                    totalAdvanceUsd += t.amount;
                    break;
                  case 'TRY':
                    totalAdvanceTry += t.amount;
                    break;
                  case 'SYP':
                    totalAdvanceSyp += t.amount;
                    break;
                }
              } else if (t.type == 'discount') {
                switch (t.currency) {
                  case 'USD':
                    totalDiscountUsd += t.amount;
                    break;
                  case 'TRY':
                    totalDiscountTry += t.amount;
                    break;
                  case 'SYP':
                    totalDiscountSyp += t.amount;
                    break;
                }
              }
            }



            final hasAdvance =
                totalAdvanceUsd > 0 ||
                totalAdvanceTry > 0 ||
                totalAdvanceSyp > 0;
            final hasDiscount =
                totalDiscountUsd > 0 ||
                totalDiscountTry > 0 ||
                totalDiscountSyp > 0;

            return Directionality(
              textDirection: TextDirection.rtl,
              child: SingleChildScrollView(
                padding: EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Header with avatar and quick actions
                    _WorkerHeader(
                      worker: worker,
                      hasAdvance: hasAdvance,
                      hasDiscount: hasDiscount,
                    ),
                    SizedBox(height: 16),

                    // Worker Info Card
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
                                  'معلومات العامل',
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
                                      icon: Icons.payment,
                                      label: 'دفع راتب',
                                      color: Colors.green,
                                      onPressed:
                                          () => _showPaySalaryDialog(context),
                                    ),
                                    SizedBox(width: 8),
                                    _ActionButton(
                                      icon: Icons.add,
                                      label: 'إضافة سلفة',
                                      color: Colors.blue,
                                      onPressed:
                                          () => _showAddAdvanceDialog(context),
                                    ),
                                    SizedBox(width: 8),
                                    _ActionButton(
                                      icon: Icons.remove,
                                      label: 'إضافة خصم',
                                      color: Colors.red,
                                      onPressed:
                                          () => _showAddDiscountDialog(context),
                                    ),
                                    SizedBox(width: 8),
                                    _ActionButton(
                                      icon: Icons.clear,
                                      label: 'مسح السلف',
                                      color: Colors.orange,
                                      onPressed:
                                          () => _showClearAdvancesDialog(context),
                                    ),
                                    SizedBox(width: 8),
                                    _ActionButton(
                                      icon: Icons.clear_all,
                                      label: 'مسح الخصومات',
                                      color: Colors.purple,
                                      onPressed:
                                          () => _showClearDiscountsDialog(context),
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
                                  _InfoRow('الاسم', worker.name),
                                  if (worker.phone != null &&
                                      worker.phone!.isNotEmpty)
                                    _InfoRow('الهاتف', worker.phone!),
                                  if (worker.address != null &&
                                      worker.address!.isNotEmpty)
                                    _InfoRow('العنوان', worker.address!),
                                  if (worker.notes != null &&
                                      worker.notes!.isNotEmpty)
                                    _ExpandableNotes(notes: worker.notes!),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    SizedBox(height: 16),

                    // Salary Card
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
                                Icon(Icons.work, color: Colors.green[600]),
                                SizedBox(width: 8),
                                Text(
                                  'الراتب',
                                  style: Theme.of(
                                    context,
                                  ).textTheme.titleLarge?.copyWith(
                                    fontWeight: FontWeight.bold,
                                    color: Colors.green[700],
                                  ),
                                ),
                              ],
                            ),
                            SizedBox(height: 20),
                            Container(
                              padding: EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: Colors.green[50],
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: Colors.green[200]!),
                              ),
                              child: Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceAround,
                                children: [
                                  _SalaryColumn('USD', worker.salaryUsd),
                                  _SalaryColumn('TRY', worker.salaryTry),
                                  _SalaryColumn('SYP', worker.salarySyp),
                                ],
                              ),
                            ),
                            if (worker.lastSalaryDate != null) ...[
                              SizedBox(height: 12),
                              Container(
                                padding: EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: Colors.green[100],
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Row(
                                  children: [
                                    Icon(
                                      Icons.calendar_today,
                                      color: Colors.green[700],
                                      size: 16,
                                    ),
                                    SizedBox(width: 8),
                                    Text(
                                      'آخر راتب: ${_formatDate(worker.lastSalaryDate!)}',
                                      style: TextStyle(
                                        color: Colors.green[700],
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                            SizedBox(height: 20),
                            // Total Advances Section
                            Container(
                              padding: EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: Colors.blue[50],
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: Colors.blue[200]!),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Icon(Icons.add_circle, color: Colors.blue[600]),
                                      SizedBox(width: 8),
                                      Text(
                                        'إجمالي السلف',
                                        style: Theme.of(
                                          context,
                                        ).textTheme.titleLarge?.copyWith(
                                          fontWeight: FontWeight.bold,
                                          color: Colors.blue[700],
                                        ),
                                      ),
                                    ],
                                  ),
                                  SizedBox(height: 12),
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceAround,
                                    children: [
                                      _SalaryColumn('USD', totalAdvanceUsd),
                                      _SalaryColumn('TRY', totalAdvanceTry),
                                      _SalaryColumn('SYP', totalAdvanceSyp),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            SizedBox(height: 16),
                            // Total Discounts Section
                            Container(
                              padding: EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: Colors.red[50],
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: Colors.red[200]!),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Icon(Icons.remove_circle, color: Colors.red[600]),
                                      SizedBox(width: 8),
                                      Text(
                                        'إجمالي الخصومات',
                                        style: Theme.of(
                                          context,
                                        ).textTheme.titleLarge?.copyWith(
                                          fontWeight: FontWeight.bold,
                                          color: Colors.red[700],
                                        ),
                                      ),
                                    ],
                                  ),
                                  SizedBox(height: 12),
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceAround,
                                    children: [
                                      _SalaryColumn('USD', totalDiscountUsd),
                                      _SalaryColumn('TRY', totalDiscountTry),
                                      _SalaryColumn('SYP', totalDiscountSyp),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    SizedBox(height: 16),



                    // Transaction History Card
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
                                  'سجل المعاملات',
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
                                  if (transactions.isEmpty)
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
                                              'لا يوجد معاملات',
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
                                      itemCount: transactions.length,
                                      separatorBuilder:
                                          (_, __) => Divider(height: 1),
                                      itemBuilder: (context, index) {
                                        final transaction = transactions[index];
                                        return _TransactionItem(
                                          transaction: transaction,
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

  String _formatDate(DateTime date) {
    return '${date.year}/${date.month.toString().padLeft(2, '0')}/${date.day.toString().padLeft(2, '0')}';
  }

  void _showPaySalaryDialog(BuildContext context) {
    final amountUsdController = TextEditingController();
    final amountTryController = TextEditingController();
    final amountSypController = TextEditingController();
    final notesController = TextEditingController();
    bool removeAdvances = false;
    bool removeDiscounts = false;

    showDialog(
      context: context,
      builder:
          (context) => StatefulBuilder(
            builder: (context, setState) => AlertDialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              title: Row(
                children: [
                  Icon(Icons.payment, color: Colors.green),
                  SizedBox(width: 8),
                  Text('دفع راتب'),
                ],
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'العامل: ${worker.name}',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    SizedBox(height: 16),
                    Text(
                      'المبالغ',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                    ),
                    SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: amountUsdController,
                            decoration: InputDecoration(
                              labelText: 'USD',
                              prefixIcon: Icon(Icons.attach_money),
                              border: OutlineInputBorder(),
                              hintText: '0.00',
                            ),
                            keyboardType: TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                          ),
                        ),
                        SizedBox(width: 8),
                        Expanded(
                          child: TextField(
                            controller: amountTryController,
                            decoration: InputDecoration(
                              labelText: 'TRY',
                              prefixIcon: Icon(Icons.currency_lira),
                              border: OutlineInputBorder(),
                              hintText: '0.00',
                            ),
                            keyboardType: TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                          ),
                        ),
                        SizedBox(width: 8),
                        Expanded(
                          child: TextField(
                            controller: amountSypController,
                            decoration: InputDecoration(
                              labelText: 'SYP',
                              prefixIcon: Icon(Icons.currency_pound),
                              border: OutlineInputBorder(),
                              hintText: '0.00',
                            ),
                            keyboardType: TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 16),
                    // Options section
                    Container(
                      padding: EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.grey[100],
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.grey[300]!),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'خيارات إضافية',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                            ),
                          ),
                          SizedBox(height: 8),
                          CheckboxListTile(
                            title: Text(
                              'إزالة جميع السلف',
                              style: TextStyle(fontSize: 14),
                            ),
                            subtitle: Text(
                              'سيتم حذف جميع السلف المسجلة للعامل',
                              style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                            ),
                            value: removeAdvances,
                            onChanged: (value) {
                              setState(() {
                                removeAdvances = value ?? false;
                              });
                            },
                            controlAffinity: ListTileControlAffinity.leading,
                            contentPadding: EdgeInsets.zero,
                          ),
                          CheckboxListTile(
                            title: Text(
                              'إزالة جميع الخصومات',
                              style: TextStyle(fontSize: 14),
                            ),
                            subtitle: Text(
                              'سيتم حذف جميع الخصومات المسجلة للعامل',
                              style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                            ),
                            value: removeDiscounts,
                            onChanged: (value) {
                              setState(() {
                                removeDiscounts = value ?? false;
                              });
                            },
                            controlAffinity: ListTileControlAffinity.leading,
                            contentPadding: EdgeInsets.zero,
                          ),
                        ],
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
                  // Pay salary for each currency if amount is provided
                  if (amountUsdController.text.isNotEmpty &&
                      double.tryParse(amountUsdController.text) != null &&
                      double.parse(amountUsdController.text) > 0) {
                    context.read<WorkerBloc>().add(
                      PaySalary(
                        workerId: worker.id!,
                        amount: double.parse(amountUsdController.text),
                        currency: 'USD',
                        notes:
                            notesController.text.isNotEmpty
                                ? notesController.text
                                : null,
                      ),
                    );
                  }

                  if (amountTryController.text.isNotEmpty &&
                      double.tryParse(amountTryController.text) != null &&
                      double.parse(amountTryController.text) > 0) {
                    context.read<WorkerBloc>().add(
                      PaySalary(
                        workerId: worker.id!,
                        amount: double.parse(amountTryController.text),
                        currency: 'TRY',
                        notes:
                            notesController.text.isNotEmpty
                                ? notesController.text
                                : null,
                      ),
                    );
                  }

                  if (amountSypController.text.isNotEmpty &&
                      double.tryParse(amountSypController.text) != null &&
                      double.parse(amountSypController.text) > 0) {
                    context.read<WorkerBloc>().add(
                      PaySalary(
                        workerId: worker.id!,
                        amount: double.parse(amountSypController.text),
                        currency: 'SYP',
                        notes:
                            notesController.text.isNotEmpty
                                ? notesController.text
                                : null,
                      ),
                    );
                  }

                  // Clear advances if checkbox is checked
                  if (removeAdvances) {
                    context.read<WorkerBloc>().add(
                      ClearWorkerAdvances(worker.id!),
                    );
                  }

                  // Clear discounts if checkbox is checked
                  if (removeDiscounts) {
                    context.read<WorkerBloc>().add(
                      ClearWorkerDiscounts(worker.id!),
                    );
                  }

                  Navigator.pop(context);
                },
                child: Text('دفع'),
              ),
            ],
          ),
    ));
  }

  void _showAddAdvanceDialog(BuildContext context) {
    final amountController = TextEditingController();
    final reasonController = TextEditingController();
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
                Icon(Icons.add, color: Colors.blue),
                SizedBox(width: 8),
                Text('إضافة سلفة'),
              ],
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'العامل: ${worker.name}',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                SizedBox(height: 16),
                TextField(
                  controller: amountController,
                  decoration: InputDecoration(
                    labelText: 'المبلغ',
                    prefixIcon: Icon(Icons.attach_money),
                    border: OutlineInputBorder(),
                    hintText: 'أدخل مبلغ السلفة',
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
                  controller: reasonController,
                  decoration: InputDecoration(
                    labelText: 'السبب',
                    prefixIcon: Icon(Icons.info),
                    border: OutlineInputBorder(),
                    hintText: 'أدخل سبب السلفة',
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
                  if (amountController.text.isNotEmpty) {
                    context.read<WorkerBloc>().add(
                      AddAdvance(
                        workerId: worker.id!,
                        amount: double.parse(amountController.text),
                        currency: selectedCurrency,
                        reason:
                            reasonController.text.isNotEmpty
                                ? reasonController.text
                                : null,
                        notes:
                            notesController.text.isNotEmpty
                                ? notesController.text
                                : null,
                      ),
                    );
                    Navigator.pop(context);
                  }
                },
                child: Text('إضافة'),
              ),
            ],
          ),
    );
  }

  void _showClearAdvancesDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        title: Row(
          children: [
            Icon(Icons.clear, color: Colors.orange),
            SizedBox(width: 8),
            Text('مسح جميع السلف'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'العامل: ${worker.name}',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            SizedBox(height: 16),
            Text(
              'هل أنت متأكد من مسح جميع السلف المسجلة لهذا العامل؟',
              style: TextStyle(fontSize: 16),
              textAlign: TextAlign.center,
            ),
            SizedBox(height: 8),
            Text(
              'سيتم حذف جميع السلف وإعادة تعيين المجموع إلى صفر',
              style: TextStyle(fontSize: 14, color: Colors.red),
              textAlign: TextAlign.center,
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
              backgroundColor: Colors.orange,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            onPressed: () {
              context.read<WorkerBloc>().add(
                ClearWorkerAdvances(worker.id!),
              );
              Navigator.pop(context);
            },
            child: Text('مسح'),
          ),
        ],
      ),
    );
  }

  void _showClearDiscountsDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        title: Row(
          children: [
            Icon(Icons.clear_all, color: Colors.purple),
            SizedBox(width: 8),
            Text('مسح جميع الخصومات'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'العامل: ${worker.name}',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            SizedBox(height: 16),
            Text(
              'هل أنت متأكد من مسح جميع الخصومات المسجلة لهذا العامل؟',
              style: TextStyle(fontSize: 16),
              textAlign: TextAlign.center,
            ),
            SizedBox(height: 8),
            Text(
              'سيتم حذف جميع الخصومات وإعادة تعيين المجموع إلى صفر',
              style: TextStyle(fontSize: 14, color: Colors.red),
              textAlign: TextAlign.center,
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
              backgroundColor: Colors.purple,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            onPressed: () {
              context.read<WorkerBloc>().add(
                ClearWorkerDiscounts(worker.id!),
              );
              Navigator.pop(context);
            },
            child: Text('مسح'),
          ),
        ],
      ),
    );
  }

  void _showAddDiscountDialog(BuildContext context) {
    final amountController = TextEditingController();
    final reasonController = TextEditingController();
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
                Icon(Icons.remove, color: Colors.red),
                SizedBox(width: 8),
                Text('إضافة خصم'),
              ],
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'العامل: ${worker.name}',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                SizedBox(height: 16),
                TextField(
                  controller: amountController,
                  decoration: InputDecoration(
                    labelText: 'المبلغ',
                    prefixIcon: Icon(Icons.attach_money),
                    border: OutlineInputBorder(),
                    hintText: 'أدخل مبلغ الخصم',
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
                  controller: reasonController,
                  decoration: InputDecoration(
                    labelText: 'السبب *',
                    prefixIcon: Icon(Icons.info),
                    border: OutlineInputBorder(),
                    hintText: 'أدخل سبب الخصم',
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
                  backgroundColor: Colors.red,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                onPressed: () {
                  if (amountController.text.isNotEmpty &&
                      reasonController.text.isNotEmpty) {
                    context.read<WorkerBloc>().add(
                      AddDiscount(
                        workerId: worker.id!,
                        amount: double.parse(amountController.text),
                        currency: selectedCurrency,
                        reason: reasonController.text,
                        notes:
                            notesController.text.isNotEmpty
                                ? notesController.text
                                : null,
                      ),
                    );
                    Navigator.pop(context);
                  }
                },
                child: Text('إضافة'),
              ),
            ],
          ),
    );
  }
}

// Helper widgets
class _WorkerHeader extends StatelessWidget {
  final Worker worker;
  final bool hasAdvance;
  final bool hasDiscount;

  const _WorkerHeader({
    required this.worker,
    required this.hasAdvance,
    required this.hasDiscount,
  });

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
              backgroundColor:
                  (hasAdvance || hasDiscount)
                      ? Colors.orange[100]
                      : Colors.blue[100],
              child: Text(
                worker.name.isNotEmpty ? worker.name[0] : '?',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 24,
                  color:
                      (hasAdvance || hasDiscount) ? Colors.orange : Colors.blue,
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
                          worker.name,
                          style: Theme.of(context).textTheme.titleLarge
                              ?.copyWith(fontWeight: FontWeight.bold),
                        ),
                      ),
                      if (hasAdvance || hasDiscount)
                        Container(
                          margin: EdgeInsets.only(right: 6),
                          padding: EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.orange[50],
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                Icons.warning,
                                color: Colors.orange,
                                size: 16,
                              ),
                              SizedBox(width: 4),
                              Text(
                                'له معاملات',
                                style: TextStyle(
                                  color: Colors.orange,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                  if (worker.phone != null && worker.phone!.isNotEmpty) ...[
                    SizedBox(height: 8),
                    Row(
                      children: [
                        Icon(Icons.phone, size: 16, color: Colors.grey),
                        SizedBox(width: 4),
                        Text(worker.phone!),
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
                  if (worker.address != null && worker.address!.isNotEmpty) ...[
                    SizedBox(height: 8),
                    Row(
                      children: [
                        Icon(Icons.location_on, size: 16, color: Colors.grey),
                        SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            worker.address!,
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
                : '${widget.notes.substring(0, 40)}... عرض المزيد',
            style: TextStyle(color: Colors.black87),
          ),
        ),
      ],
    );
  }
}

class _SalaryColumn extends StatelessWidget {
  final String currency;
  final double amount;

  const _SalaryColumn(this.currency, this.amount);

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
        color: Colors.green[50],
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.green[200]!),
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
              color: Colors.green[700],
            ),
          ),
        ],
      ),
    );
  }
}

class _TransactionColumn extends StatelessWidget {
  final String currency;
  final double amount;

  const _TransactionColumn(this.currency, this.amount);

  @override
  Widget build(BuildContext context) {
    if (amount == 0) return SizedBox();

    return Padding(
      padding: EdgeInsets.symmetric(vertical: 2),
      child: Text(
        '$currency: ${amount.toStringAsFixed(2)}',
        style: TextStyle(fontSize: 12, color: Colors.grey[600]),
      ),
    );
  }
}

class _TransactionItem extends StatelessWidget {
  final WorkerTransaction transaction;

  const _TransactionItem({required this.transaction});

  @override
  Widget build(BuildContext context) {
    Color color;
    IconData icon;
    String typeText;

    switch (transaction.type) {
      case 'salary':
        color = Colors.green;
        icon = Icons.payment;
        typeText = 'دفع راتب';
        break;
      case 'advance':
        color = Colors.blue;
        icon = Icons.add;
        typeText = 'سلفة';
        break;
      case 'discount':
        color = Colors.red;
        icon = Icons.remove;
        typeText = 'خصم';
        break;
      default:
        color = Colors.grey;
        icon = Icons.info;
        typeText = 'معاملة';
    }

    return Container(
      margin: EdgeInsets.symmetric(vertical: 4),
      padding: EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.2)),
      ),
      child: Row(
        children: [
          Container(
            padding: EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, color: color, size: 20),
          ),
          SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${transaction.amount} ${transaction.currency}',
                  style: TextStyle(
                    color: color,
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
                Text(
                  typeText,
                  style: TextStyle(
                    color: color,
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                if (transaction.reason != null &&
                    transaction.reason!.isNotEmpty) ...[
                  SizedBox(height: 4),
                  Text(
                    transaction.reason!,
                    style: TextStyle(color: Colors.grey[600], fontSize: 12),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
                if (transaction.notes != null &&
                    transaction.notes!.isNotEmpty) ...[
                  SizedBox(height: 4),
                  Text(
                    transaction.notes!,
                    style: TextStyle(color: Colors.grey[500], fontSize: 11),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                _formatDate(transaction.date),
                style: TextStyle(color: Colors.grey[500], fontSize: 11),
              ),
            ],
          ),
        ],
      ),
    );
  }

  String _formatDate(DateTime date) {
    return '${date.year}/${date.month.toString().padLeft(2, '0')}/${date.day.toString().padLeft(2, '0')}';
  }
}
