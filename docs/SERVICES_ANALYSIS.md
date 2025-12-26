# Phân Tích Các File Service

Tài liệu này giải thích chi tiết từng service trong project, cách hoạt động và các dòng code quan trọng.

---

## 1. AuthService (`lib/services/auth_service.dart`)

### Mục đích:
Quản lý xác thực người dùng: đăng ký, đăng nhập, đăng xuất, cập nhật và xóa tài khoản.

### Cách hoạt động:
- Sử dụng **Hive** để lưu trữ dữ liệu người dùng
- Mã hóa mật khẩu bằng **SHA-256** (không lưu plaintext)
- Lưu trữ session người dùng hiện tại

### Các dòng code quan trọng:

#### Khởi tạo Hive boxes:
```12:15:lib/services/auth_service.dart
static Future<void> init() async {
  _usersBox = await Hive.openBox<User>(_usersBoxName);
  _currentUserBox = await Hive.openBox<String>(_currentUserBoxName);
}
```
- Mở 2 boxes: `users` (lưu danh sách user) và `current_user` (lưu ID của user đang đăng nhập)

#### Mã hóa mật khẩu:
```17:21:lib/services/auth_service.dart
static String _hashPassword(String password) {
  final bytes = utf8.encode(password);
  final digest = sha256.convert(bytes);
  return digest.toString();
}
```
- Chuyển password thành bytes → hash SHA-256 → chuỗi hex
- **Không thể decrypt**, chỉ so sánh hash

#### Đăng ký:
```31:34:lib/services/auth_service.dart
final existingUsers = _usersBox!.values.where((u) => u.email == email);
if (existingUsers.isNotEmpty) {
  throw Exception('Email đã được sử dụng');
}
```
- Kiểm tra email đã tồn tại chưa
- Kiểm tra username trùng lặp (dòng 37-40)
- Tạo user mới với ID = timestamp (dòng 44)
- Lưu vào Hive (dòng 51)

#### Đăng nhập:
```61:65:lib/services/auth_service.dart
final hashedPassword = _hashPassword(password);
final user = _usersBox!.values.firstWhere(
  (u) => u.email == email && u.password == hashedPassword,
  orElse: () => throw Exception('Email hoặc mật khẩu không đúng'),
);
```
- Hash password đầu vào và so sánh với hash trong database
- Nếu khớp, lưu user ID vào `current_user` box (dòng 68)

#### Lấy user hiện tại:
```85:88:lib/services/auth_service.dart
final userId = _currentUserBox!.get('current');
if (userId == null) return null;

return _usersBox!.get(userId);
```
- Đọc ID từ `current_user` → lấy object User từ `users` box

---

## 2. PrayerService (`lib/services/prayer_service.dart`)

### Mục đích:
Xử lý logic tải nội dung bài kinh từ assets, tính toán đường dẫn theo tháng/ngày.

### Cách hoạt động:
- **Singleton pattern**: chỉ có 1 instance duy nhất
- Đọc file `.txt` từ assets folder
- Tự động tính toán tháng từ date string (hỗ trợ tháng 10, 11, ...)

### Các dòng code quan trọng:

#### Lấy ngày hiện tại:
```12:14:lib/services/prayer_service.dart
String getCurrentDate() {
  return DateFormat('yyyy-MM-dd').format(DateTime.now());
}
```
- Format: `2025-11-01`

#### Tính toán đường dẫn theo tháng:
```147:151:lib/services/prayer_service.dart
String _khungBaseForDate(String dateStr) {
  final m = _monthNoLeading(dateStr); // e.g., 10 or 11
  final mm = _monthTwo(dateStr);     // e.g., 10 or 11 with leading zero
  return 'assets/kinh_thang_${m}/assets_khung_thang_${mm}_2025';
}
```
- **Logic quan trọng**: Tách `dateStr` (VD: "2025-11-01") → lấy tháng → tạo path động
- `_monthTwo()`: lấy tháng có số 0 (VD: "11")
- `_monthNoLeading()`: lấy tháng không số 0 (VD: "11") để dùng trong folder name

#### Tải bài kinh:
```89:115:lib/services/prayer_service.dart
Future<PrayerData?> loadPrayer(String date, PrayerType type) async {
  try {
    String path;
    final base = _khungBaseForDate(date);
    if (type == PrayerType.trua) {
      path = '$base/$date/${type.fileName}/gio_sau.txt';
    } else {
      path = '$base/$date/${type.fileName}';
    }
    
    final content = await rootBundle.loadString(path);
    
    return PrayerData(
      date: date,
      type: type,
      content: content,
      fullPath: path,
    );
  } catch (e) {
    return null;
  }
}
```
- Xây dựng path dựa trên `date` và `type`
- Kinh trưa: có subfolder `kinh_trua/gio_ba.txt` (mặc định `gio_sau`)
- Dùng `rootBundle.loadString()` để đọc file từ assets

