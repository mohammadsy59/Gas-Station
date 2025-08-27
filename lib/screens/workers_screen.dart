import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:ls/bloc/worker/worker_bloc.dart';
import 'package:ls/bloc/worker/worker_event.dart';
import 'package:ls/bloc/worker/worker_state.dart';
import 'package:ls/models/worker.dart';
import 'package:ls/screens/worker_detail_screen.dart';

class WorkersScreen extends StatefulWidget {
  const WorkersScreen({super.key});

  @override
  State<WorkersScreen> createState() => _WorkersScreenState();
}

class _WorkersScreenState extends State<WorkersScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    context.read<WorkerBloc>().add(LoadWorkers());
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('إدارة العمال'),
        centerTitle: true,
        actions: [
          IconButton(
            icon: Icon(Icons.add),
            onPressed: () => _showAddWorkerDialog(context),
          ),
        ],
      ),
      body: Column(
        children: [
          // Search Bar
          Container(
            padding: EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  color: Colors.grey.withValues(alpha: 0.1),
                  spreadRadius: 1,
                  blurRadius: 3,
                  offset: Offset(0, 2),
                ),
              ],
            ),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'البحث عن عامل...',
                prefixIcon: Icon(Icons.search),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
                filled: true,
                fillColor: Colors.grey[100],
                contentPadding: EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
              ),
              onChanged: (value) {
                setState(() {
                  _searchQuery = value;
                });
              },
            ),
          ),
          // Workers List
          Expanded(
            child: BlocBuilder<WorkerBloc, WorkerState>(
              builder: (context, state) {
                if (state is WorkerLoading) {
                  return Center(child: CircularProgressIndicator());
                }

                if (state is WorkerError) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.error, size: 64, color: Colors.red),
                        SizedBox(height: 16),
                        Text(state.message),
                        SizedBox(height: 16),
                        ElevatedButton(
                          onPressed:
                              () =>
                                  context.read<WorkerBloc>().add(LoadWorkers()),
                          child: Text('إعادة المحاولة'),
                        ),
                      ],
                    ),
                  );
                }

                if (state is WorkerLoaded) {
                  final filteredWorkers =
                      state.workers.where((worker) {
                        return worker.name.toLowerCase().contains(
                              _searchQuery.toLowerCase(),
                            ) ||
                            (worker.phone?.toLowerCase().contains(
                                  _searchQuery.toLowerCase(),
                                ) ??
                                false);
                      }).toList();

                  if (filteredWorkers.isEmpty) {
                    return Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.people, size: 64, color: Colors.grey),
                          SizedBox(height: 16),
                          Text(
                            _searchQuery.isEmpty
                                ? 'لا يوجد عمال'
                                : 'لا توجد نتائج للبحث',
                            style: TextStyle(fontSize: 18, color: Colors.grey),
                          ),
                        ],
                      ),
                    );
                  }

                  return ListView.builder(
                    padding: EdgeInsets.all(16),
                    itemCount: filteredWorkers.length,
                    itemBuilder: (context, index) {
                      final worker = filteredWorkers[index];
                      final hasAdvance =
                          worker.totalAdvanceUsd > 0 ||
                          worker.totalAdvanceTry > 0 ||
                          worker.totalAdvanceSyp > 0;
                      final hasDiscount =
                          worker.totalDiscountUsd > 0 ||
                          worker.totalDiscountTry > 0 ||
                          worker.totalDiscountSyp > 0;

                      return Card(
                        margin: EdgeInsets.only(bottom: 12),
                        elevation: 2,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: InkWell(
                          onTap: () => _showWorkerDetailScreen(context, worker),
                          borderRadius: BorderRadius.circular(12),
                          child: Padding(
                            padding: EdgeInsets.all(16),
                            child: Row(
                              children: [
                                // Avatar
                                CircleAvatar(
                                  radius: 24,
                                  backgroundColor:
                                      (hasAdvance || hasDiscount)
                                          ? Colors.orange[100]
                                          : Colors.blue[100],
                                  child: Text(
                                    worker.name.isNotEmpty
                                        ? worker.name[0]
                                        : '?',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 20,
                                      color:
                                          (hasAdvance || hasDiscount)
                                              ? Colors.orange
                                              : Colors.blue,
                                    ),
                                  ),
                                ),
                                SizedBox(width: 16),
                                // Worker Info
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Expanded(
                                            child: Text(
                                              worker.name,
                                              style: TextStyle(
                                                fontWeight: FontWeight.bold,
                                                fontSize: 16,
                                              ),
                                            ),
                                          ),
                                          if (hasAdvance || hasDiscount)
                                            Container(
                                              padding: EdgeInsets.symmetric(
                                                horizontal: 8,
                                                vertical: 2,
                                              ),
                                              decoration: BoxDecoration(
                                                color: Colors.orange[50],
                                                borderRadius:
                                                    BorderRadius.circular(8),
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
                                          // Menu
                                          PopupMenuButton<String>(
                                            onSelected: (value) {
                                              switch (value) {
                                                case 'edit':
                                                  _showEditWorkerDialog(
                                                    context,
                                                    worker,
                                                  );
                                                  break;
                                                case 'salary':
                                                  _showPaySalaryDialog(
                                                    context,
                                                    worker,
                                                  );
                                                  break;
                                                case 'advance':
                                                  _showAddAdvanceDialog(
                                                    context,
                                                    worker,
                                                  );
                                                  break;
                                                case 'discount':
                                                  _showAddDiscountDialog(
                                                    context,
                                                    worker,
                                                  );
                                                  break;
                                                case 'delete':
                                                  _showDeleteWorkerDialog(
                                                    context,
                                                    worker,
                                                  );
                                                  break;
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
                                                    value: 'salary',
                                                    child: Row(
                                                      children: [
                                                        Icon(
                                                          Icons.payment,
                                                          size: 18,
                                                          color: Colors.green,
                                                        ),
                                                        SizedBox(width: 8),
                                                        Text('دفع راتب'),
                                                      ],
                                                    ),
                                                  ),
                                                  PopupMenuItem(
                                                    value: 'advance',
                                                    child: Row(
                                                      children: [
                                                        Icon(
                                                          Icons.add,
                                                          size: 18,
                                                          color: Colors.blue,
                                                        ),
                                                        SizedBox(width: 8),
                                                        Text('إضافة سلفة'),
                                                      ],
                                                    ),
                                                  ),
                                                  PopupMenuItem(
                                                    value: 'discount',
                                                    child: Row(
                                                      children: [
                                                        Icon(
                                                          Icons.remove,
                                                          size: 18,
                                                          color: Colors.red,
                                                        ),
                                                        SizedBox(width: 8),
                                                        Text('إضافة خصم'),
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
                                                        Text('حذف'),
                                                      ],
                                                    ),
                                                  ),
                                                ],
                                          ),
                                        ],
                                      ),
                                      if (worker.phone != null &&
                                          worker.phone!.isNotEmpty) ...[
                                        SizedBox(height: 4),
                                        Row(
                                          children: [
                                            Icon(
                                              Icons.phone,
                                              size: 14,
                                              color: Colors.grey,
                                            ),
                                            SizedBox(width: 4),
                                            Text(
                                              worker.phone!,
                                              style: TextStyle(
                                                fontSize: 12,
                                                color: Colors.grey,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                      SizedBox(height: 8),
                                      // Salary Info
                                      Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.spaceAround,
                                        children: [
                                          _buildSalaryInfo(
                                            'USD',
                                            worker.salaryUsd,
                                          ),
                                          _buildSalaryInfo(
                                            'TRY',
                                            worker.salaryTry,
                                          ),
                                          _buildSalaryInfo(
                                            'SYP',
                                            worker.salarySyp,
                                          ),
                                        ],
                                      ),
                                      if (hasAdvance || hasDiscount) ...[
                                        SizedBox(height: 8),
                                        Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.spaceAround,
                                          children: [
                                            if (hasAdvance)
                                              _buildTransactionInfo(
                                                'السلف',
                                                'advance',
                                                worker,
                                              ),
                                            if (hasDiscount)
                                              _buildTransactionInfo(
                                                'الخصم',
                                                'discount',
                                                worker,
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
                        ),
                      );
                    },
                  );
                }

                return Center(child: Text('لا يوجد بيانات'));
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSalaryInfo(String currency, double amount) {
    return Column(
      children: [
        Text(
          currency,
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: Colors.grey[600],
            fontSize: 12,
          ),
        ),
        Text(
          amount.toStringAsFixed(2),
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: Colors.blue[700],
          ),
        ),
      ],
    );
  }

  Widget _buildTransactionInfo(String label, String type, Worker worker) {
    double totalUsd = 0.0, totalTry = 0.0, totalSyp = 0.0;

    if (type == 'advance') {
      totalUsd = worker.totalAdvanceUsd;
      totalTry = worker.totalAdvanceTry;
      totalSyp = worker.totalAdvanceSyp;
    } else if (type == 'discount') {
      totalUsd = worker.totalDiscountUsd;
      totalTry = worker.totalDiscountTry;
      totalSyp = worker.totalDiscountSyp;
    }

    final hasAny = totalUsd > 0 || totalTry > 0 || totalSyp > 0;
    if (!hasAny) return SizedBox();

    return Container(
      padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: type == 'advance' ? Colors.blue[50] : Colors.red[50],
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: type == 'advance' ? Colors.blue[200]! : Colors.red[200]!,
        ),
      ),
      child: Column(
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 10,
              color: type == 'advance' ? Colors.blue[700] : Colors.red[700],
              fontWeight: FontWeight.bold,
            ),
          ),
          if (totalUsd > 0)
            Text(
              'USD: ${totalUsd.toStringAsFixed(2)}',
              style: TextStyle(fontSize: 10, color: Colors.grey[600]),
            ),
          if (totalTry > 0)
            Text(
              'TRY: ${totalTry.toStringAsFixed(2)}',
              style: TextStyle(fontSize: 10, color: Colors.grey[600]),
            ),
          if (totalSyp > 0)
            Text(
              'SYP: ${totalSyp.toStringAsFixed(2)}',
              style: TextStyle(fontSize: 10, color: Colors.grey[600]),
            ),
        ],
      ),
    );
  }

  void _showWorkerDetailScreen(BuildContext context, Worker worker) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => WorkerDetailScreen(worker: worker),
      ),
    );
  }

  // Dialog methods
  void _showAddWorkerDialog(BuildContext context) {
    final nameController = TextEditingController();
    final phoneController = TextEditingController();
    final addressController = TextEditingController();
    final notesController = TextEditingController();
    final salaryUsdController = TextEditingController();
    final salaryTryController = TextEditingController();
    final salarySypController = TextEditingController();

    showDialog(
      context: context,
      builder:
          (context) => AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            title: Row(
              children: [
                Icon(Icons.person_add, color: Colors.blue),
                SizedBox(width: 8),
                Text('إضافة عامل جديد'),
              ],
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: nameController,
                    decoration: InputDecoration(
                      labelText: 'الاسم',
                      prefixIcon: Icon(Icons.person),
                      border: OutlineInputBorder(),
                      hintText: 'أدخل اسم العامل',
                    ),
                  ),
                  SizedBox(height: 12),
                  TextField(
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
                    maxLines: 2,
                  ),
                  SizedBox(height: 16),
                  Text(
                    'الراتب',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                  SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: salaryUsdController,
                          decoration: InputDecoration(
                            labelText: 'USD',
                            prefixIcon: Icon(Icons.attach_money),
                            border: OutlineInputBorder(),
                          ),
                          keyboardType: TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                        ),
                      ),
                      SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          controller: salaryTryController,
                          decoration: InputDecoration(
                            labelText: 'TRY',
                            prefixIcon: Icon(Icons.currency_lira),
                            border: OutlineInputBorder(),
                          ),
                          keyboardType: TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                        ),
                      ),
                      SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          controller: salarySypController,
                          decoration: InputDecoration(
                            labelText: 'SYP',
                            prefixIcon: Icon(Icons.currency_pound),
                            border: OutlineInputBorder(),
                          ),
                          keyboardType: TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                        ),
                      ),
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
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.blue,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                onPressed: () {
                  if (nameController.text.isNotEmpty) {
                    final worker = Worker(
                      name: nameController.text,
                      phone:
                          phoneController.text.isNotEmpty
                              ? phoneController.text
                              : null,
                      address:
                          addressController.text.isNotEmpty
                              ? addressController.text
                              : null,
                      notes:
                          notesController.text.isNotEmpty
                              ? notesController.text
                              : null,
                      salaryUsd:
                          double.tryParse(salaryUsdController.text) ?? 0.0,
                      salaryTry:
                          double.tryParse(salaryTryController.text) ?? 0.0,
                      salarySyp:
                          double.tryParse(salarySypController.text) ?? 0.0,
                      createdAt: DateTime.now(),
                    );
                    context.read<WorkerBloc>().add(AddWorker(worker));
                    Navigator.pop(context);
                  }
                },
                child: Text('إضافة'),
              ),
            ],
          ),
    );
  }

  void _showEditWorkerDialog(BuildContext context, Worker worker) {
    final nameController = TextEditingController(text: worker.name);
    final phoneController = TextEditingController(text: worker.phone ?? '');
    final addressController = TextEditingController(text: worker.address ?? '');
    final notesController = TextEditingController(text: worker.notes ?? '');
    final salaryUsdController = TextEditingController(
      text: worker.salaryUsd.toString(),
    );
    final salaryTryController = TextEditingController(
      text: worker.salaryTry.toString(),
    );
    final salarySypController = TextEditingController(
      text: worker.salarySyp.toString(),
    );

    showDialog(
      context: context,
      builder:
          (context) => AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            title: Row(
              children: [
                Icon(Icons.edit, color: Colors.blue),
                SizedBox(width: 8),
                Text('تعديل العامل'),
              ],
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: nameController,
                    decoration: InputDecoration(
                      labelText: 'الاسم',
                      prefixIcon: Icon(Icons.person),
                      border: OutlineInputBorder(),
                      hintText: 'أدخل اسم العامل',
                    ),
                  ),
                  SizedBox(height: 12),
                  TextField(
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
                    maxLines: 2,
                  ),
                  SizedBox(height: 16),
                  Text(
                    'الراتب',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                  SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: salaryUsdController,
                          decoration: InputDecoration(
                            labelText: 'USD',
                            prefixIcon: Icon(Icons.attach_money),
                            border: OutlineInputBorder(),
                          ),
                          keyboardType: TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                        ),
                      ),
                      SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          controller: salaryTryController,
                          decoration: InputDecoration(
                            labelText: 'TRY',
                            prefixIcon: Icon(Icons.currency_lira),
                            border: OutlineInputBorder(),
                          ),
                          keyboardType: TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                        ),
                      ),
                      SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          controller: salarySypController,
                          decoration: InputDecoration(
                            labelText: 'SYP',
                            prefixIcon: Icon(Icons.currency_pound),
                            border: OutlineInputBorder(),
                          ),
                          keyboardType: TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                        ),
                      ),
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
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.blue,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                onPressed: () {
                  if (nameController.text.isNotEmpty) {
                    final data = {
                      'name': nameController.text,
                      'phone':
                          phoneController.text.isNotEmpty
                              ? phoneController.text
                              : null,
                      'address':
                          addressController.text.isNotEmpty
                              ? addressController.text
                              : null,
                      'notes':
                          notesController.text.isNotEmpty
                              ? notesController.text
                              : null,
                      'salary_usd':
                          double.tryParse(salaryUsdController.text) ?? 0.0,
                      'salary_try':
                          double.tryParse(salaryTryController.text) ?? 0.0,
                      'salary_syp':
                          double.tryParse(salarySypController.text) ?? 0.0,
                    };
                    context.read<WorkerBloc>().add(
                      UpdateWorker(worker.id!, data),
                    );
                    Navigator.pop(context);
                  }
                },
                child: Text('تحديث'),
              ),
            ],
          ),
    );
  }

  void _showPaySalaryDialog(BuildContext context, Worker worker) {
    final amountUsdController = TextEditingController();
    final amountTryController = TextEditingController();
    final amountSypController = TextEditingController();
    final notesController = TextEditingController();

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

                  Navigator.pop(context);
                },
                child: Text('دفع'),
              ),
            ],
          ),
    );
  }

  void _showAddAdvanceDialog(BuildContext context, Worker worker) {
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

  void _showAddDiscountDialog(BuildContext context, Worker worker) {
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

  void _showDeleteWorkerDialog(BuildContext context, Worker worker) {
    showDialog(
      context: context,
      builder:
          (context) => AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            title: Row(
              children: [
                Icon(Icons.delete, color: Colors.red),
                SizedBox(width: 8),
                Text('حذف العامل'),
              ],
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('هل أنت متأكد من حذف العامل:'),
                SizedBox(height: 8),
                Text(
                  worker.name,
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                ),
                SizedBox(height: 16),
                Text(
                  'سيتم حذف جميع البيانات المرتبطة بهذا العامل',
                  style: TextStyle(color: Colors.red),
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
                  context.read<WorkerBloc>().add(DeleteWorker(worker.id!));
                  Navigator.pop(context);
                },
                child: Text('حذف'),
              ),
            ],
          ),
    );
  }
}
