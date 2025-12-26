import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import '../models/prayer_type.dart';
import '../models/prayer_data.dart';
import '../services/prayer_service.dart';
import '../services/feast_service.dart';
import 'search_screen.dart';

class HomePage extends StatefulWidget {
  final Function(PrayerData) onPrayerSelected;

  const HomePage({super.key, required this.onPrayerSelected});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final PrayerService _service = PrayerService();
  List<PrayerData> _todayPrayers = [];
  List<PrayerData> _todayFeastPrayers = [];
  bool _isLoading = true;
  String? _error;
  String? _todayFeastName;
  PrayerCollection? _todayFeastCollection;

  @override
  void initState() {
    super.initState();
    _loadTodayPrayers();
  }

  Future<List<PrayerData>> _loadFeastPrayersForDate(String date) async {
    final collections = [
      PrayerCollection.leKinhCongGiao,
      PrayerCollection.leNhoCongGiao,
      PrayerCollection.leTrongTonGiao,
    ];
    for (final collection in collections) {
      final List<PrayerData> loaded = [];
      for (final type in PrayerType.values) {
        try {
          String path;
          final mm = date.split('-')[1];
          final m = int.tryParse(mm)?.toString() ?? mm;
          final collectionFolderForMonth = collection.folderName.replaceFirst('_thang_10_2025', '_thang_${mm}_2025');
          final base = 'assets/kinh_thang_${m}/$collectionFolderForMonth';
          if (type == PrayerType.trua) {
            // mặc định giờ Sáu
            path = '$base/$date/${type.fileName}/gio_sau.txt';
          } else {
            path = '$base/$date/${type.fileName}';
          }
          final content = await rootBundle.loadString(path);
          loaded.add(PrayerData(date: date, type: type, content: content, fullPath: path));
        } catch (_) {
          // bỏ qua nếu không có file cho loại này
        }
      }
      if (loaded.isNotEmpty) {
        _todayFeastCollection = collection;
        return loaded;
      }
    }
    return [];
  }

  List<Widget> _buildPrayerCards(List<PrayerData> prayers, {required bool isFeast}) {
    return prayers.map((prayer) {
      if (prayer.type == PrayerType.trua) {
        return Card(
          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: ExpansionTile(
            leading: Text(prayer.type.emoji, style: const TextStyle(fontSize: 24)),
            title: Text(prayer.type.displayName, style: const TextStyle(fontWeight: FontWeight.bold)),
            children: [
              ListTile(
                dense: true,
                title: const Text('Giờ Ba'),
                onTap: () => isFeast ? _selectAndReadFeastNoonPrayer(NoonPrayerType.gioBa) : _selectAndReadNoonPrayer(NoonPrayerType.gioBa),
              ),
              ListTile(
                dense: true,
                title: const Text('Giờ Sáu'),
                onTap: () => isFeast ? _selectAndReadFeastNoonPrayer(NoonPrayerType.gioSau) : _selectAndReadNoonPrayer(NoonPrayerType.gioSau),
              ),
              ListTile(
                dense: true,
                title: const Text('Giờ Chín'),
                onTap: () => isFeast ? _selectAndReadFeastNoonPrayer(NoonPrayerType.gioChin) : _selectAndReadNoonPrayer(NoonPrayerType.gioChin),
              ),
            ],
          ),
        );
      }
      return Card(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: ListTile(
          leading: Text(prayer.type.emoji, style: const TextStyle(fontSize: 24)),
          title: Text(prayer.type.displayName, style: const TextStyle(fontWeight: FontWeight.bold)),
          trailing: const Icon(Icons.arrow_forward_ios),
          onTap: () => widget.onPrayerSelected(prayer),
        ),
      );
    }).toList();
  }

