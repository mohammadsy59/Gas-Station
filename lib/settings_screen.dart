import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:ls/db_helper.dart';
import 'bloc/settings/settings_bloc.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  @override
  void initState() {
    super.initState();
    // Load settings when the screen is first opened
    context.read<SettingsBloc>().add(LoadSettings());
  }

  void _showExchangeRateDialog(BuildContext context, String currency) async {
    final bloc = context.read<SettingsBloc>();
    final currentRate = await DBHelper.getExchangeRate(currency);
    final controller = TextEditingController(
      text: currentRate?.toString() ?? '0.0',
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
                Icon(Icons.currency_exchange, color: Colors.blue),
                SizedBox(width: 8),
                Text('تعديل سعر صرف $currency'),
              ],
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: controller,
                  keyboardType: TextInputType.numberWithOptions(decimal: true),
                  decoration: InputDecoration(
                    labelText: 'السعر مقابل الدولار',
                    prefixIcon: Icon(Icons.attach_money),
                    border: OutlineInputBorder(),
                    hintText: 'أدخل سعر الصرف',
                  ),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('إلغاء'),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.blue,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                onPressed: () async {
                  final rate = double.tryParse(controller.text) ?? 0.0;
                  if (rate <= 0) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('يجب أن يكون سعر الصرف أكبر من صفر'),
                      ),
                    );
                    return;
                  }
                  await DBHelper.upsertExchangeRate(currency, rate);
                  bloc.add(LoadSettings());
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('تم حفظ سعر الصرف بنجاح')),
                  );
                },
                child: const Text('حفظ'),
              ),
            ],
          ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<SettingsBloc, SettingsState>(
      builder: (context, state) {
        if (state.loading) {
          return Scaffold(
            appBar: AppBar(title: const Text('الإعدادات')),
            body: const Center(child: CircularProgressIndicator()),
          );
        }

        return Scaffold(
          appBar: AppBar(title: const Text('الإعدادات'), centerTitle: true),
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header section
                Card(
                  elevation: 4,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Row(
                      children: [
                        CircleAvatar(
                          radius: 30,
                          backgroundColor: Colors.blue[100],
                          child: Icon(
                            Icons.settings,
                            size: 30,
                            color: Colors.blue,
                          ),
                        ),
                        SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'إعدادات التطبيق',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 18,
                                ),
                              ),
                              SizedBox(height: 4),
                              Text(
                                'تخصيص إعدادات النظام وأسعار الصرف',
                                style: TextStyle(
                                  color: Colors.grey[600],
                                  fontSize: 14,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                SizedBox(height: 24),

                // Exchange rates section
                Text(
                  'أسعار الصرف',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 18,
                    color: Colors.grey[800],
                  ),
                ),
                SizedBox(height: 12),

                // USD Card (Base currency)
                Card(
                  elevation: 2,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: Colors.green[100],
                      child: Icon(Icons.attach_money, color: Colors.green),
                    ),
                    title: Text(
                      'الدولار الأمريكي (USD)',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                    subtitle: Text(
                      '1.0 (العملة الأساسية)',
                      style: TextStyle(color: Colors.grey[600]),
                    ),
                    trailing: Container(
                      padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.green[50],
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        'أساسية',
                        style: TextStyle(color: Colors.green, fontSize: 12),
                      ),
                    ),
                  ),
                ),
                SizedBox(height: 8),

                // SYP Card
                Card(
                  elevation: 2,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () => _showExchangeRateDialog(context, 'SYP'),
                    child: ListTile(
                      leading: CircleAvatar(
                        backgroundColor: Colors.red[100],
                        child: Icon(Icons.currency_exchange, color: Colors.red),
                      ),
                      title: Text(
                        'الليرة السورية (SYP)',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                      subtitle: Text(
                        '${state.settings['SYP'] ?? '0.0'} لكل دولار',
                        style: TextStyle(color: Colors.grey[600]),
                      ),
                      trailing: Icon(Icons.edit, color: Colors.grey),
                    ),
                  ),
                ),
                SizedBox(height: 8),

                // TRY Card
                Card(
                  elevation: 2,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () => _showExchangeRateDialog(context, 'TRY'),
                    child: ListTile(
                      leading: CircleAvatar(
                        backgroundColor: Colors.orange[100],
                        child: Icon(
                          Icons.currency_exchange,
                          color: Colors.orange,
                        ),
                      ),
                      title: Text(
                        'الليرة التركية (TRY)',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                      subtitle: Text(
                        '${state.settings['TRY'] ?? '0.0'} لكل دولار',
                        style: TextStyle(color: Colors.grey[600]),
                      ),
                      trailing: Icon(Icons.edit, color: Colors.grey),
                    ),
                  ),
                ),
                SizedBox(height: 24),

                // Additional settings section (placeholder for future features)
                Text(
                  'إعدادات أخرى',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 18,
                    color: Colors.grey[800],
                  ),
                ),
                SizedBox(height: 12),

                Card(
                  elevation: 2,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: Colors.purple[100],
                      child: Icon(Icons.info, color: Colors.purple),
                    ),
                    title: Text(
                      'معلومات التطبيق',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                    subtitle: Text(
                      'إصدار 1.0.0',
                      style: TextStyle(color: Colors.grey[600]),
                    ),
                    trailing: Icon(Icons.chevron_right, color: Colors.grey),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
