import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/prayer_service.dart';
import '../models/prayer_data.dart';
import '../models/prayer_type.dart';
import 'reading_page.dart';

class CalendarPage extends StatefulWidget {
  const CalendarPage({super.key});

  @override
  State<CalendarPage> createState() => _CalendarPageState();
}

class _CalendarPageState extends State<CalendarPage> {
  final PrayerService _service = PrayerService();
  DateTime _selectedMonth = DateTime.now();
  String? _selectedDate;
  List<PrayerData> _selectedDatePrayers = [];
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    // Auto select today's date
    _selectToday();
  }

  void _selectToday() {
    final today = DateTime.now();
    _selectedDate = '${today.year}-${today.month.toString().padLeft(2, '0')}-${today.day.toString().padLeft(2, '0')}';
    _selectedMonth = DateTime(today.year, today.month, 1);
    _loadPrayersForDate(_selectedDate!);
  }

  Future<void> _loadPrayersForDate(String date) async {
    setState(() {
      _isLoading = true;
      _selectedDatePrayers = [];
    });

    try {
      final List<PrayerData> prayers = [];
      
      // Try to load from Khung Tháng
      final khungPrayers = await _service.getAvailablePrayers(date);
      for (final type in khungPrayers) {
        try {
          String path;
          final parts = date.split('-');
          final mm = parts.length == 3 ? parts[1] : '10';
          final m = int.tryParse(mm)?.toString() ?? mm;
          final khungBase = 'assets/kinh_thang_${m}/assets_khung_thang_${mm}_2025';
          // Handle trua (noon prayer) with subfolders
          if (type == PrayerType.trua) {
            path = '$khungBase/$date/${type.fileName}/gio_sau.txt';
          } else {
            path = '$khungBase/$date/${type.fileName}';
          }
          final content = await rootBundle.loadString(path);
          prayers.add(PrayerData(
            date: date,
            type: type,
            content: content,
            fullPath: path,
          ));
        } catch (e) {
          // Ignore
        }
      }

      // Try to load from Le_Kinh_Cong_Giao
      final leKinhDates = ['2025-10-01', '2025-10-18', '2025-10-28'];
      if (leKinhDates.contains(date)) {
        for (final type in khungPrayers) {
          try {
            String path;
            final parts = date.split('-');
            final mm = parts.length == 3 ? parts[1] : '10';
            final m = int.tryParse(mm)?.toString() ?? mm;
            final base = 'assets/kinh_thang_${m}/le_kinh_cong_giao_thang_${mm}_2025';
            if (type == PrayerType.trua) {
              path = '$base/$date/${type.fileName}/gio_sau.txt';
            } else {
              path = '$base/$date/${type.fileName}';
            }
            final content = await rootBundle.loadString(path);
            prayers.add(PrayerData(
              date: date,
              type: type,
              content: content,
              fullPath: path,
            ));
          } catch (e) {
            // Ignore
          }
        }
      }

      // Try to load from Le_Nho_Cong_Giao
      final leNhoDates = ['2025-10-02', '2025-10-04', '2025-10-15', '2025-10-17'];
      if (leNhoDates.contains(date)) {
        for (final type in khungPrayers) {
          try {
            String path;
            final parts = date.split('-');
            final mm = parts.length == 3 ? parts[1] : '10';
            final m = int.tryParse(mm)?.toString() ?? mm;
            final base = 'assets/kinh_thang_${m}/le_nho_cong_giao_thang_${mm}_2025';
            if (type == PrayerType.trua) {
              path = '$base/$date/${type.fileName}/gio_sau.txt';
            } else {
              path = '$base/$date/${type.fileName}';
            }
            final content = await rootBundle.loadString(path);
            prayers.add(PrayerData(
              date: date,
              type: type,
              content: content,
              fullPath: path,
            ));
          } catch (e) {
            // Ignore
          }
        }
      }

      // Try to load from Le_Trong_Ton_Giao
      final leTrongDates = ['2025-10-05', '2025-10-12', '2025-10-19', '2025-10-26', '2025-11-01'];
      if (leTrongDates.contains(date)) {
        for (final type in khungPrayers) {
          try {
            String path;
            final parts = date.split('-');
            final mm = parts.length == 3 ? parts[1] : '10';
            final m = int.tryParse(mm)?.toString() ?? mm;
            final base = 'assets/kinh_thang_${m}/le_trong_ton_giao_thang_${mm}_2025';
            if (type == PrayerType.trua) {
              path = '$base/$date/${type.fileName}/gio_sau.txt';
            } else {
              path = '$base/$date/${type.fileName}';
            }
            final content = await rootBundle.loadString(path);
            prayers.add(PrayerData(
              date: date,
              type: type,
              content: content,
              fullPath: path,
            ));
          } catch (e) {
            // Ignore
          }
        }
      }

      setState(() {
        _selectedDatePrayers = prayers;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Lịch tháng'),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.today),
            onPressed: () => _selectToday(),
            tooltip: 'Về hôm nay',
          ),
          IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: () {
              setState(() {
                _selectedMonth = DateTime(_selectedMonth.year, _selectedMonth.month - 1, 1);
              });
            },
          ),
          IconButton(
            icon: const Icon(Icons.arrow_forward),
            onPressed: () {
              setState(() {
                _selectedMonth = DateTime(_selectedMonth.year, _selectedMonth.month + 1, 1);
              });
            },
          ),
        ],
      ),
      body: Column(
        children: [
          // Calendar
          Container(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                Text(
                  'Tháng ${_selectedMonth.month}/${_selectedMonth.year}',
                  style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 16),
                _buildCalendar(),
              ],
            ),
          ),
          const Divider(height: 1),
          // List of prayers
          Expanded(
            child: _selectedDate != null
                ? _buildPrayersList()
                : const Center(
                    child: Text(
                      'Vui lòng chọn một ngày để xem kinh',
                      style: TextStyle(fontSize: 16, color: Colors.grey),
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildCalendar() {
    final firstDayOfMonth = DateTime(_selectedMonth.year, _selectedMonth.month, 1);
    final lastDayOfMonth = DateTime(_selectedMonth.year, _selectedMonth.month + 1, 0);
    final firstWeekday = firstDayOfMonth.weekday;
    final daysInMonth = lastDayOfMonth.day;

    // Weekday headers
    final weekdays = ['CN', 'T2', 'T3', 'T4', 'T5', 'T6', 'T7'];
    
    return Column(
      children: [
        // Weekday headers
        Row(
          children: weekdays.map((day) {
            return Expanded(
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 8),
                alignment: Alignment.center,
                child: Text(
                  day,
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
                ),
              ),
            );
          }).toList(),
        ),
        // Calendar days
        ...List.generate(6, (weekIndex) {
          if (weekIndex * 7 - firstWeekday + 1 > daysInMonth && weekIndex > 0) {
            return const SizedBox.shrink();
          }
          return Row(
            children: List.generate(7, (dayIndex) {
              final day = weekIndex * 7 + dayIndex - firstWeekday + 1;
              if (day < 1 || day > daysInMonth) {
                return Expanded(child: Container());
              }
              
              final date = '${_selectedMonth.year}-${_selectedMonth.month.toString().padLeft(2, '0')}-${day.toString().padLeft(2, '0')}';
              final isSelected = _selectedDate == date;
              
              return Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(2),
                  child: GestureDetector(
                    onTap: () => _onDateSelected(date),
                    child: Container(
                      height: 40,
                      decoration: BoxDecoration(
                        color: isSelected ? Colors.blue[600] : Colors.transparent,
                        borderRadius: BorderRadius.circular(4),
                        border: Border.all(
                          color: isSelected ? Colors.blue[700]! : Colors.grey[300]!,
                          width: isSelected ? 2 : 1,
                        ),
                      ),
                      child: Center(
                        child: Text(
                          day.toString(),
                          style: TextStyle(
                            color: isSelected ? Colors.white : Colors.black,
                            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                            fontSize: isSelected ? 14 : 13,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              );
            }),
          );
        }),
      ],
    );
  }

  Widget _buildPrayersList() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_selectedDatePrayers.isEmpty) {
      return const Center(
        child: Text(
          'Không có bài kinh trong ngày này',
          style: TextStyle(fontSize: 16, color: Colors.grey),
        ),
      );
    }

    // Split prayers into Kinh ngày and Kinh lễ
    final kinhNgayNormal = _selectedDatePrayers.where((p) => !p.fullPath.contains('le_') && p.type != PrayerType.trua).toList();
    final kinhTrua = _selectedDatePrayers.where((p) => p.type == PrayerType.trua && !p.fullPath.contains('le_')).toList();
    final kinhLe = _selectedDatePrayers.where((p) => p.fullPath.contains('le_')).toList();
    // Separate trua from feast days
    final kinhTruaLe = _selectedDatePrayers.where((p) => p.type == PrayerType.trua && p.fullPath.contains('le_')).toList();

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (kinhNgayNormal.isNotEmpty) ...[
          const Text(
            'Kinh ngày',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.blue),
          ),
          const SizedBox(height: 8),
          ...kinhNgayNormal.map((prayer) => _buildPrayerCard(prayer)),
          const SizedBox(height: 16),
        ],
        if (kinhTrua.isNotEmpty) ...[
          const Text(
            'Kinh Trưa',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.orange),
          ),
          const SizedBox(height: 8),
          Card(
            margin: const EdgeInsets.only(bottom: 16),
            child: ExpansionTile(
              leading: Text(PrayerType.trua.emoji, style: const TextStyle(fontSize: 24)),
              title: Text(
                PrayerType.trua.displayName,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              children: [
                ListTile(
                  dense: true,
                  title: const Text('Giờ Ba'),
                  onTap: () => _loadAndOpenNoonPrayer(NoonPrayerType.gioBa),
                ),
                ListTile(
                  dense: true,
                  title: const Text('Giờ Sáu'),
                  onTap: () => _loadAndOpenNoonPrayer(NoonPrayerType.gioSau),
                ),
                ListTile(
                  dense: true,
                  title: const Text('Giờ Chín'),
                  onTap: () => _loadAndOpenNoonPrayer(NoonPrayerType.gioChin),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
        ],
        if (kinhLe.isNotEmpty) ...[
          const Text(
            'Kinh lễ',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.green),
          ),
          const SizedBox(height: 8),
          // Display regular feast prayers
          ...kinhLe.where((p) => p.type != PrayerType.trua).map((prayer) => _buildPrayerCard(prayer)),
          // Display trua from feast days as ExpansionTile
          if (kinhTruaLe.isNotEmpty)
            Card(
              margin: const EdgeInsets.symmetric(horizontal: 0, vertical: 8),
              child: ExpansionTile(
                leading: Text(PrayerType.trua.emoji, style: const TextStyle(fontSize: 24)),
                title: Text(
                  PrayerType.trua.displayName,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                children: [
                  ListTile(
                    dense: true,
                    title: const Text('Giờ Ba'),
                    onTap: () => _loadAndOpenNoonPrayer(NoonPrayerType.gioBa),
                  ),
                  ListTile(
                    dense: true,
                    title: const Text('Giờ Sáu'),
                    onTap: () => _loadAndOpenNoonPrayer(NoonPrayerType.gioSau),
                  ),
                  ListTile(
                    dense: true,
                    title: const Text('Giờ Chín'),
                    onTap: () => _loadAndOpenNoonPrayer(NoonPrayerType.gioChin),
                  ),
                ],
              ),
            ),
        ],
      ],
    );
  }

  Widget _buildPrayerCard(PrayerData prayer) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: ListTile(
        leading: Text(prayer.type.emoji, style: const TextStyle(fontSize: 24)),
        title: Text(
          prayer.type.displayName,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: _getFeastName(prayer.fullPath).isNotEmpty
            ? Text(_getFeastName(prayer.fullPath))
            : null,
        trailing: const Icon(Icons.arrow_forward_ios),
        onTap: () {
          // Open reading page with full features (TTS and settings)
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => ReadingPageWrapper(prayer: prayer),
            ),
          );
        },
      ),
    );
  }
  
  Future<void> _loadAndOpenNoonPrayer(NoonPrayerType noonType) async {
    if (_selectedDate == null) return;
    
    try {
      String path;
      String collectionFolder;
      final parts = _selectedDate!.split('-');
      final mm = parts.length == 3 ? parts[1] : '10';
      final m = int.tryParse(mm)?.toString() ?? mm;
      collectionFolder = 'assets_khung_thang_${mm}_2025';
      
      // Check if this is a feast day
      final leKinhDates = ['2025-10-01', '2025-10-18', '2025-10-28'];
      final leNhoDates = ['2025-10-02', '2025-10-04', '2025-10-15', '2025-10-17'];
      final leTrongDates = ['2025-10-05', '2025-10-12', '2025-10-19', '2025-10-26', '2025-11-01'];
      
      if (leKinhDates.contains(_selectedDate)) {
        collectionFolder = 'le_kinh_cong_giao_thang_${mm}_2025';
      } else if (leNhoDates.contains(_selectedDate)) {
        collectionFolder = 'le_nho_cong_giao_thang_${mm}_2025';
      } else if (leTrongDates.contains(_selectedDate)) {
        collectionFolder = 'le_trong_ton_giao_thang_${mm}_2025';
      }
      
      final base = 'assets/kinh_thang_${m}/$collectionFolder';
      path = '$base/$_selectedDate/kinh_trua/${noonType.fileName}';
      final content = await rootBundle.loadString(path);
      
      final prayer = PrayerData(
        date: _selectedDate!,
        type: PrayerType.trua,
        content: content,
        fullPath: path,
      );
      
      if (!mounted) return;
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => ReadingPageWrapper(prayer: prayer),
        ),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Không tìm thấy kinh: $e')),
        );
      }
    }
  }

  String _getFeastName(String path) {
    if (path.contains('le_kinh_cong_giao')) {
      return 'Lễ Kinh Công Giáo';
    } else if (path.contains('le_nho_cong_giao')) {
      return 'Lễ Nhỏ Công Giáo';
    } else if (path.contains('le_trong_ton_giao')) {
      return 'Lễ Trọng Tôn Giáo';
    }
    return '';
  }

  Future<void> _onDateSelected(String date) async {
    setState(() {
      _selectedDate = date;
    });
    await _loadPrayersForDate(date);
  }
}

/// Wrapper for ReadingPage to use when navigating from Calendar page
class ReadingPageWrapper extends StatelessWidget {
  final PrayerData prayer;

  const ReadingPageWrapper({super.key, required this.prayer});

  @override
  Widget build(BuildContext context) {
    return ReadingPage(
      prayer: prayer,
      onBack: () => Navigator.pop(context),
    );
  }
}
