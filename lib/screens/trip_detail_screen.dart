import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../data/database_helper.dart';
import '../data/models/trip_catch.dart';
import '../data/models/worker.dart';
import '../services/profit_calculator.dart';

class TripDetailScreen extends StatefulWidget {
  final int tripId;
  const TripDetailScreen({super.key, required this.tripId});

  @override
  State<TripDetailScreen> createState() => _TripDetailScreenState();
}

class _TripDetailScreenState extends State<TripDetailScreen> {
  Map<String, dynamic>? _tripData;
  List<TripCatch> _catches = [];
  List<Worker> _workers = [];
  bool _isLoading = true;
  bool _isLoss = false;

  // خريطة لتخزين أسماء أنواع السمك
  Map<int, String> _fishNames = {};

  @override
  void initState() {
    super.initState();
    _loadAllData();
  }

  Future<void> _loadAllData() async {
    setState(() => _isLoading = true);

    final dbHelper = DatabaseHelper.instance;
    final db = await dbHelper.database;

    // 1. جلب بيانات الرحلة الأساسية مع القارب والنوخذة والتسوية
    final tripQuery = '''
      SELECT 
        t.*,
        b.name as boat_name,
        b.owner_name,
        c.name as captain_name,
        c.bonus_percent,
        s.total_revenue,
        s.total_expenses,
        s.net_revenue,
        s.half_share,
        s.captain_base_share,
        s.captain_bonus,
        s.captain_total,
        s.worker_share_each,
        s.owner_share
      FROM trips t
      JOIN boats b ON t.boat_id = b.id
      JOIN captains c ON t.captain_id = c.id
      LEFT JOIN settlements s ON t.id = s.trip_id
      WHERE t.id = ?
    ''';

    final tripResults = await db.rawQuery(tripQuery, [widget.tripId]);

    if (tripResults.isNotEmpty) {
      _tripData = tripResults.first;
      _isLoss = (_tripData!['net_revenue'] ?? 0) <= 0;
    }

    // 2. جلب الصيد في الرحلة
    final catchesQuery = '''
      SELECT tc.*, ft.name as fish_name
      FROM trip_catches tc
      JOIN fish_types ft ON tc.fish_type_id = ft.id
      WHERE tc.trip_id = ?
    ''';

    final catchesResults = await db.rawQuery(catchesQuery, [widget.tripId]);

    // المعالجة الصحيحة لأنواع البيانات
    _catches = catchesResults.map((c) {
      // استخراج القيم مع معالجة null
      final id = c['id'] as int?;
      final tripId = c['trip_id'] as int?;
      final fishTypeId = c['fish_type_id'] as int?;
      final pricePerKg = c['price_per_kg'] as int?;

      // معالجة quantity_kg (قد يكون int أو double)
      double quantityKg = 0.0;
      final quantityRaw = c['quantity_kg'];
      if (quantityRaw is double) {
        quantityKg = quantityRaw;
      } else if (quantityRaw is int) {
        quantityKg = quantityRaw.toDouble();
      } else if (quantityRaw is String) {
        quantityKg = double.tryParse(quantityRaw) ?? 0.0;
      }

      // تخزين اسم السمك في الخريطة
      final fishName = c['fish_name'] as String? ?? 'غير معروف';
      if (fishTypeId != null) {
        _fishNames[fishTypeId] = fishName;
      }

      return TripCatch(
        id: id,
        tripId: tripId ?? widget.tripId,
        fishTypeId: fishTypeId ?? 0,
        quantityKg: quantityKg,
        pricePerKg: pricePerKg ?? 0,
      );
    }).toList();

    // 3. جلب عمال الرحلة
    final workersQuery = '''
      SELECT w.*
      FROM workers w
      JOIN trip_workers tw ON w.id = tw.worker_id
      WHERE tw.trip_id = ?
    ''';

    final workersResults = await db.rawQuery(workersQuery, [widget.tripId]);

    _workers = workersResults.map((w) {
      return Worker(
        id: w['id'] as int?,
        name: w['name'] as String? ?? '',
        isActive: (w['is_active'] as int? ?? 1) == 1,
        createdAt: w['created_at'] as String?,
      );
    }).toList();

    setState(() => _isLoading = false);
  }

  String _formatDate(String dateStr) {
    try {
      final date = DateTime.parse(dateStr);
      return DateFormat('yyyy/MM/dd', 'ar').format(date);
    } catch (e) {
      return dateStr;
    }
  }

