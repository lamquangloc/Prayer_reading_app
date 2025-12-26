import 'package:flutter/material.dart';
import '../services/auth_service.dart';
import '../services/prayer_data_service.dart';
import '../services/prayer_service.dart';
import '../models/prayer_data.dart';
import 'reading_page.dart';

class FavoritePrayersScreen extends StatefulWidget {
  const FavoritePrayersScreen({super.key});

  @override
  State<FavoritePrayersScreen> createState() => _FavoritePrayersScreenState();
}

class _FavoritePrayersScreenState extends State<FavoritePrayersScreen> {
  List<dynamic> _favoritePrayers = [];

  @override
  void initState() {
    super.initState();
    _loadFavoritePrayers();
  }

  Future<void> _loadFavoritePrayers() async {
    final user = AuthService.getCurrentUser();
    if (user == null) return;

    setState(() {
      _favoritePrayers = PrayerDataService.getFavoritePrayers(user.id);
    });
  }

  Future<void> _removeFavorite(String prayerId) async {
    await PrayerDataService.removeFavoritePrayer(prayerId);
    _loadFavoritePrayers();
  }

  Future<void> _openPrayer(dynamic favoritePrayer) async {
    try {
      final service = PrayerService();
      final prayer = await service.loadPrayerByPath(
        favoritePrayer.prayerPath,
        title: favoritePrayer.prayerTitle,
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
        ).then((_) => _loadFavoritePrayers());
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
        title: const Text('Bài kinh yêu thích'),
      ),
      body: _favoritePrayers.isEmpty
          ? const Center(child: Text('Chưa có bài kinh yêu thích'))
          : RefreshIndicator(
              onRefresh: _loadFavoritePrayers,
              child: ListView.builder(
                itemCount: _favoritePrayers.length,
                itemBuilder: (context, index) {
                  final favorite = _favoritePrayers[index];
                  final parts = favorite.date.split('-');
                  final prettyDate = parts.length == 3
                      ? '${parts[2]}/${parts[1]}/${parts[0]}'
                      : favorite.date;

                  return ListTile(
                    leading: const Icon(Icons.favorite, color: Colors.red),
                    title: Text('${favorite.prayerTitle} — $prettyDate'),
                    subtitle: Text('Đã thêm lúc ${favorite.favoritedAt.hour}:${favorite.favoritedAt.minute.toString().padLeft(2, '0')}'),
                    trailing: IconButton(
                      icon: const Icon(Icons.delete),
                      onPressed: () => _removeFavorite(favorite.id),
                    ),
                    onTap: () => _openPrayer(favorite),
                  );
                },
              ),
            ),
    );
  }
}