#### Liệt kê ngày có sẵn:
```26:44:lib/services/prayer_service.dart
Future<List<String>> getAvailableDates() async {
  final dates = <String>{};
  for (final month in [10, 11]) {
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
```
- Thử load `kinh_sang.txt` cho mỗi ngày → nếu thành công thì ngày đó có sẵn
- Hỗ trợ nhiều tháng (hiện tại 10, 11)

---

## 3. PrayerDataService (`lib/services/prayer_data_service.dart`)

### Mục đích:
Quản lý dữ liệu người dùng liên quan đến bài kinh: **đã lưu**, **yêu thích**, **lịch sử xem**.

### Cách hoạt động:
- Dùng **Hive** để lưu SavedPrayer, FavoritePrayer, PrayerHistory
- Mỗi user có dữ liệu riêng (phân biệt bằng `userId`)
- Lịch sử tự động giới hạn 100 mục gần nhất

### Các dòng code quan trọng:

#### Lưu bài kinh:
```29:36:lib/services/prayer_data_service.dart
try {
  final existing = _savedBox!.values.firstWhere(
    (p) => p.userId == userId && p.prayerPath == prayerPath,
  );
  throw Exception('Bài kinh đã được lưu');
} catch (e) {
  if (e.toString().contains('đã được lưu')) rethrow;
}
```
- Kiểm tra đã lưu chưa (dựa trên `userId` + `prayerPath`)
- Nếu chưa có → tạo `SavedPrayer` với ID = timestamp (dòng 40)

#### Yêu thích bài kinh:
```78:86:lib/services/prayer_data_service.dart
try {
  final existing = _favoriteBox!.values.firstWhere(
    (p) => p.userId == userId && p.prayerPath == prayerPath,
  );
  throw Exception('Bài kinh đã được yêu thích');
} catch (e) {
  if (e.toString().contains('đã được yêu thích')) rethrow;
}
```
- Logic tương tự "đã lưu", nhưng lưu vào `favoriteBox`

#### Thêm vào lịch sử:
```127:135:lib/services/prayer_data_service.dart
try {
  final existing = _historyBox!.values.firstWhere(
    (p) => p.userId == userId && p.prayerPath == prayerPath,
  );
  await _historyBox!.delete(existing.id);
} catch (e) {
  // Entry doesn't exist, continue
}
```
- **Logic đặc biệt**: Xóa entry cũ nếu đã có (tránh trùng lặp)
- Sau đó thêm mới vào đầu danh sách

#### Giới hạn lịch sử:
```149:159:lib/services/prayer_data_service.dart
if (userHistory.length > 100) {
  for (var i = 100; i < userHistory.length; i++) {
    await _historyBox!.delete(userHistory[i].id);
  }
}
```
- Chỉ giữ 100 mục gần nhất, xóa phần cũ hơn

---

## 4. SearchService (`lib/services/search_service.dart`)

### Mục đích:
Tìm kiếm bài kinh theo 2 cách:
1. **Tìm theo ngày + loại**: "kinh sáng 24/10"
2. **Tìm theo từ khóa**: tìm trong nội dung

### Cách hoạt động:
- Parse query để phát hiện pattern "kinh [type] [day]/[month]"
- Nếu không match → tìm keyword trong toàn bộ nội dung
- Tính điểm relevance để sắp xếp kết quả

### Các dòng code quan trọng:

#### Pattern matching cho ngày + loại:
```38:41:lib/services/search_service.dart
final prayerTypePattern = RegExp(
  r'kinh\s+(sáng|chiều|sách|tối|trưa)\s+(\d{1,2})\s*[/-]\s*(\d{1,2})',
  caseSensitive: false,
);
```
- Regex bắt: "kinh sáng 24/10", "kinh trưa 15-11", ...
- Group 1: loại kinh (sáng/chiều/...)
- Group 2: ngày
- Group 3: tháng

#### Parse và map loại kinh:
```51:68:lib/services/search_service.dart
switch (typeName.toLowerCase()) {
  case 'sáng':
    type = PrayerType.sang;
    break;
  case 'chiều':
    type = PrayerType.chieu;
    break;
  // ... các case khác
}
```
- Chuyển tên tiếng Việt → enum `PrayerType`

