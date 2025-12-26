# Phân Tích Các File Adapters

Tài liệu này giải thích chi tiết từng adapter trong project, cách hoạt động và các dòng code quan trọng.

---

## Tổng Quan về Adapters

### Mục đích:
**Hive TypeAdapters** là các lớp chuyển đổi giữa Dart objects và binary format của Hive database. Hive lưu dữ liệu dưới dạng bytes, nên cần adapter để:
- **Serialize** (write): Chuyển Dart object → bytes
- **Deserialize** (read): Chuyển bytes → Dart object

### Tại sao cần Adapter?
- Hive không tự biết cách serialize các class tùy chỉnh của bạn
- Mỗi loại object cần 1 adapter với `typeId` duy nhất
- Đảm bảo tính nhất quán khi đọc/ghi dữ liệu

### Cách hoạt động:
1. **typeId**: Mỗi adapter có ID duy nhất (0, 1, 2, 3, 10...) để Hive nhận biết loại dữ liệu
2. **read()**: Đọc từng field từ BinaryReader và tạo lại object
3. **write()**: Ghi từng field vào BinaryWriter theo thứ tự cố định

---

## 1. UserAdapter (`lib/adapters/user_adapter.dart`)

### Mục đích:
Chuyển đổi `User` object ↔ bytes để lưu vào Hive box "users".

### typeId: 0

### Model tương ứng:
```3:16:lib/models/user.dart
class User extends HiveObject {
  String id;
  String email;
  String password; // Hashed password
  String username;
  DateTime createdAt;
}
```

### Các dòng code quan trọng:

#### typeId định danh:
```6:6:lib/adapters/user_adapter.dart
final int typeId = 0;
```
- **Ý nghĩa**: ID đầu tiên trong hệ thống, dùng cho User (quan trọng nhất)

#### Đọc từ binary (deserialize):
```9:17:lib/adapters/user_adapter.dart
User read(BinaryReader reader) {
  return User(
    id: reader.readString(),
    email: reader.readString(),
    password: reader.readString(),
    username: reader.readString(),
    createdAt: DateTime.parse(reader.readString()),
  );
}
```
- **Thứ tự đọc**: id → email → password → username → createdAt
- **Lưu ý**: `DateTime` được lưu dưới dạng ISO8601 string (VD: "2025-10-30T14:30:00.000Z")
- `DateTime.parse()` chuyển string → DateTime object

#### Ghi vào binary (serialize):
```20:26:lib/adapters/user_adapter.dart
void write(BinaryWriter writer, User obj) {
  writer.writeString(obj.id);
  writer.writeString(obj.email);
  writer.writeString(obj.password);
  writer.writeString(obj.username);
  writer.writeString(obj.createdAt.toIso8601String());
}
```
- **Thứ tự ghi**: Phải khớp với thứ tự đọc
- `toIso8601String()`: Chuyển DateTime → ISO8601 string

### Lưu ý quan trọng:
- **Password là hashed**: Chỉ lưu hash SHA-256, không phải plaintext
- **Thứ tự fields**: Phải đọc/ghi đúng thứ tự, nếu sai sẽ crash

---

## 2. SavedPrayerAdapter (`lib/adapters/prayer_adapters.dart`)

### Mục đích:
Chuyển đổi `SavedPrayer` object ↔ bytes để lưu bài kinh đã lưu của user.

### typeId: 1

### Model tương ứng:
```3:19:lib/models/saved_prayer.dart
class SavedPrayer extends HiveObject {
  String id;
  String userId;
  String prayerTitle;
  String prayerPath;
  String date;
  DateTime savedAt;
}
```

### Các dòng code quan trọng:

#### typeId:
```8:8:lib/adapters/prayer_adapters.dart
final int typeId = 1;
```

#### Đọc từ binary:
```11:20:lib/adapters/prayer_adapters.dart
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
```
- **Fields**: id, userId (để phân biệt user), prayerTitle, prayerPath (đường dẫn file), date, savedAt (timestamp)

#### Ghi vào binary:
```23:30:lib/adapters/prayer_adapters.dart
void write(BinaryWriter writer, SavedPrayer obj) {
  writer.writeString(obj.id);
  writer.writeString(obj.userId);
  writer.writeString(obj.prayerTitle);
  writer.writeString(obj.prayerPath);
  writer.writeString(obj.date);
  writer.writeString(obj.savedAt.toIso8601String());
}
```

### Mục đích sử dụng:
- Lưu danh sách bài kinh user đã bookmark
- `userId`: Đảm bảo mỗi user chỉ thấy bài kinh của mình

---

## 3. FavoritePrayerAdapter (`lib/adapters/prayer_adapters.dart`)

### Mục đích:
Chuyển đổi `FavoritePrayer` object ↔ bytes để lưu bài kinh yêu thích.

### typeId: 2

### Model tương ứng:
```3:19:lib/models/favorite_prayer.dart
class FavoritePrayer extends HiveObject {
  String id;
  String userId;
  String prayerTitle;
  String prayerPath;
  String date;
  DateTime favoritedAt;
}
```

### Các dòng code quan trọng:

#### typeId:
```35:35:lib/adapters/prayer_adapters.dart
final int typeId = 2;
```

#### Đọc từ binary:
```38:47:lib/adapters/prayer_adapters.dart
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
```
- **Khác SavedPrayer**: Dùng `favoritedAt` thay vì `savedAt`

#### Ghi vào binary:
```50:57:lib/adapters/prayer_adapters.dart
void write(BinaryWriter writer, FavoritePrayer obj) {
  writer.writeString(obj.id);
  writer.writeString(obj.userId);
  writer.writeString(obj.prayerTitle);
  writer.writeString(obj.prayerPath);
  writer.writeString(obj.date);
  writer.writeString(obj.favoritedAt.toIso8601String());
}
```

### So sánh với SavedPrayerAdapter:
- **Cấu trúc giống hệt**, chỉ khác tên class và field timestamp
- Có thể dùng chung logic, nhưng tách riêng để dễ maintain

---

## 4. PrayerHistoryAdapter (`lib/adapters/prayer_adapters.dart`)

### Mục đích:
Chuyển đổi `PrayerHistory` object ↔ bytes để lưu lịch sử xem bài kinh.

### typeId: 3

### Model tương ứng:
```3:19:lib/models/prayer_history.dart
class PrayerHistory extends HiveObject {
  String id;
  String userId;
  String prayerTitle;
  String prayerPath;
  String date;
  DateTime viewedAt;
}
```

### Các dòng code quan trọng:

#### typeId:
```62:62:lib/adapters/prayer_adapters.dart
final int typeId = 3;
```

#### Đọc từ binary:
```65:74:lib/adapters/prayer_adapters.dart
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
```

#### Ghi vào binary:
```77:84:lib/adapters/prayer_adapters.dart
void write(BinaryWriter writer, PrayerHistory obj) {
  writer.writeString(obj.id);
  writer.writeString(obj.userId);
  writer.writeString(obj.prayerTitle);
  writer.writeString(obj.prayerPath);
  writer.writeString(obj.date);
  writer.writeString(obj.viewedAt.toIso8601String());
}
```

### Đặc điểm:
- **Tự động thêm**: Khi user mở bài kinh → tự động lưu vào history
- **Giới hạn**: Chỉ giữ 100 mục gần nhất (logic trong PrayerDataService)

---

## 5. ReminderSettingsAdapter (`lib/adapters/reminder_settings_adapter.dart`)

### Mục đích:
Chuyển đổi `ReminderSettings` object ↔ bytes. **Đây là adapter phức tạp nhất** vì có 21 fields.

### typeId: 10

### Model tương ứng:
```1:50:lib/models/reminder_settings.dart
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
  // ... các time khác ...
  
  List<int> daysSang; // 1=Mon ... 7=Sun. Empty => every day
  // ... các days khác ...
}
```

### Các dòng code quan trọng:

#### typeId:
```6:6:lib/adapters/reminder_settings_adapter.dart
final int typeId = 10;
```
- **Bỏ qua 4-9**: Có thể dự trữ cho các model khác trong tương lai

#### Đọc từ binary (phức tạp):
```9:43:lib/adapters/reminder_settings_adapter.dart
ReminderSettings read(BinaryReader reader) {
  // Tạo map với 21 keys (0-20) và giá trị null
  final map = Map<int, dynamic>.fromIterables(
    List.generate(21, (i) => i),
    List.generate(21, (i) => null),
  );
  // Đọc số lượng fields
  final count = reader.readByte();
  // Đọc từng field theo format: key (byte) + value
  for (int i = 0; i < count; i++) {
    final key = reader.readByte();
    map[key] = reader.read();
  }
  return ReminderSettings(
    enableSang: map[0] ?? false,
    enableTruaGioBa: map[1] ?? false,
    // ... map các fields khác ...
    daysSang: (map[14]?.cast<int>()) ?? <int>[],
    // ...
  );
}
```

**Giải thích cách đọc:**
1. **Tạo map**: Khởi tạo map với 21 keys (0-20), giá trị null
2. **Đọc count**: Số lượng fields sẽ đọc
3. **Đọc key-value pairs**: 
   - Key là byte (0-20)
   - Value được đọc tự động (Hive tự detect type)
4. **Map vào object**: Dùng key để map vào đúng field với giá trị mặc định nếu thiếu

**Ví dụ format binary:**
```
[21, 0, true, 1, false, 7, "06:00", 14, [1,2,3], ...]
 ^   ^  ^    ^  ^     ^  ^       ^  ^  ^
 |   |  |    |  |     |  |       |  |  |
count|  |    |  |     |  |       |  |  List<int>
     key value key  value key   value key value
```

#### Ghi vào binary (phức tạp):
```46:91:lib/adapters/reminder_settings_adapter.dart
void write(BinaryWriter writer, ReminderSettings obj) {
  writer
    ..writeByte(21)      // Số lượng fields
    ..writeByte(0)       // Key cho enableSang
    ..write(obj.enableSang)  // Value
    ..writeByte(1)       // Key cho enableTruaGioBa
    ..write(obj.enableTruaGioBa)  // Value
    // ... tiếp tục cho 21 fields
    ..writeByte(20)      // Key cho daysSach
    ..write(obj.daysSach);  // Value
}
```

