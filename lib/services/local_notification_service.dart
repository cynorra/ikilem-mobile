import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

import '../l10n/app_localizations.dart';

class LocalNotificationService {
  static final FlutterLocalNotificationsPlugin _notificationsPlugin =
      FlutterLocalNotificationsPlugin();

  static Future<void> initialize() async {
    tz.initializeTimeZones();

    const AndroidInitializationSettings initializationSettingsAndroid =
        AndroidInitializationSettings('@drawable/ic_stat_notify');

    const InitializationSettings initializationSettings =
        InitializationSettings(android: initializationSettingsAndroid);

    await _notificationsPlugin.initialize(
      settings: initializationSettings,
    );
  }

  /// Her gün sabit saatte tekrarlayan yerel bildirim kurar
  static Future<void> scheduleDailyNotifications() async {
    final l10n = AppLocalizations.current();

    // 1. Öğle Bildirimi (12:00)
    await _notificationsPlugin.zonedSchedule(
      id: 0,
      title: l10n.notifDailyTitle,
      body: l10n.notifDailyBody,
      scheduledDate: _nextInstanceOfTime(12, 0),
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          'daily_dilemma_channel',
          l10n.notifDailyChannelName,
          channelDescription: l10n.notifDailyChannelDesc,
          importance: Importance.high,
          priority: Priority.high,
        ),
      ),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      matchDateTimeComponents: DateTimeComponents.time,
    );

    // 2. Gece Kapanış / Streak Hatırlatıcısı (22:30)
    await _notificationsPlugin.zonedSchedule(
      id: 1,
      title: l10n.notifStreakTitle,
      body: l10n.notifStreakBody,
      scheduledDate: _nextInstanceOfTime(22, 30),
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          'streak_reminder_channel',
          l10n.notifStreakChannelName,
          channelDescription: l10n.notifStreakChannelDesc,
          importance: Importance.defaultImportance,
          priority: Priority.defaultPriority,
        ),
      ),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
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
