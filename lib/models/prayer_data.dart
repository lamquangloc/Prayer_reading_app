import 'prayer_type.dart';

class PrayerData {
  final String date;
  final PrayerType type;
  final String content;
  final String fullPath;
  String? title; // Optional title for display

  PrayerData({
    required this.date,
    required this.type,
    required this.content,
    required this.fullPath,
    this.title,
  });

  // Getter for compatibility
  String get path => fullPath;
  
  // Get title from type if not provided
  String get displayTitle {
    if (title != null && title!.isNotEmpty) {
      return title!;
    }
    return type.displayName;
  }
}

