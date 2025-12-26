import 'package:hive/hive.dart';

class SavedPrayer extends HiveObject {
  String id;
  String userId;
  String prayerTitle;
  String prayerPath;
  String date;
  DateTime savedAt;

  SavedPrayer({
    required this.id,
    required this.userId,
    required this.prayerTitle,
    required this.prayerPath,
    required this.date,
    required this.savedAt,
  });
}

