import 'package:flutter/material.dart';
import '../data/database_helper.dart';
import '../data/models/boat.dart';
import '../data/models/captain.dart';
import '../data/models/worker.dart';
import '../data/models/fish_type.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  List<Boat> _boats = [];
  List<Captain> _captains = [];
  List<Worker> _workers = [];
  List<FishType> _fishTypes = [];

  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    _loadAllData();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadAllData() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final dbHelper = DatabaseHelper.instance;
      final db = await dbHelper.database;

      await dbHelper.checkDatabase();

      // 1. جلب القوارب
      final boatsData = await db.query('boats');
      print('تم جلب ${boatsData.length} قارب');
      _boats = boatsData.map((e) => Boat.fromMap(e)).toList();

      // 2. جلب النواخذة
      final captainsData = await db.query('captains');
      print('تم جلب ${captainsData.length} نوخذة');
      _captains = captainsData.map((e) => Captain.fromMap(e)).toList();

      // 3. جلب العمال
      final workersData = await db.query('workers');
      print('تم جلب ${workersData.length} عامل');
      _workers = workersData.map((e) => Worker.fromMap(e)).toList();

      // 4. جلب أنواع السمك
      final fishTypesData = await db.query('fish_types');
      print('تم جلب ${fishTypesData.length} نوع سمك');
      _fishTypes = fishTypesData.map((e) => FishType.fromMap(e)).toList();

      setState(() {
        _isLoading = false;
      });
    } catch (e) {
      print('خطأ في تحميل البيانات: $e');
      setState(() {
        _isLoading = false;
        _errorMessage = e.toString();
      });
    }
  }

  // دوال الإضافة
  Future<void> _addBoat() async {
    final result = await _showAddEditDialog(
      title: 'إضافة قارب جديد',
      fields: [
        {'label': 'اسم القارب', 'key': 'name'},
        {'label': 'اسم المالك', 'key': 'owner_name'},
      ],
    );

    if (result != null &&
        result['name'] != null &&
        result['owner_name'] != null) {
      try {
        final dbHelper = DatabaseHelper.instance;
        await dbHelper.insert('boats', {
          'name': result['name'],
          'owner_name': result['owner_name'],
        });
        await _loadAllData();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('تم إضافة القارب بنجاح')),
          );
        }
      } catch (e) {
        _showError('فشل في إضافة القارب: $e');
      }
    }
  }

  Future<void> _addCaptain() async {
    final result = await _showAddEditDialog(
      title: 'إضافة نوخذة جديد',
      fields: [
        {'label': 'اسم النوخذة', 'key': 'name'},
        {
          'label': 'نسبة الزيادة (0.5 = 50%)',
          'key': 'bonus_percent',
          'type': 'double',
        },
      ],
    );

    if (result != null &&
        result['name'] != null &&
        result['bonus_percent'] != null) {
      try {
        final dbHelper = DatabaseHelper.instance;
        await dbHelper.insert('captains', {
          'name': result['name'],
          'bonus_percent':
              double.tryParse(result['bonus_percent'].toString()) ?? 0.5,
        });
        await _loadAllData();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('تم إضافة النوخذة بنجاح')),
          );
        }
      } catch (e) {
        _showError('فشل في إضافة النوخذة: $e');
      }
    }
  }

  Future<void> _addWorker() async {
    final result = await _showAddEditDialog(
      title: 'إضافة عامل جديد',
      fields: [
        {'label': 'اسم العامل', 'key': 'name'},
      ],
    );

    if (result != null && result['name'] != null) {
      try {
        final dbHelper = DatabaseHelper.instance;
        await dbHelper.insert('workers', {
          'name': result['name'],
          'is_active': 1,
        });
        await _loadAllData();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('تم إضافة العامل بنجاح')),
          );
        }
      } catch (e) {
        _showError('فشل في إضافة العامل: $e');
      }
    }
  }

  Future<void> _addFishType() async {
    final result = await _showAddEditDialog(
      title: 'إضافة نوع سمك جديد',
      fields: [
        {'label': 'اسم السمك', 'key': 'name'},
        {
          'label': 'السعر الافتراضي (تومان)',
          'key': 'default_price',
          'type': 'int',
        },
      ],
    );

    if (result != null &&
        result['name'] != null &&
        result['default_price'] != null) {
      try {
        final dbHelper = DatabaseHelper.instance;
        await dbHelper.insert('fish_types', {
          'name': result['name'],
          'default_price':
              int.tryParse(result['default_price'].toString()) ?? 0,
        });
        await _loadAllData();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('تم إضافة نوع السمك بنجاح')),
          );
        }
      } catch (e) {
        _showError('فشل في إضافة نوع السمك: $e');
      }
    }
  }

  Future<Map<String, dynamic>?> _showAddEditDialog({
    required String title,
    required List<Map<String, String>> fields,
    Map<String, dynamic>? initialData,
  }) async {
    final Map<String, TextEditingController> controllers = {};
    for (var field in fields) {
      controllers[field['key']!] = TextEditingController(
        text: initialData != null
            ? initialData[field['key']!]?.toString() ?? ''
            : '',
      );
    }

    return showDialog<Map<String, dynamic>>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: fields.map((field) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: TextField(
                  controller: controllers[field['key']!],
                  decoration: InputDecoration(labelText: field['label']),
                  keyboardType: field['type'] == 'int'
                      ? TextInputType.number
                      : field['type'] == 'double'
                      ? const TextInputType.numberWithOptions(decimal: true)
                      : TextInputType.text,
                ),
              );
            }).toList(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('إلغاء'),
          ),
          ElevatedButton(
            onPressed: () {
              final result = <String, dynamic>{};
              for (var field in fields) {
                final value = controllers[field['key']!]!.text;
                if (value.isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('الرجاء إدخال ${field['label']}')),
                  );
                  return;
                }
                result[field['key']!] = value;
              }
              Navigator.pop(context, result);
            },
            child: const Text('حفظ'),
          ),
        ],
      ),
    );
  }

  Future<void> _deleteItem(String table, int id, String name) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('حذف'),
        content: Text('هل أنت متأكد من حذف "$name"؟'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('إلغاء'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('حذف'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      try {
        final dbHelper = DatabaseHelper.instance;
        await dbHelper.delete(table, where: 'id = ?', whereArgs: [id]);
        await _loadAllData();
        if (mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(const SnackBar(content: Text('تم الحذف بنجاح')));
        }
      } catch (e) {
        _showError('فشل في الحذف: $e');
      }
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.red),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('الإعدادات'),
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(text: 'القوارب'),
            Tab(text: 'النواخذة'),
            Tab(text: 'العمال'),
            Tab(text: 'أنواع السمك'),
          ],
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _errorMessage != null
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.error_outline, size: 60, color: Colors.red),
                  const SizedBox(height: 16),
                  Text('حدث خطأ: $_errorMessage'),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: _loadAllData,
                    child: const Text('إعادة المحاولة'),
                  ),
                ],
              ),
            )
          : TabBarView(
              controller: _tabController,
              children: [
                _buildBoatsList(),
                _buildCaptainsList(),
                _buildWorkersList(),
                _buildFishTypesList(),
              ],
            ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          final currentTab = _tabController.index;
          switch (currentTab) {
            case 0:
              _addBoat();
              break;
            case 1:
              _addCaptain();
              break;
            case 2:
              _addWorker();
              break;
            case 3:
              _addFishType();
              break;
          }
        },
        child: const Icon(Icons.add),
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
      ),
    );
  }

  Widget _buildBoatsList() {
    if (_boats.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.directions_boat, size: 80, color: Colors.grey),
            const SizedBox(height: 16),
            const Text('لا توجد قوارب', style: TextStyle(color: Colors.grey)),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: _addBoat,
              icon: const Icon(Icons.add),
              label: const Text('إضافة قارب'),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      itemCount: _boats.length,
      itemBuilder: (context, index) {
        final boat = _boats[index];
        return ListTile(
          title: Text(boat.name),
          subtitle: Text('المالك: ${boat.ownerName}'),
          trailing: IconButton(
            onPressed: () => _deleteItem('boats', boat.id!, boat.name),
            icon: const Icon(Icons.delete_outline, color: Colors.red),
          ),
        );
      },
    );
  }

  Widget _buildCaptainsList() {
    if (_captains.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.person, size: 80, color: Colors.grey),
            const SizedBox(height: 16),
            const Text('لا توجد نواخذة', style: TextStyle(color: Colors.grey)),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: _addCaptain,
              icon: const Icon(Icons.add),
              label: const Text('إضافة نوخذة'),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      itemCount: _captains.length,
      itemBuilder: (context, index) {
        final captain = _captains[index];
        return ListTile(
          title: Text(captain.name),
          subtitle: Text(
            'نسبة الزيادة: ${(captain.bonusPercent * 100).toInt()}%',
          ),
          trailing: IconButton(
            onPressed: () => _deleteItem('captains', captain.id!, captain.name),
            icon: const Icon(Icons.delete_outline, color: Colors.red),
          ),
        );
      },
    );
  }

  Widget _buildWorkersList() {
    final activeWorkers = _workers.where((w) => w.isActive).toList();

    if (activeWorkers.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.groups, size: 80, color: Colors.grey),
            const SizedBox(height: 16),
            const Text('لا توجد عمال', style: TextStyle(color: Colors.grey)),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: _addWorker,
              icon: const Icon(Icons.add),
              label: const Text('إضافة عامل'),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      itemCount: activeWorkers.length,
      itemBuilder: (context, index) {
        final worker = activeWorkers[index];
        return ListTile(
          title: Text(worker.name),
          trailing: IconButton(
            onPressed: () => _deleteItem('workers', worker.id!, worker.name),
            icon: const Icon(Icons.delete_outline, color: Colors.red),
          ),
        );
      },
    );
  }

  Widget _buildFishTypesList() {
    if (_fishTypes.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.set_meal, size: 80, color: Colors.grey),
            const SizedBox(height: 16),
            const Text(
              'لا توجد أنواع سمك',
              style: TextStyle(color: Colors.grey),
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: _addFishType,
              icon: const Icon(Icons.add),
              label: const Text('إضافة نوع سمك'),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      itemCount: _fishTypes.length,
      itemBuilder: (context, index) {
        final fishType = _fishTypes[index];
        return ListTile(
          title: Text(fishType.name),
          subtitle: Text('السعر الافتراضي: ${fishType.defaultPrice} تومان'),
          trailing: IconButton(
            onPressed: () =>
                _deleteItem('fish_types', fishType.id!, fishType.name),
            icon: const Icon(Icons.delete_outline, color: Colors.red),
          ),
        );
      },
    );
  }
}
