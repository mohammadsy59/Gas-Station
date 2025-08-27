import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:ls/bloc/debts_bloc.dart';
import 'package:ls/models/customer.dart';
import 'package:ls/models/customer_debt.dart';
import 'package:ls/screens/customer_detail_screen.dart';

class CustomersScreen extends StatelessWidget {
  const CustomersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final searchController = TextEditingController();
    final ValueNotifier<String> searchQuery = ValueNotifier('');
    return Scaffold(
      appBar: AppBar(
        title: const Text('العملاء'),
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            onPressed: () => _showAddCustomerDialog(context),
          ),
        ],
      ),
      body: Column(
        children: [
          // Sticky search bar
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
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
            child: ValueListenableBuilder<String>(
              valueListenable: searchQuery,
              builder:
                  (context, value, _) => TextField(
                    controller: searchController,
                    decoration: InputDecoration(
                      hintText: 'بحث عن عميل...',
                      prefixIcon: Icon(Icons.search),
                      suffixIcon:
                          value.isNotEmpty
                              ? IconButton(
                                icon: Icon(Icons.clear),
                                onPressed: () {
                                  searchController.clear();
                                  searchQuery.value = '';
                                },
                              )
                              : null,
                      border: InputBorder.none,
                      contentPadding: EdgeInsets.symmetric(vertical: 14),
                    ),
                    onChanged: (v) => searchQuery.value = v,
                  ),
            ),
          ),
          Expanded(
            child: BlocBuilder<DebtsBloc, DebtsState>(
              builder: (context, state) {
                if (state is DebtsLoading) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (state is DebtsError) {
                  return Center(child: Text(state.message));
                }

                if (state is DebtsLoaded) {
                  List<Customer> filteredCustomers = state.customers;
                  return ValueListenableBuilder<String>(
                    valueListenable: searchQuery,
                    builder: (context, value, _) {
                      if (value.isNotEmpty) {
                        filteredCustomers =
                            state.customers.where((c) {
                              final name = c.name.toLowerCase();
                              final phone = (c.phone ?? '').toLowerCase();
                              return name.contains(value.toLowerCase()) ||
                                  phone.contains(value.toLowerCase());
                            }).toList();
                      }
                      if (filteredCustomers.isEmpty) {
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
                                'لا يوجد عملاء',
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
                        itemCount: filteredCustomers.length,
                        padding: const EdgeInsets.only(bottom: 80),
                        itemBuilder: (context, index) {
                          final customer = filteredCustomers[index];
                          // Get debt totals directly from customer table
                          final totalUsd = customer.totalDebtUsd;
                          final totalTry = customer.totalDebtTry;
                          final totalSyp = customer.totalDebtSyp;
                          const double epsilon = 0.001;
                          final hasDebt =
                              totalUsd > epsilon ||
                              totalTry > epsilon ||
                              totalSyp > epsilon;
                          return Card(
                            margin: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 7,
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
                                        (context) => CustomerDetailScreen(
                                          customer: customer,
                                        ),
                                  ),
                                ).then((_) {
                                  // Reload data when returning from detail screen
                                  try {
                                    context.read<DebtsBloc>().add(
                                      LoadDebtsEvent(),
                                    );
                                  } catch (e) {
                                    // DebtsBloc might not be available, ignore
                                  }
                                });
                              },
                              child: Padding(
                                padding: const EdgeInsets.all(14.0),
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
                                        customer.name.isNotEmpty
                                            ? customer.name[0]
                                            : '?',
                                        style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 22,
                                          color:
                                              hasDebt
                                                  ? Colors.red
                                                  : Colors.blue,
                                        ),
                                      ),
                                    ),
                                    SizedBox(width: 16),
                                    // Customer info
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            children: [
                                              Expanded(
                                                child: Text(
                                                  customer.name,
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
                                                        BorderRadius.circular(
                                                          8,
                                                        ),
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
                                              // Trailing menu for edit/delete only
                                              PopupMenuButton<String>(
                                                onSelected: (value) {
                                                  if (value == 'edit') {
                                                    _showEditCustomerDialog(
                                                      context,
                                                      customer,
                                                    );
                                                  } else if (value ==
                                                      'delete') {
                                                    _showDeleteCustomerDialog(
                                                      context,
                                                      customer,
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
                                                        value: 'delete',
                                                        child: Row(
                                                          children: [
                                                            Icon(
                                                              Icons.delete,
                                                              size: 18,
                                                            ),
                                                            SizedBox(width: 8),
                                                            Text('حذف'),
                                                          ],
                                                        ),
                                                      ),
                                                    ],
                                              ),
                                            ],
                                          ),
                                          SizedBox(height: 6),
                                          if (customer.phone != null &&
                                              customer.phone!.isNotEmpty)
                                            Row(
                                              children: [
                                                Icon(
                                                  Icons.phone,
                                                  size: 15,
                                                  color: Colors.grey,
                                                ),
                                                SizedBox(width: 4),
                                                Text(
                                                  customer.phone!,
                                                  style: TextStyle(
                                                    fontSize: 13,
                                                    color: Colors.grey[700],
                                                  ),
                                                ),
                                              ],
                                            ),
                                          if (customer.address != null &&
                                              customer.address!.isNotEmpty)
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
                                                    customer.address!,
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
                                              _buildDebtInfo('USD', totalUsd),
                                              _buildDebtInfo('TRY', totalTry),
                                              _buildDebtInfo('SYP', totalSyp),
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
                  );
                }

                return const Center(child: Text('لا يوجد عملاء'));
              },
            ),
          ),
        ],
      ),
    );
  }

  void _showAddCustomerDialog(BuildContext context) {
    final nameController = TextEditingController();
    final phoneController = TextEditingController();
    final addressController = TextEditingController();
    final notesController = TextEditingController();

    showDialog(
      context: context,
      builder:
          (context) => AlertDialog(
            title: Row(
              children: [
                Icon(Icons.person_add, color: Colors.blue),
                SizedBox(width: 8),
                Text('إضافة عميل جديد'),
              ],
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: nameController,
                    decoration: InputDecoration(
                      labelText: 'اسم العميل',
                      prefixIcon: Icon(Icons.person),
                      border: OutlineInputBorder(),
                      hintText: 'أدخل اسم العميل',
                    ),
                  ),
                  SizedBox(height: 12),
                  TextField(
                    controller: phoneController,
                    decoration: InputDecoration(
                      labelText: 'رقم الهاتف',
                      prefixIcon: Icon(Icons.phone),
                      border: OutlineInputBorder(),
                      hintText: 'أدخل رقم الهاتف',
                    ),
                    keyboardType: TextInputType.phone,
                  ),
                  SizedBox(height: 12),
                  TextField(
                    controller: addressController,
                    decoration: InputDecoration(
                      labelText: 'العنوان',
                      prefixIcon: Icon(Icons.location_on),
                      border: OutlineInputBorder(),
                      hintText: 'أدخل العنوان',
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
                    maxLines: 3,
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
                  backgroundColor: Colors.blue,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                onPressed: () {
                  if (nameController.text.isNotEmpty) {
                    context.read<DebtsBloc>().add(
                      AddCustomerEvent(
                        name: nameController.text,
                        phone: phoneController.text,
                        address: addressController.text,
                        notes: notesController.text,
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

  void _showEditCustomerDialog(BuildContext context, Customer customer) {
    final nameController = TextEditingController(text: customer.name);
    final phoneController = TextEditingController(text: customer.phone);
    final addressController = TextEditingController(text: customer.address);
    final notesController = TextEditingController(text: customer.notes);

    showDialog(
      context: context,
      builder:
          (context) => AlertDialog(
            title: Row(
              children: [
                Icon(Icons.edit, color: Colors.orange),
                SizedBox(width: 8),
                Text('تعديل بيانات العميل'),
              ],
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: nameController,
                    decoration: InputDecoration(
                      labelText: 'اسم العميل',
                      prefixIcon: Icon(Icons.person),
                      border: OutlineInputBorder(),
                      hintText: 'أدخل اسم العميل',
                    ),
                  ),
                  SizedBox(height: 12),
                  TextField(
                    controller: phoneController,
                    decoration: InputDecoration(
                      labelText: 'رقم الهاتف',
                      prefixIcon: Icon(Icons.phone),
                      border: OutlineInputBorder(),
                      hintText: 'أدخل رقم الهاتف',
                    ),
                    keyboardType: TextInputType.phone,
                  ),
                  SizedBox(height: 12),
                  TextField(
                    controller: addressController,
                    decoration: InputDecoration(
                      labelText: 'العنوان',
                      prefixIcon: Icon(Icons.location_on),
                      border: OutlineInputBorder(),
                      hintText: 'أدخل العنوان',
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
                    maxLines: 3,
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
                  backgroundColor: Colors.orange,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                onPressed: () {
                  if (nameController.text.isNotEmpty) {
                    context.read<DebtsBloc>().add(
                      UpdateCustomerEvent(
                        customer.copyWith(
                          name: nameController.text,
                          phone: phoneController.text,
                          address: addressController.text,
                          notes: notesController.text,
                        ),
                      ),
                    );
                    Navigator.pop(context);
                  }
                },
                child: Text('حفظ'),
              ),
            ],
          ),
    );
  }

  void _showDeleteCustomerDialog(BuildContext context, Customer customer) {
    showDialog(
      context: context,
      builder:
          (context) => AlertDialog(
            title: Row(
              children: [
                Icon(Icons.delete, color: Colors.red),
                SizedBox(width: 8),
                Text('حذف العميل'),
              ],
            ),
            content: Text('هل أنت متأكد من حذف العميل ${customer.name}؟'),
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
                  context.read<DebtsBloc>().add(
                    DeleteCustomerEvent(customer.id!),
                  );
                  Navigator.pop(context);
                },
                child: Text('حذف'),
              ),
            ],
          ),
    );
  }

  Widget _buildDebtInfo(String currency, double amount) {
    return Column(
      children: [
        Text(currency, style: const TextStyle(fontWeight: FontWeight.bold)),
        Text(
          amount.toStringAsFixed(2),
          style: TextStyle(color: amount > 0 ? Colors.red : Colors.green),
        ),
      ],
    );
  }
}
