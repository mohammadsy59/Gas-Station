import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:ls/db_helper.dart';
import 'package:ls/models/tank.dart';
import 'package:ls/models/fuel_sale.dart';
import 'package:ls/models/invoice.dart';
import 'package:ls/models/customer.dart';
import 'package:ls/models/customer_debt.dart';
import 'bloc/tank/tank_bloc.dart';
import 'bloc/tank/tank_event.dart';
import 'bloc/tank/tank_state.dart';
import 'bloc/cashbox/cashbox_bloc.dart';
import 'bloc/cashbox/cashbox_event.dart';
import 'bloc/debts_bloc.dart';

class TanksScreen extends StatefulWidget {
  const TanksScreen({super.key});

  @override
  State<TanksScreen> createState() => _TanksScreenState();
}

class _TanksScreenState extends State<TanksScreen> {
  String selectedCurrency = 'USD';
  Map<String, double> exchangeRates = {'USD': 1.0, 'SYP': 0.0, 'TRY': 0.0};

  // Add this map for currency symbols
  Map<String, String> currencySymbols = {'USD': '\$', 'SYP': 'ل.س', 'TRY': '₺'};

  // Define theme colors
  final Color primaryColor = Colors.blue.shade800;
  final Color accentColor = Colors.amber.shade700;
  final Color backgroundColor = Colors.grey.shade100;
  final Color cardColor = Colors.white;
  final Color textColor = Colors.grey.shade800;

  @override
  void initState() {
    super.initState();
    _loadExchangeRates();
  }

  Future<void> _loadExchangeRates() async {
    // Fetch rates from DBHelper
    double? syp = await DBHelper.getExchangeRate('SYP');
    double? tryRate = await DBHelper.getExchangeRate('TRY');
    setState(() {
      exchangeRates = {'USD': 1.0, 'SYP': syp ?? 0.0, 'TRY': tryRate ?? 0.0};
    });
  }