#### Tìm theo từ khóa:
```293:295:lib/services/search_service.dart
bool _containsKeyword(String content, String keyword) {
  return content.toLowerCase().contains(keyword.toLowerCase());
}
```
- So sánh không phân biệt hoa thường

#### Tính điểm relevance:
```318:332:lib/services/search_service.dart
double _calculateRelevance(String content, String keyword) {
  final lowerContent = content.toLowerCase();
  final lowerKeyword = keyword.toLowerCase();
  
  final count = lowerKeyword.allMatches(lowerContent).length;
  
  final frequency = count / (content.length / 1000);
  
  return (frequency * 0.1).clamp(0.0, 1.0);
}
```
- Đếm số lần keyword xuất hiện
- Chuẩn hóa theo độ dài nội dung
- Trả về điểm 0.0-1.0

---

## 5. FeastService (`lib/services/feast_service.dart`)

### Mục đích:
Phát hiện ngày lễ bằng cách kiểm tra sự tồn tại của file trong thư mục lễ.

### Cách hoạt động:
- Kiểm tra 3 thư mục lễ: `le_kinh_cong_giao`, `le_nho_cong_giao`, `le_trong_ton_giao`
- Nếu tìm thấy file `kinh_sang.txt` → đây là ngày lễ
- Tên lễ = dòng đầu tiên của file (nếu có), nếu không → tên mặc định

### Các dòng code quan trọng:

#### Tính toán path động theo tháng:
```12:14:lib/services/feast_service.dart
final parts = ymd.split('-');
final mm = parts.length == 3 ? parts[1] : '10';
final m = int.tryParse(mm)?.toString() ?? mm;
```
- Tách `ymd` (VD: "2025-11-01") → lấy tháng `mm` và `m`

#### Kiểm tra 3 loại lễ:
```15:19:lib/services/feast_service.dart
final paths = <String>[
  'assets/kinh_thang_${m}/le_kinh_cong_giao_thang_${mm}_2025/$ymd/kinh_sang.txt',
  'assets/kinh_thang_${m}/le_nho_cong_giao_thang_${mm}_2025/$ymd/kinh_sang.txt',
  'assets/kinh_thang_${m}/le_trong_ton_giao_thang_${mm}_2025/$ymd/kinh_sang.txt',
];
```
- Tạo 3 path cho 3 loại lễ

#### Lấy tên lễ từ nội dung:
```25:31:lib/services/feast_service.dart
final firstLine = content.split('\n').firstWhere(
  (l) => l.trim().isNotEmpty,
  orElse: () => '',
);
if (firstLine.isNotEmpty) {
  return firstLine.trim();
}
```
- Đọc dòng đầu tiên không rỗng làm tên lễ

---

## 6. ReminderService (`lib/services/reminder_service.dart`)

### Mục đích:
**Business logic layer** cho nhắc nhở đọc kinh. Đọc/lưu settings và chuyển thành lệnh gọi `NotificationService`.

### Cách hoạt động:
- Load/save `ReminderSettings` từ Hive
- `apply()`: dịch settings thành lịch thông báo (daily/weekly)
- Mỗi loại kinh có 1 base ID (100-106)

### Các dòng code quan trọng:

#### Load/Save settings:
```15:23:lib/services/reminder_service.dart
static Future<ReminderSettings> load() async {
  final box = await Hive.openBox<ReminderSettings>(boxName);
  return box.get('settings') ?? ReminderSettings();
}

static Future<void> save(ReminderSettings settings) async {
  final box = await Hive.openBox<ReminderSettings>(boxName);
  await box.put('settings', settings);
}
```
- Load: lấy từ Hive hoặc trả về default
- Save: lưu vào Hive

#### Áp dụng settings:
```30:40:lib/services/reminder_service.dart
await _applyDailyOrWeekly(enabled: s.enableSang, time: s.timeSang, days: s.daysSang, baseId: _idSang, title: 'Nhắc đọc Kinh Sáng');
await _applyDailyOrWeekly(enabled: s.enableTruaGioBa, time: s.timeTruaGioBa, days: s.daysTruaBa, baseId: _idTruaBa, title: 'Nhắc Kinh Trưa - Giờ Ba');
// ... các mốc khác
```
- Gọi `_applyDailyOrWeekly()` cho từng mốc kinh

