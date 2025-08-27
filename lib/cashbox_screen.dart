import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:ls/models/invoice.dart';
import 'package:ls/settings_screen.dart';
import 'bloc/cashbox/cashbox_bloc.dart';
import 'bloc/cashbox/cashbox_event.dart';
import 'bloc/cashbox/cashbox_state.dart';
import 'db_helper.dart';

class CashboxScreen extends StatefulWidget {
  const CashboxScreen({super.key});

  @override
  State<CashboxScreen> createState() => _CashboxScreenState();
}

class _CashboxScreenState extends State<CashboxScreen> {
  List<Invoice> _invoice = [];
  String? _selectedCategory;
  bool _isLoadingTransactions = false;

  // List of available transaction categories
  final List<String> _categories = ['exchange', 'sell_fuel', 'manual_withdraw', 'manual_deposit', 'all'];

  @override
  void initState() {
    super.initState();
    context.read<CashboxBloc>().add(LoadCashbox());
    _loadTransactions();
  }

  Future<void> _loadTransactions() async {
    setState(() {
      _isLoadingTransactions = true;
    });

    try {
      if (_selectedCategory == null || _selectedCategory == 'all') {
        _invoice = await DBHelper.getInvoice();
      } else {
        _invoice = await DBHelper.getInvoiceByCategory(_selectedCategory!);
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error loading transactions: ${e.toString()}')),
      );
    } finally {
      setState(() {
        _isLoadingTransactions = false;
      });
    }
  }

