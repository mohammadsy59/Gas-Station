import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:ls/bloc/cashbox/cashbox_bloc.dart';
import 'package:ls/bloc/dispense/dispense_bloc.dart';
import 'package:ls/bloc/pump/pump_bloc.dart';
import 'package:ls/bloc/settings/settings_bloc.dart';
import 'package:ls/bloc/shift/shift_bloc.dart';
import 'package:ls/bloc/tank/tank_bloc.dart';
import 'package:ls/bloc/worker/worker_bloc.dart';
import 'package:ls/bloc/worker/worker_event.dart';
import 'package:ls/dispense_screen.dart';
import 'package:ls/exchange_screen.dart';
import 'package:ls/pumps_screen.dart';
import 'package:ls/screens/shift_screen.dart';
import 'package:ls/screens/workers_screen.dart';
import 'package:ls/tanks_screen.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'cashbox_screen.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'settings_screen.dart';
import 'package:ls/screens/supplier_screen.dart';
import 'package:ls/bloc/supplier/supplier_bloc.dart';
import 'package:ls/bloc/supplier/supplier_event.dart';
import 'package:ls/bloc/cashbox/cashbox_event.dart';
import 'package:ls/bloc/debts_bloc.dart';
import 'package:ls/db_helper.dart';
import 'screens/customers_screen.dart';
import 'package:ls/screens/reports_screen.dart';
import 'package:ls/bloc/reports/reports_bloc.dart';

void main() {
  if (Platform.isWindows || Platform.isLinux || Platform.isMacOS) {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  }
  WidgetsFlutterBinding.ensureInitialized();

  runApp(
    MultiBlocProvider(
      providers: [
        BlocProvider<SupplierBloc>(
          create: (_) => SupplierBloc()..add(LoadSuppliers()),
        ),
        BlocProvider<CashboxBloc>(
          create: (_) => CashboxBloc()..add(LoadCashbox()),
        ),
        BlocProvider<TankBloc>(create: (context) => TankBloc()),
        BlocProvider<SettingsBloc>(create: (context) => SettingsBloc()),
        BlocProvider<PumpBloc>(create: (context) => PumpBloc()),
        BlocProvider<DispenseBloc>(create: (context) => DispenseBloc()),
        BlocProvider<ShiftBloc>(create: (context) => ShiftBloc()),
        BlocProvider<DebtsBloc>(
          create: (_) => DebtsBloc(DBHelper.instance)..add(LoadDebtsEvent()),
        ),
        BlocProvider<WorkerBloc>(create: (context) => WorkerBloc()),
        BlocProvider<ReportsBloc>(create: (context) => ReportsBloc()),
      ],
      child: MaterialApp(
        debugShowCheckedModeBanner: false, //
        title: 'Gas Station Management',
        theme: ThemeData(primarySwatch: Colors.blue, fontFamily: 'Cairo'),
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: const [Locale('ar', ''), Locale('en', '')],
        locale: const Locale('ar', ''),
        home: const MainScreen(),
      ),
    ),
  );
}

class GasStationApp extends StatelessWidget {
  const GasStationApp({super.key});

  @override
  Widget build(BuildContext context) {
    // In the MultiBlocProvider section
    return MultiBlocProvider(
      providers: [
        BlocProvider<CashboxBloc>(create: (context) => CashboxBloc()),
        BlocProvider<TankBloc>(create: (context) => TankBloc()),
        BlocProvider<SettingsBloc>(create: (context) => SettingsBloc()),
        BlocProvider<PumpBloc>(create: (context) => PumpBloc()),
        BlocProvider<DispenseBloc>(create: (context) => DispenseBloc()),
        BlocProvider<ShiftBloc>(create: (context) => ShiftBloc()),
        BlocProvider<DebtsBloc>(
          create: (_) => DebtsBloc(DBHelper.instance)..add(LoadDebtsEvent()),
        ),
        BlocProvider<WorkerBloc>(create: (context) => WorkerBloc()),
        BlocProvider<ReportsBloc>(create: (context) => ReportsBloc()),
      ],
      child: MaterialApp(
        debugShowCheckedModeBanner: false, //
        title: 'Gas Station Management',
        theme: ThemeData(primarySwatch: Colors.blue, fontFamily: 'Cairo'),
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: const [Locale('ar', ''), Locale('en', '')],
        locale: const Locale('ar', ''),
        home: const MainScreen(),
      ),
    );
  }
}

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int _selectedIndex = 0;

  final List<Widget> _screens = [
    const TanksScreen(),
    const PumpsScreen(),
    const ExchangeScreen(),
    const CashboxScreen(),
    const DispenseScreen(),
    const ShiftScreen(),
    const SupplierScreen(),
    const CustomersScreen(),
    const SettingsScreen(),
    const WorkersScreen(),
    const ReportsScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _screens[_selectedIndex],
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _selectedIndex,
        onTap: (index) {
          setState(() {
            _selectedIndex = index;
          });
        },
        type: BottomNavigationBarType.fixed,
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.local_gas_station),
            label: 'الخزانات',
          ),
          BottomNavigationBarItem(icon: Icon(Icons.speed), label: 'المضخات'),
          BottomNavigationBarItem(
            icon: Icon(Icons.currency_exchange),
            label: 'الصرف',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.account_balance_wallet),
            label: 'الصندوق',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.local_shipping),
            label: 'المصاريف',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.access_time),
            label: 'الورديات',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.business),
            label: 'الموردين',
          ),
          BottomNavigationBarItem(icon: Icon(Icons.people), label: 'العملاء'),
          BottomNavigationBarItem(
            icon: Icon(Icons.settings),
            label: 'الإعدادات',
          ),
          BottomNavigationBarItem(icon: Icon(Icons.work), label: 'العمال'),
          BottomNavigationBarItem(
            icon: Icon(Icons.bar_chart),
            label: 'التقارير',
          ),
        ],
      ),
    );
  }
}
