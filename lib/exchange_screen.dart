import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:ls/bloc/cashbox/cashbox_bloc.dart';

import 'package:ls/bloc/cashbox/cashbox_event.dart';

import 'package:ls/bloc/cashbox/cashbox_state.dart';

import 'package:ls/db_helper.dart';

class ExchangeScreen extends StatefulWidget {
  const ExchangeScreen({super.key});

  @override
  State<ExchangeScreen> createState() => _ExchangeScreenState();
}

class _ExchangeScreenState extends State<ExchangeScreen> {
  final TextEditingController _amountController = TextEditingController(
    text: '1.0',
  );
  String _fromCurrency = 'USD';
  String _toCurrency = 'TRY';
  double _result = 0.0;
  bool _isCalculating = false;
  Map<String, double> _exchangeRates = {'USD': 1.0, 'SYP': 0.0, 'TRY': 0.0};

  // Add this map for currency symbols and names
  final Map<String, Map<String, String>> _currencyInfo = {
    'USD': {'symbol': '\$', 'name': 'دولار أمريكي', 'flag': '🇺🇸'},
    'SYP': {'symbol': 'ل.س', 'name': 'ليرة سورية', 'flag': '🇸🇾'},
    'TRY': {'symbol': '₺', 'name': 'ليرة تركية', 'flag': '🇹🇷'},
  };

  // Define theme colors
  final Color primaryColor = Colors.blue.shade800;
  final Color accentColor = Colors.amber.shade700;
  final Color backgroundColor = Colors.grey.shade100;
  final Color cardColor = Colors.white;
  final Color textColor = Colors.grey.shade800;
  Map<String, double> _cashboxData = {'USD': 0.0, 'SYP': 0.0, 'TRY': 0.0};

  @override
  void initState() {
    super.initState();
    _loadExchangeRates();
    _loadCashboxData();
  }

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  Future<void> _loadExchangeRates() async {
    setState(() {
      _isCalculating = true;
    });

    // Fetch rates from DBHelper
    double? syp = await DBHelper.getExchangeRate('SYP');
    double? tryRate = await DBHelper.getExchangeRate('TRY');

    setState(() {
      _exchangeRates = {'USD': 1.0, 'SYP': syp ?? 0.0, 'TRY': tryRate ?? 0.0};
      _isCalculating = false;
      _calculateExchange();
    });
  }

  void _calculateExchange() {
    if (_amountController.text.isEmpty) return;

    double amount = double.tryParse(_amountController.text) ?? 0.0;
    double fromRate = _exchangeRates[_fromCurrency] ?? 1.0;
    double toRate = _exchangeRates[_toCurrency] ?? 1.0;

    // Convert to USD first (as base currency), then to target currency
    double amountInUsd = _fromCurrency == 'USD' ? amount : amount / fromRate;
    double result = _toCurrency == 'USD' ? amountInUsd : amountInUsd * toRate;

    setState(() {
      _result = result;
    });
  }

