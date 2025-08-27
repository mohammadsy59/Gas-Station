import 'package:path/path.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'models/invoice.dart';
import 'models/pump.dart';
import 'models/tank.dart';
import 'models/worker.dart';
import 'models/worker_transaction.dart';
import 'models/fuel_sale.dart';
import 'models/fuel_purchase.dart';
import 'models/dispense.dart';

class DBHelper {
  static Database? _database;
  static final DBHelper instance = DBHelper._();

  DBHelper._();

  static Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDb();
    return _database!;
  }

  // INITIALIZE DB
  static Future<Database> _initDb() async {
    String dbPath = await getDatabasesPath();
    String path = join(dbPath, 'gas_station.db');
    return await openDatabase(path, version: 2, onCreate: _onCreate, onUpgrade: _onUpgrade);
  }

  static Future _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS exchange_rates (
        currency_code TEXT PRIMARY KEY,
        rate_to_usd REAL
      )
    ''');
    await db.execute('''
      CREATE TABLE cashbox(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        usd REAL DEFAULT 0.0,
        try REAL DEFAULT 0.0,
        syp REAL DEFAULT 0.0
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS customers (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        phone TEXT,
        address TEXT,
        notes TEXT,
        total_debt_usd REAL DEFAULT 0,
        total_debt_try REAL DEFAULT 0,
        total_debt_syp REAL DEFAULT 0
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS customer_debts (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        customer_id INTEGER NOT NULL,
        amount REAL NOT NULL,
        currency TEXT NOT NULL,
        date TEXT NOT NULL,
        type TEXT NOT NULL,
        notes TEXT,
        FOREIGN KEY (customer_id) REFERENCES customers(id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
    CREATE TABLE IF NOT EXISTS tanks (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      maxQuantity REAL NOT NULL,
      currentQuantity REAL NOT NULL,
      pricePerLitreUSD REAL NOT NULL,
      pricePerLitreSYP REAL NOT NULL,
      pricePerLitreTRY REAL NOT NULL,
      fuelType TEXT NOT NULL
    )
  ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS pumps (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        connected_tankID INTEGER,
        mechanical_counter REAL DEFAULT 0.0,
        digital_counter REAL DEFAULT 0.0,
        FOREIGN KEY (connected_tankID) REFERENCES tanks(id) ON DELETE SET NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS debts (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        customerName TEXT NOT NULL,
        totalDebt REAL NOT NULL,
        currency TEXT NOT NULL,
        date DATETIME NOT NULL,
        status TEXT NOT NULL,
        notes TEXT
      )
    ''');


    // Dispense category methods

    await db.execute('''
    CREATE TABLE IF NOT EXISTS dispense_categories (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      name TEXT NOT NULL,
      description TEXT,
      icon TEXT,
      color TEXT
    )
  ''');

    await db.execute('''
    CREATE TABLE IF NOT EXISTS dispenses (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      category_id INTEGER NOT NULL,
      amount REAL NOT NULL,
      currency TEXT NOT NULL,
      description TEXT,
      notes TEXT,
      timestamp DATETIME DEFAULT CURRENT_TIMESTAMP,
      FOREIGN KEY (category_id) REFERENCES dispense_categories(id) ON DELETE CASCADE
    )
  ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS workers (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        phone TEXT,
        address TEXT,
        notes TEXT,
        salary_usd REAL DEFAULT 0.0,
        salary_try REAL DEFAULT 0.0,
        salary_syp REAL DEFAULT 0.0,
        total_advance_usd REAL DEFAULT 0.0,
        total_advance_try REAL DEFAULT 0.0,
        total_advance_syp REAL DEFAULT 0.0,
        total_discount_usd REAL DEFAULT 0.0,
        total_discount_try REAL DEFAULT 0.0,
        total_discount_syp REAL DEFAULT 0.0,
        last_salary_date TEXT,
        created_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS worker_transactions (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        worker_id INTEGER NOT NULL,
        type TEXT NOT NULL,
        amount REAL NOT NULL,
        currency TEXT NOT NULL,
        reason TEXT,
        notes TEXT,
        date TEXT NOT NULL,
        FOREIGN KEY (worker_id) REFERENCES workers(id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS shifts (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        workerName TEXT NOT NULL,
        date DATETIME NOT NULL,
        previousCounters TEXT NOT NULL,
        currentCounters TEXT NOT NULL,
        totalSoldAmount REAL NOT NULL,
        discount REAL DEFAULT 0.0,
        finalAmount REAL NOT NULL,
        currency TEXT NOT NULL
      )
    ''');



    await db.execute('''
      CREATE TABLE IF NOT EXISTS Invoice (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        type TEXT NOT NULL,         -- 'withdraw' or 'deposit'
        category TEXT NOT NULL,     -- 'exchange', 'sell_fuel', etc.
        amount REAL NOT NULL,       -- cash amount
        currency TEXT NOT NULL,     -- 'USD', 'TRY', 'SYP'
        customer_name TEXT,         -- can be NULL for exchanges
        notes TEXT,                 -- additional notes
        timestamp DATETIME DEFAULT CURRENT_TIMESTAMP
      )
    ''');




    await db.execute('''
      CREATE TABLE IF NOT EXISTS suppliers (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        phone TEXT,
        address TEXT,
        notes TEXT,
        total_debt_usd REAL DEFAULT 0,
        total_debt_try REAL DEFAULT 0,
        total_debt_syp REAL DEFAULT 0
      )
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS supplier_debts (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        supplier_id INTEGER NOT NULL,
        amount REAL NOT NULL,
        currency TEXT NOT NULL,
        date TEXT NOT NULL,
        type TEXT NOT NULL,
        notes TEXT,
        FOREIGN KEY (supplier_id) REFERENCES suppliers(id) ON DELETE CASCADE
      )
    ''');
    await db.execute('''
    CREATE TABLE IF NOT EXISTS fuel_sales (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  tank_id INTEGER NOT NULL,
  pump_id INTEGER,
  liters REAL NOT NULL,
  total_price REAL NOT NULL,
  currency TEXT NOT NULL,
  shift_id INTEGER,
  worker_id INTEGER,
  sale_date TEXT NOT NULL,
  FOREIGN KEY (tank_id) REFERENCES tanks(id) ON DELETE CASCADE,
  FOREIGN KEY (pump_id) REFERENCES pumps(id) ON DELETE SET NULL,
  FOREIGN KEY (shift_id) REFERENCES shifts(id) ON DELETE SET NULL,
  FOREIGN KEY (worker_id) REFERENCES workers(id) ON DELETE SET NULL
);''');
    await db.execute('''CREATE TABLE IF NOT EXISTS fuel_purchases (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  supplier_id INTEGER NOT NULL,
  tank_id INTEGER NOT NULL,
  quantity REAL NOT NULL,                -- كمية الشراء بالليتر
  total_cost REAL NOT NULL,             -- السعر الإجمالي
  currency TEXT NOT NULL,               -- العملة (USD / TRY / SYP)
  purchase_date TEXT NOT NULL,          -- تاريخ الشراء
  notes TEXT,
  FOREIGN KEY (supplier_id) REFERENCES suppliers(id) ON DELETE CASCADE,
  FOREIGN KEY (tank_id) REFERENCES tanks(id) ON DELETE CASCADE
);
''');


    
    // Automatically populate test data when database is created
    await _populateTestData(db);
  }

  static Future _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      // Add dispenses table for version 2
      await db.execute('''
      CREATE TABLE IF NOT EXISTS dispenses (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        category_id INTEGER NOT NULL,
        amount REAL NOT NULL,
        currency TEXT NOT NULL,
        description TEXT,
        notes TEXT,
        timestamp DATETIME DEFAULT CURRENT_TIMESTAMP,
        FOREIGN KEY (category_id) REFERENCES dispense_categories(id) ON DELETE CASCADE
      )
    ''');
    }
  }

  // Method to populate test data for all tables
  static Future<void> _populateTestData(Database db) async {

    // Insert demo exchange rates
    await db.insert('exchange_rates', {
      'currency_code': 'TRY',
      'rate_to_usd': 31.5,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
    await db.insert('exchange_rates', {
      'currency_code': 'SYP',
      'rate_to_usd': 13500.0,
    }, conflictAlgorithm: ConflictAlgorithm.replace);

    // Insert initial cashbox values
    await db.insert('cashbox', {'usd': 1000.0, 'try': 5000.0, 'syp': 500000.0});

    // Insert demo tanks
    await db.insert('tanks', {
      'maxQuantity': 20000.0,
      'currentQuantity': 15000.0,
      'pricePerLitreUSD': 0.5,
      'pricePerLitreSYP': 6750.0,
      'pricePerLitreTRY': 15.75,
      'fuelType': 'Diesel',
    });
    await db.insert('tanks', {
      'maxQuantity': 15000.0,
      'currentQuantity': 10000.0,
      'pricePerLitreUSD': 0.6,
      'pricePerLitreSYP': 8100.0,
      'pricePerLitreTRY': 18.9,
      'fuelType': 'Gasoline',
    });

    // Insert demo pumps
    await db.insert('pumps', {
      'connected_tankID': 1,
      'mechanical_counter': 50000.0,
      'digital_counter': 50000.0,
    });
    await db.insert('pumps', {
      'connected_tankID': 2,
      'mechanical_counter': 30000.0,
      'digital_counter': 30000.0,
    });

    // Insert demo customers
    await db.insert('customers', {
      'name': 'محمد أحمد',
      'phone': '0999999999',
      'address': 'دمشق',
      'notes': 'زبون دائم',
      'total_debt_usd': 500.0,
      'total_debt_try': 0.0,
      'total_debt_syp': 0.0,
    });
    await db.insert('customers', {
      'name': 'علي محمد',
      'phone': '0988888888',
      'address': 'حلب',
      'notes': '',
      'total_debt_usd': 0.0,
      'total_debt_try': 5000.0,
      'total_debt_syp': 0.0,
    });
    await db.insert('customers', {
      'name': 'فاطمة علي',
      'phone': '0977777777',
      'address': 'حمص',
      'notes': 'زبون جديد',
      'total_debt_usd': 0.0,
      'total_debt_try': 0.0,
      'total_debt_syp': 100000.0,
    });

    // Insert demo customer debts
    await db.insert('customer_debts', {
      'customer_id': 1,
      'amount': 500.0,
      'currency': 'USD',
      'date': DateTime(2024, 6, 1).toIso8601String(),
      'type': 'invoice',
      'notes': 'شحنة وقود',
    });
    await db.insert('customer_debts', {
      'customer_id': 2,
      'amount': 5000.0,
      'currency': 'TRY',
      'date': DateTime(2024, 6, 3).toIso8601String(),
      'type': 'invoice',
      'notes': 'دفعة أولى',
    });
    await db.insert('customer_debts', {
      'customer_id': 3,
      'amount': 100000.0,
      'currency': 'SYP',
      'date': DateTime(2024, 6, 5).toIso8601String(),
      'type': 'invoice',
      'notes': 'شحنة ديزل',
    });

    // Insert demo suppliers
    await db.insert('suppliers', {
      'name': 'Global Fuels',
      'phone': '1234567890',
      'address': 'Main Street 1',
      'notes': 'Main supplier',
      'total_debt_usd': 1000.0,
      'total_debt_try': 0.0,
      'total_debt_syp': 250000.0,
    });
    await db.insert('suppliers', {
      'name': 'Energy Partners',
      'phone': '0987654321',
      'address': 'Second Avenue 5',
      'notes': '',
      'total_debt_usd': 0.0,
      'total_debt_try': 15000.0,
      'total_debt_syp': 0.0,
    });
    await db.insert('suppliers', {
      'name': 'Syrian Oil Co.',
      'phone': null,
      'address': 'Industrial Zone',
      'notes': 'Reliable',
      'total_debt_usd': 500.0,
      'total_debt_try': 0.0,
      'total_debt_syp': 0.0,
    });

    // Insert demo supplier debts
    await db.insert('supplier_debts', {
      'supplier_id': 1,
      'amount': 1000.0,
      'currency': 'USD',
      'date': DateTime(2024, 6, 1).toIso8601String(),
      'type': 'invoice',
      'notes': 'Initial fuel purchase',
    });
    await db.insert('supplier_debts', {
      'supplier_id': 1,
      'amount': 250000.0,
      'currency': 'SYP',
      'date': DateTime(2024, 6, 5).toIso8601String(),
      'type': 'invoice',
      'notes': 'Extra charges',
    });
    await db.insert('supplier_debts', {
      'supplier_id': 2,
      'amount': 15000.0,
      'currency': 'TRY',
      'date': DateTime(2024, 6, 7).toIso8601String(),
      'type': 'invoice',
      'notes': '',
    });
    await db.insert('supplier_debts', {
      'supplier_id': 3,
      'amount': 500.0,
      'currency': 'USD',
      'date': DateTime(2024, 6, 10).toIso8601String(),
      'type': 'payment',
      'notes': 'Partial settlement',
    });

    // Insert demo workers
    await db.insert('workers', {
      'name': 'أحمد محمد',
      'phone': '0999999999',
      'address': 'دمشق',
      'notes': '',
      'salary_usd': 100.0,
      'salary_try': 0.0,
      'salary_syp': 0.0,
      'total_advance_usd': 0.0,
      'total_advance_try': 0.0,
      'total_advance_syp': 0.0,
      'total_discount_usd': 0.0,
      'total_discount_try': 0.0,
      'total_discount_syp': 0.0,
      'last_salary_date': DateTime.now().toIso8601String(),
      'created_at': DateTime.now().toIso8601String(),
    });
    await db.insert('workers', {
      'name': 'محمد علي',
      'phone': '0988888888',
      'address': 'حلب',
      'notes': '',
      'salary_usd': 100.0,
      'salary_try': 0.0,
      'salary_syp': 0.0,
      'total_advance_usd': 0.0,
      'total_advance_try': 0.0,
      'total_advance_syp': 0.0,
      'total_discount_usd': 0.0,
      'total_discount_try': 0.0,
      'total_discount_syp': 0.0,
      'last_salary_date': DateTime.now().toIso8601String(),
      'created_at': DateTime.now().toIso8601String(),
    });

    // Insert default dispense categories
    await db.insert('dispense_categories', {
      'name': 'مصاريف تشغيلية',
      'description': 'مصاريف تشغيل المحطة',
      'icon': 'business',
      'color': '0xFF2196F3',
    });
    await db.insert('dispense_categories', {
      'name': 'رواتب',
      'description': 'رواتب الموظفين',
      'icon': 'people',
      'color': '0xFF4CAF50',
    });
    await db.insert('dispense_categories', {
      'name': 'صيانة',
      'description': 'صيانة المعدات والمرافق',
      'icon': 'build',
      'color': '0xFFFFC107',
    });
    await db.insert('dispense_categories', {
      'name': 'أخرى',
      'description': 'مصاريف متنوعة',
      'icon': 'category',
      'color': '0xFF9C27B0',
    });

    // Insert demo dispenses
    final now = DateTime.now();
    await db.insert('dispenses', {
      'category_id': 1, // مصاريف تشغيلية
      'amount': 150.0,
      'currency': 'USD',
      'description': 'فاتورة كهرباء',
      'notes': 'فاتورة شهر ديسمبر',
      'timestamp': now.subtract(Duration(days: 5)).toIso8601String(),
    });
    await db.insert('dispenses', {
      'category_id': 2, // رواتب
      'amount': 500.0,
      'currency': 'USD',
      'description': 'راتب محمد علي',
      'notes': 'راتب شهر ديسمبر',
      'timestamp': now.subtract(Duration(days: 3)).toIso8601String(),
    });
    await db.insert('dispenses', {
      'category_id': 3, // صيانة
      'amount': 75000.0,
      'currency': 'SYP',
      'description': 'صيانة مضخة رقم 1',
      'notes': 'تغيير قطع غيار',
      'timestamp': now.subtract(Duration(days: 7)).toIso8601String(),
    });
    await db.insert('dispenses', {
      'category_id': 1, // مصاريف تشغيلية
      'amount': 2500.0,
      'currency': 'TRY',
      'description': 'مواد تنظيف',
      'notes': 'مواد تنظيف المحطة',
      'timestamp': now.subtract(Duration(days: 2)).toIso8601String(),
    });
    await db.insert('dispenses', {
      'category_id': 4, // أخرى
      'amount': 200.0,
      'currency': 'USD',
      'description': 'مصاريف متنوعة',
      'notes': 'مصاريف إدارية',
      'timestamp': now.subtract(Duration(days: 1)).toIso8601String(),
    });
    await db.insert('dispenses', {
      'category_id': 2, // رواتب
      'amount': 1800.0,
      'currency': 'TRY',
      'description': 'راتب أحمد',
      'notes': 'راتب شهر ديسمبر',
      'timestamp': now.subtract(Duration(days: 4)).toIso8601String(),
    });
    await db.insert('dispenses', {
      'category_id': 3, // صيانة
      'amount': 120.0,
      'currency': 'USD',
      'description': 'صيانة نظام الحاسوب',
      'notes': 'تحديث البرامج',
      'timestamp': now.subtract(Duration(days: 6)).toIso8601String(),
    });

    // Insert demo invoices
    await db.insert('Invoice', {
      'type': 'withdraw',
      'category': 'sell_fuel',
      'amount': 100.0,
      'currency': 'USD',
      'customer_name': 'John Doe',
      'notes': 'Diesel fuel sale',
      'timestamp': DateTime.now().toIso8601String(),
    });
    await db.insert('Invoice', {
      'type': 'deposit',
      'category': 'exchange',
      'amount': 3150.0,
      'currency': 'TRY',
      'customer_name': 'Jane Smith',
      'notes': 'Currency exchange USD to TRY',
      'timestamp': DateTime.now().toIso8601String(),
    });

    // Insert comprehensive fuel purchases data spanning 2 years (2023-2024)
    // 2023 Data - Q1
    await db.insert('fuel_purchases', {'supplier_id': 1, 'tank_id': 1, 'quantity': 4500.0, 'total_cost': 22500.0, 'currency': 'USD', 'purchase_date': '2023-01-10T08:00:00.000Z', 'notes': 'شحنة ديزل كبيرة'});
    await db.insert('fuel_purchases', {'supplier_id': 1, 'tank_id': 2, 'quantity': 2800.0, 'total_cost': 16800.0, 'currency': 'USD', 'purchase_date': '2023-01-25T10:15:00.000Z', 'notes': 'شحنة بنزين'});
    await db.insert('fuel_purchases', {'supplier_id': 2, 'tank_id': 1, 'quantity': 2200.0, 'total_cost': 66000.0, 'currency': 'TRY', 'purchase_date': '2023-02-15T14:20:00.000Z', 'notes': 'شحنة ديزل من تركيا'});
    await db.insert('fuel_purchases', {'supplier_id': 3, 'tank_id': 2, 'quantity': 1500.0, 'total_cost': 3750000.0, 'currency': 'SYP', 'purchase_date': '2023-03-20T11:30:00.000Z', 'notes': 'شحنة بنزين محلية'});
    
    // 2023 Data - Q2
    await db.insert('fuel_purchases', {'supplier_id': 2, 'tank_id': 2, 'quantity': 3500.0, 'total_cost': 105000.0, 'currency': 'TRY', 'purchase_date': '2023-04-08T09:45:00.000Z', 'notes': 'شحنة بنزين تركية'});
    await db.insert('fuel_purchases', {'supplier_id': 1, 'tank_id': 1, 'quantity': 4800.0, 'total_cost': 24000.0, 'currency': 'USD', 'purchase_date': '2023-05-12T07:30:00.000Z', 'notes': 'شحنة ديزل أمريكية'});
    await db.insert('fuel_purchases', {'supplier_id': 3, 'tank_id': 1, 'quantity': 2000.0, 'total_cost': 5000000.0, 'currency': 'SYP', 'purchase_date': '2023-06-18T16:00:00.000Z', 'notes': 'شحنة ديزل محلية'});
    
    // 2023 Data - Q3
    await db.insert('fuel_purchases', {'supplier_id': 1, 'tank_id': 2, 'quantity': 3200.0, 'total_cost': 19200.0, 'currency': 'USD', 'purchase_date': '2023-07-22T12:15:00.000Z', 'notes': 'شحنة بنزين صيفية'});
    await db.insert('fuel_purchases', {'supplier_id': 2, 'tank_id': 1, 'quantity': 2700.0, 'total_cost': 81000.0, 'currency': 'TRY', 'purchase_date': '2023-08-05T13:45:00.000Z', 'notes': 'شحنة ديزل تركية'});
    await db.insert('fuel_purchases', {'supplier_id': 3, 'tank_id': 2, 'quantity': 1800.0, 'total_cost': 4500000.0, 'currency': 'SYP', 'purchase_date': '2023-09-10T15:20:00.000Z', 'notes': 'شحنة بنزين محلية'});
    
    // 2023 Data - Q4
    await db.insert('fuel_purchases', {'supplier_id': 1, 'tank_id': 1, 'quantity': 5200.0, 'total_cost': 26000.0, 'currency': 'USD', 'purchase_date': '2023-10-15T08:30:00.000Z', 'notes': 'شحنة ديزل شتوية'});
    await db.insert('fuel_purchases', {'supplier_id': 2, 'tank_id': 2, 'quantity': 4200.0, 'total_cost': 126000.0, 'currency': 'TRY', 'purchase_date': '2023-11-20T10:45:00.000Z', 'notes': 'شحنة بنزين تركية'});
    await db.insert('fuel_purchases', {'supplier_id': 3, 'tank_id': 1, 'quantity': 2300.0, 'total_cost': 5750000.0, 'currency': 'SYP', 'purchase_date': '2023-12-12T14:00:00.000Z', 'notes': 'شحنة ديزل محلية'});
    
    // 2024 Data - Q1
    await db.insert('fuel_purchases', {'supplier_id': 1, 'tank_id': 1, 'quantity': 5000.0, 'total_cost': 25000.0, 'currency': 'USD', 'purchase_date': '2024-01-15T08:30:00.000Z', 'notes': 'شحنة ديزل كبيرة'});
    await db.insert('fuel_purchases', {'supplier_id': 1, 'tank_id': 2, 'quantity': 3000.0, 'total_cost': 18000.0, 'currency': 'USD', 'purchase_date': '2024-01-20T10:15:00.000Z', 'notes': 'شحنة بنزين'});
    await db.insert('fuel_purchases', {'supplier_id': 2, 'tank_id': 1, 'quantity': 2500.0, 'total_cost': 75000.0, 'currency': 'TRY', 'purchase_date': '2024-02-05T14:20:00.000Z', 'notes': 'شحنة ديزل من تركيا'});
    await db.insert('fuel_purchases', {'supplier_id': 2, 'tank_id': 2, 'quantity': 4000.0, 'total_cost': 120000.0, 'currency': 'TRY', 'purchase_date': '2024-02-12T09:45:00.000Z', 'notes': 'شحنة بنزين تركية'});
    await db.insert('fuel_purchases', {'supplier_id': 3, 'tank_id': 2, 'quantity': 1800.0, 'total_cost': 4500000.0, 'currency': 'SYP', 'purchase_date': '2024-02-25T11:30:00.000Z', 'notes': 'شحنة بنزين محلية'});
    
    // 2024 Data - Q2
    await db.insert('fuel_purchases', {'supplier_id': 1, 'tank_id': 2, 'quantity': 3400.0, 'total_cost': 20400.0, 'currency': 'USD', 'purchase_date': '2024-04-08T07:45:00.000Z', 'notes': 'شحنة بنزين ربيعية'});
    await db.insert('fuel_purchases', {'supplier_id': 2, 'tank_id': 1, 'quantity': 2800.0, 'total_cost': 84000.0, 'currency': 'TRY', 'purchase_date': '2024-05-15T16:30:00.000Z', 'notes': 'شحنة ديزل تركية'});
    await db.insert('fuel_purchases', {'supplier_id': 3, 'tank_id': 2, 'quantity': 2100.0, 'total_cost': 5250000.0, 'currency': 'SYP', 'purchase_date': '2024-06-20T12:00:00.000Z', 'notes': 'شحنة بنزين محلية'});
    
    // 2024 Data - Q3
    await db.insert('fuel_purchases', {'supplier_id': 1, 'tank_id': 1, 'quantity': 4600.0, 'total_cost': 23000.0, 'currency': 'USD', 'purchase_date': '2024-07-25T09:15:00.000Z', 'notes': 'شحنة ديزل صيفية'});
    await db.insert('fuel_purchases', {'supplier_id': 2, 'tank_id': 2, 'quantity': 3800.0, 'total_cost': 114000.0, 'currency': 'TRY', 'purchase_date': '2024-08-30T13:45:00.000Z', 'notes': 'شحنة بنزين تركية'});
    await db.insert('fuel_purchases', {'supplier_id': 3, 'tank_id': 1, 'quantity': 2400.0, 'total_cost': 6000000.0, 'currency': 'SYP', 'purchase_date': '2024-09-12T15:20:00.000Z', 'notes': 'شحنة ديزل محلية'});
    
    // 2024 Data - Q4 (Recent)
    await db.insert('fuel_purchases', {'supplier_id': 1, 'tank_id': 2, 'quantity': 3600.0, 'total_cost': 21600.0, 'currency': 'USD', 'purchase_date': '2024-10-05T10:30:00.000Z', 'notes': 'شحنة بنزين خريفية'});
    await db.insert('fuel_purchases', {'supplier_id': 2, 'tank_id': 1, 'quantity': 2900.0, 'total_cost': 87000.0, 'currency': 'TRY', 'purchase_date': '2024-11-18T08:45:00.000Z', 'notes': 'شحنة ديزل تركية'});
    await db.insert('fuel_purchases', {'supplier_id': 3, 'tank_id': 2, 'quantity': 2000.0, 'total_cost': 5000000.0, 'currency': 'SYP', 'purchase_date': '2024-12-01T14:15:00.000Z', 'notes': 'شحنة بنزين محلية'});
    
    // Very recent purchases (last few days) to ensure visibility in current 30-day window
    final yesterday = now.subtract(Duration(days: 1));
    final twoDaysAgo = now.subtract(Duration(days: 2));
    final fourDaysAgo = now.subtract(Duration(days: 4));
    
    await db.insert('fuel_purchases', {'supplier_id': 1, 'tank_id': 1, 'quantity': 1500.0, 'total_cost': 7500.0, 'currency': 'USD', 'purchase_date': yesterday.toIso8601String(), 'notes': 'شحنة ديزل حديثة'});
    await db.insert('fuel_purchases', {'supplier_id': 2, 'tank_id': 2, 'quantity': 1200.0, 'total_cost': 36000.0, 'currency': 'TRY', 'purchase_date': twoDaysAgo.toIso8601String(), 'notes': 'شحنة بنزين تركية حديثة'});
    await db.insert('fuel_purchases', {'supplier_id': 3, 'tank_id': 1, 'quantity': 800.0, 'total_cost': 2000000.0, 'currency': 'SYP', 'purchase_date': fourDaysAgo.toIso8601String(), 'notes': 'شحنة ديزل محلية حديثة'});

    // Insert comprehensive fuel sales data spanning 2 years (2023-2024)
    // 2023 Data - Q1
    await db.insert('fuel_sales', {'tank_id': 1, 'pump_id': 1, 'liters': 45.0, 'total_price': 22.5, 'currency': 'USD', 'sale_date': '2023-01-15T08:30:00.000Z'});
    await db.insert('fuel_sales', {'tank_id': 2, 'pump_id': 2, 'liters': 38.0, 'total_price': 22.8, 'currency': 'USD', 'sale_date': '2023-01-15T09:15:00.000Z'});
    await db.insert('fuel_sales', {'tank_id': 1, 'pump_id': 1, 'liters': 65.0, 'total_price': 1950.0, 'currency': 'TRY', 'sale_date': '2023-02-10T10:20:00.000Z'});
    await db.insert('fuel_sales', {'tank_id': 2, 'pump_id': 2, 'liters': 52.0, 'total_price': 936.0, 'currency': 'TRY', 'sale_date': '2023-02-10T11:45:00.000Z'});
    await db.insert('fuel_sales', {'tank_id': 1, 'pump_id': 1, 'liters': 80.0, 'total_price': 480000.0, 'currency': 'SYP', 'sale_date': '2023-03-05T14:00:00.000Z'});
    
    // 2023 Data - Q2
    await db.insert('fuel_sales', {'tank_id': 2, 'pump_id': 2, 'liters': 42.0, 'total_price': 25.2, 'currency': 'USD', 'sale_date': '2023-04-12T07:30:00.000Z'});
    await db.insert('fuel_sales', {'tank_id': 1, 'pump_id': 1, 'liters': 58.0, 'total_price': 29.0, 'currency': 'USD', 'sale_date': '2023-05-18T16:20:00.000Z'});
    await db.insert('fuel_sales', {'tank_id': 2, 'pump_id': 2, 'liters': 70.0, 'total_price': 1260.0, 'currency': 'TRY', 'sale_date': '2023-06-22T12:15:00.000Z'});
    
    // 2023 Data - Q3
    await db.insert('fuel_sales', {'tank_id': 1, 'pump_id': 1, 'liters': 95.0, 'total_price': 570000.0, 'currency': 'SYP', 'sale_date': '2023-07-08T09:45:00.000Z'});
    await db.insert('fuel_sales', {'tank_id': 2, 'pump_id': 2, 'liters': 48.0, 'total_price': 28.8, 'currency': 'USD', 'sale_date': '2023-08-14T13:30:00.000Z'});
    await db.insert('fuel_sales', {'tank_id': 1, 'pump_id': 1, 'liters': 62.0, 'total_price': 1240.0, 'currency': 'TRY', 'sale_date': '2023-09-25T15:10:00.000Z'});
    
    // 2023 Data - Q4
    await db.insert('fuel_sales', {'tank_id': 2, 'pump_id': 2, 'liters': 55.0, 'total_price': 33.0, 'currency': 'USD', 'sale_date': '2023-10-30T11:00:00.000Z'});
    await db.insert('fuel_sales', {'tank_id': 1, 'pump_id': 1, 'liters': 88.0, 'total_price': 616000.0, 'currency': 'SYP', 'sale_date': '2023-11-15T08:20:00.000Z'});
    await db.insert('fuel_sales', {'tank_id': 2, 'pump_id': 2, 'liters': 73.0, 'total_price': 1460.0, 'currency': 'TRY', 'sale_date': '2023-12-20T14:45:00.000Z'});
    
    // 2024 Data - Q1
    await db.insert('fuel_sales', {'tank_id': 1, 'pump_id': 1, 'liters': 50.0, 'total_price': 25.0, 'currency': 'USD', 'sale_date': '2024-01-16T09:30:00.000Z'});
    await db.insert('fuel_sales', {'tank_id': 2, 'pump_id': 2, 'liters': 40.0, 'total_price': 24.0, 'currency': 'USD', 'sale_date': '2024-01-16T10:15:00.000Z'});
    await db.insert('fuel_sales', {'tank_id': 1, 'pump_id': 1, 'liters': 75.0, 'total_price': 2362.5, 'currency': 'TRY', 'sale_date': '2024-01-17T11:20:00.000Z'});
    await db.insert('fuel_sales', {'tank_id': 2, 'pump_id': 2, 'liters': 60.0, 'total_price': 1134.0, 'currency': 'TRY', 'sale_date': '2024-01-17T14:45:00.000Z'});
    await db.insert('fuel_sales', {'tank_id': 1, 'pump_id': 1, 'liters': 100.0, 'total_price': 675000.0, 'currency': 'SYP', 'sale_date': '2024-01-18T08:00:00.000Z'});
    
    // 2024 Data - Q2
    await db.insert('fuel_sales', {'tank_id': 2, 'pump_id': 2, 'liters': 45.0, 'total_price': 27.0, 'currency': 'USD', 'sale_date': '2024-04-10T07:45:00.000Z'});
    await db.insert('fuel_sales', {'tank_id': 1, 'pump_id': 1, 'liters': 68.0, 'total_price': 34.0, 'currency': 'USD', 'sale_date': '2024-05-15T16:30:00.000Z'});
    await db.insert('fuel_sales', {'tank_id': 2, 'pump_id': 2, 'liters': 82.0, 'total_price': 1640.0, 'currency': 'TRY', 'sale_date': '2024-06-20T12:00:00.000Z'});
    
    // 2024 Data - Q3
    await db.insert('fuel_sales', {'tank_id': 1, 'pump_id': 1, 'liters': 92.0, 'total_price': 644000.0, 'currency': 'SYP', 'sale_date': '2024-07-25T09:15:00.000Z'});
    await db.insert('fuel_sales', {'tank_id': 2, 'pump_id': 2, 'liters': 53.0, 'total_price': 31.8, 'currency': 'USD', 'sale_date': '2024-08-30T13:45:00.000Z'});
    await db.insert('fuel_sales', {'tank_id': 1, 'pump_id': 1, 'liters': 77.0, 'total_price': 1540.0, 'currency': 'TRY', 'sale_date': '2024-09-12T15:20:00.000Z'});
    
    // 2024 Data - Q4 (Recent)
    await db.insert('fuel_sales', {'tank_id': 2, 'pump_id': 2, 'liters': 61.0, 'total_price': 36.6, 'currency': 'USD', 'sale_date': '2024-10-05T10:30:00.000Z'});
    await db.insert('fuel_sales', {'tank_id': 1, 'pump_id': 1, 'liters': 85.0, 'total_price': 595000.0, 'currency': 'SYP', 'sale_date': '2024-11-18T08:45:00.000Z'});
    await db.insert('fuel_sales', {'tank_id': 2, 'pump_id': 2, 'liters': 74.0, 'total_price': 1480.0, 'currency': 'TRY', 'sale_date': '2024-12-01T14:15:00.000Z'});
    
    // Very recent data (last few days) to ensure visibility in current 30-day window

    final threeDaysAgo = now.subtract(Duration(days: 3));
    
    await db.insert('fuel_sales', {'tank_id': 1, 'pump_id': 1, 'liters': 45.0, 'total_price': 22.5, 'currency': 'USD', 'sale_date': yesterday.toIso8601String()});
    await db.insert('fuel_sales', {'tank_id': 2, 'pump_id': 2, 'liters': 38.0, 'total_price': 22.8, 'currency': 'USD', 'sale_date': twoDaysAgo.toIso8601String()});
    await db.insert('fuel_sales', {'tank_id': 1, 'pump_id': 1, 'liters': 65.0, 'total_price': 1300.0, 'currency': 'TRY', 'sale_date': threeDaysAgo.toIso8601String()});
  }

  // Public method to populate test data (can be called externally)
  static Future<void> populateTestData() async {
    final db = await database;
    await _populateTestData(db);
  }

  // Exchange rates and Settings methods

  static Future<void> upsertExchangeRate(
    String currencyCode,
    double rateToUsd,
  ) async {
    final db = await database;
    await db.insert('exchange_rates', {
      'currency_code': currencyCode,
      'rate_to_usd': rateToUsd,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  static Future<double?> getExchangeRate(String currencyCode) async {
    final db = await database;
    final result = await db.query(
      'exchange_rates',
      where: 'currency_code = ?',
      whereArgs: [currencyCode],
    );
    if (result.isNotEmpty) {
      return result.first['rate_to_usd'] as double;
    }
    return null;
  }

  static Future<Map<String, dynamic>> getSettings() async {
    final db = await database;
    final result = await db.query('settings');
    if (result.isNotEmpty) {
      return result.first;
    }
    return {};
  }

  static Future<void> updateSettings(Map<String, dynamic> settings) async {
    final db = await database;
    await db.insert(
      'settings',
      settings,
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  // Cashbox methods
  static Future<Map<String, double>> getCashbox() async {
    final db = await database;
    final List<Map<String, dynamic>> result = await db.query(
      'cashbox',
      limit: 1,
    );
    if (result.isNotEmpty) {
      return {
        'usd': result[0]['usd'] ?? 0.0,
        'try': result[0]['try'] ?? 0.0,
        'syp': result[0]['syp'] ?? 0.0,
      };
    } else {
      // Insert initial row if not exists
      await db.insert('cashbox', {'usd': 0.0, 'try': 0.0, 'syp': 0.0});
      return {'usd': 0.0, 'try': 0.0, 'syp': 0.0};
    }
  }

  static Future<void> updateCashbox(
    double usd,
    double tryAmount,
    double syp,
  ) async {
    final db = await database;
    await db.update('cashbox', {
      'usd': usd,
      'try': tryAmount,
      'syp': syp,
    }, where: 'id = 1');
  }

  // Add money to cashbox
  static Future<void> addMoney(String currency, double amount) async {
    final db = await database;
    final cashbox = await getCashbox();

    // Update the appropriate currency column
    if (currency == 'USD') {
      await db.update('cashbox', {'usd': cashbox['usd']! + amount});
    } else if (currency == 'TRY') {
      await db.update('cashbox', {'try': cashbox['try']! + amount});
    } else if (currency == 'SYP') {
      await db.update('cashbox', {'syp': cashbox['syp']! + amount});
    }
  }

  // Remove money from cashbox
  static Future<void> removeMoney(String currency, double amount) async {
    final db = await database;
    final cashbox = await getCashbox();
    double currentAmount = 0.0;

    // Get current amount for the specified currency
    if (currency == 'USD') {
      currentAmount = cashbox['usd']!;
    } else if (currency == 'TRY') {
      currentAmount = cashbox['try']!;
    } else if (currency == 'SYP') {
      currentAmount = cashbox['syp']!;
    }

    // Prevent negative balances
    if (currentAmount < amount) {
      throw Exception('Insufficient funds in $currency');
    }

    // Update the appropriate currency column
    if (currency == 'USD') {
      await db.update('cashbox', {'usd': currentAmount - amount});
    } else if (currency == 'TRY') {
      await db.update('cashbox', {'try': currentAmount - amount});
    } else if (currency == 'SYP') {
      await db.update('cashbox', {'syp': currentAmount - amount});
    }
  }

  // Get amount of specific currency
  static Future<double> getCurrencyAmount(String currency) async {
    final cashbox = await getCashbox();

    if (currency == 'USD') {
      return cashbox['usd']!;
    } else if (currency == 'TRY') {
      return cashbox['try']!;
    } else if (currency == 'SYP') {
      return cashbox['syp']!;
    }

    return 0.0;
  }

  // Tanks methods
  static Future<List<Tank>> getTanks() async {
    final db = await database;
    final List<Map<String, dynamic>> result = await db.query('tanks');
    return result.map((e) => Tank.fromMap(e)).toList();
  }

  static Future<void> insertTank(Tank tank) async {
    final db = await database;
    // Create a new map without the id field
    final tankMap = tank.toMap();
    // Remove the id key if it exists
    tankMap.remove('id');
    await db.insert('tanks', tankMap);
  }

  static Future<void> updateTank(Tank tank) async {
    final db = await database;
    await db.update(
      'tanks',
      tank.toMap(),
      where: 'id = ?',
      whereArgs: [tank.id],
    );
  }

  static Future<void> deleteTank(int id) async {
    final db = await database;
    await db.delete('tanks', where: 'id = ?', whereArgs: [id]);
  }

  // Pump methods
  static Future<List<Pump>> getPumps() async {
    final db = await database;
    final List<Map<String, dynamic>> result = await db.query('pumps');
    List<Pump> pumps = result.map((e) => Pump.fromMap(e)).toList();

    // Load connected tanks for each pump
    for (var pump in pumps) {
      if (pump.connectedTankID != null) {
        final tankResult = await db.query(
          'tanks',
          where: 'id = ?',
          whereArgs: [pump.connectedTankID],
        );
        if (tankResult.isNotEmpty) {
          pump.connectedTank = Tank.fromMap(tankResult.first);
        }
      }
    }

    return pumps;
  }

  static Future<void> insertPump(Pump pump) async {
    final db = await database;
    // Create a new map without the id field
    final pumpMap = pump.toMap();
    // Remove the id key if it exists
    pumpMap.remove('id');
    await db.insert('pumps', pumpMap);
  }

  static Future<void> updatePump(Pump pump) async {
    final db = await database;
    await db.update(
      'pumps',
      pump.toMap(),
      where: 'id = ?',
      whereArgs: [pump.id],
    );
  }

  static Future<void> deletePump(int id) async {
    final db = await database;
    await db.delete('pumps', where: 'id = ?', whereArgs: [id]);
  }

  // invoice methods
  static Future<int> addinvoice(Invoice invoice) async {
    final db = await database;
    return await db.insert('Invoice', invoice.toMap());
  }

  static Future<List<Invoice>> getInvoice() async {
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query(
      'Invoice',
      orderBy: 'timestamp DESC',
    );
    return List.generate(maps.length, (i) => Invoice.fromMap(maps[i]));
  }

  static Future<List<Invoice>> getInvoiceByType(String type) async {
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query(
      'Invoice',
      where: 'type = ?',
      whereArgs: [type],
      orderBy: 'timestamp DESC',
    );
    return List.generate(maps.length, (i) => Invoice.fromMap(maps[i]));
  }

  static Future<List<Invoice>> getInvoiceByCategory(String category) async {
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query(
      'Invoice',
      where: 'category = ?',
      whereArgs: [category],
      orderBy: 'timestamp DESC',
    );
    return List.generate(maps.length, (i) => Invoice.fromMap(maps[i]));
  }

  static Future<Invoice?> getinvoice(int id) async {
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query(
      'Invoice',
      where: 'id = ?',
      whereArgs: [id],
    );
    if (maps.isNotEmpty) {
      return Invoice.fromMap(maps.first);
    }
    return null;
  }

  static Future<int> updateinvoice(Invoice invoice) async {
    final db = await database;
    return await db.update(
      'Invoice',
      invoice.toMap(),
      where: 'id = ?',
      whereArgs: [invoice.id],
    );
  }

  static Future<int> deleteinvoice(int id) async {
    final db = await database;
    return await db.delete('Invoice', where: 'id = ?', whereArgs: [id]);
  }

  // Dispense category methods
  static Future<List<Map<String, dynamic>>> getDispenseCategories() async {
    final db = await database;
    return await db.query('dispense_categories');
  }

  static Future<int> addDispenseCategory(Map<String, dynamic> category) async {
    final db = await database;
    return await db.insert('dispense_categories', category);
  }

  static Future<int> updateDispenseCategory(
    int id,
    Map<String, dynamic> category,
  ) async {
    final db = await database;
    return await db.update(
      'dispense_categories',
      category,
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  static Future<int> deleteDispenseCategory(int id) async {
    final db = await database;
    return await db.delete(
      'dispense_categories',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // Dispense methods
  static Future<int> addDispenseRecord(Dispense dispense) async {
    final db = await database;
    return await db.insert('dispenses', dispense.toMap());
  }

  static Future<List<Dispense>> getDispenses() async {
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query(
      'dispenses',
      orderBy: 'timestamp DESC',
    );
    return List.generate(maps.length, (i) {
      return Dispense.fromMap(maps[i]);
    });
  }

  static Future<List<Dispense>> getDispensesByCategory(int categoryId) async {
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query(
      'dispenses',
      where: 'category_id = ?',
      whereArgs: [categoryId],
      orderBy: 'timestamp DESC',
    );
    return List.generate(maps.length, (i) {
      return Dispense.fromMap(maps[i]);
    });
  }

  static Future<int> updateDispenseRecord(Dispense dispense) async {
    final db = await database;
    return await db.update(
      'dispenses',
      dispense.toMap(),
      where: 'id = ?',
      whereArgs: [dispense.id],
    );
  }

  static Future<int> deleteDispenseRecord(int id) async {
    final db = await database;
    return await db.delete(
      'dispenses',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // Method to add a dispense and update cashbox
  static Future<int> addDispense(Invoice invoice) async {
    final db = await database;

    // Start a transaction to ensure both operations succeed or fail together
    return await db.transaction((txn) async {
      // First, add the invoice
      final invoiceId = await txn.insert('Invoice', invoice.toMap());

      // Also add to dispenses table if it's a dispense category
      if (invoice.category != 'sell_fuel' && invoice.category != 'exchange') {
        // Find the category ID by name
        final categoryResult = await txn.query(
          'dispense_categories',
          where: 'name = ?',
          whereArgs: [invoice.category],
        );
        
        if (categoryResult.isNotEmpty) {
          final categoryId = categoryResult.first['id'] as int;
          final dispense = Dispense(
            categoryId: categoryId,
            amount: invoice.amount,
            currency: invoice.currency,
            description: invoice.customerName,
            notes: invoice.notes,
            timestamp: invoice.timestamp ?? DateTime.now(),
          );
          await txn.insert('dispenses', dispense.toMap());
        }
      }

      // Get current cashbox using the transaction object
      final cashboxResult = await txn.query('cashbox', limit: 1);
      if (cashboxResult.isEmpty) {
        throw Exception('Cashbox not found');
      }

      final cashbox = cashboxResult.first;
      double currentAmount = 0.0;

      // Get current amount for the specified currency
      if (invoice.currency == 'USD') {
        currentAmount = (cashbox['usd'] as num?)?.toDouble() ?? 0.0;
      } else if (invoice.currency == 'TRY') {
        currentAmount = (cashbox['try'] as num?)?.toDouble() ?? 0.0;
      } else if (invoice.currency == 'SYP') {
        currentAmount = (cashbox['syp'] as num?)?.toDouble() ?? 0.0;
      }

      // Prevent negative balances
      if (currentAmount < invoice.amount) {
        throw Exception('رصيد غير كافي في ${invoice.currency}');
      }

      // Update the appropriate currency column using the transaction object
      if (invoice.currency == 'USD') {
        await txn.update('cashbox', {'usd': currentAmount - invoice.amount});
      } else if (invoice.currency == 'TRY') {
        await txn.update('cashbox', {'try': currentAmount - invoice.amount});
      } else if (invoice.currency == 'SYP') {
        await txn.update('cashbox', {'syp': currentAmount - invoice.amount});
      }

      return invoiceId;
    });
  }

  // Get spending summary by category
  static Future<List<Map<String, dynamic>>>
  getSpendingSummaryByCategory() async {
    final db = await database;
    return await db.rawQuery('''
    SELECT dc.name as category, SUM(d.amount) as total_amount, d.currency
    FROM dispenses d
    JOIN dispense_categories dc ON d.category_id = dc.id
    GROUP BY dc.name, d.currency
    ORDER BY total_amount DESC
  ''');
  }

  // Get total dispenses by currency
  static Future<Map<String, double>> getTotalDispensesByCurrency() async {
    final db = await database;
    final results = await db.rawQuery('''
    SELECT currency, SUM(amount) as total_amount
    FROM dispenses
    GROUP BY currency
  ''');
    
    final totals = <String, double>{};
    for (final result in results) {
      final currency = result['currency'] as String;
      final totalAmount = (result['total_amount'] as num).toDouble();
      totals[currency] = totalAmount;
    }
    
    // Ensure all currencies are present with 0 if no data
    totals.putIfAbsent('USD', () => 0.0);
    totals.putIfAbsent('TRY', () => 0.0);
    totals.putIfAbsent('SYP', () => 0.0);
    
    return totals;
  }

  // Get dispenses with date filtering and category details
  static Future<List<Map<String, dynamic>>> getDispensesWithDetails({
    String? startDate,
    String? endDate,
    String? currency,
    int? categoryId,
  }) async {
    final db = await database;
    String whereClause = '';
    List<Object?> whereArgs = [];

    List<String> conditions = [];
    
    if (startDate != null && endDate != null) {
      conditions.add('d.timestamp BETWEEN ? AND ?');
      whereArgs.addAll([startDate, endDate]);
    }
    
    if (currency != null && currency.isNotEmpty) {
      conditions.add('d.currency = ?');
      whereArgs.add(currency);
    }
    
    if (categoryId != null) {
      conditions.add('d.category_id = ?');
      whereArgs.add(categoryId);
    }
    
    if (conditions.isNotEmpty) {
      whereClause = 'WHERE ${conditions.join(' AND ')}';
    }

    final results = await db.rawQuery('''
    SELECT d.*, dc.name as category_name, dc.icon as category_icon, dc.color as category_color
    FROM dispenses d
    JOIN dispense_categories dc ON d.category_id = dc.id
    $whereClause
    ORDER BY d.timestamp DESC
  ''', whereArgs);
    
    return results;
  }

  // Generic query methods
  static Future<List<Map<String, dynamic>>> queryAll(
    String table, {
    String? where,
    List<dynamic>? whereArgs,
  }) async {
    final db = await database;
    return await db.query(table, where: where, whereArgs: whereArgs);
  }

  static Future<int> insert(String table, Map<String, dynamic> data) async {
    final db = await database;
    return await db.insert(table, data);
  }

  static Future<int> update(
    String table,
    Map<String, dynamic> data, {
    String? where,
    List<Object?>? whereArgs,
  }) async {
    final db = await database;
    return await db.update(table, data, where: where, whereArgs: whereArgs);
  }

  static Future<int> delete(
    String table, {
    String? where,
    List<Object?>? whereArgs,
  }) async {
    final db = await database;
    return await db.delete(table, where: where, whereArgs: whereArgs);
  }

  // Worker methods
  static Future<List<Worker>> getWorkers() async {
    final db = await database;
    final results = await db.query('workers');
    return results.map((map) => Worker.fromMap(map)).toList();
  }

  static Future<Worker> addWorker(Worker worker) async {
    final db = await database;
    final id = await db.insert('workers', worker.toMap());
    return worker.copyWith(id: id);
  }

  static Future<void> updateWorker(int id, Map<String, dynamic> data) async {
    final db = await database;
    await db.update('workers', data, where: 'id = ?', whereArgs: [id]);
  }

  static Future<void> deleteWorker(int id) async {
    final db = await database;
    await db.delete('workers', where: 'id = ?', whereArgs: [id]);
  }

  // Worker transaction methods
  static Future<List<WorkerTransaction>> getWorkerTransactions() async {
    final db = await database;
    final results = await db.query('worker_transactions', orderBy: 'date DESC');
    return results.map((map) => WorkerTransaction.fromMap(map)).toList();
  }

  static Future<List<WorkerTransaction>> getWorkerTransactionsByWorkerId(
    int workerId,
  ) async {
    final db = await database;
    final results = await db.query(
      'worker_transactions',
      where: 'worker_id = ?',
      whereArgs: [workerId],
      orderBy: 'date DESC',
    );
    return results.map((map) => WorkerTransaction.fromMap(map)).toList();
  }

  static Future<WorkerTransaction> addWorkerTransaction(
    WorkerTransaction transaction,
  ) async {
    final db = await database;
    final id = await db.insert('worker_transactions', transaction.toMap());
    return transaction.copyWith(id: id);
  }

  static Future<void> deleteWorkerTransactionsByType(
    int workerId,
    String type,
  ) async {
    final db = await database;
    await db.delete(
      'worker_transactions',
      where: 'worker_id = ? AND type = ?',
      whereArgs: [workerId, type],
    );
  }

  // Shift methods
  static Future<List<Map<String, dynamic>>> getShifts() async {
    final db = await database;
    return await db.query('shifts', orderBy: 'date DESC');
  }

  static Future<void> addShift(Map<String, dynamic> data) async {
    final db = await database;
    await db.insert('shifts', data);
  }

  static Future<Map<String, dynamic>?> getShift(int id) async {
    final db = await database;
    final result = await db.query('shifts', where: 'id = ?', whereArgs: [id]);
    if (result.isNotEmpty) {
      return result.first;
    }
    return null;
  }

  // Supplier methods
  static Future<List<Map<String, dynamic>>> getSuppliers({
    String? search,
  }) async {
    final db = await database;
    if (search != null && search.isNotEmpty) {
      return await db.query(
        'suppliers',
        where: 'name LIKE ?',
        whereArgs: ['%$search%'],
      );
    }
    return await db.query('suppliers');
  }

  static Future<int> addSupplier(Map<String, dynamic> supplier) async {
    final db = await database;
    return await db.insert('suppliers', supplier);
  }

  static Future<int> updateSupplier(
    int id,
    Map<String, dynamic> supplier,
  ) async {
    final db = await database;
    return await db.update(
      'suppliers',
      supplier,
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  static Future<int> deleteSupplier(int id) async {
    final db = await database;
    return await db.delete('suppliers', where: 'id = ?', whereArgs: [id]);
  }

  static Future<List<Map<String, dynamic>>> getSupplierDebts(
    int supplierId,
  ) async {
    final db = await database;
    return await db.query(
      'supplier_debts',
      where: 'supplier_id = ?',
      whereArgs: [supplierId],
      orderBy: 'date DESC',
    );
  }

  static Future<void> addSupplierDebt({
    required int supplierId,
    required double amount,
    required String currency,
    required String type, // 'add' or 'deposit'
    String? notes,
  }) async {
    final db = await database;
    final now = DateTime.now().toIso8601String();
    await db.insert('supplier_debts', {
      'supplier_id': supplierId,
      'amount': amount,
      'currency': currency,
      'date': now,
      'type': type,
      'notes': notes,
    });
    // Update total debt in suppliers table
    String col =
        currency == 'USD'
            ? 'total_debt_usd'
            : currency == 'TRY'
            ? 'total_debt_try'
            : 'total_debt_syp';
    final supplier = await db.query(
      'suppliers',
      where: 'id = ?',
      whereArgs: [supplierId],
    );
    double current =
        supplier.isNotEmpty
            ? (supplier.first[col] as num?)?.toDouble() ?? 0.0
            : 0.0;
    double newTotal = type == 'add' ? current + amount : current - amount;
    await db.update(
      'suppliers',
      {col: newTotal},
      where: 'id = ?',
      whereArgs: [supplierId],
    );
  }

  // Fuel sales methods
  static Future<List<FuelSale>> getFuelSales({
    int? shiftId,
    int? workerId,
    String? startDate,
    String? endDate,
  }) async {
    final db = await database;
    String whereClause = '';
    List<Object?> whereArgs = [];

    if (shiftId != null) {
      whereClause = 'shift_id = ?';
      whereArgs.add(shiftId);
    } else if (workerId != null) {
      whereClause = 'worker_id = ?';
      whereArgs.add(workerId);
    } else if (startDate != null && endDate != null) {
      whereClause = 'sale_date BETWEEN ? AND ?';
      whereArgs.addAll([startDate, endDate]);
    }

    final results = await db.query(
      'fuel_sales',
      where: whereClause.isNotEmpty ? whereClause : null,
      whereArgs: whereArgs.isNotEmpty ? whereArgs : null,
      orderBy: 'sale_date DESC',
    );
    return results.map((map) => FuelSale.fromMap(map)).toList();
  }

  static Future<FuelSale> addFuelSale(FuelSale fuelSale) async {
    final db = await database;
    final id = await db.insert('fuel_sales', fuelSale.toMap());
    return fuelSale.copyWith(id: id);
  }

  static Future<void> addFuelSales(List<FuelSale> fuelSales) async {
    final db = await database;
    final batch = db.batch();
    for (final fuelSale in fuelSales) {
      batch.insert('fuel_sales', fuelSale.toMap());
    }
    await batch.commit(noResult: true);
  }

  static Future<List<FuelSale>> getFuelSalesByShift(int shiftId) async {
    final db = await database;
    final results = await db.query(
      'fuel_sales',
      where: 'shift_id = ?',
      whereArgs: [shiftId],
      orderBy: 'sale_date DESC',
    );
    return results.map((map) => FuelSale.fromMap(map)).toList();
  }

  static Future<Map<String, double>> getFuelSalesSummary({
    String? startDate,
    String? endDate,
    int? workerId,
  }) async {
    final db = await database;
    String whereClause = '';
    List<Object?> whereArgs = [];

    if (startDate != null && endDate != null) {
      whereClause = 'sale_date BETWEEN ? AND ?';
      whereArgs.addAll([startDate, endDate]);
    }
    if (workerId != null) {
      whereClause =
          whereClause.isNotEmpty
              ? '$whereClause AND worker_id = ?'
              : 'worker_id = ?';
      whereArgs.add(workerId);
    }

    final results = await db.rawQuery('''
      SELECT 
        currency,
        SUM(liters) as total_liters,
        SUM(total_price) as total_amount
      FROM fuel_sales
      ${whereClause.isNotEmpty ? 'WHERE $whereClause' : ''}
      GROUP BY currency
    ''', whereArgs);

    final summary = <String, double>{};
    for (final result in results) {
      final currency = result['currency'] as String;
      final totalAmount = (result['total_amount'] as num).toDouble();
      summary[currency] = totalAmount;
    }
    return summary;
  }

  // Fuel purchase methods
  static Future<List<FuelPurchase>> getFuelPurchases({
    int? supplierId,
    int? tankId,
    String? startDate,
    String? endDate,
  }) async {
    final db = await database;
    String whereClause = '';
    List<Object?> whereArgs = [];

    if (supplierId != null) {
      whereClause = 'supplier_id = ?';
      whereArgs.add(supplierId);
    } else if (tankId != null) {
      whereClause = 'tank_id = ?';
      whereArgs.add(tankId);
    } else if (startDate != null && endDate != null) {
      whereClause = 'purchase_date BETWEEN ? AND ?';
      whereArgs.addAll([startDate, endDate]);
    }

    final results = await db.query(
      'fuel_purchases',
      where: whereClause.isNotEmpty ? whereClause : null,
      whereArgs: whereArgs.isNotEmpty ? whereArgs : null,
      orderBy: 'purchase_date DESC',
    );
    return results.map((map) => FuelPurchase.fromMap(map)).toList();
  }

  static Future<FuelPurchase> addFuelPurchase(FuelPurchase fuelPurchase) async {
    final db = await database;
    final id = await db.insert('fuel_purchases', fuelPurchase.toMap());
    return fuelPurchase.copyWith(id: id);
  }

  static Future<void> addFuelPurchases(List<FuelPurchase> fuelPurchases) async {
    final db = await database;
    final batch = db.batch();
    for (final fuelPurchase in fuelPurchases) {
      batch.insert('fuel_purchases', fuelPurchase.toMap());
    }
    await batch.commit(noResult: true);
  }

  static Future<List<FuelPurchase>> getFuelPurchasesBySupplier(
    int supplierId,
  ) async {
    final db = await database;
    final results = await db.query(
      'fuel_purchases',
      where: 'supplier_id = ?',
      whereArgs: [supplierId],
      orderBy: 'purchase_date DESC',
    );
    return results.map((map) => FuelPurchase.fromMap(map)).toList();
  }

  static Future<List<FuelPurchase>> getFuelPurchasesByTank(int tankId) async {
    final db = await database;
    final results = await db.query(
      'fuel_purchases',
      where: 'tank_id = ?',
      whereArgs: [tankId],
      orderBy: 'purchase_date DESC',
    );
    return results.map((map) => FuelPurchase.fromMap(map)).toList();
  }

  static Future<Map<String, double>> getFuelPurchasesSummary({
    String? startDate,
    String? endDate,
    int? supplierId,
    int? tankId,
  }) async {
    final db = await database;
    String whereClause = '';
    List<Object?> whereArgs = [];

    if (startDate != null && endDate != null) {
      whereClause = 'purchase_date BETWEEN ? AND ?';
      whereArgs.addAll([startDate, endDate]);
    }
    if (supplierId != null) {
      whereClause =
          whereClause.isNotEmpty
              ? '$whereClause AND supplier_id = ?'
              : 'supplier_id = ?';
      whereArgs.add(supplierId);
    }
    if (tankId != null) {
      whereClause =
          whereClause.isNotEmpty
              ? '$whereClause AND tank_id = ?'
              : 'tank_id = ?';
      whereArgs.add(tankId);
    }

    final results = await db.rawQuery('''
      SELECT 
        currency,
        SUM(quantity) as total_quantity,
        SUM(total_cost) as total_amount
      FROM fuel_purchases
      ${whereClause.isNotEmpty ? 'WHERE $whereClause' : ''}
      GROUP BY currency
    ''', whereArgs);

    final summary = <String, double>{};
    for (final result in results) {
      final currency = result['currency'] as String;
      final totalAmount = (result['total_amount'] as num).toDouble();
      summary[currency] = totalAmount;
    }
    return summary;
  }

  static Future<Map<String, double>> getFuelPurchasesQuantitySummary({
    String? startDate,
    String? endDate,
    int? supplierId,
    int? tankId,
  }) async {
    final db = await database;
    String whereClause = '';
    List<Object?> whereArgs = [];

    if (startDate != null && endDate != null) {
      whereClause = 'purchase_date BETWEEN ? AND ?';
      whereArgs.addAll([startDate, endDate]);
    }
    if (supplierId != null) {
      whereClause =
          whereClause.isNotEmpty
              ? '$whereClause AND supplier_id = ?'
              : 'supplier_id = ?';
      whereArgs.add(supplierId);
    }
    if (tankId != null) {
      whereClause =
          whereClause.isNotEmpty
              ? '$whereClause AND tank_id = ?'
              : 'tank_id = ?';
      whereArgs.add(tankId);
    }

    final results = await db.rawQuery('''
      SELECT 
        tank_id,
        SUM(quantity) as total_quantity
      FROM fuel_purchases
      ${whereClause.isNotEmpty ? 'WHERE $whereClause' : ''}
      GROUP BY tank_id
    ''', whereArgs);

    final summary = <String, double>{};
    for (final result in results) {
      final tankId = result['tank_id'] as int;
      final totalQuantity = (result['total_quantity'] as num).toDouble();
      summary[tankId.toString()] = totalQuantity;
    }
    return summary;
  }
}
