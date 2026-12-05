/// Hafta kimliği: haftanın pazartesi gününün 'yyyy-MM-dd' tarihi.
class WeekUtil {
  static String weekId(String date) {
    final d = DateTime.parse(date);
    final monday = d.subtract(Duration(days: d.weekday - 1));
    String two(int n) => n.toString().padLeft(2, '0');
    return '${monday.year}-${two(monday.month)}-${two(monday.day)}';
  }
}
