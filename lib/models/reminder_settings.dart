class ReminderSettings {
  bool enableSang;
  bool enableTruaGioBa;
  bool enableTruaGioSau;
  bool enableTruaGioChin;
  bool enableChieu;
  bool enableToi;
  bool enableSach;

  String timeSang; // HH:mm
  String timeTruaGioBa;
  String timeTruaGioSau;
  String timeTruaGioChin;
  String timeChieu;
  String timeToi;
  String timeSach;

  // Days of week selection (1=Mon ... 7=Sun). Empty => every day
  List<int> daysSang;
  List<int> daysTruaBa;
  List<int> daysTruaSau;
  List<int> daysTruaChin;
  List<int> daysChieu;
  List<int> daysToi;
  List<int> daysSach;

  ReminderSettings({
    this.enableSang = false,
    this.enableTruaGioBa = false,
    this.enableTruaGioSau = false,
    this.enableTruaGioChin = false,
    this.enableChieu = false,
    this.enableToi = false,
    this.enableSach = false,
    this.timeSang = '06:00',
    this.timeTruaGioBa = '09:00',
    this.timeTruaGioSau = '12:00',
    this.timeTruaGioChin = '15:00',
    this.timeChieu = '17:00',
    this.timeToi = '21:00',
    this.timeSach = '23:00',
    this.daysSang = const [],
    this.daysTruaBa = const [],
    this.daysTruaSau = const [],
    this.daysTruaChin = const [],
    this.daysChieu = const [],
    this.daysToi = const [],
    this.daysSach = const [],
  });
}


