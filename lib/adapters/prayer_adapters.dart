import 'package:hive/hive.dart';
import '../models/saved_prayer.dart';
import '../models/favorite_prayer.dart';
import '../models/prayer_history.dart';

class SavedPrayerAdapter extends TypeAdapter<SavedPrayer> {
  @override
  final int typeId = 1;

  @override
  SavedPrayer read(BinaryReader reader) {
    return SavedPrayer(
      id: reader.readString(),
      userId: reader.readString(),
      prayerTitle: reader.readString(),
      prayerPath: reader.readString(),
      date: reader.readString(),
      savedAt: DateTime.parse(reader.readString()),
    );
  }

  @override
  void write(BinaryWriter writer, SavedPrayer obj) {
    writer.writeString(obj.id);
    writer.writeString(obj.userId);
    writer.writeString(obj.prayerTitle);
    writer.writeString(obj.prayerPath);
    writer.writeString(obj.date);
    writer.writeString(obj.savedAt.toIso8601String());
  }
}

class FavoritePrayerAdapter extends TypeAdapter<FavoritePrayer> {
  @override
  final int typeId = 2;

  @override
  FavoritePrayer read(BinaryReader reader) {
    return FavoritePrayer(
      id: reader.readString(),
      userId: reader.readString(),
      prayerTitle: reader.readString(),
      prayerPath: reader.readString(),
      date: reader.readString(),
      favoritedAt: DateTime.parse(reader.readString()),
    );
  }

  @override
  void write(BinaryWriter writer, FavoritePrayer obj) {
    writer.writeString(obj.id);
    writer.writeString(obj.userId);
    writer.writeString(obj.prayerTitle);
    writer.writeString(obj.prayerPath);
    writer.writeString(obj.date);
    writer.writeString(obj.favoritedAt.toIso8601String());
  }
}

class PrayerHistoryAdapter extends TypeAdapter<PrayerHistory> {
  @override
  final int typeId = 3;

  @override
  PrayerHistory read(BinaryReader reader) {
    return PrayerHistory(
      id: reader.readString(),
      userId: reader.readString(),
      prayerTitle: reader.readString(),
      prayerPath: reader.readString(),
      date: reader.readString(),
      viewedAt: DateTime.parse(reader.readString()),
    );
  }

  @override
  void write(BinaryWriter writer, PrayerHistory obj) {
    writer.writeString(obj.id);
    writer.writeString(obj.userId);
    writer.writeString(obj.prayerTitle);
    writer.writeString(obj.prayerPath);
    writer.writeString(obj.date);
    writer.writeString(obj.viewedAt.toIso8601String());
  }
}

