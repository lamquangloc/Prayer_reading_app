import 'package:flutter/material.dart';
import '../services/auth_service.dart';
import '../services/prayer_data_service.dart';
import '../services/prayer_service.dart';
import '../models/prayer_data.dart';
import 'reading_page.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  List<dynamic> _history = [];

  @override
  void initState() {
    super.initState();
    _loadHistory();
  }

  Future<void> _loadHistory() async {
    final user = AuthService.getCurrentUser();
    if (user == null) return;

    setState(() {
      _history = PrayerDataService.getHistory(user.id);
    });
  }

  Future<void> _clearHistory() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Xóa lịch sử'),
        content: const Text('Bạn có chắc muốn xóa toàn bộ lịch sử?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Hủy'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Xóa'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      final user = AuthService.getCurrentUser();
      if (user != null) {
        await PrayerDataService.clearHistory(user.id);
        _loadHistory();
      }
    }
  }

  Future<void> _openPrayer(dynamic history) async {
    try {
      final service = PrayerService();
      final prayer = await service.loadPrayerByPath(
        history.prayerPath,
        title: history.prayerTitle,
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
        ).then((_) => _loadHistory());
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Lỗi: ${e.toString()}')),
        );
      }
    }
  }

  String _formatDateTime(DateTime dateTime) {
    return '${dateTime.day}/${dateTime.month}/${dateTime.year} ${dateTime.hour}:${dateTime.minute.toString().padLeft(2, '0')}';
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
        title: const Text('Lịch sử xem'),
        actions: [
          if (_history.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.delete_sweep),
              tooltip: 'Xóa lịch sử',
              onPressed: _clearHistory,
            ),
        ],
      ),
      body: _history.isEmpty
          ? const Center(child: Text('Chưa có lịch sử'))
          : RefreshIndicator(
              onRefresh: _loadHistory,
              child: ListView.builder(
                itemCount: _history.length,
                itemBuilder: (context, index) {
                  final historyItem = _history[index];
                  // Format date to dd/MM/yyyy
                  final parts = historyItem.date.split('-');
                  final prettyDate = parts.length == 3
                      ? '${parts[2]}/${parts[1]}/${parts[0]}'
                      : historyItem.date;

                  return ListTile(
                    leading: const Icon(Icons.history, color: Colors.orange),
                    title: Text('${historyItem.prayerTitle} — $prettyDate'),
                    subtitle: Text('Xem lúc ${_formatDateTime(historyItem.viewedAt)}'),
                    onTap: () => _openPrayer(historyItem),
                  );
                },
              ),
            ),
    );
  }
}

