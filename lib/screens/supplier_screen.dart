import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:ls/bloc/cashbox/cashbox_event.dart';
import 'package:ls/bloc/supplier/supplier_bloc.dart';
import 'package:ls/bloc/supplier/supplier_event.dart';
import 'package:ls/bloc/supplier/supplier_state.dart';
import 'package:ls/bloc/cashbox/cashbox_bloc.dart';
import 'package:ls/bloc/cashbox/cashbox_state.dart';
import 'package:ls/screens/supplier_detail_screen.dart';
import 'package:ls/screens/fuel_purchase_screen.dart';

class SupplierScreen extends StatefulWidget {
  const SupplierScreen({Key? key}) : super(key: key);

  @override
  State<SupplierScreen> createState() => _SupplierScreenState();
}

class _SupplierScreenState extends State<SupplierScreen> {
  final _searchController = TextEditingController();
  String _searchQuery = '';
  String _sortBy = 'name'; // New sorting state

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Add this method to the _SupplierScreenState class
    void _showSupplierOptions(
      BuildContext context,
      Map<String, dynamic> supplier,
    ) {
      showModalBottomSheet(
        context: context,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
        ),
        builder:
            (context) => Padding(
              padding: EdgeInsets.symmetric(vertical: 20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ListTile(
                    leading: Icon(Icons.edit),
                    title: Text('تعديل المورد'),
                    onTap: () {
                      Navigator.pop(context);
                      showDialog(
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
                  ListTile(
                    leading: Icon(Icons.add_circle_outline),
                    title: Text('إضافة دين'),
                    onTap: () {
                      Navigator.pop(context);
                      showDialog(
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
                  ListTile(
                    leading: Icon(Icons.payment),
                    title: Text('تسديد دين'),
                    onTap: () {
                      Navigator.pop(context);
                      showDialog(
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
                ],
              ),
            ),
      );
    }

    return MultiBlocProvider(
      providers: [
        BlocProvider<SupplierBloc>(
          create: (_) => SupplierBloc()..add(LoadSuppliers()),
        ),
        BlocProvider<CashboxBloc>(
          create: (_) => CashboxBloc()..add(LoadCashbox()),
        ),
      ],
      child: Scaffold(
        floatingActionButton: FloatingActionButton(
          onPressed: () {
            showDialog(
              context: context,
              builder:
                  (context) => _SupplierDialog(
                    onSave: (data) {
                      context.read<SupplierBloc>().add(AddSupplier(data));
                    },
                  ),
            );
          },
          child: Icon(Icons.add),
          tooltip: 'إضافة مورد جديد',
        ),
        appBar: AppBar(
          title: Text('الموردون'),
          actions: [
            IconButton(
              icon: Icon(Icons.add_shopping_cart),
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const FuelPurchaseScreen(),
                  ),
                );
              },
              tooltip: 'شراء وقود',
            ),
            PopupMenuButton<String>(
              icon: Icon(Icons.sort),
              onSelected: (value) {
                setState(() {
                  _sortBy = value;
                });
                // Trigger re-sort of suppliers
                context.read<SupplierBloc>().add(LoadSuppliers());
              },
              itemBuilder:
                  (context) => [
                    PopupMenuItem(
                      value: 'name',
                      child: Row(
                        children: [
                          Icon(
                            _sortBy == 'name' ? Icons.check : null,
                            size: 18,
                          ),
                          SizedBox(width: 8),
                          Text('ترتيب حسب الاسم'),
                        ],
                      ),
                    ),
                    PopupMenuItem(
                      value: 'debt_usd',
                      child: Row(
                        children: [
                          Icon(
                            _sortBy == 'debt_usd' ? Icons.check : null,
                            size: 18,
                          ),
                          SizedBox(width: 8),
                          Text('ترتيب حسب الدين بالدولار'),
                        ],
                      ),
                    ),
                    PopupMenuItem(
                      value: 'debt_try',
                      child: Row(
                        children: [
                          Icon(
                            _sortBy == 'debt_try' ? Icons.check : null,
                            size: 18,
                          ),
                          SizedBox(width: 8),
                          Text('ترتيب حسب الدين بالليرة التركية'),
                        ],
                      ),
                    ),
                    PopupMenuItem(
                      value: 'debt_syp',
                      child: Row(
                        children: [
                          Icon(
                            _sortBy == 'debt_syp' ? Icons.check : null,
                            size: 18,
                          ),
                          SizedBox(width: 8),
                          Text('ترتيب حسب الدين بالليرة السورية'),
                        ],
                      ),
                    ),
                  ],
            ),
          ],
        ),
        body: RefreshIndicator(
          onRefresh: () async {
            context.read<SupplierBloc>().add(LoadSuppliers());
            context.read<CashboxBloc>().add(LoadCashbox());
          },
          child: Column(
            children: [
              // Cashbox summary with improved styling
              BlocBuilder<CashboxBloc, CashboxState>(
                builder: (context, state) {
                  if (state.loading) {
                    return Padding(
                      padding: EdgeInsets.all(12),
                      child: Center(child: CircularProgressIndicator()),
                    );
                  }
                  return Card(
                    margin: EdgeInsets.all(12),
                    elevation: 4,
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
                                color: Colors.blue,
                              ),
                              SizedBox(width: 8),
                              Text(
                                'ملخص الصندوق',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                ),
                              ),
                            ],
                          ),
                          SizedBox(height: 12),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                            children: [
                              _buildCurrencyCard('USD', state.usd, Colors.blue),
                              _buildCurrencyCard(
                                'TRY',
                                state.tryAmount,
                                Colors.green,
                              ),
                              _buildCurrencyCard('SYP', state.syp, Colors.red),
                            ],
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),

              // Improved sticky search bar
              Container(
                margin: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black12,
                      blurRadius: 8,
                      offset: Offset(0, 2),
                    ),
                  ],
                ),
                child: TextField(
                  controller: _searchController,
                  decoration: InputDecoration(
                    hintText: 'بحث عن مورد...',
                    prefixIcon: Icon(Icons.search),
                    suffixIcon:
                        _searchQuery.isNotEmpty
                            ? IconButton(
                              icon: Icon(Icons.clear),
                              onPressed: () {
                                _searchController.clear();
                                setState(() {
                                  _searchQuery = '';
                                });
                              },
                            )
                            : null,
                    border: InputBorder.none,
                    contentPadding: EdgeInsets.symmetric(vertical: 14),
                  ),
                  onChanged: (value) {
                    setState(() {
                      _searchQuery = value;
                    });
                  },
                ),
              ),

              // Supplier list with improved cards
              Expanded(
                child: BlocBuilder<SupplierBloc, SupplierState>(
                  builder: (context, state) {
                    if (state.loading) {
                      return Center(child: CircularProgressIndicator());
                    }

                    var filteredSuppliers =
                        state.suppliers.where((supplier) {
                          final name =
                              (supplier['name'] ?? '').toString().toLowerCase();
                          final phone =
                              (supplier['phone'] ?? '')
                                  .toString()
                                  .toLowerCase();
                          final query = _searchQuery.toLowerCase();
                          return name.contains(query) || phone.contains(query);
                        }).toList();

                    // Sort suppliers based on selected sort option
                    filteredSuppliers.sort((a, b) {
                      switch (_sortBy) {
                        case 'name':
                          return (a['name'] ?? '').toString().compareTo(
                            (b['name'] ?? '').toString(),
                          );
                        case 'debt_usd':
                          final aDebt =
                              (a['total_debt_usd'] as num?)?.toDouble() ?? 0.0;
                          final bDebt =
                              (b['total_debt_usd'] as num?)?.toDouble() ?? 0.0;
                          return bDebt.compareTo(aDebt); // Descending order
                        case 'debt_try':
                          final aDebt =
                              (a['total_debt_try'] as num?)?.toDouble() ?? 0.0;
                          final bDebt =
                              (b['total_debt_try'] as num?)?.toDouble() ?? 0.0;
                          return bDebt.compareTo(aDebt); // Descending order
                        case 'debt_syp':
                          final aDebt =
                              (a['total_debt_syp'] as num?)?.toDouble() ?? 0.0;
                          final bDebt =
                              (b['total_debt_syp'] as num?)?.toDouble() ?? 0.0;
                          return bDebt.compareTo(aDebt); // Descending order
                        default:
                          return (a['name'] ?? '').toString().compareTo(
                            (b['name'] ?? '').toString(),
                          );
                      }
                    });

                    if (filteredSuppliers.isEmpty) {
                      return Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.search_off,
                              size: 48,
                              color: Colors.grey,
                            ),
                            SizedBox(height: 16),
                            Text(
                              _searchQuery.isEmpty
                                  ? 'لا يوجد موردون'
                                  : 'لا توجد نتائج للبحث',
                              style: TextStyle(
                                fontSize: 18,
                                color: Colors.grey[700],
                              ),
                            ),
                          ],
                        ),
                      );
                    }

                    return ListView.builder(
                      itemCount: filteredSuppliers.length,
                      padding: EdgeInsets.only(
                        bottom: 80,
                      ), // Add padding for FAB
                      itemBuilder: (context, index) {
                        final supplier = filteredSuppliers[index];
                        final hasDebt =
                            (supplier['total_debt_usd'] ?? 0) > 0 ||
                            (supplier['total_debt_try'] ?? 0) > 0 ||
                            (supplier['total_debt_syp'] ?? 0) > 0;
                        return Card(
                          margin: EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          elevation: 3,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(16),
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder:
                                      (context) => SupplierDetailScreen(
                                        supplier: supplier,
                                      ),
                                ),
                              ).then((_) {
                                // Reload data when returning from detail screen
                                context.read<SupplierBloc>().add(
                                  LoadSuppliers(),
                                );
                                context.read<CashboxBloc>().add(LoadCashbox());
                              });
                            },
                            child: Padding(
                              padding: EdgeInsets.all(14),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.center,
                                children: [
                                  // Avatar
                                  CircleAvatar(
                                    radius: 26,
                                    backgroundColor:
                                        hasDebt
                                            ? Colors.red[100]
                                            : Colors.blue[100],
                                    child: Text(
                                      (supplier['name'] ?? '').isNotEmpty
                                          ? supplier['name'][0]
                                          : '?',
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 22,
                                        color:
                                            hasDebt ? Colors.red : Colors.blue,
                                      ),
                                    ),
                                  ),
                                  SizedBox(width: 16),
                                  // Supplier info
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Expanded(
                                              child: Text(
                                                supplier['name'] ?? '',
                                                style: TextStyle(
                                                  fontWeight: FontWeight.bold,
                                                  fontSize: 17,
                                                ),
                                              ),
                                            ),
                                            if (hasDebt)
                                              Container(
                                                margin: EdgeInsets.only(
                                                  right: 6,
                                                ),
                                                padding: EdgeInsets.symmetric(
                                                  horizontal: 8,
                                                  vertical: 2,
                                                ),
                                                decoration: BoxDecoration(
                                                  color: Colors.red[50],
                                                  borderRadius:
                                                      BorderRadius.circular(8),
                                                ),
                                                child: Row(
                                                  children: [
                                                    Icon(
                                                      Icons.warning,
                                                      color: Colors.red,
                                                      size: 16,
                                                    ),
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
                                            // Trailing menu
                                            PopupMenuButton<String>(
                                              onSelected: (value) {
                                                if (value == 'edit') {
                                                  showDialog(
                                                    context: context,
                                                    builder:
                                                        (
                                                          context,
                                                        ) => _SupplierDialog(
                                                          initial: supplier,
                                                          onSave: (data) {
                                                            context
                                                                .read<
                                                                  SupplierBloc
                                                                >()
                                                                .add(
                                                                  UpdateSupplier(
                                                                    supplier['id'],
                                                                    data,
                                                                  ),
                                                                );
                                                          },
                                                        ),
                                                  );
                                                } else if (value ==
                                                    'add_debt') {
                                                  showDialog(
                                                    context: context,
                                                    builder:
                                                        (
                                                          context,
                                                        ) => _DebtDialog(
                                                          supplierId:
                                                              supplier['id'],
                                                          type: 'add',
                                                          onSave: (
                                                            amount,
                                                            currency,
                                                            notes,
                                                          ) {
                                                            context
                                                                .read<
                                                                  SupplierBloc
                                                                >()
                                                                .add(
                                                                  AddSupplierDebt(
                                                                    supplierId:
                                                                        supplier['id'],
                                                                    amount:
                                                                        amount,
                                                                    currency:
                                                                        currency,
                                                                    type: 'add',
                                                                    notes:
                                                                        notes,
                                                                  ),
                                                                );
                                                          },
                                                        ),
                                                  );
                                                } else if (value ==
                                                    'pay_debt') {
                                                  showDialog(
                                                    context: context,
                                                    builder:
                                                        (
                                                          context,
                                                        ) => _DebtDialog(
                                                          supplierId:
                                                              supplier['id'],
                                                          type: 'pay',
                                                          onSave: (
                                                            amount,
                                                            currency,
                                                            notes,
                                                          ) {
                                                            context
                                                                .read<
                                                                  SupplierBloc
                                                                >()
                                                                .add(
                                                                  AddSupplierDebt(
                                                                    supplierId:
                                                                        supplier['id'],
                                                                    amount:
                                                                        amount,
                                                                    currency:
                                                                        currency,
                                                                    type: 'pay',
                                                                    notes:
                                                                        notes,
                                                                  ),
                                                                );
                                                            // Reload cashbox after paying debt
                                                            context
                                                                .read<
                                                                  CashboxBloc
                                                                >()
                                                                .add(
                                                                  LoadCashbox(),
                                                                );
                                                          },
                                                        ),
                                                  );
                                                } else if (value == 'delete') {
                                                  showDialog(
                                                    context: context,
                                                    builder:
                                                        (
                                                          context,
                                                        ) => AlertDialog(
                                                          title: Text(
                                                            'تأكيد الحذف',
                                                          ),
                                                          content: Text(
                                                            'هل أنت متأكد من حذف هذا المورد؟ سيتم حذف جميع سجلات الديون المرتبطة به أيضاً.',
                                                          ),
                                                          actions: [
                                                            TextButton(
                                                              onPressed:
                                                                  () =>
                                                                      Navigator.pop(
                                                                        context,
                                                                      ),
                                                              child: Text(
                                                                'إلغاء',
                                                              ),
                                                            ),
                                                            TextButton(
                                                              onPressed: () {
                                                                Navigator.pop(
                                                                  context,
                                                                );
                                                                context
                                                                    .read<
                                                                      SupplierBloc
                                                                    >()
                                                                    .add(
                                                                      DeleteSupplier(
                                                                        supplier['id'],
                                                                      ),
                                                                    );
                                                                // Reload cashbox after deleting supplier
                                                                context
                                                                    .read<
                                                                      CashboxBloc
                                                                    >()
                                                                    .add(
                                                                      LoadCashbox(),
                                                                    );
                                                              },
                                                              child: Text(
                                                                'حذف',
                                                                style: TextStyle(
                                                                  color:
                                                                      Colors
                                                                          .red,
                                                                ),
                                                              ),
                                                            ),
                                                          ],
                                                        ),
                                                  );
                                                }
                                              },
                                              itemBuilder:
                                                  (context) => [
                                                    PopupMenuItem(
                                                      value: 'edit',
                                                      child: Row(
                                                        children: [
                                                          Icon(
                                                            Icons.edit,
                                                            size: 18,
                                                          ),
                                                          SizedBox(width: 8),
                                                          Text('تعديل'),
                                                        ],
                                                      ),
                                                    ),
                                                    PopupMenuItem(
                                                      value: 'add_debt',
                                                      child: Row(
                                                        children: [
                                                          Icon(
                                                            Icons
                                                                .add_circle_outline,
                                                            size: 18,
                                                          ),
                                                          SizedBox(width: 8),
                                                          Text('إضافة دين'),
                                                        ],
                                                      ),
                                                    ),
                                                    PopupMenuItem(
                                                      value: 'pay_debt',
                                                      child: Row(
                                                        children: [
                                                          Icon(
                                                            Icons.payment,
                                                            size: 18,
                                                          ),
                                                          SizedBox(width: 8),
                                                          Text('تسديد دين'),
                                                        ],
                                                      ),
                                                    ),
                                                    PopupMenuItem(
                                                      value: 'delete',
                                                      child: Row(
                                                        children: [
                                                          Icon(
                                                            Icons.delete,
                                                            size: 18,
                                                            color: Colors.red,
                                                          ),
                                                          SizedBox(width: 8),
                                                          Text(
                                                            'حذف',
                                                            style: TextStyle(
                                                              color: Colors.red,
                                                            ),
                                                          ),
                                                        ],
                                                      ),
                                                    ),
                                                  ],
                                            ),
                                          ],
                                        ),
                                        SizedBox(height: 6),
                                        if (supplier['phone'] != null &&
                                            supplier['phone']
                                                .toString()
                                                .isNotEmpty)
                                          Row(
                                            children: [
                                              Icon(
                                                Icons.phone,
                                                size: 15,
                                                color: Colors.grey,
                                              ),
                                              SizedBox(width: 4),
                                              Text(
                                                supplier['phone'] ?? '',
                                                style: TextStyle(
                                                  fontSize: 13,
                                                  color: Colors.grey[700],
                                                ),
                                              ),
                                            ],
                                          ),
                                        if (supplier['address'] != null &&
                                            supplier['address']
                                                .toString()
                                                .isNotEmpty)
                                          Row(
                                            children: [
                                              Icon(
                                                Icons.location_on,
                                                size: 15,
                                                color: Colors.grey,
                                              ),
                                              SizedBox(width: 4),
                                              Expanded(
                                                child: Text(
                                                  supplier['address'] ?? '',
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: TextStyle(
                                                    fontSize: 13,
                                                    color: Colors.grey[700],
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                        SizedBox(height: 8),
                                        Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.spaceAround,
                                          children: [
                                            _buildDebtIndicator(
                                              'USD',
                                              supplier['total_debt_usd'] ?? 0,
                                              Colors.blue,
                                            ),
                                            _buildDebtIndicator(
                                              'TRY',
                                              supplier['total_debt_try'] ?? 0,
                                              Colors.green,
                                            ),
                                            _buildDebtIndicator(
                                              'SYP',
                                              supplier['total_debt_syp'] ?? 0,
                                              Colors.red,
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCurrencyCard(String currency, double amount, Color color) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Column(
        children: [
          Text(
            currency,
            style: TextStyle(fontWeight: FontWeight.bold, color: color),
          ),
          SizedBox(height: 4),
          Text(
            amount.toStringAsFixed(2),
            style: TextStyle(color: color, fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }

  Widget _buildDebtIndicator(String currency, dynamic amount, Color color) {
    final value = (amount is num) ? amount.toDouble() : 0.0;
    return Column(
      children: [
        Text(currency, style: TextStyle(fontSize: 12, color: Colors.grey[600])),
        SizedBox(height: 2),
        Text(
          value.toStringAsFixed(2),
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: value > 0 ? color : Colors.grey[600],
          ),
        ),
      ],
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
      title: Text(widget.initial == null ? 'إضافة مورد' : 'تعديل مورد'),
      content: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: nameController,
                decoration: InputDecoration(labelText: 'الاسم'),
                validator: (v) => v == null || v.isEmpty ? 'مطلوب' : null,
              ),
              TextFormField(
                controller: phoneController,
                decoration: InputDecoration(labelText: 'الهاتف'),
              ),
              TextFormField(
                controller: addressController,
                decoration: InputDecoration(labelText: 'العنوان'),
              ),
              TextFormField(
                controller: notesController,
                decoration: InputDecoration(labelText: 'ملاحظات'),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text('إلغاء'),
        ),
        ElevatedButton(
          onPressed: () async {
            if (_formKey.currentState!.validate()) {
              widget.onSave({
                'name': nameController.text,
                'phone': phoneController.text,
                'address': addressController.text,
                'notes': notesController.text,
              });
              Navigator.pop(context);

              // Add a small delay to ensure the event is processed
              await Future.delayed(Duration(milliseconds: 300));

              // Force refresh the UI
              if (context.mounted) {
                context.read<SupplierBloc>().add(LoadSuppliers());
                context.read<CashboxBloc>().add(LoadCashbox());
              }
            }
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
      title: Text(widget.type == 'add' ? 'إضافة دين' : 'تسديد دين'),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextFormField(
              controller: _amountController,
              decoration: InputDecoration(labelText: 'المبلغ'),
              keyboardType: TextInputType.numberWithOptions(decimal: true),
              validator: (v) => v == null || v.isEmpty ? 'مطلوب' : null,
            ),
            DropdownButtonFormField<String>(
              value: _currency,
              items:
                  ['USD', 'TRY', 'SYP']
                      .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                      .toList(),
              onChanged: (v) => setState(() => _currency = v ?? 'USD'),
              decoration: InputDecoration(labelText: 'العملة'),
            ),
            TextFormField(
              controller: _notesController,
              decoration: InputDecoration(labelText: 'ملاحظات'),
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
            if (_formKey.currentState!.validate()) {
              widget.onSave(
                double.tryParse(_amountController.text) ?? 0.0,
                _currency,
                _notesController.text,
              );
              Navigator.pop(context);
            }
          },
          child: Text('حفظ'),
        ),
      ],
    );
  }
}

// Add this method to the _SupplierScreenState class
void _showSupplierOptions(BuildContext context, Map<String, dynamic> supplier) {
  showModalBottomSheet(
    context: context,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
    ),
    builder:
        (context) => Padding(
          padding: EdgeInsets.symmetric(vertical: 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: Icon(Icons.edit),
                title: Text('تعديل المورد'),
                onTap: () {
                  Navigator.pop(context);
                  showDialog(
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
              ListTile(
                leading: Icon(Icons.add_circle_outline),
                title: Text('إضافة دين'),
                onTap: () {
                  Navigator.pop(context);
                  showDialog(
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
              ListTile(
                leading: Icon(Icons.payment),
                title: Text('تسديد دين'),
                onTap: () {
                  Navigator.pop(context);
                  showDialog(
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
            ],
          ),
        ),
  );
}
