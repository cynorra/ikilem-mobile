import 'package:flutter/foundation.dart';

/// Hesap silindiğinde tüm ekranların taze (yeni anonim hesapla) yeniden kurulmasını sağlar.
class AppSession {
  static final ValueNotifier<int> epoch = ValueNotifier<int>(0);

  static void restart() => epoch.value++;
}
