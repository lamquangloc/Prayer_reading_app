import 'package:flutter/material.dart';
import '../services/auth_service.dart';
import '../services/prayer_data_service.dart';
import '../services/prayer_service.dart';
import '../models/prayer_data.dart';
import 'reading_page.dart';

class SavedPrayersScreen extends StatefulWidget {
  const SavedPrayersScreen({super.key});

  @override
  State<SavedPrayersScreen> createState() => _SavedPrayersScreenState();
}

class _SavedPrayersScreenState extends State<SavedPrayersScreen> {
  List<dynamic> _savedPrayers = [];

  @override
  void initState() {
    super.initState();
    _loadSavedPrayers();
  }

  Future<void> _loadSavedPrayers() async {
    final user = AuthService.getCurrentUser();
    if (user == null) return;

    setState(() {
      _savedPrayers = PrayerDataService.getSavedPrayers(user.id);
    });
  }

  Future<void> _removeSaved(String prayerId) async {
    await PrayerDataService.removeSavedPrayer(prayerId);
    _loadSavedPrayers();
  }

  Future<void> _openPrayer(dynamic savedPrayer) async {
    try {
      final service = PrayerService();
      final prayer = await service.loadPrayerByPath(
        savedPrayer.prayerPath,
        title: savedPrayer.prayerTitle,
      );
      
      if (prayer == null) {
        throw Exception('Không thể tải bài kinh');
      }
      
      if (mounted) {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => ReadingPage(
              prayer: prayer,
              onBack: () => Navigator.pop(context),
            ),
          ),
        ).then((_) => _loadSavedPrayers());
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Lỗi: ${e.toString()}')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = AuthService.getCurrentUser();
    if (user == null) {
      return const Scaffold(
        body: Center(child: Text('Vui lòng đăng nhập')),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Bài kinh đã lưu'),
      ),
      body: _savedPrayers.isEmpty
          ? const Center(child: Text('Chưa có bài kinh nào được lưu'))
          : RefreshIndicator(
              onRefresh: _loadSavedPrayers,
              child: ListView.builder(
                itemCount: _savedPrayers.length,
                itemBuilder: (context, index) {
                  final saved = _savedPrayers[index];
                  // Format date
                  final parts = saved.date.split('-');
                  final prettyDate = parts.length == 3
                      ? '${parts[2]}/${parts[1]}/${parts[0]}'
                      : saved.date;

                  return ListTile(
                    leading: const Icon(Icons.bookmark, color: Colors.blue),
                    title: Text('${saved.prayerTitle} — $prettyDate'),
                    subtitle: Text('Đã lưu lúc ${saved.savedAt.hour}:${saved.savedAt.minute.toString().padLeft(2, '0')}'),
                    trailing: IconButton(
                      icon: const Icon(Icons.delete),
                      onPressed: () => _removeSaved(saved.id),
                    ),
                    onTap: () => _openPrayer(saved),
                  );
                },
              ),
            ),
    );
  }
}

