import 'package:hive_flutter/hive_flutter.dart';
import '../models/saved_prayer.dart';
import '../models/favorite_prayer.dart';
import '../models/prayer_history.dart';

class PrayerDataService {
  static const String _savedBoxName = 'saved_prayers';
  static const String _favoriteBoxName = 'favorite_prayers';
  static const String _historyBoxName = 'prayer_history';
  static Box<SavedPrayer>? _savedBox;
  static Box<FavoritePrayer>? _favoriteBox;
  static Box<PrayerHistory>? _historyBox;

  static Future<void> init() async {
    _savedBox = await Hive.openBox<SavedPrayer>(_savedBoxName);
    _favoriteBox = await Hive.openBox<FavoritePrayer>(_favoriteBoxName);
    _historyBox = await Hive.openBox<PrayerHistory>(_historyBoxName);
  }

  // Saved Prayers
  static Future<void> savePrayer({
    required String userId,
    required String prayerTitle,
    required String prayerPath,
    required String date,
  }) async {
    if (_savedBox == null) await init();

    // Check if already saved
    try {
      final existing = _savedBox!.values.firstWhere(
        (p) => p.userId == userId && p.prayerPath == prayerPath,
      );
      throw Exception('Bài kinh đã được lưu');
    } catch (e) {
      if (e.toString().contains('đã được lưu')) rethrow;
    }

    final savedPrayer = SavedPrayer(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      userId: userId,
      prayerTitle: prayerTitle,
      prayerPath: prayerPath,
      date: date,
      savedAt: DateTime.now(),
    );

    await _savedBox!.put(savedPrayer.id, savedPrayer);
  }

  static Future<void> removeSavedPrayer(String prayerId) async {
    if (_savedBox == null) await init();
    await _savedBox!.delete(prayerId);
  }

  static List<SavedPrayer> getSavedPrayers(String userId) {
    if (_savedBox == null) return [];
    return _savedBox!.values.where((p) => p.userId == userId).toList()
      ..sort((a, b) => b.savedAt.compareTo(a.savedAt));
  }

  static bool isPrayerSaved(String userId, String prayerPath) {
    if (_savedBox == null) return false;
    return _savedBox!.values.any(
      (p) => p.userId == userId && p.prayerPath == prayerPath,
    );
  }

  // Favorite Prayers
  static Future<void> favoritePrayer({
    required String userId,
    required String prayerTitle,
    required String prayerPath,
    required String date,
  }) async {
    if (_favoriteBox == null) await init();

    // Check if already favorited
    try {
      final existing = _favoriteBox!.values.firstWhere(
        (p) => p.userId == userId && p.prayerPath == prayerPath,
      );
      throw Exception('Bài kinh đã được yêu thích');
    } catch (e) {
      if (e.toString().contains('đã được yêu thích')) rethrow;
    }

    final favoritePrayer = FavoritePrayer(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      userId: userId,
      prayerTitle: prayerTitle,
      prayerPath: prayerPath,
      date: date,
      favoritedAt: DateTime.now(),
    );

    await _favoriteBox!.put(favoritePrayer.id, favoritePrayer);
  }

  static Future<void> removeFavoritePrayer(String prayerId) async {
    if (_favoriteBox == null) await init();
    await _favoriteBox!.delete(prayerId);
  }

  static List<FavoritePrayer> getFavoritePrayers(String userId) {
    if (_favoriteBox == null) return [];
    return _favoriteBox!.values.where((p) => p.userId == userId).toList()
      ..sort((a, b) => b.favoritedAt.compareTo(a.favoritedAt));
  }

  static bool isPrayerFavorited(String userId, String prayerPath) {
    if (_favoriteBox == null) return false;
    return _favoriteBox!.values.any(
      (p) => p.userId == userId && p.prayerPath == prayerPath,
    );
  }

  // History
  static Future<void> addToHistory({
    required String userId,
    required String prayerTitle,
    required String prayerPath,
    required String date,
  }) async {
    if (_historyBox == null) await init();

    // Remove old entry if exists
    try {
      final existing = _historyBox!.values.firstWhere(
        (p) => p.userId == userId && p.prayerPath == prayerPath,
      );
      await _historyBox!.delete(existing.id);
    } catch (e) {
      // Entry doesn't exist, continue
    }

    // Add new entry
    final history = PrayerHistory(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      userId: userId,
      prayerTitle: prayerTitle,
      prayerPath: prayerPath,
      date: date,
      viewedAt: DateTime.now(),
    );

    await _historyBox!.put(history.id, history);

    // Keep only last 100 entries per user
    final userHistory = _historyBox!.values
        .where((p) => p.userId == userId)
        .toList()
      ..sort((a, b) => b.viewedAt.compareTo(a.viewedAt));

    if (userHistory.length > 100) {
      for (var i = 100; i < userHistory.length; i++) {
        await _historyBox!.delete(userHistory[i].id);
      }
    }
  }

  static List<PrayerHistory> getHistory(String userId) {
    if (_historyBox == null) return [];
    return _historyBox!.values.where((p) => p.userId == userId).toList()
      ..sort((a, b) => b.viewedAt.compareTo(a.viewedAt));
  }

  static Future<void> clearHistory(String userId) async {
    if (_historyBox == null) await init();
    final userHistory = _historyBox!.values.where((p) => p.userId == userId);
    for (var history in userHistory) {
      await _historyBox!.delete(history.id);
    }
  }
}

