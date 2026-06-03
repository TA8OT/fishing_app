import '../data/models/settlement.dart';
import '../data/models/trip_catch.dart';
import 'package:intl/intl.dart';

class ProfitCalculator {
  /// حساب إجمالي الإيراد من جميع أصناف السمك
  static int calculateTotalRevenue(List<TripCatch> catches) {
    int total = 0;
    for (var catchItem in catches) {
      total += (catchItem.quantityKg * catchItem.pricePerKg).toInt();
    }
    return total;
  }

  /// حساب التوزيع النهائي
  static Settlement calculate({
    required int tripId,
    required List<TripCatch> catches,
    required int totalExpenses,
    required int workersCount,
    required double captainBonusPercent,
  }) {
    // 1. حساب إجمالي الإيراد
    int totalRevenue = calculateTotalRevenue(catches);

    // 2. حساب صافي الإيراد
    int netRevenue = totalRevenue - totalExpenses;

    // 3. حالة الخسارة أو الصفر
    if (netRevenue <= 0) {
      return Settlement(
        tripId: tripId,
        totalRevenue: totalRevenue,
        totalExpenses: totalExpenses,
        netRevenue: netRevenue,
        halfShare: 0,
        captainBaseShare: 0,
        captainBonus: 0,
        captainTotal: 0,
        workerShareEach: 0,
        ownerShare: netRevenue, // صاحب القارب يتحمل الخسارة
      );
    }

    // 4. حساب نصف المبلغ
    int halfShare = netRevenue ~/ 2;

    // 5. عدد الأفراد المستفيدين من النصف الأول (النوخذة + العمال)
    int totalPeople = workersCount + 1;

    // 6. الحصة الأساسية لكل فرد من النصف الأول
    int captainBaseShare = halfShare ~/ totalPeople;
    int workerShareEach = halfShare ~/ totalPeople;

    // 7. زيادة النوخذة حسب العقد (من النصف الثاني)
    int captainBonus = (captainBaseShare * captainBonusPercent).round();

    // 8. إجمالي النوخذة
    int captainTotal = captainBaseShare + captainBonus;

    // 9. حصة صاحب القارب (النصف الثاني كامل - زيادة النوخذة)
    int ownerShare = halfShare - captainBonus;

    return Settlement(
      tripId: tripId,
      totalRevenue: totalRevenue,
      totalExpenses: totalExpenses,
      netRevenue: netRevenue,
      halfShare: halfShare,
      captainBaseShare: captainBaseShare,
      captainBonus: captainBonus,
      captainTotal: captainTotal,
      workerShareEach: workerShareEach,
      ownerShare: ownerShare,
    );
  }

  /// تنسيق الأرقام كعملة (تومان)
  static String formatCurrency(int amount) {
    // إضافة فواصل الآلاف
    final formatter = NumberFormat('#,###', 'en_US');
    return '${formatter.format(amount)} تومان';
  }

  /// تنسيق الأرقام كعملة (ريال - للعرض حسب الحاجة)
  static String formatRial(int amount) {
    final formatter = NumberFormat('#,###', 'en_US');
    return '${formatter.format(amount)} ريال';
  }
}
