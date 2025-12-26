import 'package:hive/hive.dart';

class FavoritePrayer extends HiveObject {
  String id;
  String userId;
  String prayerTitle;
  String prayerPath;
  String date;
  DateTime favoritedAt;

  FavoritePrayer({
    required this.id,
    required this.userId,
    required this.prayerTitle,
    required this.prayerPath,
    required this.date,
    required this.favoritedAt,
  });
}