#### Logic Daily vs Weekly:
```64:86:lib/services/reminder_service.dart
if (days.isEmpty) {
  // DAILY: Lặp mỗi ngày
  print('→ schedule DAILY baseId=$baseId at ${time}');
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day, hm[0], hm[1]);
  final diff = today.difference(now);
  if (diff.inSeconds > 5 && diff.inMinutes <= 2) {
    // Test one-shot trong 2 phút
    await notif.scheduleOneShotIn(...);
  }
  final next = diff.isNegative ? today.add(const Duration(days: 1)) : today;
  notif.scheduleForegroundFallback(...); // Fallback cho debug
  await notif.scheduleDaily(...);
} else {
  // WEEKLY: Lặp theo ngày trong tuần
  for (final w in days) {
    print('→ schedule WEEKLY id=${baseId * 10 + w} weekday=$w at ${time}');
    await notif.scheduleWeekly(id: baseId * 10 + w, weekday: w, ...);
  }
}
```
- **Daily**: `days.isEmpty` → gọi `scheduleDaily()`
- **Weekly**: `days` có giá trị → gọi `scheduleWeekly()` cho mỗi ngày trong tuần
- ID weekly: `baseId * 10 + weekday` (VD: 100*10+1 = 1001 cho Thứ 2 của Kinh Sáng)

#### Test one-shot:
```71:74:lib/services/reminder_service.dart
if (diff.inSeconds > 5 && diff.inMinutes <= 2) {
  print('⏳ also schedule one-shot in ${diff.inSeconds}s for testing');
  await notif.scheduleOneShotIn(...);
}
```
- Nếu lịch đặt trong 2 phút tới → đặt thêm one-shot để test ngay

---

## 7. NotificationService (`lib/services/notification_service.dart`)

### Mục đích:
**Platform layer** để tương tác với hệ thống thông báo Android. Schedule, hiển thị, hủy notifications.

### Cách hoạt động:
- Sử dụng `flutter_local_notifications`
- Hỗ trợ exact/inexact alarms (fallback khi thiếu quyền)
- Có "foreground fallback" timer để test trong debug mode

### Các dòng code quan trọng:

#### Khởi tạo:
```14:21:lib/services/notification_service.dart
tzdata.initializeTimeZones();
try { tz.setLocalLocation(tz.getLocation('Asia/Ho_Chi_Minh')); } catch (_) {}
const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
const init = InitializationSettings(android: androidInit);
await _fln.initialize(init);
```
- Khởi tạo timezone (Asia/Ho_Chi_Minh)
- Tạo notification channel "Nhắc đọc kinh"

#### Schedule daily với fallback:
```67:100:lib/services/notification_service.dart
try {
  await _fln.zonedSchedule(
    ...,
    androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
  );
  print('✅ exact scheduled daily id=$id at $scheduled');
} catch (_) {
  // Fallback khi exact alarm không được phép
  await _fln.zonedSchedule(
    ...,
    androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
  );
  print('ℹ️  fallback to INEXACT for daily id=$id at $scheduled');
}
```
- **Exact**: Chính xác đến phút (cần quyền SCHEDULE_EXACT_ALARM)
- **Inexact**: Android có thể hoãn vài phút → fallback khi thiếu quyền

#### Schedule weekly:
```107:112:lib/services/notification_service.dart
tz.TZDateTime scheduled = tz.TZDateTime(tz.local, now.year, now.month, now.day, hour, minute);
while (scheduled.weekday != weekday) {
  scheduled = scheduled.add(const Duration(days: 1));
}
if (scheduled.isBefore(now)) {
  scheduled = scheduled.add(const Duration(days: 7));
}
```
- Tìm ngày trong tuần phù hợp
- Nếu đã qua → thêm 7 ngày

#### Foreground fallback:
```237:251:lib/services/notification_service.dart
void scheduleForegroundFallback({required int id, required DateTime when, required String title, required String body}) {
  final now = DateTime.now();
  final diff = when.difference(now);
  if (diff.isNegative) return;
  if (diff.inMinutes > 5) return; // Chỉ cho ≤5 phút
  print('🕒 Foreground fallback in ${diff.inSeconds}s for id=$id at $when');
  cancelFallbackTimer(id);
  _fallbackTimers[id] = Timer(diff, () {
    print('📣 Foreground fallback firing id=$id');
    showNow(id: id, title: title, body: body);
  });
}
```
- **Mục đích**: Đảm bảo notification hiện trong debug mode khi app ở foreground
- Tạo `Timer` Dart để gọi `showNow()` đúng thời điểm (thay vì chờ OS)

---

## 8. ReaderSettingsService (`lib/services/reader_settings_service.dart`)

### Mục đích:
Quản lý cài đặt giao diện đọc kinh: màu nền, cỡ chữ, chữ đậm.

### Cách hoạt động:
- Dùng **SharedPreferences** (key-value storage đơn giản)
- Lưu các giá trị số thực (double) và boolean

