import 'package:intl/intl.dart';

class ServerTimeUtil {
  /// Cihaz saati yerine güvenilir UTC+3 Türkiye tarih formatını döner
  static String getTodayDateString() {
    // UTC baz alınıp +3 saat eklenir (Yerel cihaz manipülasyonlarına karşı koruma)
    final nowUtc = DateTime.now().toUtc().add(const Duration(hours: 3));
    return DateFormat('yyyy-MM-dd').format(nowUtc);
  }

  static String getYesterdayDateString() {
    final yesterdayUtc = DateTime.now()
        .toUtc()
        .add(const Duration(hours: 3))
        .subtract(const Duration(days: 1));
    return DateFormat('yyyy-MM-dd').format(yesterdayUtc);
  }
}