  double convertPrice(double priceInUsd, double priceSyp, double priceTry) {
    switch (selectedCurrency) {
      case 'USD':
        return priceInUsd;
      case 'SYP':
        return priceSyp;
      case 'TRY':
        return priceTry;
      default:
        return priceInUsd;
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => TankBloc()..add(LoadTanks()),
      child: BlocBuilder<TankBloc, TankState>(
        builder: (context, state) {
          if (state.loading) {
            return Scaffold(
              backgroundColor: backgroundColor,
              body: Center(
                child: CircularProgressIndicator(color: accentColor),
              ),
            );
          }

          final totalPrice = state.tanks.fold<double>(
            0,
            (sum, tank) =>
                sum +
                (tank.currentQuantity *
                    convertPrice(
                      tank.pricePerLitreUSD,
                      tank.pricePerLitreSYP,
                      tank.pricePerLitreTRY,
                    )),
          );

          return Scaffold(
            backgroundColor: backgroundColor,
            appBar: AppBar(
              backgroundColor: primaryColor,
              elevation: 4,
              title: Text(
                'إجمالي سعر الوقود',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              actions: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  margin: const EdgeInsets.only(right: 8),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      value: selectedCurrency,
                      dropdownColor: primaryColor,
                      icon: const Icon(
                        Icons.arrow_drop_down,
                        color: Colors.white,
                      ),
                      style: const TextStyle(color: Colors.white, fontSize: 16),
                      items: [
                        DropdownMenuItem(value: 'USD', child: Text('دولار')),
                        DropdownMenuItem(
                          value: 'SYP',
                          child: Text('ليرة سورية'),
                        ),
                        DropdownMenuItem(
                          value: 'TRY',
                          child: Text('ليرة تركية'),
                        ),
                      ],
                      onChanged: (value) {
                        setState(() {
                          selectedCurrency = value!;
                        });
                      },
                    ),
                  ),
                ),
              ],
            ),
            body: Column(
              children: [
                Container(
                  width: double.infinity,
                  margin: const EdgeInsets.all(16),
                  padding: const EdgeInsets.symmetric(
                    vertical: 16,
                    horizontal: 20,
                  ),
                  decoration: BoxDecoration(
                    color: accentColor,
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.1),
                        blurRadius: 8,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      Text(
                        'إجمالي سعر الوقود',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w500,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '${totalPrice.toStringAsFixed(2)} ${currencySymbols[selectedCurrency]}',
                        style: TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child:
                      state.tanks.isEmpty
                          ? Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.oil_barrel,
                                  size: 64,
                                  color: Colors.grey.shade400,
                                ),
                                const SizedBox(height: 16),
                                Text(
                                  'لا توجد خزانات',
                                  style: TextStyle(
                                    fontSize: 18,
                                    color: Colors.grey.shade600,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  'اضغط على زر الإضافة لإنشاء خزان جديد',
                                  style: TextStyle(
                                    fontSize: 14,
                                    color: Colors.grey.shade500,
                                  ),
                                ),
                              ],
                            ),
                          )
                          : ListView.builder(
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            itemCount: state.tanks.length,
                            itemBuilder: (context, index) {
                              final tank = state.tanks[index];
                              final percent =
                                  tank.maxQuantity == 0
                                      ? 0.0
                                      : tank.currentQuantity / tank.maxQuantity;

                              // Choose color based on fuel level
                              Color progressColor;
                              if (percent < 0.25) {
                                progressColor = Colors.red;
                              } else if (percent < 0.5) {
                                progressColor = Colors.orange;
                              } else {
                                progressColor = Colors.green;
                              }

                              return Card(
                                margin: const EdgeInsets.only(bottom: 16),
                                elevation: 2,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Padding(
                                  padding: const EdgeInsets.all(16),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.spaceBetween,
                                        children: [
                                          Row(
                                            children: [
                                              Icon(
                                                Icons.local_gas_station,
                                                color: primaryColor,
                                                size: 24,
                                              ),
                                              const SizedBox(width: 8),
                                              Text(
                                                tank.fuelType,
                                                style: TextStyle(
                                                  fontSize: 18,
                                                  fontWeight: FontWeight.bold,
                                                  color: textColor,
                                                ),
                                              ),
                                            ],
                                          ),
                                          Row(
                                            children: [
                                              IconButton(
                                                icon: Icon(
                                                  Icons.edit,
                                                  color: primaryColor,
                                                ),
                                                onPressed: () async {
                                                  final updatedTank = await showDialog<
                                                    Tank
                                                  >(
                                                    context: context,
                                                    builder: (context) {
                                                      final maxQuantityController =
                                                          TextEditingController(
                                                            text:
                                                                tank.maxQuantity
                                                                    .toString(),
                                                          );
                                                      final currentQuantityController =
                                                          TextEditingController(
                                                            text:
                                                                tank.currentQuantity
                                                                    .toString(),
                                                          );
                                                      final pricePerLitreUSDController =
                                                          TextEditingController(
                                                            text:
                                                                tank.pricePerLitreUSD
                                                                    .toString(),
                                                          );
                                                      final pricePerLitreSYPController =
                                                          TextEditingController(
                                                            text:
                                                                tank.pricePerLitreSYP
                                                                    .toString(),
                                                          );
                                                      final pricePerLitreTRYController =
                                                          TextEditingController(
                                                            text:
                                                                tank.pricePerLitreTRY
                                                                    .toString(),
                                                          );
                                                      final fuelTypeController =
                                                          TextEditingController(
                                                            text: tank.fuelType,
                                                          );

                                                      return AlertDialog(
                                                        title: Text(
                                                          'تعديل الخزان',
                                                        ),
                                                        content: SingleChildScrollView(
                                                          child: Column(
                                                            mainAxisSize:
                                                                MainAxisSize
                                                                    .min,
                                                            children: [
                                                              TextField(
                                                                controller:
                                                                    maxQuantityController,
                                                                keyboardType:
                                                                    TextInputType
                                                                        .number,
                                                                decoration:
                                                                    InputDecoration(
                                                                      labelText:
                                                                          'الكمية القصوى',
                                                                    ),
                                                              ),
                                                              TextField(
                                                                controller:
                                                                    currentQuantityController,
                                                                keyboardType:
                                                                    TextInputType
                                                                        .number,
                                                                decoration:
                                                                    InputDecoration(
                                                                      labelText:
                                                                          'الكمية الحالية',
                                                                    ),
                                                              ),
                                                              const SizedBox(
                                                                height: 16,
                                                              ),
                                                              Text(
                                                                'أسعار البيع لكل لتر',
                                                                style: TextStyle(
                                                                  fontWeight:
                                                                      FontWeight
                                                                          .bold,
                                                                  fontSize: 16,
                                                                  color:
                                                                      primaryColor,
                                                                ),
                                                              ),
                                                              const SizedBox(
                                                                height: 8,
                                                              ),
                                                              TextField(
                                                                controller:
                                                                    pricePerLitreUSDController,
                                                                keyboardType:
                                                                    TextInputType
                                                                        .number,
                                                                decoration: InputDecoration(
                                                                  labelText:
                                                                      'السعر بالدولار (USD)',
                                                                  prefixIcon: Icon(
                                                                    Icons
                                                                        .attach_money,
                                                                  ),
                                                                ),
                                                              ),
                                                              TextField(
                                                                controller:
                                                                    pricePerLitreSYPController,
                                                                keyboardType:
                                                                    TextInputType
                                                                        .number,
                                                                decoration: InputDecoration(
                                                                  labelText:
                                                                      'السعر بالليرة السورية (SYP)',
                                                                  prefixIcon: Icon(
                                                                    Icons
                                                                        .currency_exchange,
                                                                  ),
                                                                ),
                                                              ),
                                                              TextField(
                                                                controller:
                                                                    pricePerLitreTRYController,
                                                                keyboardType:
                                                                    TextInputType
                                                                        .number,
                                                                decoration: InputDecoration(
                                                                  labelText:
                                                                      'السعر بالليرة التركية (TRY)',
                                                                  prefixIcon: Icon(
                                                                    Icons
                                                                        .currency_lira,
                                                                  ),
                                                                ),
                                                              ),
                                                              TextField(
                                                                controller:
                                                                    fuelTypeController,
                                                                decoration:
                                                                    InputDecoration(
                                                                      labelText:
                                                                          'نوع الوقود',
                                                                    ),
                                                              ),
                                                            ],
                                                          ),
                                                        ),
                                                        actions: [
                                                          TextButton(
                                                            onPressed:
                                                                () =>
                                                                    Navigator.of(
                                                                      context,
                                                                    ).pop(),
                                                            child: Text(
                                                              'إلغاء',
                                                            ),
                                                          ),
                                                          ElevatedButton(
                                                            onPressed: () {
                                                              final updated = Tank(
                                                                id: tank.id,
                                                                maxQuantity:
                                                                    double.tryParse(
                                                                      maxQuantityController
                                                                          .text,
                                                                    ) ??
                                                                    tank.maxQuantity,
                                                                currentQuantity:
                                                                    double.tryParse(
                                                                      currentQuantityController
                                                                          .text,
                                                                    ) ??
                                                                    tank.currentQuantity,
                                                                pricePerLitreUSD:
                                                                    double.tryParse(
                                                                      pricePerLitreUSDController
                                                                          .text,
                                                                    ) ??
                                                                    tank.pricePerLitreUSD,
                                                                pricePerLitreSYP:
                                                                    double.tryParse(
                                                                      pricePerLitreSYPController
                                                                          .text,
                                                                    ) ??
                                                                    tank.pricePerLitreSYP,
                                                                pricePerLitreTRY:
                                                                    double.tryParse(
                                                                      pricePerLitreTRYController
                                                                          .text,
                                                                    ) ??
                                                                    tank.pricePerLitreTRY,
                                                                fuelType:
                                                                    fuelTypeController
                                                                        .text,
                                                              );
                                                              Navigator.of(
                                                                context,
                                                              ).pop(updated);
                                                            },
                                                            child: Text('حفظ'),
                                                          ),
                                                        ],
                                                      );
                                                    },
                                                  );
                                                  if (updatedTank != null) {
                                                    context
                                                        .read<TankBloc>()
                                                        .add(
                                                          UpdateTank(
                                                            updatedTank,
                                                          ),
                                                        );
                                                  }
                                                },
                                              ),
                                              IconButton(
                                                icon: Icon(
                                                  Icons.local_gas_station,
                                                  color: Colors.green.shade700,
                                                ),
                                                onPressed: () {
                                                  _showSellFuelDialog(context, tank);
                                                },
                                              ),
                                              IconButton(
                                                icon: Icon(
                                                  Icons.delete,
                                                  color: Colors.red.shade700,
                                                ),
                                                onPressed: () {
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
                                                            'هل أنت متأكد من حذف هذا الخزان؟',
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
                                                            ElevatedButton(
                                                              style: ElevatedButton.styleFrom(
                                                                backgroundColor:
                                                                    Colors.red,
                                                              ),
                                                              onPressed: () {
                                                                context
                                                                    .read<
                                                                      TankBloc
                                                                    >()
                                                                    .add(
                                                                      DeleteTank(
                                                                        tank.id!,
                                                                      ),
                                                                    );
                                                                Navigator.pop(
                                                                  context,
                                                                );
                                                              },
                                                              child: Text(
                                                                'حذف',
                                                              ),
                                                            ),
                                                          ],
                                                        ),
                                                  );
                                                },
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 16),
                                      Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.spaceBetween,
                                        children: [
                                          _buildInfoItem(
                                            'الكمية القصوى',
                                            '${tank.maxQuantity.toStringAsFixed(2)} لتر',
                                            Icons.arrow_upward,
                                          ),
                                          _buildInfoItem(
                                            'الكمية الحالية',
                                            '${tank.currentQuantity.toStringAsFixed(2)} لتر',
                                            Icons.water_drop,
                                          ),
                                          _buildInfoItem(
                                            'السعر لكل لتر',
                                            '${convertPrice(tank.pricePerLitreUSD, tank.pricePerLitreSYP, tank.pricePerLitreTRY).toStringAsFixed(2)} ${currencySymbols[selectedCurrency]}',
                                            Icons.shopping_cart,
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 16),
                                      Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            mainAxisAlignment:
                                                MainAxisAlignment.spaceBetween,
                                            children: [
                                              Text(
                                                'مستوى الخزان',
                                                style: TextStyle(
                                                  fontSize: 14,
                                                  fontWeight: FontWeight.w500,
                                                  color: textColor,
                                                ),
                                              ),
                                              Text(
                                                '${(percent * 100).toStringAsFixed(1)}%',
                                                style: TextStyle(
                                                  fontSize: 14,
                                                  fontWeight: FontWeight.bold,
                                                  color: progressColor,
                                                ),
                                              ),
                                            ],
                                          ),
                                          const SizedBox(height: 8),
                                          ClipRRect(
                                            borderRadius: BorderRadius.circular(
                                              8,
                                            ),
                                            child: LinearProgressIndicator(
                                              value: percent,
                                              backgroundColor:
                                                  Colors.grey.shade200,
                                              valueColor:
                                                  AlwaysStoppedAnimation<Color>(
                                                    progressColor,
                                                  ),
                                              minHeight: 10,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                ),
              ],
            ),
            floatingActionButton: FloatingActionButton.extended(
              onPressed: () async {
                final maxQuantityController = TextEditingController();
                final currentQuantityController = TextEditingController();
                final pricePerLitreUSDController = TextEditingController();
                final pricePerLitreSYPController = TextEditingController();
                final pricePerLitreTRYController = TextEditingController();
                final fuelTypeController = TextEditingController();
                
                await showDialog<void>(
                  context: context,
                  builder: (context) {
                    return AlertDialog(
                      title: Text('إضافة خزان جديد'),
                      content: SingleChildScrollView(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            TextField(
                              controller: maxQuantityController,
                              keyboardType: TextInputType.number,
                              decoration: InputDecoration(
                                labelText: 'الكمية القصوى',
                              ),
                            ),
                            TextField(
                              controller: currentQuantityController,
                              keyboardType: TextInputType.number,
                              decoration: InputDecoration(
                                labelText: 'الكمية الحالية',
                              ),
                            ),
                            const SizedBox(height: 16),
                            Text(
                              'أسعار البيع لكل لتر',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                                color: primaryColor,
                              ),
                            ),
                            const SizedBox(height: 8),
                            TextField(
                              controller: pricePerLitreUSDController,
                              keyboardType: TextInputType.number,
                              decoration: InputDecoration(
                                labelText: 'السعر بالدولار (USD)',
                                prefixIcon: Icon(Icons.attach_money),
                              ),
                            ),
                            TextField(
                              controller: pricePerLitreSYPController,
                              keyboardType: TextInputType.number,
                              decoration: InputDecoration(
                                labelText: 'السعر بالليرة السورية (SYP)',
                                prefixIcon: Icon(Icons.currency_exchange),
                              ),
                            ),
                            TextField(
                              controller: pricePerLitreTRYController,
                              keyboardType: TextInputType.number,
                              decoration: InputDecoration(
                                labelText: 'السعر بالليرة التركية (TRY)',
                                prefixIcon: Icon(Icons.currency_lira),
                              ),
                            ),
                            TextField(
                              controller: fuelTypeController,
                              decoration: InputDecoration(
                                labelText: 'نوع الوقود',
                              ),
                            ),
                          ],
                        ),
                      ),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.of(context).pop(),
                          child: Text('إلغاء'),
                        ),
                        ElevatedButton(
                          onPressed: () {
                            final tank = Tank(
                              maxQuantity:
                                  double.tryParse(maxQuantityController.text) ??
                                  0.0,
                              currentQuantity:
                                  double.tryParse(
                                    currentQuantityController.text,
                                  ) ??
                                  0.0,
                              pricePerLitreUSD:
                                  double.tryParse(
                                    pricePerLitreUSDController.text,
                                  ) ??
                                  0.0,
                              pricePerLitreSYP:
                                  double.tryParse(
                                    pricePerLitreSYPController.text,
                                  ) ??
                                  0.0,
                              pricePerLitreTRY:
                                  double.tryParse(
                                    pricePerLitreTRYController.text,
                                  ) ??
                                  0.0,
                              fuelType: fuelTypeController.text,
                            );

                            context.read<TankBloc>().add(AddTank(tank));
                            Navigator.of(context).pop();
                          },
                          child: Text('إضافة'),
                        ),
                      ],
                    );
                  },
                );
                // Remove this redundant code block
                // if (newTank != null) {
                //   context.read<TankBloc>().add(AddTank(newTank));
                // }
              },
              backgroundColor: accentColor,
              icon: Icon(Icons.add),
              label: Text('إضافة خزان'),
            ),
          );
        },
      ),
    );
  }

  Widget _buildInfoItem(String label, String value, IconData icon) {
    return Column(
      children: [
        Icon(icon, color: primaryColor, size: 20),
        const SizedBox(height: 4),
        Text(
          label,
          style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: textColor,
          ),
        ),
      ],
    );
  }

  void _showSellFuelDialog(BuildContext context, Tank tank) {
    showDialog(
      context: context,
      builder: (context) {
        return _SellFuelDialog(tank: tank);
      },
    );
  }
}

