import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import '../models/prayer_type.dart';
import '../models/prayer_data.dart';

class PrayerService {
  static final PrayerService _instance = PrayerService._internal();
  factory PrayerService() => _instance;
  PrayerService._internal();

  /// Get current date in format YYYY-MM-DD
  String getCurrentDate() {
    return DateFormat('yyyy-MM-dd').format(DateTime.now());
  }

  /// Format date for display: 13/10/2025
  String formatDate(String dateStr) {
    final parts = dateStr.split('-');
    if (parts.length == 3) {
      return '${parts[2]}/${parts[1]}/${parts[0]}';
    }
    return dateStr;
  }

  /// Get all available dates (just for October 2025 for now)
  Future<List<String>> getAvailableDates() async {
    final dates = <String>{};
    // Support multiple months (e.g., 10 and 11) based on assets structure
    for (final month in [10, 11]) {
      final mm = month.toString().padLeft(2, '0');
      for (int day = 1; day <= 31; day++) {
        final dateStr = '2025-$mm-${day.toString().padLeft(2, '0')}';
        final base = _khungBaseForDate(dateStr);
        final path = '$base/$dateStr/kinh_sang.txt';
        try {
          await rootBundle.loadString(path);
          dates.add(dateStr);
        } catch (_) {
          // Skip if not found
        }
      }
    }
    return dates.toList()..sort();
  }

  /// Load prayer content by path (for saved/favorite/history)
  Future<PrayerData?> loadPrayerByPath(String path, {String? title}) async {
    try {
      print('Loading prayer from path: $path');
      final content = await rootBundle.loadString(path);
      
      // Extract date and type from path if possible
      String date = '';
      PrayerType type = PrayerType.sang;
      
      // Try to extract date from path (format: assets/.../2025-10-13/...)
      final dateMatch = RegExp(r'(\d{4}-\d{2}-\d{2})').firstMatch(path);
      if (dateMatch != null) {
        date = dateMatch.group(1)!;
      }
      
      // Try to determine type from path
      if (path.contains('kinh_sang')) {
        type = PrayerType.sang;
      } else if (path.contains('kinh_chieu')) {
        type = PrayerType.chieu;
      } else if (path.contains('kinh_sach')) {
        type = PrayerType.sach;
      } else if (path.contains('kinh_toi')) {
        type = PrayerType.toi;
      } else if (path.contains('kinh_trua')) {
        type = PrayerType.trua;
      }
      
      return PrayerData(
        date: date,
        type: type,
        content: content,
        fullPath: path,
        title: title,
      );
    } catch (e) {
      print('Failed to load prayer from path: $path - Error: $e');
      return null;
    }
  }

  /// Load prayer content
  Future<PrayerData?> loadPrayer(String date, PrayerType type) async {
    try {
      String path;
      final base = _khungBaseForDate(date);
      if (type == PrayerType.trua) {
        // Default to gio_sau for trưa
        path = '$base/$date/${type.fileName}/gio_sau.txt';
      } else {
        path = '$base/$date/${type.fileName}';
      }
      
      print('Attempting to load: $path');
      final content = await rootBundle.loadString(path);
      print('Successfully loaded: $path');
      
      return PrayerData(
        date: date,
        type: type,
        content: content,
        fullPath: path,
      );
    } catch (e) {
      print('Failed to load prayer: $date - ${type.displayName}');
      print('Error: $e');
      return null;
    }
  }

  /// Get available prayers for a date
  Future<List<PrayerType>> getAvailablePrayers(String date) async {
    final prayers = <PrayerType>[];
    
    // For now, return all available types for dates that have multiple files
    // Based on file structure, dates 13-31 have all files
    final day = int.parse(date.split('-')[2]);
    
    // Days 13-31 have full set of prayers
    if (day >= 13) {
      return PrayerType.values;
    } else {
      // Days 1-12 only have sang and chieu
      return [PrayerType.sang, PrayerType.chieu];
    }
  }

  // Helpers to construct base paths by date/month
  String _monthTwo(String dateStr) {
    // dateStr format: YYYY-MM-DD
    final parts = dateStr.split('-');
    return parts.length == 3 ? parts[1] : '10';
  }

  String _monthNoLeading(String dateStr) {
    final mm = int.tryParse(_monthTwo(dateStr)) ?? 10;
    return mm.toString();
    
  }

  String _khungBaseForDate(String dateStr) {
    final m = _monthNoLeading(dateStr); // e.g., 10 or 11
    final mm = _monthTwo(dateStr);     // e.g., 10 or 11 with leading zero
    return 'assets/kinh_thang_${m}/assets_khung_thang_${mm}_2025';
  }

  String feastBaseForDate(String dateStr, String collectionFolderNameForMonth) {
    final m = _monthNoLeading(dateStr);
    return 'assets/kinh_thang_${m}/$collectionFolderNameForMonth';
  }
}

