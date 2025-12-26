import 'package:flutter/material.dart';
import 'home_page.dart';
import 'reading_page.dart';
import 'calendar_page.dart';
import 'user_page.dart';
import '../models/prayer_data.dart';

class MainApp extends StatefulWidget {
  const MainApp({super.key});

  @override
  State<MainApp> createState() => _MainAppState();
}

class _MainAppState extends State<MainApp> {
  int _selectedIndex = 0;
  PrayerData? _selectedPrayer;

  void _onPrayerSelected(PrayerData prayer) {
    setState(() {
      _selectedPrayer = prayer;
      _selectedIndex = 1; // Navigate to reading page
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _selectedIndex,
        children: [
          HomePage(onPrayerSelected: _onPrayerSelected),
          ReadingPage(
            prayer: _selectedPrayer,
            onBack: () => setState(() {
              _selectedIndex = 0;
              _selectedPrayer = null;
            }),
          ),
          const CalendarPage(),
          const UserPage(),
        ],
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _selectedIndex,
        onTap: (index) {
          // When navigating to reading tab without selecting a prayer, keep auto-load
          if (index == 1 && _selectedPrayer == null) {
            // User clicked on "Đọc kinh" tab without selecting a prayer
            // The ReadingPage will auto-load based on time
            setState(() => _selectedIndex = index);
          } else if (index == 1 && _selectedPrayer != null) {
            // User clicked on "Đọc kinh" tab with a selected prayer
            setState(() => _selectedIndex = index);
          } else {
            // Navigate to other tabs
            setState(() => _selectedIndex = index);
          }
        },
        type: BottomNavigationBarType.fixed,
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.home),
            label: 'Trang chủ',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.book),
            label: 'Đọc kinh',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.calendar_today),
            label: 'Lịch',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.person),
            label: 'Tài khoản',
          ),
        ],
      ),
    );
  }
}

