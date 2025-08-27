import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:ls/bloc/pump/pump_bloc.dart';
import 'package:ls/bloc/pump/pump_event.dart';
import 'package:ls/bloc/pump/pump_state.dart';
import 'package:ls/bloc/tank/tank_bloc.dart';
import 'package:ls/bloc/tank/tank_event.dart';
import 'package:ls/bloc/tank/tank_state.dart';
import 'package:ls/db_helper.dart';
import 'package:ls/models/pump.dart';
import 'package:ls/utils/pump_counter_utils.dart';

class PumpsScreen extends StatefulWidget {
  const PumpsScreen({super.key});

  @override
  State<PumpsScreen> createState() => _PumpsScreenState();
}

class _PumpsScreenState extends State<PumpsScreen> {
  // Define theme colors
  final Color primaryColor = Colors.blue.shade800;
  final Color accentColor = Colors.amber.shade700;
  final Color backgroundColor = Colors.grey.shade100;
  final Color cardColor = Colors.white;
  final Color textColor = Colors.grey.shade800;

  @override
  void initState() {
    super.initState();
    context.read<PumpBloc>().add(LoadPumps());
    context.read<TankBloc>().add(LoadTanks());
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<PumpBloc, PumpState>(
      builder: (context, state) {
        if (state.loading) {
          return Scaffold(
            backgroundColor: backgroundColor,
            body: Center(child: CircularProgressIndicator(color: accentColor)),
          );
        }

        return Scaffold(
          backgroundColor: backgroundColor,
          appBar: AppBar(
            backgroundColor: primaryColor,
            elevation: 4,
            title: Text(
              'المضخات',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
          ),
          body:
              state.pumps.isEmpty
                  ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.local_gas_station,
                          size: 64,
                          color: Colors.grey.shade400,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'لا توجد مضخات',
                          style: TextStyle(
                            fontSize: 18,
                            color: Colors.grey.shade600,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'اضغط على زر الإضافة لإنشاء مضخة جديدة',
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.grey.shade500,
                          ),
                        ),
                      ],
                    ),
                  )
                  : ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: state.pumps.length,
                    itemBuilder: (context, index) {
                      final pump = state.pumps[index];
                      return Card(
                        margin: const EdgeInsets.only(bottom: 16),
                        elevation: 2,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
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
                                        'مضخة ${pump.id}',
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
                                        onPressed: () {
                                          _showEditDialog(context, pump);
                                        },
                                      ),
                                      IconButton(
                                        icon: Icon(
                                          Icons.speed,
                                          color: Colors.green.shade700,
                                        ),
                                        onPressed: () {
                                          _showCalibrationDialog(context, pump);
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
                                                (context) => AlertDialog(
                                                  title: Text('تأكيد الحذف'),
                                                  content: Text(
                                                    'هل أنت متأكد من حذف هذه المضخة؟',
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
                                                      style:
                                                          ElevatedButton.styleFrom(
                                                            backgroundColor:
                                                                Colors.red,
                                                          ),
                                                      onPressed: () {
                                                        context
                                                            .read<PumpBloc>()
                                                            .add(
                                                              DeletePump(
                                                                pump.id,
                                                              ),
                                                            );
                                                        Navigator.pop(context);
                                                      },
                                                      child: Text('حذف'),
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
                                    'العداد الميكانيكي',
                                    '${pump.mechanicalCounter.toStringAsFixed(2)} لتر',
                                    Icons.speed,
                                  ),
                                  _buildInfoItem(
                                    'العداد الرقمي',
                                    '${pump.digitalCounter.toStringAsFixed(2)} لتر',
                                    Icons.monitor,
                                  ),
                                ],
                              ),
                              const SizedBox(height: 16),
                              Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: Colors.grey.shade100,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Row(
                                  children: [
                                    Icon(
                                      Icons.oil_barrel,
                                      color: primaryColor,
                                      size: 20,
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      'الخزان المتصل: ',
                                      style: TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w500,
                                        color: textColor,
                                      ),
                                    ),
                                    Text(
                                      pump.connectedTank != null
                                          ? '${pump.connectedTank!.fuelType} (${pump.connectedTank!.currentQuantity.toStringAsFixed(2)} لتر)'
                                          : 'لا يوجد خزان متصل',
                                      style: TextStyle(
                                        fontSize: 14,
                                        fontWeight:
                                            pump.connectedTank != null
                                                ? FontWeight.bold
                                                : FontWeight.normal,
                                        color:
                                            pump.connectedTank != null
                                                ? primaryColor
                                                : Colors.grey.shade600,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () {
              _showAddDialog(context);
            },
            backgroundColor: accentColor,
            icon: Icon(Icons.add),
            label: Text('إضافة مضخة'),
          ),
        );
      },
    );
  }

  Widget _buildInfoItem(String label, String value, IconData icon) {
    return Column(
      children: [
        Icon(icon, color: primaryColor, size: 20),
        const SizedBox(height: 4),
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: Colors.grey.shade600,
          ),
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
  
  Future<void> _createCalibrationShift(int pumpId, double newDigitalCounter) async {
    try {
      // Get all pumps to create a complete shift record
      final pumps = await DBHelper.getPumps();
      
      // Create counter maps with updated values for the calibrated pump
      final Map<int, double> previousCounters = {};
      final Map<int, double> currentCounters = {};
      
      for (final pump in pumps) {
        if (pump.id == pumpId) {
          // For the calibrated pump, set both previous and current to the new value
          previousCounters[pump.id] = newDigitalCounter;
          currentCounters[pump.id] = newDigitalCounter;
        } else {
          // For other pumps, keep their current digital counter values
          previousCounters[pump.id] = pump.digitalCounter;
          currentCounters[pump.id] = pump.digitalCounter;
        }
      }
      
      // Create a calibration shift record
       final shiftData = {
         'workerName': 'نظام المعايرة - مضخة $pumpId',
         'date': DateTime.now().toIso8601String(),
         'previousCounters': previousCounters.toString(),
         'currentCounters': currentCounters.toString(),
         'totalSoldAmount': 0.0,
         'discount': 0.0,
         'finalAmount': 0.0,
         'currency': 'USD',
       };
      
      await DBHelper.insert('shifts', shiftData);
    } catch (e) {
      print('Error creating calibration shift: $e');
    }
  }

  void _showAddDialog(BuildContext context) {
    final mechanicalController = TextEditingController(text: '0.0');
    final digitalController = TextEditingController(text: '0.0');
    int? selectedTankId;

    showDialog(
      context: context,
      builder: (context) {
        return BlocBuilder<TankBloc, TankState>(
          builder: (context, tankState) {
            return AlertDialog(
              title: Text('إضافة مضخة جديدة'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: mechanicalController,
                      decoration: InputDecoration(
                        labelText: 'العداد الميكانيكي',
                        border: OutlineInputBorder(),
                      ),
                      keyboardType: TextInputType.number,
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: digitalController,
                      decoration: InputDecoration(
                        labelText: 'العداد الرقمي (0-9999)',
                        border: OutlineInputBorder(),
                        helperText: 'العداد الرقمي 4 أرقام فقط',
                      ),
                      keyboardType: TextInputType.number,
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                        LengthLimitingTextInputFormatter(4),
                        TextInputFormatter.withFunction((oldValue, newValue) {
                          if (newValue.text.isEmpty) return newValue;
                          final value = int.tryParse(newValue.text);
                          if (value != null && value <= 9999) {
                            return newValue;
                          }
                          return oldValue;
                        }),
                      ],
                    ),
                    const SizedBox(height: 16),
                    DropdownButtonFormField<int?>(
                      value: selectedTankId,
                      decoration: InputDecoration(
                        labelText: 'الخزان المتصل',
                        border: OutlineInputBorder(),
                      ),
                      items: [
                        DropdownMenuItem<int?>(
                          value: null,
                          child: Text('لا يوجد خزان متصل'),
                        ),
                        ...tankState.tanks.map((tank) {
                          return DropdownMenuItem<int?>(
                            value: tank.id,
                            child: Text(
                              '${tank.fuelType} (${tank.currentQuantity.toStringAsFixed(2)} لتر)',
                            ),
                          );
                        }).toList(),
                      ],
                      onChanged: (value) {
                        selectedTankId = value;
                      },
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
                    backgroundColor: primaryColor,
                  ),
                  onPressed: () {
                    final mechanicalValue =
                        double.tryParse(mechanicalController.text) ?? 0.0;
                    final digitalValue =
                        double.tryParse(digitalController.text) ?? 0.0;

                    // Validate digital counter value
                    if (!PumpCounterUtils.isValidDigitalCounter(digitalValue)) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('العداد الرقمي يجب أن يكون بين 0 و 9999'),
                          backgroundColor: Colors.red.shade700,
                        ),
                      );
                      return;
                    }

                    final newPump = Pump(
                      id: 0, // Will be auto-generated
                      connectedTankID: selectedTankId,
                      mechanicalCounter: mechanicalValue,
                      digitalCounter: digitalValue,
                    );

                    context.read<PumpBloc>().add(AddPump(newPump));
                    Navigator.pop(context);
                  },
                  child: Text('إضافة'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _showEditDialog(BuildContext context, Pump pump) {
    final mechanicalController = TextEditingController(
      text: pump.mechanicalCounter.toString(),
    );
    final digitalController = TextEditingController(
      text: pump.digitalCounter.toString(),
    );
    int? selectedTankId = pump.connectedTankID;

    showDialog(
      context: context,
      builder: (context) {
        return BlocBuilder<TankBloc, TankState>(
          builder: (context, tankState) {
            return AlertDialog(
              title: Text('تعديل المضخة'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: mechanicalController,
                      decoration: InputDecoration(
                        labelText: 'العداد الميكانيكي',
                        border: OutlineInputBorder(),
                      ),
                      keyboardType: TextInputType.number,
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: digitalController,
                      decoration: InputDecoration(
                        labelText: 'العداد الرقمي (0-9999)',
                        border: OutlineInputBorder(),
                        helperText: 'العداد الرقمي 4 أرقام فقط',
                      ),
                      keyboardType: TextInputType.number,
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                        LengthLimitingTextInputFormatter(4),
                        TextInputFormatter.withFunction((oldValue, newValue) {
                          if (newValue.text.isEmpty) return newValue;
                          final value = int.tryParse(newValue.text);
                          if (value != null && value <= 9999) {
                            return newValue;
                          }
                          return oldValue;
                        }),
                      ],
                    ),
                    const SizedBox(height: 16),
                    DropdownButtonFormField<int?>(
                      value: selectedTankId,
                      decoration: InputDecoration(
                        labelText: 'الخزان المتصل',
                        border: OutlineInputBorder(),
                      ),
                      items: [
                        DropdownMenuItem<int?>(
                          value: null,
                          child: Text('لا يوجد خزان متصل'),
                        ),
                        ...tankState.tanks.map((tank) {
                          return DropdownMenuItem<int?>(
                            value: tank.id,
                            child: Text(
                              '${tank.fuelType} (${tank.currentQuantity.toStringAsFixed(2)} لتر)',
                            ),
                          );
                        }).toList(),
                      ],
                      onChanged: (value) {
                        selectedTankId = value;
                      },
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
                    backgroundColor: primaryColor,
                  ),
                  onPressed: () {
                    final mechanicalValue =
                        double.tryParse(mechanicalController.text) ?? 0.0;
                    final digitalValue =
                        double.tryParse(digitalController.text) ?? 0.0;

                    // Validate digital counter value
                    if (!PumpCounterUtils.isValidDigitalCounter(digitalValue)) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('العداد الرقمي يجب أن يكون بين 0 و 9999'),
                          backgroundColor: Colors.red.shade700,
                        ),
                      );
                      return;
                    }

                    final updatedPump = pump.copyWith(
                      connectedTankID: selectedTankId,
                      mechanicalCounter: mechanicalValue,
                      digitalCounter: digitalValue,
                    );

                    // Create a calibration shift if digital counter changed
                    if (digitalValue != pump.digitalCounter) {
                      _createCalibrationShift(pump.id, digitalValue);
                    }

                    context.read<PumpBloc>().add(UpdatePump(updatedPump));
                    Navigator.pop(context);
                    
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('تم تحديث المضخة بنجاح'),
                        backgroundColor: Colors.green.shade700,
                      ),
                    );
                  },
                  child: Text('حفظ'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _showCalibrationDialog(BuildContext context, Pump pump) {
    final calibrationController = TextEditingController(text: '0.0');

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text('معايرة المضخة'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'أدخل كمية الوقود المراد إضافتها للعدادات',
                style: TextStyle(fontSize: 14),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: calibrationController,
                decoration: InputDecoration(
                  labelText: 'الكمية (لتر)',
                  border: OutlineInputBorder(),
                  suffixIcon: Icon(Icons.water_drop),
                ),
                keyboardType: TextInputType.number,
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Icon(
                    Icons.info_outline,
                    color: Colors.amber.shade700,
                    size: 16,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'سيتم زيادة كلا العدادين الميكانيكي والرقمي بنفس القيمة',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey.shade700,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  ),
                ],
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
                backgroundColor: Colors.green.shade700,
              ),
              onPressed: () {
                final calibrationAmount =
                    double.tryParse(calibrationController.text) ?? 0.0;

                if (calibrationAmount <= 0) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('يرجى إدخال قيمة موجبة للمعايرة'),
                      backgroundColor: Colors.red.shade700,
                    ),
                  );
                  return;
                }

                final newDigitalCounter = PumpCounterUtils.addToDigitalCounter(
                  pump.digitalCounter,
                  calibrationAmount,
                );
                
                final updatedPump = pump.copyWith(
                  mechanicalCounter: pump.mechanicalCounter + calibrationAmount,
                  digitalCounter: newDigitalCounter,
                );

                // Create a calibration shift to update baseline counters
                _createCalibrationShift(pump.id, newDigitalCounter);
                
                context.read<PumpBloc>().add(UpdatePump(updatedPump));
                Navigator.pop(context);
                
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      'تم معايرة المضخة بنجاح بمقدار ${calibrationAmount.toStringAsFixed(2)} لتر',
                    ),
                    backgroundColor: Colors.green.shade700,
                  ),
                );
              },
              child: Text('معايرة'),
            ),
          ],
        );
      },
    );
  }
}
