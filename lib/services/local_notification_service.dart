import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

import '../l10n/app_localizations.dart';
import '../utils/server_time_util.dart';

class LocalNotificationService {
  static final FlutterLocalNotificationsPlugin _notificationsPlugin =
      FlutterLocalNotificationsPlugin();

  static Future<void> initialize() async {
    tz.initializeTimeZones();

    const AndroidInitializationSettings initializationSettingsAndroid =
        AndroidInitializationSettings('@drawable/ic_stat_notify');

    const InitializationSettings initializationSettings =
        InitializationSettings(android: initializationSettingsAndroid);

    await _notificationsPlugin.initialize(settings: initializationSettings);
  }

  static AndroidFlutterLocalNotificationsPlugin? get _android =>
      _notificationsPlugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();

  /// Bildirimler açık mı (Android 13+ için çalışma zamanı izni dahil).
  static Future<bool> areEnabled() async =>
      (await _android?.areNotificationsEnabled()) ?? false;

  /// Android 13+ bildirim iznini ister; verilmişse true döner.
  static Future<bool> requestPermission() async =>
      (await _android?.requestNotificationsPermission()) ?? false;

  /// İzin sorusunu bir kez, ilk oydan sonra gösterir (kullanıcı değeri görmüşken).
  static const _askedKey = 'notif_permission_asked';
  static Future<bool> shouldAskPermission() async {
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getBool(_askedKey) == true) return false;
    return !(await areEnabled());
  }

  static Future<void> markAsked() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_askedKey, true);
  }

  // Kullanıcı tercihleri (Profil > Bildirimler); varsayılan açık.
  static const _dailyKey = 'notif_daily_enabled';
  static const _streakKey = 'notif_streak_enabled';

  static Future<bool> isDailyEnabled() async =>
      (await SharedPreferences.getInstance()).getBool(_dailyKey) ?? true;
  static Future<bool> isStreakEnabled() async =>
      (await SharedPreferences.getInstance()).getBool(_streakKey) ?? true;

  static Future<void> setDailyEnabled(bool v) async {
    await (await SharedPreferences.getInstance()).setBool(_dailyKey, v);
    await scheduleDailyNotifications();
  }

  static Future<void> setStreakEnabled(bool v) async {
    await (await SharedPreferences.getInstance()).setBool(_streakKey, v);
    await scheduleDailyNotifications();
  }

  /// Her gün sabit saatte tekrarlayan yerel bildirim kurar.
  /// [votedToday] doğruysa 22:30 seri hatırlatıcısı yarına ertelenir; böylece
  /// oyunu çoktan veren kullanıcıyı rahatsız etmez.
  static Future<void> scheduleDailyNotifications({bool? votedToday}) async {
    final l10n = AppLocalizations.current();
    final prefs = await SharedPreferences.getInstance();
    final voted =
        votedToday ??
        prefs.getString('voted_${ServerTimeUtil.getTodayDateString()}') != null;
    final dailyOn = prefs.getBool(_dailyKey) ?? true;
    final streakOn = prefs.getBool(_streakKey) ?? true;

    // 1. Öğle Bildirimi (12:00)
    if (!dailyOn) {
      await _notificationsPlugin.cancel(id: 0);
    } else {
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
    }

    // 2. Gece Kapanış / Streak Hatırlatıcısı (22:30)
    // Eklenti, tekrarlayan (matchDateTimeComponents) alarmlarda tarihi yok sayıp
    // saatin bir sonraki gelişine kurar; "bugünü atla" bu yüzden çalışmaz.
    // Bu yüzden önümüzdeki günler için ayrı tek seferlik alarmlar kurulur ve
    // uygulama her açıldığında / oy verildiğinde yenilenir.
    await _notificationsPlugin.cancel(id: 1); // eski tekrarlayan alarm
    final location = tz.getLocation('Europe/Istanbul');
    final now = tz.TZDateTime.now(location);
    for (var i = 0; i < _streakHorizonDays; i++) {
      final day = now.add(Duration(days: i));
      final at = tz.TZDateTime(location, day.year, day.month, day.day, 22, 30);
      final skip = !streakOn || at.isBefore(now) || (i == 0 && voted);
      if (skip) {
        await _notificationsPlugin.cancel(id: _streakBaseId + i);
        continue;
      }
      await _notificationsPlugin.zonedSchedule(
        id: _streakBaseId + i,
        title: l10n.notifStreakTitle,
        body: l10n.notifStreakBody,
        scheduledDate: at,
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
      );
    }
  }

  static const _streakBaseId = 100;
  static const _streakHorizonDays = 14;

  static tz.TZDateTime _nextInstanceOfTime(int hour, int minute) {
    final tz.Location location = tz.getLocation('Europe/Istanbul');
    final tz.TZDateTime now = tz.TZDateTime.now(location);
    tz.TZDateTime scheduledDate = tz.TZDateTime(
      location,
      now.year,
      now.month,
      now.day,
      hour,
      minute,
    );

    if (scheduledDate.isBefore(now)) {
      scheduledDate = scheduledDate.add(const Duration(days: 1));
    }
    return scheduledDate;
  }
}