### Các dòng code quan trọng:

#### Load settings:
```10:16:lib/services/reader_settings_service.dart
Future<ReaderSettings> load() async {
  final prefs = await SharedPreferences.getInstance();
  final bg = prefs.getDouble(_keyBackground) ?? 0.0;
  final size = prefs.getDouble(_keyFontSize) ?? 15.0;
  final bold = prefs.getBool(_keyBold) ?? false;
  return ReaderSettings(backgroundLevel: bg, fontSize: size, isBold: bold);
}
```
- Đọc từ SharedPreferences với giá trị mặc định nếu chưa có

#### Save settings:
```18:23:lib/services/reader_settings_service.dart
Future<void> save(ReaderSettings settings) async {
  final prefs = await SharedPreferences.getInstance();
  await prefs.setDouble(_keyBackground, settings.backgroundLevel);
  await prefs.setDouble(_keyFontSize, settings.fontSize);
  await prefs.setBool(_keyBold, settings.isBold);
}
```
- Lưu từng giá trị vào SharedPreferences

---

## 9. KeyboardService (`lib/services/keyboard_service.dart`)

### Mục đích:
Tương tác với native Android để mở bàn phím IME picker hoặc settings.

### Cách hoạt động:
- Dùng **MethodChannel** để gọi native code
- Platform: Android MainActivity.java

### Các dòng code quan trọng:

#### Method channel:
```4:4:lib/services/keyboard_service.dart
static const MethodChannel _channel = MethodChannel('com.example.doanmonhocltdd/keyboard');
```
- Định nghĩa channel name để giao tiếp với native

#### Mở IME picker:
```6:10:lib/services/keyboard_service.dart
static Future<void> showInputMethodPicker() async {
  try {
    await _channel.invokeMethod('showInputMethodPicker');
  } catch (_) {}
}
```
- Gọi method native `showInputMethodPicker` → Android hiển thị dialog chọn bàn phím

---

## 10. StorageInfoService (`lib/services/storage_info_service.dart`)

### Mục đích:
Lấy thông tin về đường dẫn storage và danh sách file Hive.

### Cách hoạt động:
- Dùng `path_provider` để lấy thư mục documents
- Liệt kê file `.hive` và `.lock` (database files)

### Các dòng code quan trọng:

#### Lấy đường dẫn storage:
```6:19:lib/services/storage_info_service.dart
static Future<String> getStoragePath() async {
  try {
    if (Platform.isAndroid) {
      final directory = await getApplicationDocumentsDirectory();
      return directory.path;
    } else if (Platform.isIOS) {
      final directory = await getApplicationDocumentsDirectory();
      return directory.path;
    }
    return 'Unknown platform';
  } catch (e) {
    return 'Error: $e';
  }
}
```
- Trả về đường dẫn thư mục documents của app

#### Liệt kê file Hive:
```30:36:lib/services/storage_info_service.dart
final files = dir.listSync()
    .whereType<File>()
    .where((file) => 
        file.path.endsWith('.hive') || 
        file.path.endsWith('.lock'))
    .map((file) => file.path)
    .toList();
```
- Lọc các file có đuôi `.hive` (database) hoặc `.lock` (lock file)

---

## Tổng Kết

### Phân lớp kiến trúc:

1. **Data Layer** (Storage):
   - `AuthService`: Quản lý users
   - `PrayerDataService`: Quản lý saved/favorite/history
   - `ReminderService`: Quản lý reminder settings
   - `ReaderSettingsService`: Quản lý UI settings

2. **Business Logic Layer**:
   - `PrayerService`: Logic tải và xử lý bài kinh
   - `FeastService`: Logic phát hiện ngày lễ
   - `SearchService`: Logic tìm kiếm
   - `ReminderService`: Logic dịch settings → notifications

3. **Platform Layer**:
   - `NotificationService`: Tương tác với Android notifications
   - `KeyboardService`: Tương tác với native Android
   - `StorageInfoService`: Lấy thông tin platform

### Pattern được sử dụng:

- **Singleton**: `PrayerService`, `SearchService`, `NotificationService`
- **Static methods**: `AuthService`, `PrayerDataService`, `ReminderService`
- **Factory pattern**: `PrayerService._internal()`

### Dependencies:

- **Hive**: Local NoSQL database (users, saved, favorite, history, reminders)
- **SharedPreferences**: Key-value storage (reader settings)
- **flutter_local_notifications**: Android notifications
- **timezone**: Timezone handling cho notifications
- **crypto**: SHA-256 password hashing
- **path_provider**: Platform storage paths
