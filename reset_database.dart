import 'dart:io';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:path/path.dart';
import 'lib/db_helper.dart';

void main() async {
  // Initialize FFI for desktop
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  print('🔄 Resetting database and populating with fresh test data...');
  
  try {
    // Delete existing database
    final dbPath = await getDatabasesPath();
    final dbFile = File(join(dbPath, 'gas_station.db'));
    if (await dbFile.exists()) {
      await dbFile.delete();
      print('✅ Existing database deleted');
    }
    
    // Initialize new database (this will create tables and populate test data)
    await DBHelper.database;
    print('✅ New database created and populated with test data');
    
    // Verify data
    final fuelSales = await DBHelper.getFuelSales();
    final fuelPurchases = await DBHelper.getFuelPurchases();
    
    print('\n📊 Database Summary:');
    print('   Fuel Sales: ${fuelSales.length} records');
    print('   Fuel Purchases: ${fuelPurchases.length} records');
    
    // Show recent data
    final now = DateTime.now();
    final last7Days = now.subtract(Duration(days: 7));
    
    final recentSales = await DBHelper.getFuelSales(
      startDate: last7Days.toIso8601String(),
      endDate: now.toIso8601String(),
    );
    
    final recentPurchases = await DBHelper.getFuelPurchases(
      startDate: last7Days.toIso8601String(), 
      endDate: now.toIso8601String(),
    );
    
    print('\n📅 Recent Data (Last 7 Days):');
    print('   Recent Sales: ${recentSales.length} records');
    print('   Recent Purchases: ${recentPurchases.length} records');
    
    if (recentSales.isNotEmpty) {
      print('\n🔥 Recent Sales:');
      for (var sale in recentSales.take(3)) {
        print('   - ${sale.liters}L ${sale.currency} ${sale.totalPrice} (${sale.saleDate})');
      }
    }
    
    if (recentPurchases.isNotEmpty) {
      print('\n⛽ Recent Purchases:');
      for (var purchase in recentPurchases.take(3)) {
        print('   - ${purchase.quantity}L ${purchase.currency} ${purchase.totalCost} (${purchase.purchaseDate})');
      }
    }
    
    print('\n🎉 Database reset complete! The reports screen should now show data.');
    
  } catch (e) {
    print('❌ Error resetting database: $e');
  }
}