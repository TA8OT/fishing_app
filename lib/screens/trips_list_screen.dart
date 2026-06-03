import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../data/database_helper.dart';
import '../data/models/trip.dart';
import '../data/models/settlement.dart';
import '../services/profit_calculator.dart';
import 'trip_detail_screen.dart';
import 'add_edit_trip_screen.dart';

class TripsListScreen extends ConsumerStatefulWidget {
  const TripsListScreen({super.key});

  @override
  ConsumerState<TripsListScreen> createState() => _TripsListScreenState();
}

class _TripsListScreenState extends ConsumerState<TripsListScreen> {
  List<Map<String, dynamic>> _tripsWithDetails = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadTrips();
  }

  Future<void> _loadTrips() async {
    setState(() => _isLoading = true);

    final db = DatabaseHelper.instance;

    // جلب جميع الرحلات مع بيانات القارب والنوخذة
    final query = '''
      SELECT 
        t.*,
        b.name as boat_name,
        b.owner_name,
        c.name as captain_name,
        c.bonus_percent,
        s.total_revenue,
        s.total_expenses,
        s.net_revenue,
        s.owner_share,
        s.captain_total,
        s.worker_share_each,
        (SELECT COUNT(*) FROM trip_workers WHERE trip_id = t.id) as workers_count
      FROM trips t
      JOIN boats b ON t.boat_id = b.id
      JOIN captains c ON t.captain_id = c.id
      LEFT JOIN settlements s ON t.id = s.trip_id
      ORDER BY t.start_date DESC
    ''';

    final results = await db.database.then((db) => db.rawQuery(query));

    setState(() {
      _tripsWithDetails = results;
      _isLoading = false;
    });
  }

  Future<void> _deleteTrip(int tripId) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('حذف الرحلة'),
        content: const Text(
          'هل أنت متأكد من حذف هذه الرحلة؟ لا يمكن التراجع عن هذا الإجراء.',
        ),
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
      final db = DatabaseHelper.instance;
      await db.delete('trips', where: 'id = ?', whereArgs: [tripId]);
      await _loadTrips();

      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('تم حذف الرحلة بنجاح')));
      }
    }
  }

  String _formatDate(String dateStr) {
    try {
      final date = DateTime.parse(dateStr);
      return DateFormat('yyyy/MM/dd', 'ar').format(date);
    } catch (e) {
      return dateStr;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('قائمة الرحلات'),
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
        actions: [
          IconButton(onPressed: _loadTrips, icon: const Icon(Icons.refresh)),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _tripsWithDetails.isEmpty
          ? const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.directions_boat, size: 80, color: Colors.grey),
                  SizedBox(height: 16),
                  Text(
                    'لا توجد رحلات مسجلة',
                    style: TextStyle(fontSize: 18, color: Colors.grey),
                  ),
                  SizedBox(height: 8),
                  Text('اضغط على زر + لإضافة رحلة جديدة'),
                ],
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.all(8),
              itemCount: _tripsWithDetails.length,
              itemBuilder: (context, index) {
                final trip = _tripsWithDetails[index];
                final isLoss = (trip['net_revenue'] ?? 0) <= 0;

                return Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  elevation: 2,
                  child: InkWell(
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) =>
                              TripDetailScreen(tripId: trip['id']),
                        ),
                      ).then((_) => _loadTrips());
                    },
                    borderRadius: BorderRadius.circular(12),
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // الصف الأول: اسم القارب والتاريخ
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Text(
                                  trip['boat_name'],
                                  style: const TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: isLoss
                                      ? Colors.red.shade100
                                      : Colors.green.shade100,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  '${_formatDate(trip['start_date'])} - ${_formatDate(trip['end_date'])}',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: isLoss
                                        ? Colors.red.shade900
                                        : Colors.green.shade900,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),

                          // الصف الثاني: النوخذة والعمال
                          Row(
                            children: [
                              Icon(
                                Icons.person,
                                size: 16,
                                color: Colors.grey.shade600,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                'النوخذة: ${trip['captain_name']}',
                                style: TextStyle(
                                  fontSize: 14,
                                  color: Colors.grey.shade700,
                                ),
                              ),
                              const SizedBox(width: 16),
                              Icon(
                                Icons.groups,
                                size: 16,
                                color: Colors.grey.shade600,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                'العمال: ${trip['workers_count']}',
                                style: TextStyle(
                                  fontSize: 14,
                                  color: Colors.grey.shade700,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),

                          // الصف الثالث: الإيرادات
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'الإيراد',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: Colors.grey.shade600,
                                    ),
                                  ),
                                  Text(
                                    ProfitCalculator.formatCurrency(
                                      trip['total_revenue'] ?? 0,
                                    ),
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'المصاريف',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: Colors.grey.shade600,
                                    ),
                                  ),
                                  Text(
                                    ProfitCalculator.formatCurrency(
                                      trip['total_expenses'] ?? 0,
                                    ),
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'صافي الربح',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: Colors.grey.shade600,
                                    ),
                                  ),
                                  Text(
                                    ProfitCalculator.formatCurrency(
                                      trip['net_revenue'] ?? 0,
                                    ),
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: isLoss ? Colors.red : Colors.green,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),

                          // الصف الرابع: حصة صاحب القارب
                          Divider(color: Colors.grey.shade300),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text(
                                'حصة صاحب القارب',
                                style: TextStyle(fontWeight: FontWeight.w500),
                              ),
                              Text(
                                ProfitCalculator.formatCurrency(
                                  trip['owner_share'] ?? 0,
                                ),
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: Colors.blue,
                                ),
                              ),
                            ],
                          ),

                          // زر الحذف
                          Align(
                            alignment: Alignment.centerLeft,
                            child: IconButton(
                              onPressed: () => _deleteTrip(trip['id']),
                              icon: const Icon(
                                Icons.delete_outline,
                                color: Colors.red,
                              ),
                              tooltip: 'حذف الرحلة',
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const AddEditTripScreen()),
          ).then((_) => _loadTrips());
        },
        child: const Icon(Icons.add),
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
      ),
    );
  }
}