class _SellFuelDialog extends StatefulWidget {
  final Tank tank;
  
  const _SellFuelDialog({required this.tank});
  
  @override
  State<_SellFuelDialog> createState() => _SellFuelDialogState();
}

class _SellFuelDialogState extends State<_SellFuelDialog> {
  final customerNameController = TextEditingController();
  final amountController = TextEditingController();
  final pricePerLiterController = TextEditingController();
  final notesController = TextEditingController();
  
  String selectedCurrency = 'USD';
  bool isLoading = false;
  bool isNewCustomer = true;
  Customer? selectedCustomer;
  bool isCashPayment = true; // true for cash, false for debt
  List<Customer> customers = [];
  
  @override
  void initState() {
    super.initState();
    updatePriceForCurrency(selectedCurrency);
    // Load customers when dialog opens
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<DebtsBloc>().add(LoadDebtsEvent());
    });
  }
  
  void updatePriceForCurrency(String currency) {
    switch (currency) {
      case 'USD':
        pricePerLiterController.text = widget.tank.pricePerLitreUSD.toString();
        break;
      case 'SYP':
        pricePerLiterController.text = widget.tank.pricePerLitreSYP.toString();
        break;
      case 'TRY':
        pricePerLiterController.text = widget.tank.pricePerLitreTRY.toString();
        break;
    }
  }
  
  @override
  Widget build(BuildContext context) {
    return BlocListener<DebtsBloc, DebtsState>(
      listener: (context, state) {
        if (state is DebtsLoaded) {
          setState(() {
            customers = state.customers;
          });
        }
      },
      child: AlertDialog(
        title: Text('بيع وقود - ${widget.tank.fuelType}'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Customer Selection
              Row(
                children: [
                  Expanded(
                    child: RadioListTile<bool>(
                      title: Text('عميل جديد'),
                      value: true,
                      groupValue: isNewCustomer,
                      onChanged: (value) {
                        setState(() {
                          isNewCustomer = value!;
                          selectedCustomer = null;
                          customerNameController.clear();
                        });
                      },
                    ),
                  ),
                  Expanded(
                    child: RadioListTile<bool>(
                      title: Text('عميل موجود'),
                      value: false,
                      groupValue: isNewCustomer,
                      onChanged: (value) {
                        setState(() {
                          isNewCustomer = value!;
                          customerNameController.clear();
                        });
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              
              // Customer Input/Selection
              if (isNewCustomer)
                TextField(
                  controller: customerNameController,
                  decoration: InputDecoration(
                    labelText: 'اسم العميل الجديد',
                    border: OutlineInputBorder(),
                  ),
                )
              else
                  Autocomplete<Customer>(
                    optionsBuilder: (TextEditingValue textEditingValue) {
                      if (textEditingValue.text.isEmpty) {
                        return customers;
                      }
                      return customers.where((Customer customer) {
                        return customer.name.toLowerCase().contains(
                          textEditingValue.text.toLowerCase(),
                        );
                      });
                    },
                    displayStringForOption: (Customer customer) => customer.name,
                    onSelected: (Customer customer) {
                      setState(() {
                        selectedCustomer = customer;
                      });
                    },
                    fieldViewBuilder: (context, controller, focusNode, onEditingComplete) {
                      // Set initial value if customer is selected
                      if (selectedCustomer != null && controller.text.isEmpty) {
                        controller.text = selectedCustomer!.name;
                      }
                      return TextFormField(
                        controller: controller,
                        focusNode: focusNode,
                        onEditingComplete: onEditingComplete,
                        decoration: InputDecoration(
                          labelText: 'اختر العميل أو ابحث',
                          border: OutlineInputBorder(),
                          suffixIcon: Icon(Icons.search),
                        ),
                      );
                    },
                    optionsViewBuilder: (context, onSelected, options) {
                      return Align(
                        alignment: Alignment.topLeft,
                        child: Material(
                          elevation: 4.0,
                          child: ConstrainedBox(
                            constraints: BoxConstraints(
                              maxHeight: 200,
                              maxWidth: 300,
                            ),
                            child: ListView.builder(
                              padding: EdgeInsets.zero,
                              shrinkWrap: true,
                              itemCount: options.length,
                              itemBuilder: (context, index) {
                                final Customer customer = options.elementAt(index);
                                return ListTile(
                                  title: Text(customer.name),
                                  subtitle: customer.phone?.isNotEmpty == true 
                                      ? Text(customer.phone!) 
                                      : null,
                                  onTap: () {
                                    onSelected(customer);
                                  },
                                );
                              },
                            ),
                          ),
                        ),
                      );
                    },
                  ),
              
              const SizedBox(height: 16),
              
              // Amount Input
              TextField(
                controller: amountController,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: 'الكمية (لتر)',
                  border: OutlineInputBorder(),
                  suffixText: 'متوفر: ${widget.tank.currentQuantity.toStringAsFixed(2)} لتر',
                ),
                onChanged: (value) => setState(() {}),
              ),
              
              const SizedBox(height: 16),
              
              // Currency Selection
              DropdownButtonFormField<String>(
                value: selectedCurrency,
                decoration: InputDecoration(
                  labelText: 'العملة',
                  border: OutlineInputBorder(),
                ),
                items: [
                  DropdownMenuItem(value: 'USD', child: Text('دولار')),
                  DropdownMenuItem(value: 'SYP', child: Text('ليرة سورية')),
                  DropdownMenuItem(value: 'TRY', child: Text('ليرة تركية')),
                ],
                onChanged: (value) {
                  setState(() {
                    selectedCurrency = value!;
                    updatePriceForCurrency(selectedCurrency);
                  });
                },
              ),
              
              const SizedBox(height: 16),
              
              // Price per Liter
              TextField(
                controller: pricePerLiterController,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: 'سعر اللتر',
                  border: OutlineInputBorder(),
                ),
                onChanged: (value) => setState(() {}),
              ),
              
              const SizedBox(height: 16),
              
              // Payment Method
              Row(
                children: [
                  Expanded(
                    child: RadioListTile<bool>(
                      title: Text('نقدي'),
                      value: true,
                      groupValue: isCashPayment,
                      onChanged: (value) {
                        setState(() {
                          isCashPayment = value!;
                        });
                      },
                    ),
                  ),
                  Expanded(
                    child: RadioListTile<bool>(
                      title: Text('دين'),
                      value: false,
                      groupValue: isCashPayment,
                      onChanged: (value) {
                        setState(() {
                          isCashPayment = value!;
                        });
                      },
                    ),
                  ),
                ],
              ),
              
              const SizedBox(height: 16),
              
              // Notes
              TextField(
                controller: notesController,
                decoration: InputDecoration(
                  labelText: 'ملاحظات (اختياري)',
                  border: OutlineInputBorder(),
                ),
                maxLines: 2,
              ),
              
              const SizedBox(height: 16),
              
              // Total Price Display
              if (amountController.text.isNotEmpty && pricePerLiterController.text.isNotEmpty)
                Container(
                  padding: EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.green.shade50,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.green.shade200),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('المجموع الكلي:'),
                      Text(
                        '${((double.tryParse(amountController.text) ?? 0) * (double.tryParse(pricePerLiterController.text) ?? 0)).toStringAsFixed(2)} $selectedCurrency',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Colors.green.shade700,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: isLoading ? null : () => Navigator.pop(context),
            child: Text('إلغاء'),
          ),
          ElevatedButton(
            onPressed: isLoading ? null : () => _processSale(),
            child: isLoading 
                ? SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Text('بيع'),
          ),
        ],
      ),
    );
  }
  
  Future<void> _processSale() async {
    final amount = double.tryParse(amountController.text) ?? 0;
    final pricePerLiter = double.tryParse(pricePerLiterController.text) ?? 0;
    final customerName = isNewCustomer 
        ? customerNameController.text.trim() 
        : selectedCustomer?.name ?? '';
    
    // Validation
    if (amount <= 0) {
      _showError('يرجى إدخال كمية صحيحة');
      return;
    }
    
    if (amount > widget.tank.currentQuantity) {
      _showError('الكمية المطلوبة أكبر من المتوفر في الخزان');
      return;
    }
    
    if (pricePerLiter <= 0) {
      _showError('يرجى إدخال سعر صحيح');
      return;
    }
    
    if (customerName.isEmpty) {
      _showError('يرجى إدخال اسم العميل أو اختيار عميل موجود');
      return;
    }
    
    if (!isNewCustomer && selectedCustomer == null) {
      _showError('يرجى اختيار عميل من القائمة');
      return;
    }
    
    setState(() {
      isLoading = true;
    });
    
    try {
      final totalPrice = amount * pricePerLiter;
      final now = DateTime.now();
      
      // 1. Handle customer creation/selection
       Customer customer;
       if (isNewCustomer) {
         // Create new customer using DebtsBloc to ensure proper state management
         context.read<DebtsBloc>().add(
           AddCustomerEvent(
             name: customerName,
             phone: '',
             address: '',
             notes: 'تم إنشاؤه من بيع الوقود',
           ),
         );
         
         // Wait a moment for the customer to be created
         await Future.delayed(Duration(milliseconds: 500));
         
         // Get the newly created customer from the database
         final db = await DBHelper.database;
         final customerMaps = await db.query(
           'customers',
           where: 'name = ?',
           whereArgs: [customerName],
           orderBy: 'id DESC',
           limit: 1,
         );
         
         if (customerMaps.isNotEmpty) {
           customer = Customer.fromMap(customerMaps.first);
         } else {
           throw Exception('فشل في إنشاء العميل');
         }
       } else {
         customer = selectedCustomer!;
       }
      
      // 2. Create fuel sale record
      final fuelSale = FuelSale(
        tankId: widget.tank.id!,
        pumpId: null, // Direct sale, not from pump
        liters: amount,
        totalPrice: totalPrice,
        currency: selectedCurrency,
        shiftId: null,
        workerId: null,
        saleDate: now.toIso8601String(),
      );
      await DBHelper.addFuelSale(fuelSale);
      
      // 3. Update tank quantity
      final updatedTank = Tank(
        id: widget.tank.id,
        maxQuantity: widget.tank.maxQuantity,
        currentQuantity: widget.tank.currentQuantity - amount,
        pricePerLitreUSD: widget.tank.pricePerLitreUSD,
        pricePerLitreSYP: widget.tank.pricePerLitreSYP,
        pricePerLitreTRY: widget.tank.pricePerLitreTRY,
        fuelType: widget.tank.fuelType,
      );
      context.read<TankBloc>().add(UpdateTank(updatedTank));
      
      // 4. Handle payment
      if (isCashPayment) {
        // Cash payment: Add money to cashbox and create invoice
        final cashboxMaps = await DBHelper.queryAll('cashbox');
        if (cashboxMaps.isNotEmpty) {
          final cashbox = cashboxMaps.first;
          final updatedCashbox = Map<String, dynamic>.from(cashbox);
          
          switch (selectedCurrency) {
            case 'USD':
              updatedCashbox['usd'] = ((cashbox['usd'] as num?)?.toDouble() ?? 0.0) + totalPrice;
              break;
            case 'TRY':
              updatedCashbox['try'] = ((cashbox['try'] as num?)?.toDouble() ?? 0.0) + totalPrice;
              break;
            case 'SYP':
              updatedCashbox['syp'] = ((cashbox['syp'] as num?)?.toDouble() ?? 0.0) + totalPrice;
              break;
          }
          
          await DBHelper.update('cashbox', updatedCashbox);
          context.read<CashboxBloc>().add(LoadCashbox());
        }
        
        // Create invoice for cash payment
        final invoice = Invoice(
          type: 'deposit',
          category: 'sell_fuel',
          amount: totalPrice,
          currency: selectedCurrency,
          customerName: customerName,
          notes: notesController.text.isNotEmpty 
              ? notesController.text 
              : 'بيع وقود نقدي: ${widget.tank.fuelType} - $amount لتر',
          timestamp: now,
        );
        await DBHelper.addinvoice(invoice);
      } else {
        // Debt payment: Add debt to customer
        context.read<DebtsBloc>().add(
          AddCustomerDebtEvent(
            customerId: customer.id!,
            amount: totalPrice,
            currency: selectedCurrency,
            type: 'add',
            notes: notesController.text.isNotEmpty 
                ? notesController.text 
                : 'بيع وقود بالدين: ${widget.tank.fuelType} - $amount لتر',
          ),
        );
      }
      
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(isCashPayment 
              ? 'تم بيع الوقود نقداً بنجاح' 
              : 'تم بيع الوقود بالدين بنجاح'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      _showError('حدث خطأ: $e');
    } finally {
      setState(() {
        isLoading = false;
      });
    }
  }
  
  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
      ),
    );
  }
  
  @override
  void dispose() {
    customerNameController.dispose();
    amountController.dispose();
    pricePerLiterController.dispose();
    notesController.dispose();
    super.dispose();
  }
}
