import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'adapters/user_adapter.dart';
import 'adapters/prayer_adapters.dart';
import 'models/reminder_settings.dart';
import 'adapters/reminder_settings_adapter.dart';
import 'services/notification_service.dart';
import 'models/user.dart';
import 'models/saved_prayer.dart';
import 'models/favorite_prayer.dart';
import 'models/prayer_history.dart';
import 'services/auth_service.dart';
import 'services/prayer_data_service.dart';
import 'screens/main_app.dart';
import 'services/reminder_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Initialize Hive
  await Hive.initFlutter();
  
  // Register adapters
  Hive.registerAdapter(UserAdapter());
  Hive.registerAdapter(SavedPrayerAdapter());
  Hive.registerAdapter(FavoritePrayerAdapter());
  Hive.registerAdapter(PrayerHistoryAdapter());
  Hive.registerAdapter(ReminderSettingsAdapter());
  
  // Initialize services
  await Future.wait([
    AuthService.ensureInitialized(),
    PrayerDataService.init(),
    NotificationService().init(),
  ]);
  // Apply saved reminder schedules on startup
  final rs = await ReminderService.load();
  await ReminderService.apply(rs);
  
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Đọc Kinh',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.blue),
        useMaterial3: true,
      ),
      home: const MainApp(),
      debugShowCheckedModeBanner: false,
    );
  }
}
