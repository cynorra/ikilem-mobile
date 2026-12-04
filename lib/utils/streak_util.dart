import 'package:intl/intl.dart';

/// Seri (streak) hesaplamaları. Tarihler 'yyyy-MM-dd' (UTC+3 gün) biçimindedir.
class StreakUtil {
  static String previousDay(String date) {
    final d = DateTime.parse(date).subtract(const Duration(days: 1));
    return DateFormat('yyyy-MM-dd').format(d);
  }

  /// Kullanıcı dün veya bugün oy verdiyse seri sürüyordur.
  static bool isAlive(String? lastVoteDate, String today) =>
      lastVoteDate == today || lastVoteDate == previousDay(today);

  /// Ekranda gösterilecek seri: bozulduysa 0.
  static int effective(int streak, String? lastVoteDate, String today) =>
      isAlive(lastVoteDate, today) ? streak : 0;

  /// Seri bozuldu ve kurtarmaya değer (en az 2 gün) mi?
  static bool isRecoverable(int streak, String? lastVoteDate, String today) =>
      streak >= 2 && lastVoteDate != null && !isAlive(lastVoteDate, today);

  /// Yeni oydan sonraki seri değeri.
  static int nextStreak(int streak, String? lastVoteDate, String today) {
    if (lastVoteDate == today) return streak;
    if (lastVoteDate == previousDay(today)) return streak + 1;
    return 1;
  }
}