  // Add this method to perform the actual exchange
  void _performExchange() {
    if (_amountController.text.isEmpty) return;

    double amount = double.tryParse(_amountController.text) ?? 0.0;
    if (amount <= 0) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('الرجاء إدخال مبلغ صحيح')));
      return;
    }

    // Dispatch exchange event to the bloc
    context.read<CashboxBloc>().add(
      ExchangeMoney(_fromCurrency, _toCurrency, amount),
    );

    // Show success message
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text('تم التحويل بنجاح')));
  }

  Future<void> _loadCashboxData() async {
    final cashbox = await DBHelper.getCashbox();
    setState(() {
      _cashboxData = {
        'USD': cashbox['usd'] ?? 0.0,
        'TRY': cashbox['try'] ?? 0.0,
        'SYP': cashbox['syp'] ?? 0.0,
      };
    });
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<CashboxBloc, CashboxState>(
      listener: (context, state) {
        // Only check for loading state and avoid checking for error
        if (state.loading) {
          // Show loading indicator if needed
        } else if (state.error != null) {
          // Show error message
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text('Error: ${state.error}')));
        } else {
          // Reload cashbox data after successful exchange
          _loadCashboxData();
          // Show success message after exchange is completed
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text('تم التحويل بنجاح')));
        }
      },
      child: Scaffold(
        backgroundColor: backgroundColor,
        appBar: AppBar(
          backgroundColor: primaryColor,
          elevation: 4,
          title: Text(
            'تحويل العملات',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
          actions: [
            IconButton(
              icon: Icon(Icons.refresh, color: Colors.white),
              onPressed: () {},
            ),
          ],
        ),
        body:
            _isCalculating
                ? Center(child: CircularProgressIndicator(color: accentColor))
                : SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Cashbox Balance Card (NEW)
                      Card(
                        elevation: 4,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'رصيد الصندوق',
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  color: primaryColor,
                                ),
                              ),
                              const SizedBox(height: 16),
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceEvenly,
                                children: [
                                  _buildCashboxBalanceCard(
                                    'USD',
                                    _cashboxData['USD'] ?? 0.0,
                                  ),
                                  _buildCashboxBalanceCard(
                                    'SYP',
                                    _cashboxData['SYP'] ?? 0.0,
                                  ),
                                  _buildCashboxBalanceCard(
                                    'TRY',
                                    _cashboxData['TRY'] ?? 0.0,
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),

                              Row(
                                children: [
                                  Icon(
                                    Icons.refresh,
                                    size: 16,
                                    color: accentColor,
                                  ),
                                  const SizedBox(width: 8),
                                  TextButton(
                                    onPressed: _loadCashboxData,
                                    child: Text(
                                      'تحديث البيانات',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: accentColor,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),

                      const SizedBox(height: 24),

                      // Exchange Rate Card
                      Card(
                        elevation: 4,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'أسعار الصرف الحالية',
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  color: primaryColor,
                                ),
                              ),
                              const SizedBox(height: 16),
                              _buildExchangeRateRow(
                                'SYP',
                                _exchangeRates['SYP'] ?? 0.0,
                              ),
                              const Divider(),
                              _buildExchangeRateRow(
                                'TRY',
                                _exchangeRates['TRY'] ?? 0.0,
                              ),
                              const SizedBox(height: 8),
                              Row(
                                children: [
                                  Icon(
                                    Icons.info_outline,
                                    size: 16,
                                    color: Colors.grey,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      'يمكنك تعديل أسعار الصرف من صفحة الإعدادات',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: Colors.grey.shade600,
                                        fontStyle: FontStyle.italic,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),

                      const SizedBox(height: 24),

                      // Currency Converter Card
                      Card(
                        elevation: 4,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'محول العملات',
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  color: primaryColor,
                                ),
                              ),
                              const SizedBox(height: 16),

                              // Amount Input
                              TextField(
                                controller: _amountController,
                                keyboardType: TextInputType.number,
                                decoration: InputDecoration(
                                  labelText: 'المبلغ',
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  prefixIcon: Icon(
                                    Icons.attach_money,
                                    color: primaryColor,
                                  ),
                                ),
                                onChanged: (_) => _calculateExchange(),
                              ),

                              const SizedBox(height: 16),

                              // Currency Selection
                              Row(
                                children: [
                                  Expanded(
                                    child: _buildCurrencyDropdown(
                                      label: 'من',
                                      value: _fromCurrency,
                                      onChanged: (value) {
                                        if (value != null) {
                                          setState(() {
                                            _fromCurrency = value;
                                            _calculateExchange();
                                          });
                                        }
                                      },
                                    ),
                                  ),

                                  Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 16,
                                    ),
                                    child: IconButton(
                                      icon: Icon(
                                        Icons.swap_horiz,
                                        color: accentColor,
                                        size: 28,
                                      ),
                                      onPressed: () {
                                        setState(() {
                                          final temp = _fromCurrency;
                                          _fromCurrency = _toCurrency;
                                          _toCurrency = temp;
                                          _calculateExchange();
                                        });
                                      },
                                    ),
                                  ),

                                  Expanded(
                                    child: _buildCurrencyDropdown(
                                      label: 'إلى',
                                      value: _toCurrency,
                                      onChanged: (value) {
                                        if (value != null) {
                                          setState(() {
                                            _toCurrency = value;
                                            _calculateExchange();
                                          });
                                        }
                                      },
                                    ),
                                  ),
                                ],
                              ),

                              const SizedBox(height: 24),

                              // Result
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                  color: accentColor.withOpacity(0.1),
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(
                                    color: accentColor,
                                    width: 1,
                                  ),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.center,
                                  children: [
                                    Text(
                                      'النتيجة',
                                      style: TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w500,
                                        color: textColor,
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      '${_amountController.text} ${_currencyInfo[_fromCurrency]?['symbol']} = ${_result.toStringAsFixed(2)} ${_currencyInfo[_toCurrency]?['symbol']}',
                                      style: TextStyle(
                                        fontSize: 20,
                                        fontWeight: FontWeight.bold,
                                        color: primaryColor,
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      '${double.tryParse(_amountController.text) ?? 0.0} ${_currencyInfo[_fromCurrency]?['name']} = ${_result.toStringAsFixed(2)} ${_currencyInfo[_toCurrency]?['name']}',
                                      style: TextStyle(
                                        fontSize: 14,
                                        color: textColor,
                                      ),
                                      textAlign: TextAlign.center,
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),

                      const SizedBox(height: 24),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: _performExchange,
                          child: Text("تحويل"),
                        ),
                      ),

                      // Quick Conversion Card
                      Card(
                        elevation: 4,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'تحويل سريع',
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  color: primaryColor,
                                ),
                              ),
                              const SizedBox(height: 16),

                              // Quick conversion buttons
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: [
                                  _buildQuickConversionButton(10),
                                  _buildQuickConversionButton(50),
                                  _buildQuickConversionButton(100),
                                  _buildQuickConversionButton(500),
                                  _buildQuickConversionButton(1000),
                                  _buildQuickConversionButton(5000),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
      ),
    );
  }

  Widget _buildExchangeRateRow(String currency, double rate) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Text(
                _currencyInfo[currency]?['flag'] ?? '',
                style: TextStyle(fontSize: 20),
              ),
              const SizedBox(width: 8),
              Text(
                '${_currencyInfo[currency]?['name']} (${currency})',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                  color: textColor,
                ),
              ),
            ],
          ),
          Text(
            '${rate.toStringAsFixed(2)} ${_currencyInfo[currency]?['symbol']} = 1 \$',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: primaryColor,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCurrencyDropdown({
    required String label,
    required String value,
    required void Function(String?)? onChanged,
  }) {
    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: Colors.grey.shade400),
        borderRadius: BorderRadius.circular(8),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
          ),
          DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: value,
              isExpanded: true,
              icon: const Icon(Icons.arrow_drop_down),
              items:
                  _exchangeRates.keys.map((String currency) {
                    return DropdownMenuItem<String>(
                      value: currency,
                      child: Row(
                        children: [
                          Text(
                            _currencyInfo[currency]?['flag'] ?? '',
                            style: TextStyle(fontSize: 16),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            currency,
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            '(${_currencyInfo[currency]?['symbol']})',
                            style: TextStyle(
                              fontSize: 14,
                              color: Colors.grey.shade600,
                            ),
                          ),

                          // Add Exchange Button
                        ],
                      ),
                    );
                  }).toList(),
              onChanged: onChanged,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickConversionButton(double amount) {
    return ElevatedButton(
      onPressed: () {
        setState(() {
          _amountController.text = amount.toString();
          _calculateExchange();
        });
      },
      style: ElevatedButton.styleFrom(
        backgroundColor: primaryColor,
        foregroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
      child: Text(
        '${amount.toInt()} ${_currencyInfo[_fromCurrency]?['symbol']}',
      ),
    );
  }

  Widget _buildCashboxBalanceCard(String currency, double amount) {
    return Container(
      width: 300,
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.2),
            spreadRadius: 1,
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
        border: Border.all(
          color: amount > 0 ? Colors.green.shade200 : Colors.red.shade200,
          width: 1.5,
        ),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: amount > 0 ? Colors.green.shade50 : Colors.red.shade50,
              shape: BoxShape.circle,
            ),
            child: Text(
              _currencyInfo[currency]?['flag'] ?? '',
              style: const TextStyle(fontSize: 24),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            currency,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: primaryColor,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '${amount.toStringAsFixed(2)}',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: amount > 0 ? Colors.green.shade700 : Colors.red.shade700,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            _currencyInfo[currency]?['symbol'] ?? '',
            style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
          ),
        ],
      ),
    );
  }
}
