import 'package:hive/hive.dart';
import '../models/reminder_settings.dart';

class ReminderSettingsAdapter extends TypeAdapter<ReminderSettings> {
  @override
  final int typeId = 10;

  @override
  ReminderSettings read(BinaryReader reader) {
    final map = Map<int, dynamic>.fromIterables(
      List.generate(21, (i) => i),
      List.generate(21, (i) => null),
    );
    // We will read a count then fields as key-value pairs if present
    final count = reader.readByte();
    for (int i = 0; i < count; i++) {
      final key = reader.readByte();
      map[key] = reader.read();
    }
    return ReminderSettings(
      enableSang: map[0] ?? false,
      enableTruaGioBa: map[1] ?? false,
      enableTruaGioSau: map[2] ?? false,
      enableTruaGioChin: map[3] ?? false,
      enableChieu: map[4] ?? false,
      enableToi: map[5] ?? false,
      enableSach: map[6] ?? false,
      timeSang: map[7] ?? '06:00',
      timeTruaGioBa: map[8] ?? '09:00',
      timeTruaGioSau: map[9] ?? '12:00',
      timeTruaGioChin: map[10] ?? '15:00',
      timeChieu: map[11] ?? '17:00',
      timeToi: map[12] ?? '21:00',
      timeSach: map[13] ?? '23:00',
      daysSang: (map[14]?.cast<int>()) ?? <int>[],
      daysTruaBa: (map[15]?.cast<int>()) ?? <int>[],
      daysTruaSau: (map[16]?.cast<int>()) ?? <int>[],
      daysTruaChin: (map[17]?.cast<int>()) ?? <int>[],
      daysChieu: (map[18]?.cast<int>()) ?? <int>[],
      daysToi: (map[19]?.cast<int>()) ?? <int>[],
      daysSach: (map[20]?.cast<int>()) ?? <int>[],
    );
  }

  @override
  void write(BinaryWriter writer, ReminderSettings obj) {
    writer
      ..writeByte(21)
      ..writeByte(0)
      ..write(obj.enableSang)
      ..writeByte(1)
      ..write(obj.enableTruaGioBa)
      ..writeByte(2)
      ..write(obj.enableTruaGioSau)
      ..writeByte(3)
      ..write(obj.enableTruaGioChin)
      ..writeByte(4)
      ..write(obj.enableChieu)
      ..writeByte(5)
      ..write(obj.enableToi)
      ..writeByte(6)
      ..write(obj.enableSach)
      ..writeByte(7)
      ..write(obj.timeSang)
      ..writeByte(8)
      ..write(obj.timeTruaGioBa)
      ..writeByte(9)
      ..write(obj.timeTruaGioSau)
      ..writeByte(10)
      ..write(obj.timeTruaGioChin)
      ..writeByte(11)
      ..write(obj.timeChieu)
      ..writeByte(12)
      ..write(obj.timeToi)
      ..writeByte(13)
      ..write(obj.timeSach)
      ..writeByte(14)
      ..write(obj.daysSang)
      ..writeByte(15)
      ..write(obj.daysTruaBa)
      ..writeByte(16)
      ..write(obj.daysTruaSau)
      ..writeByte(17)
      ..write(obj.daysTruaChin)
      ..writeByte(18)
      ..write(obj.daysChieu)
      ..writeByte(19)
      ..write(obj.daysToi)
      ..writeByte(20)
      ..write(obj.daysSach);
  }
}


