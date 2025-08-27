import 'dart:io';
import 'package:ls/db_helper.dart';
import 'package:ls/models/fuel_purchase.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() async {
  // Initialize database for desktop
  if (Platform.isWindows || Platform.isLinux || Platform.isMacOS) {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  }

  // Initialize database
  await DBHelper.database;

  print('=== Fuel Purchase System Test ===\n');

  // 1. Check existing suppliers
  print('1. Checking existing suppliers...');
  final suppliers = await DBHelper.getSuppliers();
  if (suppliers.isEmpty) {
    print('No suppliers found. Please add suppliers first.');
    return;
  }
  print('Found ${suppliers.length} suppliers:');
  for (final supplier in suppliers) {
    print('  - ${supplier['name']} (ID: ${supplier['id']})');
  }

  // 2. Check existing tanks
  print('\n2. Checking existing tanks...');
  final tanks = await DBHelper.queryAll('tanks');
  if (tanks.isEmpty) {
    print('No tanks found. Please add tanks first.');
    return;
  }
  print('Found ${tanks.length} tanks:');
  for (final tank in tanks) {
    print(
      '  - ${tank['fuelType']} (ID: ${tank['id']}, Current: ${tank['currentQuantity']}/${tank['maxQuantity']} L)',
    );
  }

  // 3. Create a sample fuel purchase
  print('\n3. Creating a sample fuel purchase...');
  try {
    final samplePurchase = FuelPurchase(
      supplierId: suppliers.first['id'],
      tankId: tanks.first['id'],
      quantity: 1000.0, // 1000 liters
      totalCost: 5000.0, // 5000 USD
      currency: 'USD',
      purchaseDate: DateTime.now().toIso8601String(),
      notes: 'Sample purchase for testing',
    );

    final savedPurchase = await DBHelper.addFuelPurchase(samplePurchase);
    print('✓ Fuel purchase created successfully!');
    print('  Purchase ID: ${savedPurchase.id}');
    print('  Quantity: ${savedPurchase.quantity} liters');
    print('  Total Cost: ${savedPurchase.totalCost} ${savedPurchase.currency}');
    print('  Date: ${savedPurchase.purchaseDate}');

    // 4. Update tank quantity
    print('\n4. Updating tank quantity...');
    final tank = tanks.first;
    final currentQuantity = (tank['currentQuantity'] as num).toDouble();
    final newQuantity = currentQuantity + samplePurchase.quantity;

    await DBHelper.update(
      'tanks',
      {'currentQuantity': newQuantity},
      where: 'id = ?',
      whereArgs: [tank['id']],
    );
    print(
      '✓ Tank quantity updated from ${currentQuantity} to ${newQuantity} liters',
    );

    // 5. Create invoice for the purchase
    print('\n5. Creating invoice for the purchase...');
    final invoiceData = {
      'type': 'deposit',
      'category': 'fuel_purchase',
      'amount': samplePurchase.totalCost,
      'currency': samplePurchase.currency,
      'customer_name': suppliers.first['name'],
      'notes':
          'شراء وقود: ${tank['fuelType']} - ${samplePurchase.quantity} لتر',
      'timestamp': samplePurchase.purchaseDate,
    };
    await DBHelper.insert('Invoice', invoiceData);
    print('✓ Invoice created successfully');

    // 6. Update cashbox
    print('\n6. Updating cashbox...');
    final cashboxMaps = await DBHelper.queryAll('cashbox');
    if (cashboxMaps.isNotEmpty) {
      final cashbox = cashboxMaps.first;
      final updatedCashbox = Map<String, dynamic>.from(cashbox);

      final currentUSD = (cashbox['usd'] as num?)?.toDouble() ?? 0.0;
      final newUSD = currentUSD - samplePurchase.totalCost;
      updatedCashbox['usd'] = newUSD;

      await DBHelper.update('cashbox', updatedCashbox);
      print('✓ Cashbox updated: USD ${currentUSD} → ${newUSD}');
    } else {
      print('⚠ No cashbox found, skipping cashbox update');
    }

    // 7. Retrieve and display the purchase
    print('\n7. Retrieving the created purchase...');
    final retrievedPurchases = await DBHelper.getFuelPurchases();
    final createdPurchase = retrievedPurchases.firstWhere(
      (p) => p.id == savedPurchase.id,
    );

    print('✓ Purchase retrieved successfully:');
    print(
      '  Supplier: ${suppliers.firstWhere((s) => s['id'] == createdPurchase.supplierId)['name']}',
    );
    print(
      '  Tank: ${tanks.firstWhere((t) => t['id'] == createdPurchase.tankId)['fuelType']}',
    );
    print('  Quantity: ${createdPurchase.quantity} liters');
    print(
      '  Total Cost: ${createdPurchase.totalCost} ${createdPurchase.currency}',
    );
    print('  Notes: ${createdPurchase.notes ?? 'No notes'}');

    // 8. Get purchase summary
    print('\n8. Getting purchase summary...');
    final summary = await DBHelper.getFuelPurchasesSummary();
    print('Purchase summary by currency:');
    for (final entry in summary.entries) {
      print('  ${entry.key}: ${entry.value}');
    }

    print('\n=== Test completed successfully! ===');
    print('\nTo use the fuel purchase system in the app:');
    print('1. Go to the Suppliers screen (الموردين)');
    print('2. Click the shopping cart icon in the app bar');
    print('3. Fill in the purchase details and submit');
    print('4. View purchase history by clicking the history icon');
  } catch (e) {
    print('❌ Error during test: $e');
  }
}
