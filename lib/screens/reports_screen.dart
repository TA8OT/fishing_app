import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../data/database_helper.dart';
import '../services/profit_calculator.dart';

class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  List<Map<String, dynamic>> _boats = [];
  int? _selectedBoatId;
  DateTime? _startDate;
  DateTime? _endDate;

  Map<String, dynamic>? _reportData;
  bool _isLoading = false;
  bool _hasData = false;

  @override
  void initState() {
    super.initState();
    _loadBoats();
    _setDefaultDates();
  }

  Future<void> _loadBoats() async {
    final dbHelper = DatabaseHelper.instance;
    final db = await dbHelper.database;
    final boatsData = await db.query('boats');
    setState(() {
      _boats = boatsData;
    });
  }

  void _setDefaultDates() {
    setState(() {
      _endDate = DateTime.now();
      _startDate = DateTime(_endDate!.year, _endDate!.month - 1, _endDate!.day);
    });
  }

  Future<void> _generateReport() async {
    if (_selectedBoatId == null) {
      _showError('الرجاء اختيار قارب');
      return;
    }
    if (_startDate == null || _endDate == null) {
      _showError('الرجاء تحديد الفترة');
      return;
    }

    setState(() {
      _isLoading = true;
      _hasData = false;
    });

    final dbHelper = DatabaseHelper.instance;
    final db = await dbHelper.database;

    final query = '''
      SELECT 
        t.id,
        t.start_date,
        t.end_date,
        b.name as boat_name,
        c.name as captain_name,
        s.total_revenue,
        s.total_expenses,
        s.net_revenue,
        s.captain_total,
        s.worker_share_each,
        s.owner_share,
        (SELECT COUNT(*) FROM trip_workers WHERE trip_id = t.id) as workers_count
      FROM trips t
      JOIN boats b ON t.boat_id = b.id
      JOIN captains c ON t.captain_id = c.id
      JOIN settlements s ON t.id = s.trip_id
      WHERE t.boat_id = ? 
        AND t.start_date >= ?
        AND t.end_date <= ?
      ORDER BY t.start_date
    ''';

    final results = await db.rawQuery(query, [
      _selectedBoatId,
      _startDate!.toIso8601String(),
      _endDate!.toIso8601String(),
    ]);

    if (results.isEmpty) {
      setState(() {
        _isLoading = false;
        _hasData = false;
        _reportData = null;
      });
      _showError('لا توجد رحلات في هذه الفترة');
      return;
    }

    // حساب الإجماليات
    int totalRevenue = 0;
    int totalExpenses = 0;
    int totalNetRevenue = 0;
    int totalCaptainShare = 0;
    int totalWorkersShare = 0;
    int totalOwnerShare = 0;

    for (var trip in results) {
      totalRevenue += trip['total_revenue'] as int;
      totalExpenses += trip['total_expenses'] as int;
      totalNetRevenue += trip['net_revenue'] as int;
      totalCaptainShare += trip['captain_total'] as int;
      totalOwnerShare += trip['owner_share'] as int;

      int workersCount = trip['workers_count'] as int;
      int workerShareEach = trip['worker_share_each'] as int;
      totalWorkersShare += workersCount * workerShareEach;
    }

    setState(() {
      _reportData = {
        'trips': results,
        'tripsCount': results.length,
        'totalRevenue': totalRevenue,
        'totalExpenses': totalExpenses,
        'totalNetRevenue': totalNetRevenue,
        'totalCaptainShare': totalCaptainShare,
        'totalWorkersShare': totalWorkersShare,
        'totalOwnerShare': totalOwnerShare,
      };
      _isLoading = false;
      _hasData = true;
    });
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.red),
    );
  }

  String _formatDate(DateTime date) {
    return DateFormat('yyyy/MM/dd', 'ar').format(date);
  }

  @override
  Widget build(BuildContext context) {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text('التقارير والإحصائيات'),
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
      ),
      body: Column(
        children: [
          // نموذج الفلترة
          Container(
            padding: const EdgeInsets.all(16),
            color: isDarkMode ? Colors.grey.shade900 : Colors.grey.shade100,
            child: Column(
              children: [
                // اختيار القارب
                DropdownButtonFormField<int>(
                  value: _selectedBoatId,
                  dropdownColor: isDarkMode
                      ? Colors.grey.shade800
                      : Colors.white,
                  items: [
                    const DropdownMenuItem(
                      value: null,
                      child: Text('اختر القارب'),
                    ),
                    ..._boats.map(
                      (boat) => DropdownMenuItem(
                        value: boat['id'],
                        child: Text(boat['name']),
                      ),
                    ),
                  ],
                  onChanged: (value) {
                    setState(() {
                      _selectedBoatId = value;
                    });
                  },
                  decoration: InputDecoration(
                    labelText: 'القارب',
                    labelStyle: TextStyle(
                      color: isDarkMode ? Colors.white70 : Colors.black87,
                    ),
                    border: const OutlineInputBorder(),
                    filled: true,
                    fillColor: isDarkMode ? Colors.grey.shade800 : Colors.white,
                  ),
                ),
                const SizedBox(height: 12),

                // اختيار الفترة
                Row(
                  children: [
                    Expanded(
                      child: InkWell(
                        onTap: () async {
                          final date = await showDatePicker(
                            context: context,
                            initialDate: _startDate ?? DateTime.now(),
                            firstDate: DateTime(2020),
                            lastDate: DateTime.now(),
                            locale: const Locale('ar', 'SA'),
                          );
                          if (date != null) {
                            setState(() => _startDate = date);
                          }
                        },
                        child: Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: isDarkMode
                                ? Colors.grey.shade800
                                : Colors.white,
                            border: Border.all(
                              color: isDarkMode
                                  ? Colors.grey.shade700
                                  : Colors.grey.shade400,
                            ),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            _startDate != null
                                ? 'من: ${_formatDate(_startDate!)}'
                                : 'من: اختر التاريخ',
                            style: TextStyle(
                              color: isDarkMode ? Colors.white : Colors.black87,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: InkWell(
                        onTap: () async {
                          final date = await showDatePicker(
                            context: context,
                            initialDate: _endDate ?? DateTime.now(),
                            firstDate: DateTime(2020),
                            lastDate: DateTime.now(),
                            locale: const Locale('ar', 'SA'),
                          );
                          if (date != null) {
                            setState(() => _endDate = date);
                          }
                        },
                        child: Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: isDarkMode
                                ? Colors.grey.shade800
                                : Colors.white,
                            border: Border.all(
                              color: isDarkMode
                                  ? Colors.grey.shade700
                                  : Colors.grey.shade400,
                            ),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            _endDate != null
                                ? 'إلى: ${_formatDate(_endDate!)}'
                                : 'إلى: اختر التاريخ',
                            style: TextStyle(
                              color: isDarkMode ? Colors.white : Colors.black87,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // زر التوليد
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: _generateReport,
                    icon: const Icon(Icons.bar_chart),
                    label: const Text('عرض التقرير'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.blue,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),
                ),
              ],
            ),
          ),

          // عرض التقرير
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : !_hasData
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.insert_chart,
                          size: 80,
                          color: isDarkMode
                              ? Colors.grey.shade600
                              : Colors.grey.shade400,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'اختر قارب وفترة لعرض التقرير',
                          style: TextStyle(
                            fontSize: 16,
                            color: isDarkMode
                                ? Colors.grey.shade500
                                : Colors.grey.shade600,
                          ),
                        ),
                      ],
                    ),
                  )
                : SingleChildScrollView(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // البطاقة الإجمالية
                        Card(
                          elevation: 3,
                          color: isDarkMode
                              ? Colors.blue.shade900.withOpacity(0.3)
                              : Colors.blue.shade50,
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              children: [
                                Text(
                                  'ملخص الفترة',
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                    color: isDarkMode
                                        ? Colors.blue.shade200
                                        : Colors.blue.shade900,
                                  ),
                                ),
                                const SizedBox(height: 12),
                                _buildSummaryRow(
                                  'عدد الرحلات',
                                  '${_reportData!['tripsCount']} رحلة',
                                  isDarkMode: isDarkMode,
                                ),
                                _buildSummaryRow(
                                  'إجمالي الإيراد',
                                  ProfitCalculator.formatCurrency(
                                    _reportData!['totalRevenue'],
                                  ),
                                  isDarkMode: isDarkMode,
                                ),
                                _buildSummaryRow(
                                  'إجمالي المصاريف',
                                  ProfitCalculator.formatCurrency(
                                    _reportData!['totalExpenses'],
                                  ),
                                  isDarkMode: isDarkMode,
                                ),
                                const Divider(),
                                _buildSummaryRow(
                                  'صافي الربح الإجمالي',
                                  ProfitCalculator.formatCurrency(
                                    _reportData!['totalNetRevenue'],
                                  ),
                                  isBold: true,
                                  color:
                                      (_reportData!['totalNetRevenue']
                                              as int) >=
                                          0
                                      ? Colors.green
                                      : Colors.red,
                                  isDarkMode: isDarkMode,
                                ),
                              ],
                            ),
                          ),
                        ),

                        const SizedBox(height: 16),

                        // توزيع الأرباح
                        Card(
                          elevation: 3,
                          color: isDarkMode
                              ? Colors.grey.shade800
                              : Colors.white,
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              children: [
                                Text(
                                  'توزيع الأرباح الإجمالي',
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                    color: isDarkMode
                                        ? Colors.white
                                        : Colors.black87,
                                  ),
                                ),
                                const SizedBox(height: 12),
                                _buildSummaryRow(
                                  'حصة النوخذة',
                                  ProfitCalculator.formatCurrency(
                                    _reportData!['totalCaptainShare'],
                                  ),
                                  color: Colors.orange,
                                  isDarkMode: isDarkMode,
                                ),
                                _buildSummaryRow(
                                  'حصة العمال',
                                  ProfitCalculator.formatCurrency(
                                    _reportData!['totalWorkersShare'],
                                  ),
                                  color: Colors.purple,
                                  isDarkMode: isDarkMode,
                                ),
                                _buildSummaryRow(
                                  'حصة صاحب القارب',
                                  ProfitCalculator.formatCurrency(
                                    _reportData!['totalOwnerShare'],
                                  ),
                                  color: Colors.blue,
                                  isBold: true,
                                  isDarkMode: isDarkMode,
                                ),
                              ],
                            ),
                          ),
                        ),

                        const SizedBox(height: 16),

                        // قائمة الرحلات
                        Text(
                          'تفاصيل الرحلات',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: isDarkMode ? Colors.white : Colors.black87,
                          ),
                        ),
                        const SizedBox(height: 8),
                        ...(_reportData!['trips'] as List)
                            .map(
                              (trip) => Card(
                                margin: const EdgeInsets.only(bottom: 8),
                                color: isDarkMode
                                    ? Colors.grey.shade800
                                    : Colors.white,
                                child: ListTile(
                                  title: Text(
                                    '${trip['captain_name']} - ${_formatDate(DateTime.parse(trip['start_date']))}',
                                    style: TextStyle(
                                      color: isDarkMode
                                          ? Colors.white
                                          : Colors.black87,
                                    ),
                                  ),
                                  subtitle: Text(
                                    '${trip['workers_count']} عمال | ${(trip['net_revenue'] as int) >= 0 ? 'ربح' : 'خسارة'}',
                                    style: TextStyle(
                                      color: isDarkMode
                                          ? Colors.grey.shade400
                                          : Colors.grey.shade600,
                                    ),
                                  ),
                                  trailing: Text(
                                    ProfitCalculator.formatCurrency(
                                      trip['owner_share'],
                                    ),
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: isDarkMode
                                          ? Colors.blue.shade300
                                          : Colors.blue,
                                    ),
                                  ),
                                ),
                              ),
                            )
                            .toList(),
                      ],
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryRow(
    String label,
    String value, {
    bool isBold = false,
    Color? color,
    required bool isDarkMode,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
              fontSize: isBold ? 16 : 14,
              color: isDarkMode ? Colors.grey.shade300 : Colors.black87,
            ),
          ),
          Text(
            value,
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
}
