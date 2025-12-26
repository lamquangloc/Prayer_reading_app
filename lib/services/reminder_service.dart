import 'package:hive/hive.dart';
import '../models/reminder_settings.dart';
import 'notification_service.dart';

class ReminderService {
  static const String boxName = 'reminder_settings';
  static const int _idSang = 100;
  static const int _idTruaBa = 101;
  static const int _idTruaSau = 102;
  static const int _idTruaChin = 103;
  static const int _idChieu = 104;
  static const int _idToi = 105;
  static const int _idSach = 106;

  static Future<ReminderSettings> load() async {
    final box = await Hive.openBox<ReminderSettings>(boxName);
    return box.get('settings') ?? ReminderSettings();
  }

  static Future<void> save(ReminderSettings settings) async {
    final box = await Hive.openBox<ReminderSettings>(boxName);
    await box.put('settings', settings);
  }

  static Future<void> apply(ReminderSettings s) async {
    final notif = NotificationService();
    // ignore: avoid_print
    print('📅 Applying reminders ...');
    // Sang
    await _applyDailyOrWeekly(enabled: s.enableSang, time: s.timeSang, days: s.daysSang, baseId: _idSang, title: 'Nhắc đọc Kinh Sáng');
    // Trua
    await _applyDailyOrWeekly(enabled: s.enableTruaGioBa, time: s.timeTruaGioBa, days: s.daysTruaBa, baseId: _idTruaBa, title: 'Nhắc Kinh Trưa - Giờ Ba');
    await _applyDailyOrWeekly(enabled: s.enableTruaGioSau, time: s.timeTruaGioSau, days: s.daysTruaSau, baseId: _idTruaSau, title: 'Nhắc Kinh Trưa - Giờ Sáu');
    await _applyDailyOrWeekly(enabled: s.enableTruaGioChin, time: s.timeTruaGioChin, days: s.daysTruaChin, baseId: _idTruaChin, title: 'Nhắc Kinh Trưa - Giờ Chín');
    // Chieu
    await _applyDailyOrWeekly(enabled: s.enableChieu, time: s.timeChieu, days: s.daysChieu, baseId: _idChieu, title: 'Nhắc đọc Kinh Chiều');
    // Toi
    await _applyDailyOrWeekly(enabled: s.enableToi, time: s.timeToi, days: s.daysToi, baseId: _idToi, title: 'Nhắc đọc Kinh Tối');
    // Sach
    await _applyDailyOrWeekly(enabled: s.enableSach, time: s.timeSach, days: s.daysSach, baseId: _idSach, title: 'Nhắc đọc Kinh Sách');
    await notif.debugPrintPending();
  }

  static Future<void> _applyOne(bool enable, String hmStr, int id, String title) async {
    final notif = NotificationService();
    if (enable) {
      final hm = _parseHM(hmStr);
      await notif.scheduleDaily(id: id, hour: hm[0], minute: hm[1], title: title, body: 'Đến giờ rồi');
    } else {
      await notif.cancel(id);
    }
  }

  static Future<void> _applyDailyOrWeekly({required bool enabled, required String time, required List<int> days, required int baseId, required String title}) async {
    final notif = NotificationService();
    // Clear all potential scheduled ids for this base
    await notif.cancel(baseId);
    notif.cancelFallbackTimer(baseId);
    for (int d = 1; d <= 7; d++) {
      await notif.cancel(baseId * 10 + d);
    }
    if (!enabled) return;
    final hm = _parseHM(time);
    if (days.isEmpty) {
      // ignore: avoid_print
      print('→ schedule DAILY baseId=$baseId at ${time}');
      // If the next fire is within 2 minutes, schedule an additional one-shot to ensure on-time during tests
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day, hm[0], hm[1]);
      final diff = today.difference(now);
      if (diff.inSeconds > 5 && diff.inMinutes <= 2) {
        // ignore: avoid_print
        print('⏳ also schedule one-shot in ${diff.inSeconds}s for testing');
        await notif.scheduleOneShotIn(id: baseId + 1, delay: Duration(seconds: diff.inSeconds), title: title, body: 'Đến giờ rồi');
      }
      // Và luôn cài foreground fallback (<=5 phút) để đảm bảo hiển thị trong debug
      final next = diff.isNegative ? today.add(const Duration(days: 1)) : today;
      notif.scheduleForegroundFallback(id: baseId, when: next, title: title, body: 'Đến giờ rồi');
      await notif.scheduleDaily(id: baseId, hour: hm[0], minute: hm[1], title: title, body: 'Đến giờ rồi');
    } else {
      for (final w in days) {
        // ignore: avoid_print
        print('→ schedule WEEKLY id=${baseId * 10 + w} weekday=$w at ${time}');
        await notif.scheduleWeekly(id: baseId * 10 + w, weekday: w, hour: hm[0], minute: hm[1], title: title, body: 'Đến giờ rồi');
      }
    }
  }

  static List<int> _parseHM(String s) {
    final parts = s.split(':');
    final h = int.tryParse(parts[0]) ?? 0;
    final m = int.tryParse(parts[1]) ?? 0;
    return [h, m];
  }
}


