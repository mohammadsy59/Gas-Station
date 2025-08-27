import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:ls/bloc/shift/shift_bloc.dart';
import 'package:ls/bloc/shift/shift_event.dart';
import 'package:ls/bloc/shift/shift_state.dart';
import 'package:ls/utils/pump_counter_utils.dart';
import 'package:ls/screens/fuel_sales_screen.dart';
import 'dart:ui' as ui;

class ShiftScreen extends StatefulWidget {
  const ShiftScreen({Key? key}) : super(key: key);

  @override
  State<ShiftScreen> createState() => _ShiftScreenState();
}

class _ShiftScreenState extends State<ShiftScreen> {
  final _discountController = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  final Map<int, TextEditingController> _counterControllers = {};

  @override
  void initState() {
    super.initState();
    context.read<ShiftBloc>().add(LoadShiftData());
  }

  @override
  void dispose() {
    _discountController.dispose();
    _counterControllers.values.forEach((controller) => controller.dispose());
    super.dispose();
  }

  String _formatNumber(double number) {
    return number.toStringAsFixed(2);
  }

  double _getFuelPriceForCurrency(Map<String, dynamic> tank, String currency) {
    switch (currency) {
      case 'USD':
        return (tank['pricePerLitreUSD'] as num?)?.toDouble() ?? 0.0;
      case 'TRY':
        return (tank['pricePerLitreTRY'] as num?)?.toDouble() ?? 0.0;
      case 'SYP':
        return (tank['pricePerLitreSYP'] as num?)?.toDouble() ?? 0.0;
      default:
        return (tank['pricePerLitreUSD'] as num?)?.toDouble() ?? 0.0;
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<ShiftBloc, ShiftState>(
      listener: (context, state) {
        // Show validation errors as snackbars
        if (state.error != null && !state.loading) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(state.error!),
              backgroundColor: Colors.red[700],
              duration: Duration(seconds: 4),
              action: SnackBarAction(
                label: 'إغلاق',
                textColor: Colors.white,
                onPressed: () {
                  ScaffoldMessenger.of(context).hideCurrentSnackBar();
                },
              ),
            ),
          );
        }
      },
      child: Directionality(
        textDirection: ui.TextDirection.rtl,
        child: Scaffold(
          appBar: AppBar(
            title: Text('إدارة الورديات'),
            actions: [
              IconButton(
                icon: Icon(Icons.history),
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const FuelSalesScreen(),
                    ),
                  );
                },
                tooltip: 'سجل المبيعات',
              ),
              IconButton(
                icon: Icon(Icons.refresh),
                onPressed: () {
                  context.read<ShiftBloc>().add(LoadShiftData());
                },
                tooltip: 'تحديث',
              ),
            ],
          ),
          body: BlocListener<ShiftBloc, ShiftState>(
        listener: (context, state) {
          // Reset discount field after successful submission
          if (!state.loading && state.error == null && state.discount == 0.0) {
            _discountController.clear();
          }
        },
        child: BlocBuilder<ShiftBloc, ShiftState>(
          builder: (context, state) {
              if (state.loading) {
                return Center(child: CircularProgressIndicator());
              }

              if (state.error != null) {
                return Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.error_outline,
                        size: 64,
                        color: Colors.red[400],
                      ),
                      SizedBox(height: 16),
                      Text(
                        'خطأ',
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: Colors.red[700],
                        ),
                      ),
                      SizedBox(height: 8),
                      Padding(
                        padding: EdgeInsets.symmetric(horizontal: 32),
                        child: Text(
                          state.error!,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 16,
                            color: Colors.grey[700],
                          ),
                        ),
                      ),
                      SizedBox(height: 24),
                      ElevatedButton(
                        onPressed: () {
                          context.read<ShiftBloc>().add(LoadShiftData());
                        },
                        child: Text('إعادة المحاولة'),
                      ),
                    ],
                  ),
                );
              }

              return Form(
                key: _formKey,
                child: SingleChildScrollView(
                  padding: EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Worker selection
                      Card(
                        child: Padding(
                          padding: EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Icon(
                                    Icons.work,
                                    color: Colors.blue[700],
                                    size: 24,
                                  ),
                                  SizedBox(width: 8),
                                  Text(
                                    'معلومات الوردية',
                                    style: TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  Spacer(),
                                  if (state.selectedWorkerId != null &&
                                      state.isWorkerValid)
                                    Container(
                                      padding: EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 4,
                                      ),
                                      decoration: BoxDecoration(
                                        color: Colors.green[50],
                                        borderRadius: BorderRadius.circular(12),
                                        border: Border.all(
                                          color: Colors.green[200]!,
                                        ),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(
                                            Icons.check_circle,
                                            color: Colors.green[700],
                                            size: 16,
                                          ),
                                          SizedBox(width: 4),
                                          Text(
                                            'عامل محدد',
                                            style: TextStyle(
                                              color: Colors.green[700],
                                              fontSize: 12,
                                              fontWeight: FontWeight.w500,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                ],
                              ),
                              SizedBox(height: 16),
                              DropdownButtonFormField<int>(
                                decoration: InputDecoration(
                                  labelText: 'العامل المسؤول *',
                                  border: OutlineInputBorder(),
                                  errorText: state.workerValidationError,
                                  prefixIcon: Icon(Icons.person),
                                  helperText:
                                      'اختر العامل المسؤول عن هذه الوردية',
                                ),
                                value: state.selectedWorkerId,
                                items:
                                    state.workers.isEmpty
                                        ? [
                                          DropdownMenuItem<int>(
                                            value: null,
                                            child: Text(
                                              'لا يوجد عمال متاحين',
                                              style: TextStyle(
                                                color: Colors.grey,
                                              ),
                                            ),
                                          ),
                                        ]
                                        : state.workers.map((worker) {
                                          final isActive =
                                              worker['active'] ?? true;
                                          return DropdownMenuItem<int>(
                                            value: worker['id'] as int,
                                            child: Row(
                                              children: [
                                                Icon(
                                                  isActive
                                                      ? Icons.person
                                                      : Icons.person_off,
                                                  color:
                                                      isActive
                                                          ? Colors.green
                                                          : Colors.grey,
                                                  size: 16,
                                                ),
                                                SizedBox(width: 8),
                                                Text(
                                                  worker['name'] as String,
                                                  style: TextStyle(
                                                    color:
                                                        isActive
                                                            ? null
                                                            : Colors.grey,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          );
                                        }).toList(),
                                onChanged: (value) {
                                  if (value != null) {
                                    context.read<ShiftBloc>().add(
                                      SelectWorker(value),
                                    );
                                  }
                                },
                                validator: (value) {
                                  if (value == null) {
                                    return 'يرجى اختيار عامل';
                                  }
                                  if (!state.isWorkerValid) {
                                    return state.workerValidationError ??
                                        'العامل المحدد غير صالح';
                                  }
                                  return null;
                                },
                              ),
                            ],
                          ),
                        ),
                      ),
                      SizedBox(height: 16),

                      // Currency selection
                      Card(
                        child: Padding(
                          padding: EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'العملة',
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              SizedBox(height: 8),
                              DropdownButtonFormField<String>(
                                decoration: InputDecoration(
                                  border: OutlineInputBorder(),
                                ),
                                value: state.selectedCurrency,
                                items:
                                    ['USD', 'TRY', 'SYP'].map((currency) {
                                      return DropdownMenuItem<String>(
                                        value: currency,
                                        child: Text(currency),
                                      );
                                    }).toList(),
                                onChanged: (value) {
                                  if (value != null) {
                                    context.read<ShiftBloc>().add(
                                      UpdateCurrency(value),
                                    );
                                  }
                                },
                              ),
                            ],
                          ),
                        ),
                      ),
                      SizedBox(height: 16),

                      // Pumps section
                      ...state.tanks.map((tank) {
                        final connectedPumps =
                            state.pumps
                                .where(
                                  (pump) =>
                                      pump['connectedTankId'] == tank['id'],
                                )
                                .toList();

                        return Card(
                          margin: EdgeInsets.only(bottom: 16),
                          child: Padding(
                            padding: EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Text(
                                  tank['fuelType'] as String,
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                SizedBox(height: 8),
                                Table(
                                  border: TableBorder.all(),
                                  columnWidths: {
                                    0: FlexColumnWidth(1),
                                    1: FlexColumnWidth(2),
                                    2: FlexColumnWidth(2),
                                    3: FlexColumnWidth(2),
                                    4: FlexColumnWidth(2),
                                    5: FlexColumnWidth(2),
                                  },
                                  children: [
                                    TableRow(
                                      children: [
                                        TableCell(
                                          child: Padding(
                                            padding: EdgeInsets.all(8),
                                            child: Text('المضخة'),
                                          ),
                                        ),
                                        TableCell(
                                          child: Padding(
                                            padding: EdgeInsets.all(8),
                                            child: Text('القيمة السابقة'),
                                          ),
                                        ),
                                        TableCell(
                                          child: Padding(
                                            padding: EdgeInsets.all(8),
                                            child: Text('القيمة الحالية'),
                                          ),
                                        ),
                                        TableCell(
                                          child: Padding(
                                            padding: EdgeInsets.all(8),
                                            child: Text('الكمية المباعة'),
                                          ),
                                        ),
                                        TableCell(
                                          child: Padding(
                                            padding: EdgeInsets.all(8),
                                            child: Text('سعر اللتر'),
                                          ),
                                        ),
                                        TableCell(
                                          child: Padding(
                                            padding: EdgeInsets.all(8),
                                            child: Text('سعر الكمية المباعة'),
                                          ),
                                        ),
                                      ],
                                    ),
                                    ...connectedPumps.map((pump) {
                                      final pumpId = pump['id'] as int;
                                      final previousCounter =
                                          state.previousCounters[pumpId] ?? 0.0;
                                      final currentCounter =
                                          state.currentCounters[pumpId] ?? 0.0;
                                      final soldFuel =
                                          state.soldFuel[pumpId] ?? 0.0;
                                      final tankId =
                                          pump['connectedTankId'] as int;
                                      final tank = state.tanks.firstWhere(
                                        (t) => (t['id'] as int) == tankId,
                                        orElse: () => <String, dynamic>{},
                                      );
                                      final pricePerLitre =
                                          tank != null
                                              ? _getFuelPriceForCurrency(
                                                tank,
                                                state.selectedCurrency,
                                              )
                                              : 0.0;
                                      final totalPrice =
                                          soldFuel * pricePerLitre;

                                      // Initialize controller if not exists
                                      if (!_counterControllers.containsKey(
                                        pumpId,
                                      )) {
                                        _counterControllers[pumpId] =
                                            TextEditingController(
                                              text:
                                                  currentCounter > 0
                                                      ? _formatNumber(
                                                        currentCounter,
                                                      )
                                                      : '',
                                            );
                                      }

                                      return TableRow(
                                        children: [
                                          TableCell(
                                            child: Padding(
                                              padding: EdgeInsets.all(8),
                                              child: Text(pumpId.toString()),
                                            ),
                                          ),
                                          TableCell(
                                            child: Padding(
                                              padding: EdgeInsets.all(8),
                                              child: Row(
                                                children: [
                                                  Text(
                                                    _formatNumber(previousCounter),
                                                    style: TextStyle(
                                                      color: Colors.grey[700],
                                                      fontWeight: FontWeight.bold,
                                                    ),
                                                  ),
                                                  if (currentCounter < previousCounter)
                                                    Padding(
                                                      padding: EdgeInsets.only(left: 4),
                                                      child: Tooltip(
                                                        message: 'حدث انقلاب في العداد الرقمي (9999→0000)',
                                                        child: Icon(
                                                          Icons.refresh,
                                                          size: 16,
                                                          color: Colors.orange,
                                                        ),
                                                      ),
                                                    ),
                                                ],
                                              ),
                                            ),
                                          ),
                                          TableCell(
                                            child: Padding(
                                              padding: EdgeInsets.all(8),
                                              child: TextFormField(
                                                controller:
                                                    _counterControllers[pumpId],
                                                keyboardType:
                                                    TextInputType.numberWithOptions(
                                                      decimal: true,
                                                    ),
                                                inputFormatters: [
                                                  FilteringTextInputFormatter.allow(
                                                    RegExp(r'^\d*\.?\d{0,2}'),
                                                  ),
                                                  TextInputFormatter.withFunction((oldValue, newValue) {
                                                    if (newValue.text.isEmpty) return newValue;
                                                    final value = double.tryParse(newValue.text);
                                                    if (value != null && PumpCounterUtils.isValidDigitalCounter(value)) {
                                                      return newValue;
                                                    }
                                                    return oldValue;
                                                  }),
                                                ],
                                                decoration: InputDecoration(
                                                  border: OutlineInputBorder(),
                                                  contentPadding:
                                                      EdgeInsets.symmetric(
                                                        horizontal: 8,
                                                        vertical: 8,
                                                      ),
                                                ),
                                                onChanged: (value) {
                                                  final newValue =
                                                      double.tryParse(value) ??
                                                      0.0;
                                                  context.read<ShiftBloc>().add(
                                                    UpdatePumpCounter(
                                                      pumpId: pumpId,
                                                      newCounter: newValue,
                                                    ),
                                                  );
                                                },
                                              ),
                                            ),
                                          ),
                                          TableCell(
                                            child: Padding(
                                              padding: EdgeInsets.all(8),
                                              child: Text(
                                                _formatNumber(soldFuel),
                                                style: TextStyle(
                                                  color: Colors.green[700],
                                                  fontWeight: FontWeight.bold,
                                                ),
                                              ),
                                            ),
                                          ),
                                          TableCell(
                                            child: Padding(
                                              padding: EdgeInsets.all(8),
                                              child: Text(
                                                '${pricePerLitre.toStringAsFixed(2)} ${state.selectedCurrency}',
                                                style: TextStyle(
                                                  color: Colors.blue[700],
                                                ),
                                              ),
                                            ),
                                          ),
                                          TableCell(
                                            child: Padding(
                                              padding: EdgeInsets.all(8),
                                              child: Text(
                                                '${totalPrice.toStringAsFixed(2)} ${state.selectedCurrency}',
                                                style: TextStyle(
                                                  color: Colors.deepOrange[700],
                                                  fontWeight: FontWeight.bold,
                                                ),
                                              ),
                                            ),
                                          ),
                                        ],
                                      );
                                    }).toList(),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        );
                      }).toList(),

                      // Summary section
                      Card(
                        child: Padding(
                          padding: EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text(
                                'ملخص الوردية',
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              SizedBox(height: 16),
                              Row(
                                children: [
                                  Expanded(
                                    child: TextFormField(
                                      controller: _discountController,
                                      decoration: InputDecoration(
                                        labelText: 'الخصم',
                                        border: OutlineInputBorder(),
                                        prefixIcon: Icon(Icons.discount),
                                      ),
                                      keyboardType:
                                          TextInputType.numberWithOptions(
                                            decimal: true,
                                          ),
                                      inputFormatters: [
                                        FilteringTextInputFormatter.allow(
                                          RegExp(r'^\d*\.?\d{0,2}'),
                                        ),
                                      ],
                                      onChanged: (value) {
                                        final discount =
                                            double.tryParse(value) ?? 0.0;
                                        context.read<ShiftBloc>().add(
                                          UpdateDiscount(discount),
                                        );
                                      },
                                    ),
                                  ),
                                  SizedBox(width: 16),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'المبلغ الإجمالي',
                                          style: TextStyle(
                                            color: Colors.grey[600],
                                            fontSize: 14,
                                          ),
                                        ),
                                        Text(
                                          '${_formatNumber(state.totalSoldAmount)} ${state.selectedCurrency}',
                                          style: TextStyle(
                                            fontSize: 20,
                                            fontWeight: FontWeight.bold,
                                            color: Colors.blue[700],
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              SizedBox(height: 16),
                              Row(
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'المبلغ النهائي',
                                          style: TextStyle(
                                            color: Colors.grey[600],
                                            fontSize: 14,
                                          ),
                                        ),
                                        Text(
                                          '${_formatNumber(state.finalAmount)} ${state.selectedCurrency}',
                                          style: TextStyle(
                                            fontSize: 24,
                                            fontWeight: FontWeight.bold,
                                            color: Colors.green[700],
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  SizedBox(width: 16),
                                  Expanded(
                                    child: ElevatedButton(
                                      onPressed:
                                          (state.selectedWorkerId != null &&
                                                  state.isWorkerValid &&
                                                  state.workers.isNotEmpty)
                                              ? () {
                                                if (_formKey.currentState
                                                        ?.validate() ??
                                                    false) {
                                                  final selectedWorker = state
                                                      .workers
                                                      .firstWhere(
                                                        (worker) =>
                                                            worker['id'] ==
                                                            state
                                                                .selectedWorkerId,
                                                        orElse:
                                                            () => {
                                                              'name': 'Unknown',
                                                            },
                                                      );
                                                  context.read<ShiftBloc>().add(
                                                    SubmitShift(
                                                      workerName:
                                                          selectedWorker['name']
                                                              as String,
                                                      currency:
                                                          state
                                                              .selectedCurrency,
                                                      discount:
                                                          double.tryParse(
                                                            _discountController
                                                                .text,
                                                          ) ??
                                                          0.0,
                                                    ),
                                                  );
                                                }
                                              }
                                              : null,
                                      style: ElevatedButton.styleFrom(
                                        padding: EdgeInsets.symmetric(
                                          vertical: 16,
                                        ),
                                        backgroundColor:
                                            (state.selectedWorkerId != null &&
                                                    state.isWorkerValid &&
                                                    state.workers.isNotEmpty)
                                                ? Colors.green[700]
                                                : Colors.grey[400],
                                      ),
                                      child: Text(
                                        'تسجيل الوردية',
                                        style: TextStyle(
                                          fontSize: 16,
                                          color:
                                              (state.selectedWorkerId != null &&
                                                      state.isWorkerValid &&
                                                      state.workers.isNotEmpty)
                                                  ? Colors.white
                                                  : Colors.grey[600],
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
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
        ),
      ),
        ),
    );
  }
}
