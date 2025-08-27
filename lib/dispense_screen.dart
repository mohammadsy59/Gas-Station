import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:ls/bloc/cashbox/cashbox_bloc.dart';
import 'package:ls/bloc/cashbox/cashbox_event.dart';
import 'package:ls/bloc/cashbox/cashbox_state.dart';
import 'package:ls/bloc/dispense/dispense_bloc.dart';
import 'package:ls/bloc/dispense/dispense_event.dart';
import 'package:ls/bloc/dispense/dispense_state.dart';
import 'package:ls/models/dispense_category.dart';
import 'package:ls/models/invoice.dart';
import 'package:fl_chart/fl_chart.dart';

class DispenseScreen extends StatefulWidget {
  const DispenseScreen({Key? key}) : super(key: key);

  @override
  State<DispenseScreen> createState() => _DispenseScreenState();
}

class _DispenseScreenState extends State<DispenseScreen> {
  String _selectedCurrency = 'USD';
  DispenseCategory? _selectedCategory;
  String selectedIcon = 'attach_money'; // Add this line
  Color selectedColor = Colors.blue; // Also add this for consistency

  @override
  void initState() {
    super.initState();
    context.read<CashboxBloc>().add(LoadCashbox());
    context.read<DispenseBloc>().add(LoadDispenseCategories());
    context.read<DispenseBloc>().add(LoadSpendingSummary());
  }

