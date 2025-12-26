enum PrayerType {
  sang('Kinh Sáng', 'kinh_sang.txt', '🌅'),
  chieu('Kinh Chiều', 'kinh_chieu.txt', '🌆'),
  sach('Kinh Sách', 'kinh_sach.txt', '📖'),
  toi('Kinh Tối', 'kinh_toi.txt', '🌙'),
  trua('Kinh Trưa', 'kinh_trua', '☀️');

  final String displayName;
  final String fileName;
  final String emoji;

  const PrayerType(this.displayName, this.fileName, this.emoji);
}

enum NoonPrayerType {
  gioBa('Giờ Ba', 'gio_ba.txt'),
  gioSau('Giờ Sáu', 'gio_sau.txt'),
  gioChin('Giờ Chín', 'gio_chin.txt');

  final String displayName;
  final String fileName;

  const NoonPrayerType(this.displayName, this.fileName);
}

enum PrayerCollection {
  assetsKhung('Khung Tháng', 'assets_khung_thang_10_2025'),
  leKinhCongGiao('Lễ Kinh Công Giáo', 'le_kinh_cong_giao_thang_10_2025'),
  leNhoCongGiao('Lễ Nhỏ Công Giáo', 'le_nho_cong_giao_thang_10_2025'),
  leTrongTonGiao('Lễ Trọng Tôn Giáo', 'le_trong_ton_giao_thang_10_2025');

  final String displayName;
  final String folderName;

  const PrayerCollection(this.displayName, this.folderName);
}
