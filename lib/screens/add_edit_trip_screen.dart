import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../data/database_helper.dart';
import '../data/models/boat.dart';
import '../data/models/captain.dart';
import '../data/models/worker.dart';
import '../data/models/fish_type.dart';
import '../data/models/trip.dart';
import '../data/models/trip_catch.dart';
import '../data/models/expense.dart';
import '../data/models/settlement.dart';
import '../services/profit_calculator.dart';

class AddEditTripScreen extends ConsumerStatefulWidget {
  final int? tripId; // إذا كان موجوداً، يعني تعديل
  const AddEditTripScreen({super.key, this.tripId});

  @override
  ConsumerState<AddEditTripScreen> createState() => _AddEditTripScreenState();
}

class _AddEditTripScreenState extends ConsumerState<AddEditTripScreen> {
  final _formKey = GlobalKey<FormState>();

  // الحقول الأساسية
  int? _selectedBoatId;
  int? _selectedCaptainId;
  List<int> _selectedWorkerIds = [];
  DateTime? _startDate;
  DateTime? _endDate;
  String _notes = '';

  // الصيد (أصناف متعددة)
  List<TripCatch> _catches = [];
  final List<FishType> _fishTypes = [];

  // المصاريف
  int _totalExpenses = 0;
  bool _useDetailedExpenses = false;
  final Map<String, int> _detailedExpenses = {
    'fuel': 0, // بنزين
    'bait': 0, // طعم
    'ice': 0, // ثلج
    'food': 0, // أكل
    'other': 0, // أخرى
  };

  // قوائم للاختيار
  List<Boat> _boats = [];
  List<Captain> _captains = [];
  List<Worker> _workers = [];

  @override
  void initState() {
    super.initState();
    _loadData();
    if (widget.tripId != null) {
      _loadTripData();
    }
  }

  Future<void> _loadData() async {
    final db = DatabaseHelper.instance;

    // تحميل القوارب
    final boatsData = await db.query('boats');
    setState(() {
      _boats = boatsData.map((e) => Boat.fromMap(e)).toList();
    });

    // تحميل النواخذة
    final captainsData = await db.query('captains');
    setState(() {
      _captains = captainsData.map((e) => Captain.fromMap(e)).toList();
    });

    // تحميل العمال النشطين
    final workersData = await db.query(
      'workers',
      where: 'is_active = ?',
      whereArgs: [1],
    );
    setState(() {
      _workers = workersData.map((e) => Worker.fromMap(e)).toList();
    });

    // تحميل أنواع السمك
    final fishTypesData = await db.query('fish_types');
    setState(() {
      _fishTypes.clear();
      _fishTypes.addAll(fishTypesData.map((e) => FishType.fromMap(e)));
    });
  }

  Future<void> _loadTripData() async {
    // سيتم تنفيذها لاحقاً لتعبئة البيانات عند التعديل
  }

