import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

class LocalNotificationService {
  static final FlutterLocalNotificationsPlugin _notificationsPlugin =
      FlutterLocalNotificationsPlugin();

  static Future<void> initialize() async {
    tz.initializeTimeZones();

    const AndroidInitializationSettings initializationSettingsAndroid =
        AndroidInitializationSettings('@mipmap/ic_launcher');

    const InitializationSettings initializationSettings =
        InitializationSettings(android: initializationSettingsAndroid);

    await _notificationsPlugin.initialize(
      settings: initializationSettings,
    );
  }

  /// Her gün sabit saatte tekrarlayan yerel bildirim kurar
  static Future<void> scheduleDailyNotifications() async {
    // 1. Öğle Bildirimi (12:00)
    await _notificationsPlugin.zonedSchedule(
      id: 0,
      title: 'Bugünün İkilemi Yayında! ⚡',
      body: 'İnsanların %70\'i aynı tarafta birleşti. Sen çoğunlukta mısın?',
      scheduledDate: _nextInstanceOfTime(12, 0),
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails(
          'daily_dilemma_channel',
          'Günlük İkilemler',
          channelDescription: 'Her gün 12:00 soru bildirimi',
          importance: Importance.high,
          priority: Priority.high,
        ),
      ),
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      matchDateTimeComponents: DateTimeComponents.time,
    );

    // 2. Gece Kapanış / Streak Hatırlatıcısı (22:30)
    await _notificationsPlugin.zonedSchedule(
      id: 1,
      title: 'Serin Bozulmak Üzere! ⏳',
      body:
          'Günün sorusu 1.5 saat sonra kapanıyor. Streak\'ini korumak için 30 saniyen var.',
      scheduledDate: _nextInstanceOfTime(22, 30),
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails(
          'streak_reminder_channel',
          'Seri Hatırlatıcıları',
          channelDescription: 'Gece kapanış uyarısı',
          importance: Importance.defaultImportance,
          priority: Priority.defaultPriority,
        ),
      ),
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      matchDateTimeComponents: DateTimeComponents.time,
    );
  }

  static tz.TZDateTime _nextInstanceOfTime(int hour, int minute) {
    final tz.Location location = tz.getLocation('Europe/Istanbul');
    final tz.TZDateTime now = tz.TZDateTime.now(location);
    tz.TZDateTime scheduledDate =
        tz.TZDateTime(location, now.year, now.month, now.day, hour, minute);

    if (scheduledDate.isBefore(now)) {
      scheduledDate = scheduledDate.add(const Duration(days: 1));
    }
    return scheduledDate;
  }
}