**Giải thích cách ghi:**
- Dùng **cascade notation** (`..`) để ghi liên tiếp
- Format: `writeByte(key)` → `write(value)` cho mỗi field
- Key mapping:
  - 0-6: enable flags (bool)
  - 7-13: time strings (String)
  - 14-20: days lists (List<int>)

### Mapping chi tiết:
| Key | Field | Type |
|-----|-------|------|
| 0 | enableSang | bool |
| 1 | enableTruaGioBa | bool |
| 2 | enableTruaGioSau | bool |
| 3 | enableTruaGioChin | bool |
| 4 | enableChieu | bool |
| 5 | enableToi | bool |
| 6 | enableSach | bool |
| 7 | timeSang | String |
| 8 | timeTruaGioBa | String |
| 9 | timeTruaGioSau | String |
| 10 | timeTruaGioChin | String |
| 11 | timeChieu | String |
| 12 | timeToi | String |
| 13 | timeSach | String |
| 14 | daysSang | List<int> |
| 15 | daysTruaBa | List<int> |
| 16 | daysTruaSau | List<int> |
| 17 | daysTruaChin | List<int> |
| 18 | daysChieu | List<int> |
| 19 | daysToi | List<int> |
| 20 | daysSach | List<int> |

### Tại sao dùng key-value format?
- **Tương thích ngược**: Nếu thêm field mới sau này, chỉ cần thêm key mới, không phá vỡ dữ liệu cũ
- **Tiết kiệm dung lượng**: Chỉ ghi fields có giá trị (nhưng code hiện tại ghi hết)
- **Linh hoạt**: Có thể skip fields null (hiện tại không dùng)

---

## Đăng Ký Adapters trong main.dart

### Nơi đăng ký:
```24:28:lib/main.dart
// Register adapters
Hive.registerAdapter(UserAdapter());
Hive.registerAdapter(SavedPrayerAdapter());
Hive.registerAdapter(FavoritePrayerAdapter());
Hive.registerAdapter(PrayerHistoryAdapter());
Hive.registerAdapter(ReminderSettingsAdapter());
```

### Thứ tự quan trọng:
- **Phải đăng ký trước khi mở Hive boxes**
- Nếu thiếu adapter → crash khi đọc dữ liệu cũ
- typeId phải unique trong toàn bộ app

### Lỗi thường gặp:
1. **Chưa đăng ký adapter**: `TypeError: Cannot read property 'read' of undefined`
2. **typeId trùng**: `HiveError: TypeId already registered`
3. **Đọc/ghi sai thứ tự**: Dữ liệu bị lệch, object bị corrupt

---

## Best Practices

### 1. Thứ tự fields phải nhất quán:
```dart
// ✅ ĐÚNG: Đọc và ghi cùng thứ tự
read: id → email → password → username → createdAt
write: id → email → password → username → createdAt

// ❌ SAI: Thứ tự khác nhau
read: id → email → password
write: id → password → email  // Lỗi!
```

### 2. Xử lý nullable fields:
```dart
// Nếu field có thể null
String? optionalField;

// Khi đọc
optionalField: map[5] as String? ?? null,

// Khi ghi
if (obj.optionalField != null) {
  writer.writeByte(5);
  writer.write(obj.optionalField);
}
```

### 3. DateTime serialization:
```dart
// ✅ Dùng ISO8601 string (chuẩn, dễ debug)
createdAt: DateTime.parse(reader.readString())
writer.writeString(obj.createdAt.toIso8601String())

// ❌ Tránh dùng milliseconds (khó debug)
createdAt: DateTime.fromMillisecondsSinceEpoch(reader.readInt())
writer.writeInt(obj.createdAt.millisecondsSinceEpoch)
```

### 4. Versioning cho schema changes:
```dart
// Nếu thêm field mới, dùng key mới (không đổi key cũ)
// ReminderSettingsAdapter: keys 0-20 → thêm key 21 cho field mới
```

---

## Tổng Kết

### typeId Allocation:
- **0**: UserAdapter
- **1**: SavedPrayerAdapter
- **2**: FavoritePrayerAdapter
- **3**: PrayerHistoryAdapter
- **4-9**: Reserved (chưa dùng)
- **10**: ReminderSettingsAdapter

### Phân loại độ phức tạp:
1. **Đơn giản** (String, DateTime): UserAdapter, SavedPrayerAdapter, FavoritePrayerAdapter, PrayerHistoryAdapter
2. **Phức tạp** (21 fields với key-value): ReminderSettingsAdapter

### Pattern chung:
- Tất cả adapters đều implement `TypeAdapter<T>`
- `read()`: Tạo object từ BinaryReader
- `write()`: Ghi object vào BinaryWriter
- typeId unique trong app
- Thứ tự fields phải nhất quán

### Dependencies:
- **hive**: Core adapter interface
- **Models**: User, SavedPrayer, FavoritePrayer, PrayerHistory, ReminderSettings

