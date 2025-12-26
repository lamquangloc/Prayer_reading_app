import 'dart:async';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:timezone/data/latest.dart' as tzdata;

class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  final FlutterLocalNotificationsPlugin _fln = FlutterLocalNotificationsPlugin();
  final Map<int, Timer> _fallbackTimers = {};

  Future<void> init() async {
    tzdata.initializeTimeZones();
    // Set a reasonable default timezone for VN region
    try { tz.setLocalLocation(tz.getLocation('Asia/Ho_Chi_Minh')); } catch (_) {}
    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
    const init = InitializationSettings(android: androidInit);
    await _fln.initialize(init);

    const AndroidNotificationChannel channel = AndroidNotificationChannel(
      'daily_prayer_channel',
      'Nhắc đọc kinh',
      description: 'Thông báo nhắc đọc kinh hằng ngày',
      importance: Importance.high,
    );
    await _fln.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(channel);

    // Request notification permission on Android 13+
    // Android 13+ - request runtime notification permission (API method name may vary by version)
    final androidImpl = _fln.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    try {
      // Newer versions expose this method
      // ignore: deprecated_member_use
      await androidImpl?.requestNotificationsPermission();
    } catch (_) {
      // If not available, skip (permission not required on older Android)
    }
  }

  Future<bool> _areNotificationsEnabled() async {
    try {
      final androidImpl = _fln.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
      final enabled = await androidImpl?.areNotificationsEnabled();
      return enabled ?? true;
    } catch (_) {
      return true;
    }
  }

  Future<void> scheduleDaily({required int id, required int hour, required int minute, required String title, required String body}) async {
    // Debug log
    // ignore: avoid_print
    print('⏰ scheduleDaily(id=$id, time=${hour.toString().padLeft(2,'0')}:${minute.toString().padLeft(2,'0')}, title=$title)');
    if (!await _areNotificationsEnabled()) {
      // ignore: avoid_print
      print('⚠️  Notifications are DISABLED at OS level. Skipping scheduleDaily.');
      return;
    }
    final now = tz.TZDateTime.now(tz.local);
    var scheduled = tz.TZDateTime(tz.local, now.year, now.month, now.day, hour, minute);
    if (scheduled.isBefore(now)) {
      scheduled = scheduled.add(const Duration(days: 1));
    }
    try {
      await _fln.zonedSchedule(
        id,
        title,
        body,
        scheduled,
        const NotificationDetails(
          android: AndroidNotificationDetails('daily_prayer_channel', 'Nhắc đọc kinh', importance: Importance.high),
        ),
        androidAllowWhileIdle: true,
        uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
        matchDateTimeComponents: DateTimeComponents.time,
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      );
      // ignore: avoid_print
      print('✅ exact scheduled daily id=$id at $scheduled');
    } catch (_) {
      // Fallback when exact alarms are not permitted on Android 12+
      await _fln.zonedSchedule(
        id,
        title,
        body,
        scheduled,
        const NotificationDetails(
          android: AndroidNotificationDetails('daily_prayer_channel', 'Nhắc đọc kinh', importance: Importance.high),
        ),
        androidAllowWhileIdle: true,
        uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
        matchDateTimeComponents: DateTimeComponents.time,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      );
      // ignore: avoid_print
      print('ℹ️  fallback to INEXACT for daily id=$id at $scheduled');
    }
  }

  Future<void> scheduleWeekly({required int id, required int weekday, required int hour, required int minute, required String title, required String body}) async {
    final now = tz.TZDateTime.now(tz.local);
    tz.TZDateTime scheduled = tz.TZDateTime(tz.local, now.year, now.month, now.day, hour, minute);
    // Move to the requested weekday
    while (scheduled.weekday != weekday) {
      scheduled = scheduled.add(const Duration(days: 1));
    }
    if (scheduled.isBefore(now)) {
      scheduled = scheduled.add(const Duration(days: 7));
    }
    // Debug log
    // ignore: avoid_print
    print('⏰ scheduleWeekly(id=$id, weekday=$weekday, time=${hour.toString().padLeft(2,'0')}:${minute.toString().padLeft(2,'0')}, title=$title)');
    if (!await _areNotificationsEnabled()) {
      // ignore: avoid_print
      print('⚠️  Notifications are DISABLED at OS level. Skipping scheduleWeekly.');
      return;
    }
    try {
      await _fln.zonedSchedule(
        id,
        title,
        body,
        scheduled,
        const NotificationDetails(
          android: AndroidNotificationDetails('daily_prayer_channel', 'Nhắc đọc kinh', importance: Importance.high),
        ),
        androidAllowWhileIdle: true,
        uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
        matchDateTimeComponents: DateTimeComponents.dayOfWeekAndTime,
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      );
      // ignore: avoid_print
      print('✅ exact scheduled weekly id=$id (weekday=$weekday) at $scheduled');
    } catch (_) {
      await _fln.zonedSchedule(
        id,
        title,
        body,
        scheduled,
        const NotificationDetails(
          android: AndroidNotificationDetails('daily_prayer_channel', 'Nhắc đọc kinh', importance: Importance.high),
        ),
        androidAllowWhileIdle: true,
        uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
        matchDateTimeComponents: DateTimeComponents.dayOfWeekAndTime,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      );
      // ignore: avoid_print
      print('ℹ️  fallback to INEXACT for weekly id=$id (weekday=$weekday) at $scheduled');
    }
  }

  Future<void> debugPrintPending() async {
    final pending = await _fln.pendingNotificationRequests();
    // ignore: avoid_print
    print('🔔 Pending notifications (${pending.length}):');
    for (final p in pending) {
      // ignore: avoid_print
      print(' - id=${p.id}, title=${p.title}, body=${p.body}');
    }
  }

  Future<void> showNow({required int id, required String title, required String body}) async {
    if (!await _areNotificationsEnabled()) {
      // ignore: avoid_print
      print('⚠️  Notifications are DISABLED at OS level. Skipping showNow.');
      return;
    }
    await _fln.show(
      id,
      title,
      body,
      const NotificationDetails(
        android: AndroidNotificationDetails('daily_prayer_channel', 'Nhắc đọc kinh', importance: Importance.high),
      ),
    );
    // ignore: avoid_print
    print('📣 showNow posted id=$id');
  }

  Future<void> scheduleOneShotIn({required int id, required Duration delay, required String title, required String body}) async {
    if (!await _areNotificationsEnabled()) {
      // ignore: avoid_print
      print('⚠️  Notifications are DISABLED at OS level. Skipping scheduleOneShotIn.');
      return;
    }
    final when = tz.TZDateTime.now(tz.local).add(delay);
    // ignore: avoid_print
    print('⏳ scheduleOneShotIn id=$id after ${delay.inSeconds}s at $when');
    try {
      await _fln.zonedSchedule(
        id,
        title,
        body,
        when,
        const NotificationDetails(
          android: AndroidNotificationDetails('daily_prayer_channel', 'Nhắc đọc kinh', importance: Importance.high),
        ),
        androidAllowWhileIdle: true,
        uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      );
    } catch (_) {
      await _fln.zonedSchedule(
        id,
        title,
        body,
        when,
        const NotificationDetails(
          android: AndroidNotificationDetails('daily_prayer_channel', 'Nhắc đọc kinh', importance: Importance.high),
        ),
        androidAllowWhileIdle: true,
        uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      );
    }
  }

  Future<void> cancel(int id) async {
    await _fln.cancel(id);
  }

  void cancelFallbackTimer(int id) {
    _fallbackTimers.remove(id)?.cancel();
  }

  void cancelAllFallbackTimers() {
    for (final t in _fallbackTimers.values) {
      t.cancel();
    }
    _fallbackTimers.clear();
  }

  void scheduleForegroundFallback({required int id, required DateTime when, required String title, required String body}) {
    final now = DateTime.now();
    final diff = when.difference(now);
    if (diff.isNegative) return;
    // Only set a short timer (<= 5 phút) để phục vụ debugging/test trong nền foreground
    if (diff.inMinutes > 5) return;
    // ignore: avoid_print
    print('🕒 Foreground fallback in ${diff.inSeconds}s for id=$id at $when');
    cancelFallbackTimer(id);
    _fallbackTimers[id] = Timer(diff, () {
      // ignore: avoid_print
      print('📣 Foreground fallback firing id=$id');
      showNow(id: id, title: title, body: body);
    });
  }
}