  void _selectAndReadFeastNoonPrayer(NoonPrayerType noonType) async {
    final today = _service.getCurrentDate();
    final collection = _todayFeastCollection;
    if (collection == null) return;
    try {
      final mm = today.split('-')[1];
      final m = int.tryParse(mm)?.toString() ?? mm;
      final collectionFolderForMonth = collection.folderName.replaceFirst('_thang_10_2025', '_thang_${mm}_2025');
      final base = 'assets/kinh_thang_${m}/$collectionFolderForMonth';
      final path = '$base/$today/kinh_trua/${noonType.fileName}';
      final content = await rootBundle.loadString(path);
      final prayer = PrayerData(date: today, type: PrayerType.trua, content: content, fullPath: path);
      widget.onPrayerSelected(prayer);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Không tìm thấy kinh trưa lễ: $e')));
      }
    }
  }
  Future<void> _loadTodayPrayers() async {
    try {
      setState(() {
        _isLoading = true;
        _error = null;
      });
      
      final today = _service.getCurrentDate();
      _todayFeastName = await FeastService.detectFeast(today);
      debugPrint('Loading prayers for date: $today');
      
      final prayers = await _service.getAvailablePrayers(today);
      debugPrint('Found ${prayers.length} available prayer types');
      
      final List<PrayerData> loaded = [];
      for (final type in prayers) {
        // Skip trua because it needs submenu to select hour
        // Will be handled separately in the UI
        if (type == PrayerType.trua) continue;
        
        try {
          final data = await _service.loadPrayer(today, type);
          if (data != null) {
            loaded.add(data);
            debugPrint('Loaded: ${type.displayName}');
          }
        } catch (e) {
          debugPrint('Error loading ${type.displayName}: $e');
        }
      }
      
      // Add trua as a special entry
      for (final type in prayers) {
        if (type == PrayerType.trua) {
          // Create a special entry for trua that will trigger submenu
          loaded.add(PrayerData(
            date: today,
            type: type,
            content: '', // Empty, will be loaded on selection
            fullPath: '',
          ));
          break;
        }
      }

      // If today is feast, try to load feast prayers and show before daily prayers
      final feastLoaded = await _loadFeastPrayersForDate(today);
      
      setState(() {
        _todayFeastPrayers = feastLoaded;
        _todayPrayers = loaded;
        _isLoading = false;
        if (loaded.isEmpty) {
          _error = 'Không tìm thấy kinh cho ngày hôm nay.';
        }
      });
    } catch (e, stackTrace) {
      debugPrint('Error in _loadTodayPrayers: $e');
      debugPrint('Stack trace: $stackTrace');
      setState(() {
        _isLoading = false;
        _error = 'Lỗi: $e';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final today = DateTime.now();
    final dateStr = DateFormat('dd/MM/yyyy').format(today);
    
    return Scaffold(
      appBar: AppBar(
        title: const Text('Đọc Kinh'),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.search),
            onPressed: () => _openSearch(''),
            tooltip: 'Tìm kiếm',
          ),
          IconButton(
            icon: const Icon(Icons.lightbulb_outline),
            onPressed: _openSuggestions,
            tooltip: 'Gợi ý bài kinh',
          ),
        ],
      ),
      drawer: _buildDrawer(),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(child: Text(_error!))
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Search bar
                    Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Container(
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.grey.withOpacity(0.2),
                              spreadRadius: 1,
                              blurRadius: 4,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: InkWell(
                          onTap: () => _openSearch(''),
                          borderRadius: BorderRadius.circular(12),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16.0,
                              vertical: 12.0,
                            ),
                            child: Row(
                              children: [
                                Icon(Icons.search, color: Colors.grey[600]),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Text(
                                    'Tìm kiếm bài kinh...',
                                    style: TextStyle(
                                      color: Colors.grey[600],
                                      fontSize: 16,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                    
                    Container(
                      padding: const EdgeInsets.all(16),
                      color: Colors.blue[50],
                      child: Column(
                        children: [
                          if (_todayFeastName != null) ...[
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(16),
                              margin: const EdgeInsets.only(bottom: 12),
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  colors: [
                                    Colors.orange[100]!,
                                    Colors.orange[50]!,
                                  ],
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                ),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: Colors.orange[300]!, width: 2),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.orange.withOpacity(0.2),
                                    blurRadius: 8,
                                    offset: const Offset(0, 2),
                                  ),
                                ],
                              ),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(8),
                                    decoration: BoxDecoration(
                                      color: Colors.orange[200],
                                      shape: BoxShape.circle,
                                    ),
                                    child: const Icon(
                                      Icons.celebration,
                                      color: Colors.orange,
                                      size: 24,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        const Text(
                                          'Hôm nay là ngày lễ',
                                          style: TextStyle(
                                            fontWeight: FontWeight.bold,
                                            color: Colors.orange,
                                            fontSize: 16,
                                          ),
                                        ),
                                        const SizedBox(height: 6),
                                        Text(
                                          _todayFeastName!,
                                          style: TextStyle(
                                            fontSize: 15,
                                            fontWeight: FontWeight.w600,
                                            color: Colors.grey[800],
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                          Text(
                            'Ngày hôm nay: $dateStr',
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Các bài kinh:',
                            style: TextStyle(
                              fontSize: 16,
                              color: Colors.grey[700],
                            ),
                          ),
                        ],
                      ),
                    ),
                     Expanded(
                       child: ListView(
                         children: [
                           if (_todayFeastPrayers.isNotEmpty) ...[
                             const Padding(
                               padding: EdgeInsets.fromLTRB(16, 8, 16, 4),
                               child: Text('Kinh lễ', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                             ),
                             ..._buildPrayerCards(_todayFeastPrayers, isFeast: true),
                             const Padding(
                               padding: EdgeInsets.fromLTRB(16, 12, 16, 4),
                               child: Text('Kinh ngày', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                             ),
                           ],
                           ..._buildPrayerCards(_todayPrayers, isFeast: false),
                         ],
                       ),
                     ),
                  ],
                ),
    );
  }

  Widget _buildDrawer() {
    return Drawer(
      child: ListView(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
            decoration: BoxDecoration(color: Colors.blue[700]),
            child: Row(
              children: [
                Icon(Icons.menu, color: Colors.white, size: 20),
                const SizedBox(width: 8),
                Text(
                  'Chọn Kinh',
                  style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                ),
              ],
            ),
          ),
          ExpansionTile(
            dense: true,
            tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            title: const Text('Kinh ngày', style: TextStyle(fontSize: 14)),
            leading: const Icon(Icons.today, size: 20),
            children: _buildDayPrayerItems(),
          ),
          ExpansionTile(
            dense: true,
            tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            title: const Text('Kinh lễ', style: TextStyle(fontSize: 14)),
            leading: const Icon(Icons.church, size: 20),
            children: _buildFeastPrayerItems(),
          ),
        ],
      ),
    );
  }

  List<Widget> _buildDayPrayerItems() {
    return PrayerType.values.map((type) {
      if (type == PrayerType.trua) {
        // Kinh Trưa có submenu để chọn giờ
        return ExpansionTile(
          dense: true,
          tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          title: Text(type.displayName, style: const TextStyle(fontSize: 14)),
          leading: Text(type.emoji, style: const TextStyle(fontSize: 20)),
          children: [
            ListTile(
              dense: true,
              contentPadding: const EdgeInsets.symmetric(horizontal: 32, vertical: 4),
              title: const Text('Giờ Ba', style: TextStyle(fontSize: 13)),
              onTap: () {
                Navigator.pop(context);
                _selectAndReadNoonPrayer(NoonPrayerType.gioBa);
              },
            ),
            ListTile(
              dense: true,
              contentPadding: const EdgeInsets.symmetric(horizontal: 32, vertical: 4),
              title: const Text('Giờ Sáu', style: TextStyle(fontSize: 13)),
              onTap: () {
                Navigator.pop(context);
                _selectAndReadNoonPrayer(NoonPrayerType.gioSau);
              },
            ),
            ListTile(
              dense: true,
              contentPadding: const EdgeInsets.symmetric(horizontal: 32, vertical: 4),
              title: const Text('Giờ Chín', style: TextStyle(fontSize: 13)),
              onTap: () {
                Navigator.pop(context);
                _selectAndReadNoonPrayer(NoonPrayerType.gioChin);
              },
            ),
          ],
        );
      }
      return ListTile(
        dense: true,
        contentPadding: const EdgeInsets.symmetric(horizontal: 32, vertical: 4),
        title: Text(type.displayName, style: const TextStyle(fontSize: 13)),
        leading: Text(type.emoji, style: const TextStyle(fontSize: 18)),
        onTap: () {
          Navigator.pop(context);
          _selectAndReadPrayer(type);
        },
      );
    }).toList();
  }

  List<Widget> _buildFeastPrayerItems() {
    return [
      ExpansionTile(
        dense: true,
        tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        title: const Text('Lễ Kinh Công Giáo', style: TextStyle(fontSize: 14)),
        leading: const Icon(Icons.church, size: 20),
        children: _buildFeastDateList(PrayerCollection.leKinhCongGiao),
      ),
      ExpansionTile(
        dense: true,
        tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        title: const Text('Lễ Nhỏ Công Giáo', style: TextStyle(fontSize: 14)),
        leading: const Icon(Icons.account_circle, size: 20),
        children: _buildFeastDateList(PrayerCollection.leNhoCongGiao),
      ),
      ExpansionTile(
        dense: true,
        tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        title: const Text('Lễ Trọng Tôn Giáo', style: TextStyle(fontSize: 14)),
        leading: const Icon(Icons.stars, size: 20),
        children: _buildFeastDateList(PrayerCollection.leTrongTonGiao),
      ),
    ];
  }
  
  List<Widget> _buildFeastDateList(PrayerCollection collection) {
    final Map<PrayerCollection, List<String>> feastDates = {
      PrayerCollection.leKinhCongGiao: ['2025-10-01', '2025-10-18', '2025-10-28'],
      PrayerCollection.leNhoCongGiao: ['2025-10-02', '2025-10-04', '2025-10-15', '2025-10-17'],
      PrayerCollection.leTrongTonGiao: ['2025-10-05', '2025-10-12', '2025-10-19', '2025-10-26'],
    };
    
    final dates = feastDates[collection] ?? [];
    
    return dates.map((date) {
      final formattedDate = _service.formatDate(date);
      return ExpansionTile(
        dense: true,
        tilePadding: const EdgeInsets.symmetric(horizontal: 48, vertical: 4),
        title: Text(formattedDate, style: const TextStyle(fontSize: 13)),
        children: _buildFeastPrayerList(collection, date),
      );
    }).toList();
  }
  
  List<Widget> _buildFeastPrayerList(PrayerCollection collection, String date) {
    return [
      FutureBuilder<List<Widget>>(
        future: _buildFeastPrayerItemsForDate(collection, date),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: Padding(padding: EdgeInsets.all(16), child: CircularProgressIndicator()));
          }
          if (snapshot.hasError) {
            return ListTile(
              title: Text('Error: ${snapshot.error}'),
            );
          }
          return Column(children: snapshot.data ?? []);
        },
      ),
    ];
  }
  
  Future<List<Widget>> _buildFeastPrayerItemsForDate(PrayerCollection collection, String date) async {
    try {
      final prayers = await _service.getAvailablePrayers(date);
      final List<Widget> prayerItems = [];
      
      for (final type in prayers) {
        try {
          String path;
          final mm = date.split('-')[1];
          final m = int.tryParse(mm)?.toString() ?? mm;
          final collectionFolderForMonth = collection.folderName.replaceFirst('_thang_10_2025', '_thang_${mm}_2025');
          final base = 'assets/kinh_thang_${m}/$collectionFolderForMonth';
          if (type == PrayerType.trua) {
            path = '$base/$date/${type.fileName}/gio_sau.txt';
          } else {
            path = '$base/$date/${type.fileName}';
          }
          final content = await rootBundle.loadString(path);
          
          if (type == PrayerType.trua) {
            prayerItems.add(
              ExpansionTile(
                leading: Text(type.emoji, style: const TextStyle(fontSize: 18)),
                title: Text(type.displayName),
                children: [
                  ListTile(
                    dense: true,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 64, vertical: 4),
                    title: const Text('Giờ Ba'),
                    onTap: () {
                      Navigator.pop(context);
                      _loadAndOpenFeastNoonPrayer(collection, date, NoonPrayerType.gioBa);
                    },
                  ),
                  ListTile(
                    dense: true,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 64, vertical: 4),
                    title: const Text('Giờ Sáu'),
                    onTap: () {
                      Navigator.pop(context);
                      _loadAndOpenFeastNoonPrayer(collection, date, NoonPrayerType.gioSau);
                    },
                  ),
                  ListTile(
                    dense: true,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 64, vertical: 4),
                    title: const Text('Giờ Chín'),
                    onTap: () {
                      Navigator.pop(context);
                      _loadAndOpenFeastNoonPrayer(collection, date, NoonPrayerType.gioChin);
                    },
                  ),
                ],
              ),
            );
          } else {
            final prayer = PrayerData(
              date: date,
              type: type,
              content: content,
              fullPath: path,
            );
            
            prayerItems.add(
              ListTile(
                dense: true,
                contentPadding: const EdgeInsets.symmetric(horizontal: 64, vertical: 4),
                leading: Text(type.emoji, style: const TextStyle(fontSize: 18)),
                title: Text(type.displayName),
                onTap: () {
                  Navigator.pop(context);
                  widget.onPrayerSelected(prayer);
                },
              ),
            );
          }
        } catch (e) {
          debugPrint('Could not load ${type.displayName}: $e');
        }
      }
      
      return prayerItems;
    } catch (e) {
      return [
        ListTile(
          title: Text('Error: $e'),
        ),
      ];
    }
  }
  
  Future<void> _loadAndOpenFeastNoonPrayer(PrayerCollection collection, String date, NoonPrayerType noonType) async {
    try {
      final mm = date.split('-')[1];
      final m = int.tryParse(mm)?.toString() ?? mm;
      final collectionFolderForMonth = collection.folderName.replaceFirst('_thang_10_2025', '_thang_${mm}_2025');
      final base = 'assets/kinh_thang_${m}/$collectionFolderForMonth';
      final path = '$base/$date/kinh_trua/${noonType.fileName}';
      final content = await rootBundle.loadString(path);
      
      final prayer = PrayerData(
        date: date,
        type: PrayerType.trua,
        content: content,
        fullPath: path,
      );
      
      widget.onPrayerSelected(prayer);
    } catch (e) {
      debugPrint('Error loading feast noon prayer: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Không tìm thấy kinh: $e')),
        );
      }
    }
  }


  Future<void> _selectAndReadPrayer(PrayerType type) async {
    try {
      final today = _service.getCurrentDate();
      final prayer = await _service.loadPrayer(today, type);
      if (prayer != null) {
        widget.onPrayerSelected(prayer);
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Không tìm thấy kinh này')),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Lỗi: $e')),
        );
      }
    }
  }


  Future<void> _selectAndReadNoonPrayer(NoonPrayerType noonType) async {
    try {
      final today = _service.getCurrentDate();
      final mm = today.split('-')[1];
      final m = int.tryParse(mm)?.toString() ?? mm;
      final base = 'assets/kinh_thang_${m}/assets_khung_thang_${mm}_2025';
      final path = '$base/$today/kinh_trua/${noonType.fileName}';
      debugPrint('Loading noon prayer from: $path');
      final content = await rootBundle.loadString(path);
      debugPrint('Successfully loaded noon prayer');
      
      final prayer = PrayerData(
        date: today,
        type: PrayerType.trua,
        content: content,
        fullPath: path,
      );
      
      widget.onPrayerSelected(prayer);
    } catch (e) {
      debugPrint('Error loading noon prayer: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Không tìm thấy kinh: $e')),
        );
      }
    }
  }

  void _openSearch(String initialQuery) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => SearchScreen(
          initialQuery: initialQuery,
          onPrayerSelected: (prayer) {
            widget.onPrayerSelected(prayer);
          },
        ),
      ),
    );
  }

  void _openSuggestions() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (context) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Padding(
                padding: EdgeInsets.all(16.0),
                child: Text('Gợi ý bài kinh', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              ),
              ListTile(
                leading: const Icon(Icons.favorite_border),
                title: const Text('Cầu bình an'),
                onTap: () {
                  Navigator.pop(context);
                  _openSearch('bình an');
                },
              ),
              ListTile(
                leading: const Icon(Icons.celebration_outlined),
                title: const Text('Tạ ơn'),
                onTap: () {
                  Navigator.pop(context);
                  _openSearch('tạ ơn');
                },
              ),
              ListTile(
                leading: const Icon(Icons.volunteer_activism_outlined),
                title: const Text('Xin ơn'),
                onTap: () {
                  Navigator.pop(context);
                  _openSearch('xin ơn');
                },
              ),
              const SizedBox(height: 8),
            ],
          ),
        );
      },
    );
  }
}

