import 'dart:io';
import 'package:ls/db_helper.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() async {
  // Initialize database for desktop
  if (Platform.isWindows || Platform.isLinux || Platform.isMacOS) {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  }

  print('=== Populating Test Data ===\n');

  try {
    // Initialize database (creates tables)
    await DBHelper.database;
    print('Database initialized successfully.');

    // Populate test data
    await DBHelper.populateTestData();
    print('Test data populated successfully!');

    // Verify data was inserted
    final suppliers = await DBHelper.getSuppliers();
    final tanks = await DBHelper.queryAll('tanks');
    final customers = await DBHelper.queryAll('customers');
    final fuelPurchases = await DBHelper.getFuelPurchases();
    final fuelSales = await DBHelper.getFuelSales();

    print('\n=== Data Summary ===');
    print('Suppliers: ${suppliers.length}');
    print('Tanks: ${tanks.length}');
    print('Customers: ${customers.length}');
    print('Fuel Purchases: ${fuelPurchases.length}');
    print('Fuel Sales: ${fuelSales.length}');

    print('\n=== Test Data Population Complete ===');
  } catch (e) {
    print('Error: $e');
  }
}