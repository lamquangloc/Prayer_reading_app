import 'package:hive/hive.dart';

class PrayerHistory extends HiveObject {
  String id;
  String userId;
  String prayerTitle;
  String prayerPath;
  String date;
  DateTime viewedAt;

  PrayerHistory({
    required this.id,
    required this.userId,
    required this.prayerTitle,
    required this.prayerPath,
    required this.date,
    required this.viewedAt,
  });
}

