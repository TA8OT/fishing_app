import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:path/path.dart';
import 'package:path_provider/path_provider.dart';
import 'dart:io';
import 'dart:developer' as dev;

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();
  static Database? _database;
  static bool _initialized = false;

  DatabaseHelper._init() {
    _initializeFFI();
  }

  void _initializeFFI() {
    if (!_initialized) {
      dev.log('تهيئة قاعدة البيانات لسطح المكتب...');
      // تهيئة FFI لـ Windows
      sqfliteFfiInit();
      databaseFactory = databaseFactoryFfi;
      _initialized = true;
      dev.log('تم تهيئة قاعدة البيانات بنجاح');
    }
  }

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('fishing_app.db');
    return _database!;
  }

  Future<Database> _initDB(String fileName) async {
    // الحصول على مسار قاعدة البيانات
    Directory documentsDirectory = await getApplicationDocumentsDirectory();
    String path = join(documentsDirectory.path, fileName);

    dev.log('مسار قاعدة البيانات: $path');

    // فتح قاعدة البيانات مع إنشائها إذا لم تكن موجودة
    return await openDatabase(
      path,
      version: 1,
      onCreate: _createDB,
      onConfigure: (db) async {
        // تفعيل المفاتيح الخارجية
        await db.execute('PRAGMA foreign_keys = ON');
      },
    );
  }

  Future<void> _createDB(Database db, int version) async {
    dev.log('جاري إنشاء قاعدة البيانات...');

    // 1. القوارب
    await db.execute('''
      CREATE TABLE boats(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        owner_name TEXT NOT NULL,
        created_at TEXT DEFAULT CURRENT_TIMESTAMP
      )
    ''');

    // 2. النواخذة
    await db.execute('''
      CREATE TABLE captains(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        bonus_percent REAL NOT NULL DEFAULT 0.5,
        created_at TEXT DEFAULT CURRENT_TIMESTAMP
      )
    ''');

    // 3. العمال
    await db.execute('''
      CREATE TABLE workers(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        is_active INTEGER DEFAULT 1,
        created_at TEXT DEFAULT CURRENT_TIMESTAMP
      )
    ''');

    // 4. أنواع السمك
    await db.execute('''
      CREATE TABLE fish_types(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL UNIQUE,
        default_price INTEGER NOT NULL,
        created_at TEXT DEFAULT CURRENT_TIMESTAMP
      )
    ''');

    // 5. الرحلات
    await db.execute('''
      CREATE TABLE trips(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        boat_id INTEGER NOT NULL,
        captain_id INTEGER NOT NULL,
        start_date TEXT NOT NULL,
        end_date TEXT NOT NULL,
        notes TEXT,
        created_at TEXT DEFAULT CURRENT_TIMESTAMP,
        FOREIGN KEY (boat_id) REFERENCES boats(id) ON DELETE CASCADE,
        FOREIGN KEY (captain_id) REFERENCES captains(id) ON DELETE CASCADE
      )
    ''');

    // 6. عمال الرحلة
    await db.execute('''
      CREATE TABLE trip_workers(
        trip_id INTEGER NOT NULL,
        worker_id INTEGER NOT NULL,
        PRIMARY KEY (trip_id, worker_id),
        FOREIGN KEY (trip_id) REFERENCES trips(id) ON DELETE CASCADE,
        FOREIGN KEY (worker_id) REFERENCES workers(id) ON DELETE CASCADE
      )
    ''');

    // 7. الصيد في الرحلة
    await db.execute('''
      CREATE TABLE trip_catches(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        trip_id INTEGER NOT NULL,
        fish_type_id INTEGER NOT NULL,
        quantity_kg REAL NOT NULL,
        price_per_kg INTEGER NOT NULL,
        FOREIGN KEY (trip_id) REFERENCES trips(id) ON DELETE CASCADE,
        FOREIGN KEY (fish_type_id) REFERENCES fish_types(id) ON DELETE CASCADE
      )
    ''');

    // 8. المصاريف
    await db.execute('''
      CREATE TABLE expenses(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        trip_id INTEGER NOT NULL,
        total_amount INTEGER NOT NULL,
        details TEXT,
        created_at TEXT DEFAULT CURRENT_TIMESTAMP,
        FOREIGN KEY (trip_id) REFERENCES trips(id) ON DELETE CASCADE
      )
    ''');

    // 9. نتائج الحسابات
    await db.execute('''
      CREATE TABLE settlements(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        trip_id INTEGER NOT NULL UNIQUE,
        total_revenue INTEGER NOT NULL,
        total_expenses INTEGER NOT NULL,
        net_revenue INTEGER NOT NULL,
        half_share INTEGER NOT NULL,
        captain_base_share INTEGER NOT NULL,
        captain_bonus INTEGER NOT NULL,
        captain_total INTEGER NOT NULL,
        worker_share_each INTEGER NOT NULL,
        owner_share INTEGER NOT NULL,
        calculated_at TEXT DEFAULT CURRENT_TIMESTAMP,
        FOREIGN KEY (trip_id) REFERENCES trips(id) ON DELETE CASCADE
      )
    ''');

    // إدخال بيانات افتراضية لأنواع السمك
    await db.insert('fish_types', {
      'name': 'هيبرون فيش',
      'default_price': 250000,
    });
    await db.insert('fish_types', {'name': 'سمك جيد', 'default_price': 500000});
    await db.insert('fish_types', {
      'name': 'سمك عادي',
      'default_price': 100000,
    });

    // إدخال بيانات افتراضية للعمال (للتجربة)
    await db.insert('workers', {'name': 'محمد أحمد', 'is_active': 1});
    await db.insert('workers', {'name': 'علي حسن', 'is_active': 1});

    // إدخال بيانات افتراضية للنواخذة
    await db.insert('captains', {'name': 'نوخذة 1', 'bonus_percent': 0.5});

    // إدخال بيانات افتراضية للقوارب
    await db.insert('boats', {
      'name': 'قارب الصيد 1',
      'owner_name': 'المالك 1',
    });

    dev.log('تم إنشاء قاعدة البيانات بنجاح مع البيانات الافتراضية');
  }

  // دوال مساعدة عامة
  Future<int> insert(String table, Map<String, dynamic> data) async {
    final db = await database;
    return await db.insert(table, data);
  }

  Future<List<Map<String, dynamic>>> query(
    String table, {
    String? where,
    List<dynamic>? whereArgs,
  }) async {
    final db = await database;
    return await db.query(table, where: where, whereArgs: whereArgs);
  }

  Future<int> update(
    String table,
    Map<String, dynamic> data, {
    required String where,
    required List<dynamic> whereArgs,
  }) async {
    final db = await database;
    return await db.update(table, data, where: where, whereArgs: whereArgs);
  }

  Future<int> delete(
    String table, {
    required String where,
    required List<dynamic> whereArgs,
  }) async {
    final db = await database;
    return await db.delete(table, where: where, whereArgs: whereArgs);
  }

  Future<void> close() async {
    final db = await database;
    db.close();
  }

  Future<void> checkDatabase() async {
    final db = await database;
    final tables = await db.query(
      'sqlite_master',
      where: 'type = ?',
      whereArgs: ['table'],
    );
    dev.log('📋 الجداول الموجودة في قاعدة البيانات:');
    for (var table in tables) {
      dev.log('   - ${table['name']}');
    }
  }
}