  void _showAddCategoryDialog() {
    final nameController = TextEditingController();
    final descController = TextEditingController();

    // Use variables to hold the selected values
    String selectedIcon = 'attach_money';
    Color selectedColor = Colors.blue;

    showDialog(
      context: context,
      builder:
          (context) => StatefulBuilder(
            builder: (context, setDialogState) {
              return AlertDialog(
                title: Text('إضافة فئة جديدة'),
                content: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TextField(
                        controller: nameController,
                        decoration: InputDecoration(labelText: 'اسم الفئة'),
                      ),
                      TextField(
                        controller: descController,
                        decoration: InputDecoration(labelText: 'الوصف'),
                      ),
                      SizedBox(height: 16),
                      Text('اختر أيقونة'),
                      Wrap(
                        spacing: 8,
                        children: [
                          _buildIconChoice(
                            Icons.attach_money,
                            'attach_money',
                            selectedIcon,
                            (value) {
                              selectedIcon = value;
                              setDialogState(() {});
                            },
                          ),
                          _buildIconChoice(
                            Icons.business,
                            'business',
                            selectedIcon,
                            (value) {
                              selectedIcon = value;
                              setDialogState(() {});
                            },
                          ),
                          _buildIconChoice(
                            Icons.people,
                            'people',
                            selectedIcon,
                            (value) {
                              selectedIcon = value;
                              setDialogState(() {});
                            },
                          ),
                          _buildIconChoice(Icons.build, 'build', selectedIcon, (
                            value,
                          ) {
                            selectedIcon = value;
                            setDialogState(() {});
                          }),
                          _buildIconChoice(
                            Icons.category,
                            'category',
                            selectedIcon,
                            (value) {
                              selectedIcon = value;
                              setDialogState(() {});
                            },
                          ),
                        ],
                      ),
                      SizedBox(height: 16),
                      Text('اختر لون'),
                      Wrap(
                        spacing: 8,
                        children: [
                          _buildColorChoice(Colors.blue, selectedColor, (
                            color,
                          ) {
                            selectedColor = color;
                            setDialogState(() {});
                          }),
                          _buildColorChoice(Colors.green, selectedColor, (
                            color,
                          ) {
                            selectedColor = color;
                            setDialogState(() {});
                          }),
                          _buildColorChoice(Colors.amber, selectedColor, (
                            color,
                          ) {
                            selectedColor = color;
                            setDialogState(() {});
                          }),
                          _buildColorChoice(Colors.purple, selectedColor, (
                            color,
                          ) {
                            selectedColor = color;
                            setDialogState(() {});
                          }),
                          _buildColorChoice(Colors.red, selectedColor, (color) {
                            selectedColor = color;
                            setDialogState(() {});
                          }),
                        ],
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
                    onPressed: () {
                      if (nameController.text.isNotEmpty) {
                        final newCategory = DispenseCategory(
                          name: nameController.text,
                          description: descController.text,
                          icon: selectedIcon,
                          color: selectedColor.value.toString(),
                        );
                        context.read<DispenseBloc>().add(
                          AddDispenseCategory(newCategory),
                        );
                        Navigator.pop(context);
                      }
                    },
                    child: Text('إضافة'),
                  ),
                ],
              );
            },
          ),
    );
  }

  Widget _buildIconChoice(
    IconData icon,
    String value,
    String groupValue,
    Function(String) onChanged,
  ) {
    return ChoiceChip(
      avatar: Icon(icon),
      label: Text(value),
      selected: value == groupValue,
      onSelected: (selected) {
        if (selected) {
          onChanged(value);
        }
      },
    );
  }

  Widget _buildColorChoice(
    Color color,
    Color selectedColor,
    Function(Color) onChanged,
  ) {
    return GestureDetector(
      onTap: () => onChanged(color),
      child: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
          border: Border.all(
            color: selectedColor == color ? Colors.black : Colors.transparent,
            width: 2,
          ),
        ),
      ),
    );
  }

  void _showAddDispenseDialog() {
    final amountController = TextEditingController();
    final notesController = TextEditingController();

    showDialog(
      context: context,
      builder:
          (context) => AlertDialog(
            title: Text('إضافة مصروف جديد'),
            content: BlocBuilder<DispenseBloc, DispenseState>(
              builder: (context, state) {
                if (state.loading) {
                  return Center(child: CircularProgressIndicator());
                }

                return SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      DropdownButtonFormField<DispenseCategory>(
                        decoration: InputDecoration(labelText: 'الفئة'),
                        value: _selectedCategory,
                        items:
                            state.categories.isEmpty
                                ? []
                                : state.categories.map((category) {
                                  return DropdownMenuItem<DispenseCategory>(
                                    value: category,
                                    child: Text(category.name),
                                  );
                                }).toList(),
                        onChanged: (value) {
                          setState(() {
                            _selectedCategory = value;
                          });
                        },
                      ),
                      SizedBox(height: 8),
                      TextField(
                        controller: amountController,
                        decoration: InputDecoration(labelText: 'المبلغ'),
                        keyboardType: TextInputType.number,
                      ),
                      SizedBox(height: 8),
                      DropdownButtonFormField<String>(
                        decoration: InputDecoration(labelText: 'العملة'),
                        value: _selectedCurrency,
                        items:
                            ['USD', 'TRY', 'SYP'].map((currency) {
                              return DropdownMenuItem<String>(
                                value: currency,
                                child: Text(currency),
                              );
                            }).toList(),
                        onChanged: (value) {
                          setState(() {
                            _selectedCurrency = value!;
                          });
                        },
                      ),
                      SizedBox(height: 8),
                      TextField(
                        controller: notesController,
                        decoration: InputDecoration(labelText: 'ملاحظات'),
                        maxLines: 3,
                      ),
                    ],
                  ),
                );
              },
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text('إلغاء'),
              ),
              BlocBuilder<CashboxBloc, CashboxState>(
                builder: (context, cashboxState) {
                  return ElevatedButton(
                    onPressed: () {
                      if (_selectedCategory != null &&
                          amountController.text.isNotEmpty) {
                        final amount =
                            double.tryParse(amountController.text) ?? 0;
                        if (amount <= 0) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('يرجى إدخال مبلغ صحيح')),
                          );
                          return;
                        }

                        // Check if we have enough money in the cashbox
                        double availableAmount = 0;
                        if (_selectedCurrency == 'USD') {
                          availableAmount = cashboxState.usd;
                        } else if (_selectedCurrency == 'TRY') {
                          availableAmount = cashboxState.tryAmount;
                        } else if (_selectedCurrency == 'SYP') {
                          availableAmount = cashboxState.syp;
                        }

                        if (amount > availableAmount) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                'رصيد غير كافي في $_selectedCurrency',
                              ),
                            ),
                          );
                          return;
                        }

                        final invoice = Invoice(
                          type: 'withdraw',
                          category: _selectedCategory!.name,
                          amount: amount,
                          currency: _selectedCurrency,
                          notes: notesController.text,
                          timestamp: DateTime.now(),
                        );

                        context.read<DispenseBloc>().add(AddDispense(invoice));
                        // Reload cashbox after adding dispense
                        context.read<CashboxBloc>().add(LoadCashbox());
                        Navigator.pop(context);
                      } else {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('يرجى ملء جميع الحقول المطلوبة'),
                          ),
                        );
                      }
                    },
                    child: Text('إضافة'),
                  );
                },
              ),
            ],
          ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<DispenseBloc, DispenseState>(
      listener: (context, state) {
        // Initialize _selectedCategory when categories are loaded
        if (state.categories.isNotEmpty && _selectedCategory == null) {
          setState(() {
            _selectedCategory = state.categories.first;
          });
        }
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text('المصروفات'),
          backgroundColor: Colors.blue[700],
          foregroundColor: Colors.white,
          actions: [
            IconButton(
              icon: Icon(Icons.add),
              onPressed: _showAddDispenseDialog,
              tooltip: 'إضافة مصروف',
            ),
            IconButton(
              icon: Icon(Icons.category),
              onPressed: _showAddCategoryDialog,
              tooltip: 'إضافة فئة',
            ),
          ],
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Cashbox section with improved layout
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.grey[50],
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.grey[200]!),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.account_balance_wallet,
                          color: Colors.blue[700],
                          size: 24,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'رصيد الصندوق',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: Colors.grey[800],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    BlocBuilder<CashboxBloc, CashboxState>(
                      builder: (context, state) {
                        if (state.loading) {
                          return Center(child: CircularProgressIndicator());
                        }
                        return Row(
                          children: [
                            Expanded(
                              child: _buildCurrencyCard(
                                'USD',
                                state.usd,
                                Colors.green[700]!,
                                Icons.attach_money,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: _buildCurrencyCard(
                                'TRY',
                                state.tryAmount,
                                Colors.orange[700]!,
                                Icons.currency_exchange,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: _buildCurrencyCard(
                                'SYP',
                                state.syp,
                                Colors.purple[700]!,
                                Icons.money,
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 24),

              // Total Dispenses by Currency section
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Colors.purple[50]!, Colors.blue[50]!],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.purple[100]!, width: 1),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.purple.withOpacity(0.1),
                      spreadRadius: 2,
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: Colors.purple[100],
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Icon(
                            Icons.analytics_outlined,
                            color: Colors.purple[700],
                            size: 24,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Text(
                          'إجمالي المصروفات',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Colors.purple[800],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    BlocBuilder<DispenseBloc, DispenseState>(
                      builder: (context, state) {
                        if (state.loading) {
                          return const Center(
                            child: CircularProgressIndicator(),
                          );
                        }
                        
                        final totals = state.totalDispensesByCurrency;
                        
                        return Row(
                          children: [
                            Expanded(
                              child: _buildCurrencyCard(
                                'USD',
                                totals['USD'] ?? 0.0,
                                Colors.green,
                                Icons.attach_money,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: _buildCurrencyCard(
                                'TRY',
                                totals['TRY'] ?? 0.0,
                                Colors.red,
                                Icons.currency_lira,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: _buildCurrencyCard(
                                'SYP',
                                totals['SYP'] ?? 0.0,
                                Colors.blue,
                                Icons.currency_exchange,
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 24),

              // Categories section with improved layout
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.grey[200]!),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.grey.withOpacity(0.1),
                      spreadRadius: 1,
                      blurRadius: 3,
                      offset: const Offset(0, 1),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.category, color: Colors.blue[700], size: 24),
                        const SizedBox(width: 8),
                        Text(
                          'فئات المصروفات',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: Colors.grey[800],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    BlocBuilder<DispenseBloc, DispenseState>(
                      builder: (context, state) {
                        if (state.loading) {
                          return Center(child: CircularProgressIndicator());
                        }

                        if (state.categories.isEmpty) {
                          return Container(
                            height: 100,
                            child: Center(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    Icons.category_outlined,
                                    size: 48,
                                    color: Colors.grey[400],
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    'لا توجد فئات',
                                    style: TextStyle(color: Colors.grey[600]),
                                  ),
                                ],
                              ),
                            ),
                          );
                        }

                        return Column(
                          children:
                              state.categories.map((category) {
                                return Card(
                                  margin: const EdgeInsets.only(bottom: 8),
                                  elevation: 1,
                                  child: ListTile(
                                    leading: CircleAvatar(
                                      backgroundColor: category.getColor(),
                                      child: Icon(
                                        category.getIconData(),
                                        color: Colors.white,
                                        size: 20,
                                      ),
                                    ),
                                    title: Text(
                                      category.name,
                                      style: TextStyle(
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    subtitle:
                                        category.description?.isNotEmpty == true
                                            ? Text(category.description!)
                                            : null,
                                    trailing: IconButton(
                                      icon: Icon(
                                        Icons.delete_outline,
                                        color: Colors.red[400],
                                      ),
                                      onPressed: () {
                                        showDialog(
                                          context: context,
                                          builder:
                                              (context) => AlertDialog(
                                                title: Text('تأكيد الحذف'),
                                                content: Text(
                                                  'هل أنت متأكد من حذف هذه الفئة؟',
                                                ),
                                                actions: [
                                                  TextButton(
                                                    onPressed:
                                                        () => Navigator.pop(
                                                          context,
                                                        ),
                                                    child: Text('إلغاء'),
                                                  ),
                                                  ElevatedButton(
                                                    onPressed: () {
                                                      context
                                                          .read<DispenseBloc>()
                                                          .add(
                                                            DeleteDispenseCategory(
                                                              category.id!,
                                                            ),
                                                          );
                                                      Navigator.pop(context);
                                                    },
                                                    child: Text('حذف'),
                                                    style:
                                                        ElevatedButton.styleFrom(
                                                          backgroundColor:
                                                              Colors.red,
                                                        ),
                                                  ),
                                                ],
                                              ),
                                        );
                                      },
                                    ),
                                  ),
                                );
                              }).toList(),
                        );
                      },
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        floatingActionButton: FloatingActionButton(
          onPressed: _showAddDispenseDialog,
          child: Icon(Icons.add),
          tooltip: 'إضافة مصروف',
          backgroundColor: Colors.blue[700],
        ),
      ),
    );
  }



  Widget _buildCurrencyCard(String currency, double amount, Color color, IconData icon) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.3), width: 1),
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
            child: Icon(
              icon,
              color: color,
              size: 24,
            ),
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
}