  void _showSingleEditDialog(
    BuildContext context,
    CashboxState state,
    String currency,
    double currentValue,
  ) {
    final controller = TextEditingController(text: currentValue.toString());
    showDialog(
      context: context,
      builder:
          (context) => AlertDialog(
            title: Text('Edit $currency'),
            content: TextField(
              controller: controller,
              decoration: InputDecoration(labelText: currency),
              keyboardType: TextInputType.number,
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: () {
                  final value = double.tryParse(controller.text) ?? 0;
                  double usd = state.usd,
                      tryAmount = state.tryAmount,
                      syp = state.syp;
                  if (currency == 'USD') usd = value;
                  if (currency == 'TRY') tryAmount = value;
                  if (currency == 'SYP') syp = value;
                  context.read<CashboxBloc>().add(
                    UpdateCashbox(usd: usd, tryAmount: tryAmount, syp: syp),
                  );
                  Navigator.pop(context);
                },
                child: Text('Save'),
              ),
            ],
          ),
    );
  }

  void _showWithdrawDialog(BuildContext context, CashboxState state) {
    final amountController = TextEditingController();
    final notesController = TextEditingController();
    String selectedCurrency = 'USD';
    
    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              title: Text('سحب من الصندوق', textDirection: TextDirection.rtl),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    DropdownButtonFormField<String>(
                      value: selectedCurrency,
                      decoration: InputDecoration(
                        labelText: 'العملة',
                        border: OutlineInputBorder(),
                      ),
                      items: [
                        DropdownMenuItem(value: 'USD', child: Text('دولار أمريكي')),
                        DropdownMenuItem(value: 'TRY', child: Text('ليرة تركية')),
                        DropdownMenuItem(value: 'SYP', child: Text('ليرة سورية')),
                      ],
                      onChanged: (value) {
                        setState(() {
                          selectedCurrency = value!;
                        });
                      },
                    ),
                    SizedBox(height: 16),
                    TextField(
                      controller: amountController,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        labelText: 'المبلغ',
                        border: OutlineInputBorder(),
                        suffixText: _getAvailableAmount(state, selectedCurrency),
                      ),
                    ),
                    SizedBox(height: 16),
                    TextField(
                      controller: notesController,
                      decoration: InputDecoration(
                        labelText: 'ملاحظات (اختياري)',
                        border: OutlineInputBorder(),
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
                  style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
                  onPressed: () async {
                    final amount = double.tryParse(amountController.text) ?? 0;
                    if (amount <= 0) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('يرجى إدخال مبلغ صحيح')),
                      );
                      return;
                    }
                    
                    final available = _getCurrentAmount(state, selectedCurrency);
                    if (amount > available) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('المبلغ أكبر من المتوفر في الصندوق')),
                      );
                      return;
                    }
                    
                    await _processWithdraw(amount, selectedCurrency, notesController.text.trim(), state);
                    Navigator.pop(context);
                  },
                  child: Text('سحب', style: TextStyle(color: Colors.white)),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _showDepositDialog(BuildContext context, CashboxState state) {
    final amountController = TextEditingController();
    final notesController = TextEditingController();
    String selectedCurrency = 'USD';
    
    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              title: Text('إيداع في الصندوق', textDirection: TextDirection.rtl),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    DropdownButtonFormField<String>(
                      value: selectedCurrency,
                      decoration: InputDecoration(
                        labelText: 'العملة',
                        border: OutlineInputBorder(),
                      ),
                      items: [
                        DropdownMenuItem(value: 'USD', child: Text('دولار أمريكي')),
                        DropdownMenuItem(value: 'TRY', child: Text('ليرة تركية')),
                        DropdownMenuItem(value: 'SYP', child: Text('ليرة سورية')),
                      ],
                      onChanged: (value) {
                        setState(() {
                          selectedCurrency = value!;
                        });
                      },
                    ),
                    SizedBox(height: 16),
                    TextField(
                      controller: amountController,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        labelText: 'المبلغ',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    SizedBox(height: 16),
                    TextField(
                      controller: notesController,
                      decoration: InputDecoration(
                        labelText: 'ملاحظات (اختياري)',
                        border: OutlineInputBorder(),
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
                  style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
                  onPressed: () async {
                    final amount = double.tryParse(amountController.text) ?? 0;
                    if (amount <= 0) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('يرجى إدخال مبلغ صحيح')),
                      );
                      return;
                    }
                    
                    await _processDeposit(amount, selectedCurrency, notesController.text.trim(), state);
                    Navigator.pop(context);
                  },
                  child: Text('إيداع', style: TextStyle(color: Colors.white)),
                ),
              ],
            );
          },
        );
      },
    );
  }

  String _getAvailableAmount(CashboxState state, String currency) {
    switch (currency) {
      case 'USD':
        return 'متوفر: ${state.usd.toStringAsFixed(2)}';
      case 'TRY':
        return 'متوفر: ${state.tryAmount.toStringAsFixed(2)}';
      case 'SYP':
        return 'متوفر: ${state.syp.toStringAsFixed(2)}';
      default:
        return '';
    }
  }

  double _getCurrentAmount(CashboxState state, String currency) {
    switch (currency) {
      case 'USD':
        return state.usd;
      case 'TRY':
        return state.tryAmount;
      case 'SYP':
        return state.syp;
      default:
        return 0.0;
    }
  }

  Future<void> _processWithdraw(double amount, String currency, String notes, CashboxState state) async {
    try {
      // Update cashbox
      double newUsd = state.usd;
      double newTry = state.tryAmount;
      double newSyp = state.syp;
      
      switch (currency) {
        case 'USD':
          newUsd -= amount;
          break;
        case 'TRY':
          newTry -= amount;
          break;
        case 'SYP':
          newSyp -= amount;
          break;
      }
      
      context.read<CashboxBloc>().add(
        UpdateCashbox(usd: newUsd, tryAmount: newTry, syp: newSyp),
      );
      
      // Create invoice record
      final invoice = Invoice(
        type: 'withdraw',
        category: 'manual_withdraw',
        amount: amount,
        currency: currency,
        customerName: '',
        notes: notes.isNotEmpty ? notes : 'سحب يدوي من الصندوق',
        timestamp: DateTime.now(),
      );
      await DBHelper.addinvoice(invoice);
      
      // Reload transactions
      _loadTransactions();
      
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('تم سحب $amount $currency من الصندوق بنجاح'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('حدث خطأ: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _processDeposit(double amount, String currency, String notes, CashboxState state) async {
    try {
      // Update cashbox
      double newUsd = state.usd;
      double newTry = state.tryAmount;
      double newSyp = state.syp;
      
      switch (currency) {
        case 'USD':
          newUsd += amount;
          break;
        case 'TRY':
          newTry += amount;
          break;
        case 'SYP':
          newSyp += amount;
          break;
      }
      
      context.read<CashboxBloc>().add(
        UpdateCashbox(usd: newUsd, tryAmount: newTry, syp: newSyp),
      );
      
      // Create invoice record
      final invoice = Invoice(
        type: 'deposit',
        category: 'manual_deposit',
        amount: amount,
        currency: currency,
        customerName: '',
        notes: notes.isNotEmpty ? notes : 'إيداع يدوي في الصندوق',
        timestamp: DateTime.now(),
      );
      await DBHelper.addinvoice(invoice);
      
      // Reload transactions
      _loadTransactions();
      
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('تم إيداع $amount $currency في الصندوق بنجاح'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('حدث خطأ: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('الصندوق'),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const SettingsScreen()),
              );
            },
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            Text(
              'الصندوق',
              style: Theme.of(context).textTheme.titleLarge,
              textDirection: TextDirection.rtl,
            ),
            SizedBox(height: 24),
            Expanded(
              child: BlocBuilder<CashboxBloc, CashboxState>(
                builder: (context, state) {
                  if (state.loading) {
                    return Center(child: CircularProgressIndicator());
                  }
                  return Column(
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: InkWell(
                              onTap:
                                  () => _showSingleEditDialog(
                                    context,
                                    state,
                                    'USD',
                                    state.usd,
                                  ),
                              child: Card(
                                child: ListTile(
                                  title: Text(
                                    'الدولار الأمريكي (USD)',
                                    textDirection: TextDirection.rtl,
                                    style: TextStyle(fontSize: 20),
                                  ),
                                  trailing: Text(
                                    state.usd.toStringAsFixed(2),
                                    textDirection: TextDirection.ltr,
                                    style: TextStyle(fontSize: 20),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          Expanded(
                            child: InkWell(
                              onTap:
                                  () => _showSingleEditDialog(
                                    context,
                                    state,
                                    'TRY',
                                    state.tryAmount,
                                  ),
                              child: Card(
                                child: ListTile(
                                  title: Text(
                                    'الليرة التركية (TRY)',
                                    textDirection: TextDirection.rtl,
                                    style: TextStyle(fontSize: 20),
                                  ),
                                  trailing: Text(
                                    state.tryAmount.toStringAsFixed(2),
                                    textDirection: TextDirection.ltr,
                                    style: TextStyle(fontSize: 20),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          Expanded(
                            child: InkWell(
                              onTap:
                                  () => _showSingleEditDialog(
                                    context,
                                    state,
                                    'SYP',
                                    state.syp,
                                  ),
                              child: Card(
                                child: ListTile(
                                  title: Text(
                                    'الليرة السورية (SYP)',
                                    textDirection: TextDirection.rtl,
                                    style: TextStyle(fontSize: 20),
                                  ),
                                  trailing: Text(
                                    state.syp.toStringAsFixed(2),
                                    textDirection: TextDirection.ltr,
                                    style: TextStyle(fontSize: 20),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: 16),
                      // Withdraw and Deposit buttons
                      Row(
                        children: [
                          Expanded(
                            child: ElevatedButton.icon(
                              onPressed: () => _showWithdrawDialog(context, state),
                              icon: Icon(Icons.remove, color: Colors.white),
                              label: Text('سحب', style: TextStyle(color: Colors.white)),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.red,
                                padding: EdgeInsets.symmetric(vertical: 12),
                              ),
                            ),
                          ),
                          SizedBox(width: 16),
                          Expanded(
                            child: ElevatedButton.icon(
                              onPressed: () => _showDepositDialog(context, state),
                              icon: Icon(Icons.add, color: Colors.white),
                              label: Text('إيداع', style: TextStyle(color: Colors.white)),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.green,
                                padding: EdgeInsets.symmetric(vertical: 12),
                              ),
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: 24),
                      Divider(),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'سجل المعاملات',
                            style: Theme.of(context).textTheme.titleMedium,
                            textDirection: TextDirection.rtl,
                          ),
                          DropdownButton<String>(
                            value: _selectedCategory,
                            hint: Text('تصفية حسب الفئة'),
                            onChanged: (String? newValue) {
                              setState(() {
                                _selectedCategory = newValue;
                              });
                              _loadTransactions();
                            },
                            items:
                                _categories.map<DropdownMenuItem<String>>((String value,) {
                                  return DropdownMenuItem<String>(
                                    value: value == 'all' ? null : value,
                                    child: Text(
                                      value == 'exchange'
                                          ? 'تحويل العملات'
                                          : value == 'sell_fuel'
                                          ? 'بيع الوقود'
                                          : value == 'manual_withdraw'
                                          ? 'سحب يدوي'
                                          : value == 'manual_deposit'
                                          ? 'إيداع يدوي'
                                          : 'الكل',
                                    ),
                                  );
                                }).toList(),
                          ),
                        ],
                      ),
                      SizedBox(height: 8),
                      _isLoadingTransactions
                          ? Center(child: CircularProgressIndicator())
                          : Expanded(
                            child:
                                _invoice.isEmpty
                                    ? Center(child: Text('لا توجد معاملات'))
                                    : ListView.builder(
                                      itemCount: _invoice.length,
                                      itemBuilder: (context, index) {
                                        final transaction = _invoice[index];
                                        return Card(
                                          margin: EdgeInsets.symmetric(
                                            vertical: 4,
                                          ),
                                          child: ListTile(
                                            title: Text(
                                              transaction.category == 'exchange'
                                                  ? 'تحويل العملات'
                                                  : transaction.category == 'sell_fuel'
                                                  ? 'بيع الوقود'
                                                  : transaction.category == 'manual_withdraw'
                                                  ? 'سحب يدوي'
                                                  : transaction.category == 'manual_deposit'
                                                  ? 'إيداع يدوي'
                                                  : transaction.category,
                                              textDirection: TextDirection.rtl,
                                            ),
                                            subtitle: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  transaction.notes ?? '',
                                                  textDirection:
                                                      TextDirection.rtl,
                                                ),
                                                if (transaction.timestamp !=
                                                    null)
                                                  Text(
                                                    '${transaction.timestamp!.day}/${transaction.timestamp!.month}/${transaction.timestamp!.year} ${transaction.timestamp!.hour}:${transaction.timestamp!.minute}',
                                                    style: TextStyle(
                                                      fontSize: 12,
                                                    ),
                                                  ),
                                              ],
                                            ),
                                            trailing: Column(
                                              mainAxisAlignment:
                                                  MainAxisAlignment.center,
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.end,
                                              children: [
                                                Text(
                                                  '${transaction.amount.toStringAsFixed(2)} ${transaction.currency}',
                                                  style: TextStyle(
                                                    color:
                                                        transaction.type ==
                                                                'withdraw'
                                                            ? Colors.red
                                                            : Colors.green,
                                                    fontWeight: FontWeight.bold,
                                                  ),
                                                ),
                                                Text(
                                                  transaction.type == 'withdraw'
                                                      ? 'سحب'
                                                      : 'إيداع',
                                                  style: TextStyle(
                                                    fontSize: 12,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        );
                                      },
                                    ),
                          ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