  Widget _buildInfoRow(
    String label,
    String value, {
    bool isBold = false,
    Color? color,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 14,
              fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
              color: Colors.grey.shade700,
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: 14,
              fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        children: [
          Container(
            width: 4,
            height: 24,
            color: Colors.blue,
            margin: const EdgeInsets.only(right: 8),
          ),
          Text(
            title,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }

  String _getFishName(int fishTypeId) {
    return _fishNames[fishTypeId] ?? 'نوع غير معروف';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('تفاصيل الرحلة'),
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _tripData == null
          ? const Center(child: Text('الرحلة غير موجودة'))
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // بطاقة المعلومات الأساسية
                  Card(
                    elevation: 2,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      _tripData!['boat_name']?.toString() ?? '',
                                      style: const TextStyle(
                                        fontSize: 22,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      'المالك: ${_tripData!['owner_name']?.toString() ?? ''}',
                                      style: TextStyle(
                                        color: Colors.grey.shade600,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: _isLoss
                                      ? Colors.red.shade100
                                      : Colors.green.shade100,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  _isLoss ? 'خسارة' : 'ربح',
                                  style: TextStyle(
                                    color: _isLoss
                                        ? Colors.red.shade900
                                        : Colors.green.shade900,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const Divider(height: 24),
                          _buildInfoRow(
                            'فترة الرحلة',
                            '${_formatDate(_tripData!['start_date']?.toString() ?? '')} - ${_formatDate(_tripData!['end_date']?.toString() ?? '')}',
                          ),
                          _buildInfoRow(
                            'النوخذة',
                            _tripData!['captain_name']?.toString() ?? '',
                          ),
                          _buildInfoRow(
                            'العمال',
                            _workers.map((w) => w.name).join(' - '),
                          ),
                          if (_tripData!['notes'] != null &&
                              _tripData!['notes'].toString().isNotEmpty)
                            _buildInfoRow(
                              'ملاحظات',
                              _tripData!['notes'].toString(),
                            ),
                        ],
                      ),
                    ),
                  ),

                  // الصيد
                  _buildSectionHeader('الصيد'),
                  Card(
                    elevation: 2,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: _catches.isEmpty
                        ? const Padding(
                            padding: EdgeInsets.all(16),
                            child: Center(child: Text('لا يوجد صيد مسجل')),
                          )
                        : ListView.builder(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            itemCount: _catches.length,
                            itemBuilder: (context, index) {
                              final catchItem = _catches[index];
                              final fishName = _getFishName(
                                catchItem.fishTypeId,
                              );
                              final revenue =
                                  (catchItem.quantityKg * catchItem.pricePerKg)
                                      .toInt();
                              return ListTile(
                                title: Text(fishName),
                                subtitle: Text(
                                  '${catchItem.quantityKg.toStringAsFixed(2)} كجم',
                                ),
                                trailing: Text(
                                  ProfitCalculator.formatCurrency(revenue),
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              );
                            },
                          ),
                  ),

                  // الإيرادات والمصاريف
                  _buildSectionHeader('الحسابات'),
                  Card(
                    elevation: 2,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        children: [
                          _buildInfoRow(
                            'إجمالي الإيراد',
                            ProfitCalculator.formatCurrency(
                              _tripData!['total_revenue'] as int? ?? 0,
                            ),
                            isBold: true,
                          ),
                          _buildInfoRow(
                            'إجمالي المصاريف',
                            ProfitCalculator.formatCurrency(
                              _tripData!['total_expenses'] as int? ?? 0,
                            ),
                            isBold: true,
                          ),
                          const Divider(),
                          _buildInfoRow(
                            'صافي الإيراد',
                            ProfitCalculator.formatCurrency(
                              _tripData!['net_revenue'] as int? ?? 0,
                            ),
                            isBold: true,
                            color: _isLoss ? Colors.red : Colors.green,
                          ),
                          if (!_isLoss) ...[
                            const Divider(),
                            _buildInfoRow(
                              'نصف المبلغ',
                              ProfitCalculator.formatCurrency(
                                _tripData!['half_share'] as int? ?? 0,
                              ),
                            ),
                            const SizedBox(height: 8),
                            _buildInfoRow(
                              'حصة النوخذة الأساسية',
                              ProfitCalculator.formatCurrency(
                                _tripData!['captain_base_share'] as int? ?? 0,
                              ),
                            ),
                            _buildInfoRow(
                              'زيادة النوخذة (${((_tripData!['bonus_percent'] as double? ?? 0) * 100).toInt()}%)',
                              ProfitCalculator.formatCurrency(
                                _tripData!['captain_bonus'] as int? ?? 0,
                              ),
                            ),
                            _buildInfoRow(
                              'إجمالي النوخذة',
                              ProfitCalculator.formatCurrency(
                                _tripData!['captain_total'] as int? ?? 0,
                              ),
                              isBold: true,
                              color: Colors.orange,
                            ),
                            const SizedBox(height: 8),
                            _buildInfoRow(
                              'حصة كل عامل',
                              ProfitCalculator.formatCurrency(
                                _tripData!['worker_share_each'] as int? ?? 0,
                              ),
                              isBold: true,
                              color: Colors.purple,
                            ),
                            const Divider(),
                            _buildInfoRow(
                              'حصة صاحب القارب',
                              ProfitCalculator.formatCurrency(
                                _tripData!['owner_share'] as int? ?? 0,
                              ),
                              isBold: true,
                              color: Colors.blue,
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 80),
                ],
              ),
            ),
    );
  }
}