  void _addFishCatch() {
    if (_fishTypes.isEmpty) {
      _showError('الرجاء إضافة أنواع السمك أولاً من الإعدادات');
      return;
    }

    // متغيرات مؤقتة للحوار
    FishType? selectedType = _fishTypes.first;
    double quantity = 0;
    int price = selectedType.defaultPrice;

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('إضافة صنف سمك'),
        content: StatefulBuilder(
          builder: (context, setStateDialog) {
            return Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // اختيار نوع السمك
                DropdownButtonFormField<FishType>(
                  value: selectedType,
                  decoration: const InputDecoration(
                    labelText: 'نوع السمك',
                    border: OutlineInputBorder(),
                  ),
                  items: _fishTypes.map((type) {
                    return DropdownMenuItem(
                      value: type,
                      child: Text(type.name),
                    );
                  }).toList(),
                  onChanged: (value) {
                    if (value != null) {
                      setStateDialog(() {
                        selectedType = value;
                        price = value.defaultPrice;
                      });
                    }
                  },
                ),
                const SizedBox(height: 16),

                // الكمية
                TextFormField(
                  decoration: const InputDecoration(
                    labelText: 'الكمية (كجم)',
                    border: OutlineInputBorder(),
                    hintText: 'مثال: 1500',
                  ),
                  keyboardType: TextInputType.number,
                  onChanged: (value) {
                    quantity = double.tryParse(value) ?? 0;
                  },
                ),
                const SizedBox(height: 16),

                // السعر
                TextFormField(
                  decoration: const InputDecoration(
                    labelText: 'السعر (تومان/كجم)',
                    border: OutlineInputBorder(),
                    hintText: 'مثال: 250000',
                  ),
                  keyboardType: TextInputType.number,
                  initialValue: price.toString(),
                  onChanged: (value) {
                    price = int.tryParse(value) ?? 0;
                  },
                ),
              ],
            );
          },
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('إلغاء'),
          ),
          ElevatedButton(
            onPressed: () {
              // التحقق من صحة البيانات
              if (selectedType == null) {
                _showError('الرجاء اختيار نوع السمك');
                return;
              }
              if (quantity <= 0) {
                _showError('الرجاء إدخال كمية صحيحة');
                return;
              }
              if (price <= 0) {
                _showError('الرجاء إدخال سعر صحيح');
                return;
              }

              // إضافة الصيد إلى القائمة
              setState(() {
                _catches.add(
                  TripCatch(
                    tripId: 0, // مؤقت، سيتم تعيينه لاحقاً
                    fishTypeId: selectedType!.id!,
                    quantityKg: quantity,
                    pricePerKg: price,
                  ),
                );
              });

              Navigator.pop(context);

              // عرض رسالة تأكيد
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('تم إضافة ${selectedType!.name} بنجاح'),
                  duration: const Duration(seconds: 1),
                ),
              );
            },
            child: const Text('إضافة'),
          ),
        ],
      ),
    );
  }

  void _removeFishCatch(int index) {
    setState(() {
      _catches.removeAt(index);
    });
  }

  void _calculateAndSave() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedBoatId == null) {
      _showError('الرجاء اختيار القارب');
      return;
    }
    if (_selectedCaptainId == null) {
      _showError('الرجاء اختيار النوخذة');
      return;
    }
    if (_selectedWorkerIds.isEmpty) {
      _showError('الرجاء اختيار عامل واحد على الأقل');
      return;
    }
    if (_startDate == null || _endDate == null) {
      _showError('الرجاء تحديد تاريخ البداية والنهاية');
      return;
    }
    if (_catches.isEmpty) {
      _showError('الرجاء إضافة صنف سمك واحد على الأقل');
      return;
    }

    // حساب إجمالي المصاريف
    int totalExpenses = _useDetailedExpenses
        ? _detailedExpenses.values.fold(0, (sum, value) => sum + value)
        : _totalExpenses;

    if (totalExpenses == 0) {
      _showError('الرجاء إدخال المصاريف');
      return;
    }

    // الحصول على نسبة زيادة النوخذة
    final captain = _captains.firstWhere((c) => c.id == _selectedCaptainId);

    // حساب التوزيع
    final settlement = ProfitCalculator.calculate(
      tripId: 0, // مؤقت، سيتم تعيينه بعد الحفظ
      catches: _catches,
      totalExpenses: totalExpenses,
      workersCount: _selectedWorkerIds.length,
      captainBonusPercent: captain.bonusPercent,
    );

    // عرض نتيجة الحساب قبل الحفظ
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('نتيجة الحساب'),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildResultRow('إجمالي الإيراد', settlement.totalRevenue),
              _buildResultRow('إجمالي المصاريف', settlement.totalExpenses),
              const Divider(),
              _buildResultRow(
                'صافي الإيراد',
                settlement.netRevenue,
                isBold: true,
              ),
              const Divider(),
              _buildResultRow(
                'حصة النوخذة الأساسية',
                settlement.captainBaseShare,
              ),
              _buildResultRow(
                'زيادة النوخذة (${(captain.bonusPercent * 100).toInt()}%)',
                settlement.captainBonus,
              ),
              _buildResultRow(
                'إجمالي النوخذة',
                settlement.captainTotal,
                isBold: true,
              ),
              _buildResultRow(
                'حصة كل عامل',
                settlement.workerShareEach,
                isBold: true,
              ),
              const Divider(),
              _buildResultRow(
                'حصة صاحب القارب',
                settlement.ownerShare,
                isBold: true,
                color: Colors.green,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('إلغاء'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(context);
              await _saveTrip(totalExpenses, settlement);
            },
            child: const Text('حفظ الرحلة'),
          ),
        ],
      ),
    );
  }

  Widget _buildResultRow(
    String label,
    int amount, {
    bool isBold = false,
    Color? color,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
              fontSize: isBold ? 16 : 14,
            ),
          ),
          Text(
            ProfitCalculator.formatCurrency(amount),
            style: TextStyle(
              fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
              color: color,
              fontSize: isBold ? 16 : 14,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _saveTrip(int totalExpenses, Settlement settlement) async {
    final db = DatabaseHelper.instance;

    // 1. حفظ الرحلة
    final trip = Trip(
      boatId: _selectedBoatId!,
      captainId: _selectedCaptainId!,
      startDate: DateFormat('yyyy-MM-dd').format(_startDate!),
      endDate: DateFormat('yyyy-MM-dd').format(_endDate!),
      notes: _notes.isEmpty ? null : _notes,
    );

    final tripId = await db.insert('trips', trip.toMap());

    // 2. حفظ عمال الرحلة
    for (var workerId in _selectedWorkerIds) {
      await db.insert('trip_workers', {
        'trip_id': tripId,
        'worker_id': workerId,
      });
    }

    // 3. حفظ الصيد
    for (var catchItem in _catches) {
      await db.insert('trip_catches', {
        'trip_id': tripId,
        'fish_type_id': catchItem.fishTypeId,
        'quantity_kg': catchItem.quantityKg,
        'price_per_kg': catchItem.pricePerKg,
      });
    }

    // 4. حفظ المصاريف
    await db.insert('expenses', {
      'trip_id': tripId,
      'total_amount': totalExpenses,
      'details': _useDetailedExpenses ? _detailedExpenses.toString() : null,
    });

    // 5. حفظ نتيجة الحساب
    final finalSettlement = Settlement(
      tripId: tripId,
      totalRevenue: settlement.totalRevenue,
      totalExpenses: settlement.totalExpenses,
      netRevenue: settlement.netRevenue,
      halfShare: settlement.halfShare,
      captainBaseShare: settlement.captainBaseShare,
      captainBonus: settlement.captainBonus,
      captainTotal: settlement.captainTotal,
      workerShareEach: settlement.workerShareEach,
      ownerShare: settlement.ownerShare,
    );
    await db.insert('settlements', finalSettlement.toMap());

    if (mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('تم حفظ الرحلة بنجاح')));
      Navigator.pop(context, true);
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
        title: Text(
          widget.tripId == null ? 'إضافة رحلة جديدة' : 'تعديل الرحلة',
        ),
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
      ),
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // اختيار القارب
              DropdownButtonFormField<int>(
                value: _selectedBoatId,
                items: _boats.map((boat) {
                  return DropdownMenuItem(
                    value: boat.id,
                    child: Text('${boat.name} (${boat.ownerName})'),
                  );
                }).toList(),
                onChanged: (value) {
                  setState(() {
                    _selectedBoatId = value;
                  });
                },
                decoration: const InputDecoration(
                  labelText: 'القارب',
                  border: OutlineInputBorder(),
                ),
                validator: (value) =>
                    value == null ? 'الرجاء اختيار القارب' : null,
              ),
              const SizedBox(height: 16),

              // اختيار النوخذة
              DropdownButtonFormField<int>(
                value: _selectedCaptainId,
                items: _captains.map((captain) {
                  return DropdownMenuItem(
                    value: captain.id,
                    child: Text(
                      '${captain.name} (زيادة ${(captain.bonusPercent * 100).toInt()}%)',
                    ),
                  );
                }).toList(),
                onChanged: (value) {
                  setState(() {
                    _selectedCaptainId = value;
                  });
                },
                decoration: const InputDecoration(
                  labelText: 'النوخذة',
                  border: OutlineInputBorder(),
                ),
                validator: (value) =>
                    value == null ? 'الرجاء اختيار النوخذة' : null,
              ),
              const SizedBox(height: 16),

              // اختيار العمال
              Container(
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.grey),
                  borderRadius: BorderRadius.circular(4),
                ),
                padding: const EdgeInsets.all(8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'العمال',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    ..._workers.map((worker) {
                      return CheckboxListTile(
                        title: Text(worker.name),
                        value: _selectedWorkerIds.contains(worker.id),
                        onChanged: (checked) {
                          setState(() {
                            if (checked == true) {
                              _selectedWorkerIds.add(worker.id!);
                            } else {
                              _selectedWorkerIds.remove(worker.id);
                            }
                          });
                        },
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                      );
                    }).toList(),
                    if (_selectedWorkerIds.isEmpty)
                      const Padding(
                        padding: EdgeInsets.all(8),
                        child: Text(
                          'لم يتم اختيار أي عامل',
                          style: TextStyle(color: Colors.red),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // التواريخ
              // التواريخ - نسخة مصححة
              Row(
                children: [
                  Expanded(
                    child: InkWell(
                      onTap: () async {
                        // تأكد من وجود context صحيح
                        if (!mounted) return;

                        final DateTime? picked = await showDatePicker(
                          context: context,
                          initialDate: _startDate ?? DateTime.now(),
                          firstDate: DateTime(2020),
                          lastDate: DateTime.now(),
                          locale: const Locale('ar', 'SA'),
                          builder: (context, child) {
                            // هذا البناء يساعد في حل مشكلة MaterialLocalizations
                            return Theme(
                              data: Theme.of(context).copyWith(
                                colorScheme: const ColorScheme.light(
                                  primary: Colors.blue,
                                  onPrimary: Colors.white,
                                  onSurface: Colors.black,
                                ),
                                dialogBackgroundColor: Colors.white,
                              ),
                              child: child!,
                            );
                          },
                        );
                        if (picked != null && mounted) {
                          setState(() {
                            _startDate = picked;
                            // إذا كان تاريخ النهاية قبل تاريخ البداية، قم بتحديثه
                            if (_endDate != null &&
                                _endDate!.isBefore(picked)) {
                              _endDate = picked;
                            }
                          });
                        }
                      },
                      child: InputDecorator(
                        decoration: const InputDecoration(
                          labelText: 'تاريخ البداية',
                          border: OutlineInputBorder(),
                        ),
                        child: Text(
                          _startDate != null
                              ? DateFormat('yyyy-MM-dd').format(_startDate!)
                              : 'اختر التاريخ',
                          style: const TextStyle(fontSize: 14),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: InkWell(
                      onTap: () async {
                        if (_startDate == null) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                'الرجاء اختيار تاريخ البداية أولاً',
                              ),
                            ),
                          );
                          return;
                        }
                        if (!mounted) return;

                        final DateTime? picked = await showDatePicker(
                          context: context,
                          initialDate: _endDate ?? _startDate!,
                          firstDate: _startDate!,
                          lastDate: DateTime.now(),
                          locale: const Locale('ar', 'SA'),
                          builder: (context, child) {
                            return Theme(
                              data: Theme.of(context).copyWith(
                                colorScheme: const ColorScheme.light(
                                  primary: Colors.blue,
                                  onPrimary: Colors.white,
                                  onSurface: Colors.black,
                                ),
                                dialogBackgroundColor: Colors.white,
                              ),
                              child: child!,
                            );
                          },
                        );
                        if (picked != null && mounted) {
                          setState(() {
                            _endDate = picked;
                          });
                        }
                      },
                      child: InputDecorator(
                        decoration: const InputDecoration(
                          labelText: 'تاريخ النهاية',
                          border: OutlineInputBorder(),
                        ),
                        child: Text(
                          _endDate != null
                              ? DateFormat('yyyy-MM-dd').format(_endDate!)
                              : 'اختر التاريخ',
                          style: const TextStyle(fontSize: 14),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // إدخال الصيد
              const Text(
                'الصيد',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              ..._catches.asMap().entries.map((entry) {
                int index = entry.key;
                TripCatch catchItem = entry.value;
                final fishType = _fishTypes.firstWhere(
                  (t) => t.id == catchItem.fishTypeId,
                );
                return Card(
                  child: ListTile(
                    title: Text(fishType.name),
                    subtitle: Text(
                      '${catchItem.quantityKg} كجم × ${ProfitCalculator.formatCurrency(catchItem.pricePerKg)}',
                    ),
                    trailing: IconButton(
                      icon: const Icon(Icons.delete, color: Colors.red),
                      onPressed: () => _removeFishCatch(index),
                    ),
                  ),
                );
              }).toList(),
              ElevatedButton.icon(
                onPressed: _addFishCatch,
                icon: const Icon(Icons.add),
                label: const Text('إضافة صنف سمك'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.green,
                  foregroundColor: Colors.white,
                ),
              ),
              const SizedBox(height: 16),

              // المصاريف
              const Text(
                'المصاريف',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              SegmentedButton<bool>(
                segments: const [
                  ButtonSegment(value: false, label: Text('إدخال سريع')),
                  ButtonSegment(value: true, label: Text('إدخال تفصيلي')),
                ],
                selected: {_useDetailedExpenses},
                onSelectionChanged: (Set<bool> selection) {
                  setState(() {
                    _useDetailedExpenses = selection.first;
                  });
                },
              ),
              const SizedBox(height: 8),

              if (!_useDetailedExpenses)
                TextFormField(
                  decoration: const InputDecoration(
                    labelText: 'إجمالي المصاريف (تومان)',
                    border: OutlineInputBorder(),
                  ),
                  keyboardType: TextInputType.number,
                  onChanged: (value) {
                    _totalExpenses = int.tryParse(value) ?? 0;
                  },
                  validator: (value) {
                    if (value == null || value.isEmpty)
                      return 'الرجاء إدخال المصاريف';
                    return null;
                  },
                )
              else
                Column(
                  children: [
                    _buildExpenseField('بنزين', 'fuel'),
                    _buildExpenseField('طعم', 'bait'),
                    _buildExpenseField('ثلج', 'ice'),
                    _buildExpenseField('أكل', 'food'),
                    _buildExpenseField('أخرى', 'other'),
                  ],
                ),
              const SizedBox(height: 16),

              // ملاحظات
              TextFormField(
                decoration: const InputDecoration(
                  labelText: 'ملاحظات (اختياري)',
                  border: OutlineInputBorder(),
                ),
                maxLines: 3,
                onChanged: (value) {
                  _notes = value;
                },
              ),
              const SizedBox(height: 24),

              // زر الحفظ
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _calculateAndSave,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.blue,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                  ),
                  child: const Text(
                    'حساب وحفظ',
                    style: TextStyle(fontSize: 18),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildExpenseField(String label, String key) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: TextFormField(
        decoration: InputDecoration(
          labelText: label,
          border: const OutlineInputBorder(),
        ),
        keyboardType: TextInputType.number,
        onChanged: (value) {
          setState(() {
            _detailedExpenses[key] = int.tryParse(value) ?? 0;
          });
        },
      ),
    );
  }
}
