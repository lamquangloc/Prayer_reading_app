import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_tts/flutter_tts.dart';
import '../models/prayer_data.dart';
import '../models/prayer_type.dart';
import '../widgets/prayer_text_viewer.dart';
import '../services/prayer_service.dart';
import '../models/reader_settings.dart';
import '../services/reader_settings_service.dart';
import '../services/auth_service.dart';
import '../services/prayer_data_service.dart';
import '../widgets/floating_gear_menu.dart';
import 'package:intl/intl.dart';

class ReadingPage extends StatefulWidget {
  final PrayerData? prayer;
  final VoidCallback onBack;

  const ReadingPage({super.key, required this.prayer, required this.onBack});

  @override
  State<ReadingPage> createState() => _ReadingPageState();
}

class _ReadingPageState extends State<ReadingPage> {
  PrayerData? _currentPrayer;
  bool _isLoading = true;
  String? _error;
  FlutterTts? _flutterTts;
  bool _isPlaying = false;
  ReaderSettings _settings = const ReaderSettings();
  final ReaderSettingsService _settingsService = ReaderSettingsService();

  @override
  void initState() {
    super.initState();
    _initTts();
    _loadSettings();
    if (widget.prayer != null) {
      // If prayer is already selected, use it
      _currentPrayer = widget.prayer;
      _isLoading = false;
      _addToHistory();
    } else {
      // Auto-load appropriate prayer based on time
      _loadAutoPrayer();
    }
  }

  @override
  void didUpdateWidget(ReadingPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    // When the widget is updated with a new prayer, use it
    if (widget.prayer != null && widget.prayer != oldWidget.prayer) {
      setState(() {
        _currentPrayer = widget.prayer;
        _isLoading = false;
      });
      _addToHistory();
    }
  }

  Future<void> _loadSettings() async {
    final loaded = await _settingsService.load();
    if (mounted) {
      setState(() {
        _settings = loaded;
      });
    }
  }

  void _initTts() async {
    try {
      _flutterTts = FlutterTts();
      
      // For Android emulator compatibility
      await _flutterTts!.setSharedInstance(true);
      
      // Get available languages
      var languages = await _flutterTts!.getLanguages;
      print('📢 Available TTS languages: $languages');
      
      // Try Vietnamese first
      var selectedLanguage = 'vi-VN';
      bool isVietnameseAvailable = false;
      
      if (languages != null && languages is List) {
        var languageList = List<String>.from(languages);
        if (languageList.contains('vi-VN')) {
          selectedLanguage = 'vi-VN';
          isVietnameseAvailable = true;
          print('✅ Vietnamese (vi-VN) available');
        } else if (languageList.contains('vi')) {
          selectedLanguage = 'vi';
          isVietnameseAvailable = true;
          print('✅ Vietnamese (vi) available');
        } else {
          print('❌ Vietnamese NOT available');
          print('Available languages: $languageList');
          selectedLanguage = 'en-US';
        }
      }
      
      await _flutterTts!.setLanguage(selectedLanguage);
      await _flutterTts!.setSpeechRate(0.5);
      await _flutterTts!.setVolume(1.0);
      await _flutterTts!.setPitch(1.0);
      
      // Set completion handler
      _flutterTts!.setCompletionHandler(() {
        print('✅ TTS completed');
        setState(() {
          _isPlaying = false;
        });
      });

      // Set error handler
      _flutterTts!.setErrorHandler((msg) {
        print('❌ TTS Error: $msg');
        setState(() {
          _isPlaying = false;
        });
      });
      
      print('🎤 TTS initialized with language: $selectedLanguage');
    } catch (e) {
      print('❌ Error initializing TTS: $e');
    }
  }

  Future<void> _speak(String text) async {
    if (_isPlaying) {
      // Stop if currently playing
      print('⏹️ Stopping TTS');
      await _flutterTts!.stop();
      setState(() {
        _isPlaying = false;
      });
    } else {
      try {
        print('🎤 Starting TTS with text length: ${text.length}');
        print('📝 First 100 chars: ${text.substring(0, text.length > 100 ? 100 : text.length)}...');
        
        // Stop any previous speech
        await _flutterTts!.stop();
        
        // For emulator, limit text length to avoid issues
        String textToSpeak = text;
        int maxLength = 1000; // Increase for better experience
        
        if (text.length > maxLength) {
          textToSpeak = text.substring(0, maxLength) + '...';
          print('⚠️ Text too long, truncated to $maxLength chars');
        }
        
        // Start new speech
        final result = await _flutterTts!.speak(textToSpeak);
        print('✅ TTS started with result: $result');
        
        if (mounted) {
          setState(() {
            _isPlaying = true;
          });
        }
      } catch (e) {
        print('❌ Error starting TTS: $e');
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Lỗi đọc kinh. Emulator có thể không hỗ trợ tiếng Việt: $e'),
              duration: const Duration(seconds: 5),
            ),
          );
        }
      }
    }
  }

  Future<void> _stop() async {
    await _flutterTts!.stop();
    setState(() {
      _isPlaying = false;
    });
  }

  @override
  void dispose() {
    _flutterTts!.stop();
    super.dispose();
  }

  Future<void> _loadAutoPrayer() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final now = DateTime.now();
      final hour = now.hour; // Flutter DateTime uses 24h format
      final service = PrayerService();
      final today = service.getCurrentDate();

      PrayerData? prayer;

      // Determine prayer type based on hour
      if (hour >= 5 && hour < 9) {
        // Kinh sáng: 5:00 - 8:59
        prayer = await _loadPrayerByType(today, PrayerType.sang);
      } else if (hour >= 9 && hour < 12) {
        // Kinh trưa Ba giờ: 9:00 - 11:59
        prayer = await _loadNoonPrayer(today, NoonPrayerType.gioBa);
      } else if (hour >= 12 && hour < 15) {
        // Kinh trưa Sáu giờ: 12:00 - 14:59
        prayer = await _loadNoonPrayer(today, NoonPrayerType.gioSau);
      } else if (hour >= 15 && hour < 17) {
        // Kinh trưa Chín giờ: 15:00 - 16:59
        prayer = await _loadNoonPrayer(today, NoonPrayerType.gioChin);
      } else if (hour >= 17 && hour < 21) {
        // Kinh Chiều: 17:00 - 20:59
        prayer = await _loadPrayerByType(today, PrayerType.chieu);
      } else if (hour >= 21 && hour <= 22) {
        // Kinh tối: 21:00 - 22:00
        prayer = await _loadPrayerByType(today, PrayerType.toi);
      } else {
        // Kinh sách: 22:01 - 4:59
        prayer = await _loadPrayerByType(today, PrayerType.sach);
      }

      setState(() {
        _currentPrayer = prayer;
        _isLoading = false;
        if (prayer == null) {
          _error = 'Không tìm thấy kinh cho thời gian hiện tại';
        } else {
          _addToHistory();
        }
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
        _error = 'Lỗi: $e';
      });
    }
  }

  Future<PrayerData?> _loadPrayerByType(String date, PrayerType type) async {
    try {
      // Tính toán tháng động từ date
      final mm = date.split('-')[1];
      final m = int.tryParse(mm)?.toString() ?? mm;
      final path = 'assets/kinh_thang_${m}/assets_khung_thang_${mm}_2025/$date/${type.fileName}';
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

  Future<PrayerData?> _loadNoonPrayer(String date, NoonPrayerType noonType) async {
    try {
      // Tính toán tháng động từ date
      final mm = date.split('-')[1];
      final m = int.tryParse(mm)?.toString() ?? mm;
      final path = 'assets/kinh_thang_${m}/assets_khung_thang_${mm}_2025/$date/kinh_trua/${noonType.fileName}';
      final content = await rootBundle.loadString(path);
      
      return PrayerData(
        date: date,
        type: PrayerType.trua,
        content: content,
        fullPath: path,
      );
    } catch (e) {
      return null;
    }
  }

  String _cleanTextForSpeech(String content) {
    // Remove special tags and formatting for better speech
    return content
        .replaceAll('#CENTER_RED#', '')
        .replaceAll('#CENTER#', '')
        .replaceAll('#RED#', '')
        .replaceAll('#END#', '')
        .replaceAll('#EMD#', '')
        .replaceAll('[B]', '')
        .replaceAll('[/B]', '')
        .trim();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_currentPrayer?.type.displayName ?? 'Đọc Kinh'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: widget.onBack,
        ),
      ),
      body: Stack(
        clipBehavior: Clip.none,
        children: [
          // Main content
          _isLoading
              ? const Center(child: CircularProgressIndicator())
              : _error != null
                  ? Center(child: Text(_error!))
                  : _currentPrayer == null
                      ? const Center(child: Text('Chưa chọn kinh'))
                      : PrayerTextViewer(content: _currentPrayer!.content, settings: _settings),
          
          // Fixed-position gear menu: items stack vertically above the gear
          FloatingGearMenu(
            key: ValueKey('${_isPlaying}_${_currentPrayer != null}_${_settings.backgroundLevel}'),
            items: _buildMenuItems(),
            buttonSize: 48,
            backgroundColor: _settings.backgroundColor,
          ),
        ],
      ),
    );
  }

  List<FloatingMenuButton> _buildMenuItems() {
    final items = <FloatingMenuButton>[];
    final user = AuthService.getCurrentUser();
    final currentUser = user;
    
    // Theme/Settings button
    items.add(
      FloatingMenuButton(
        icon: Icons.palette,
        color: Colors.blue,
        tooltip: 'Tùy chỉnh giao diện',
        onPressed: _openSettings,
      ),
    );
    
    // Save/Favorite buttons (only if prayer is loaded and user is logged in)
    if (_currentPrayer != null && currentUser != null) {
      final isSaved = PrayerDataService.isPrayerSaved(
        currentUser.id,
        _currentPrayer!.fullPath,
      );
      final isFavorited = PrayerDataService.isPrayerFavorited(
        currentUser.id,
        _currentPrayer!.fullPath,
      );
      
      // Save button
      items.add(
        FloatingMenuButton(
          icon: isSaved ? Icons.bookmark : Icons.bookmark_border,
          color: Colors.orange,
          tooltip: isSaved ? 'Đã lưu' : 'Lưu bài kinh',
          onPressed: () => _handleSavePrayer(isSaved),
        ),
      );
      
      // Favorite button
      items.add(
        FloatingMenuButton(
          icon: isFavorited ? Icons.favorite : Icons.favorite_border,
          color: Colors.red,
          tooltip: isFavorited ? 'Đã yêu thích' : 'Yêu thích',
          onPressed: () => _handleFavoritePrayer(isFavorited),
        ),
      );
    }
    
    // TTS button (only if prayer is loaded)
    if (_currentPrayer != null) {
      items.add(
        FloatingMenuButton(
          icon: _isPlaying ? Icons.stop : Icons.volume_up,
          color: _isPlaying ? Colors.red : Colors.green,
          tooltip: _isPlaying ? 'Dừng đọc' : 'Đọc kinh',
          onPressed: () {
            final text = _cleanTextForSpeech(_currentPrayer!.content);
            _speak(text);
          },
        ),
      );
    }
    
    return items;
  }

  Future<void> _handleSavePrayer(bool isSaved) async {
    final user = AuthService.getCurrentUser();
    if (user == null || _currentPrayer == null) return;

    try {
      if (isSaved) {
        // Remove saved
        final savedPrayers = PrayerDataService.getSavedPrayers(user.id);
        final saved = savedPrayers.firstWhere(
          (p) => p.prayerPath == _currentPrayer!.fullPath,
        );
        await PrayerDataService.removeSavedPrayer(saved.id);
        
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Đã bỏ lưu bài kinh')),
          );
        }
      } else {
        // Save
        final date = DateFormat('yyyy-MM-dd').format(DateTime.now());
        await PrayerDataService.savePrayer(
          userId: user.id,
          prayerTitle: _currentPrayer!.displayTitle,
          prayerPath: _currentPrayer!.fullPath,
          date: _currentPrayer!.date,
        );
        
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Đã lưu bài kinh')),
          );
        }
      }
      
      // Refresh menu
      setState(() {});
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Lỗi: ${e.toString()}')),
        );
      }
    }
  }

  Future<void> _addToHistory() async {
    final user = AuthService.getCurrentUser();
    if (user == null || _currentPrayer == null) return;

    try {
      await PrayerDataService.addToHistory(
        userId: user.id,
        prayerTitle: _currentPrayer!.displayTitle,
        prayerPath: _currentPrayer!.fullPath,
        date: _currentPrayer!.date,
      );
    } catch (e) {
      // Silently fail for history
      debugPrint('Error adding to history: $e');
    }
  }

  Future<void> _handleFavoritePrayer(bool isFavorited) async {
    final user = AuthService.getCurrentUser();
    if (user == null || _currentPrayer == null) return;

    try {
      if (isFavorited) {
        // Remove favorite
        final favorites = PrayerDataService.getFavoritePrayers(user.id);
        final favorite = favorites.firstWhere(
          (p) => p.prayerPath == _currentPrayer!.fullPath,
        );
        await PrayerDataService.removeFavoritePrayer(favorite.id);
        
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Đã bỏ yêu thích')),
          );
        }
      } else {
        // Favorite
        final date = DateFormat('yyyy-MM-dd').format(DateTime.now());
        await PrayerDataService.favoritePrayer(
          userId: user.id,
          prayerTitle: _currentPrayer!.displayTitle,
          prayerPath: _currentPrayer!.fullPath,
          date: _currentPrayer!.date,
        );
        
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Đã thêm vào yêu thích')),
          );
        }
      }
      
      // Refresh menu
      setState(() {});
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Lỗi: ${e.toString()}')),
        );
      }
    }
  }

  void _openSettings() {
    final scrollController = ScrollController();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Container(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.of(context).size.height * 0.8,
                minHeight: MediaQuery.of(context).size.height * 0.35,
              ),
              decoration: BoxDecoration(
                color: Colors.grey[900],
                borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Handle bar for dragging
                  Container(
                    margin: const EdgeInsets.only(top: 12, bottom: 8),
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.grey[600],
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  // Content
                  Flexible(
                    child: SingleChildScrollView(
                      controller: scrollController,
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Text(
                            'Tùy chỉnh giao diện đọc',
                            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18),
                          ),
                          const SizedBox(height: 20),
                          _buildBackgroundSlider(setModalState),
                          const SizedBox(height: 20),
                          _buildFontSizeRow(setModalState),
                          const SizedBox(height: 20),
                          _buildBoldSwitch(setModalState),
                          const SizedBox(height: 16),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildBackgroundSlider(StateSetter setModalState) {
    final previewBg = _settings.backgroundColor;
    final previewText = _settings.textColor;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Màu nền', style: TextStyle(color: Colors.white70, fontSize: 16)),
        const SizedBox(height: 12),
        Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            gradient: const LinearGradient(
              colors: [
                Color(0xFFFFFFFF), // white
                Color(0xFFF3E1B5), // warm
                Color(0xFF121212), // black
              ],
            ),
          ),
          height: 12,
        ),
        const SizedBox(height: 8),
        Slider(
          value: _settings.backgroundLevel,
          onChanged: (v) {
            setState(() {
              _settings = _settings.copyWith(backgroundLevel: v);
            });
            setModalState(() {}); // Update modal UI
          },
          onChangeEnd: (_) {
            _settingsService.save(_settings);
          },
          activeColor: Colors.blue,
          inactiveColor: Colors.grey[700],
        ),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: previewBg,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: Colors.grey[600]!, width: 1),
          ),
          child: Center(
            child: Text(
              'Xem trước',
              style: TextStyle(
                color: previewText,
                fontSize: 14,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildFontSizeRow(StateSetter setModalState) {
    return Row(
      children: [
        const Expanded(
          child: Text(
            'Cỡ chữ',
            style: TextStyle(color: Colors.white70, fontSize: 16),
          ),
        ),
        Container(
          decoration: BoxDecoration(
            color: Colors.grey[800],
            borderRadius: BorderRadius.circular(8),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                onPressed: () {
                  final newSize = (_settings.fontSize - 1).clamp(12.0, 28.0);
                  setState(() {
                    _settings = _settings.copyWith(fontSize: newSize);
                  });
                  setModalState(() {}); // Update modal UI
                  _settingsService.save(_settings);
                },
                icon: const Icon(Icons.remove, color: Colors.white70),
                padding: const EdgeInsets.all(8),
                constraints: const BoxConstraints(),
              ),
              SizedBox(
                width: 40,
                child: Center(
                  child: Text(
                    _settings.fontSize.toStringAsFixed(0),
                    style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                ),
              ),
              IconButton(
                onPressed: () {
                  final newSize = (_settings.fontSize + 1).clamp(12.0, 28.0);
                  setState(() {
                    _settings = _settings.copyWith(fontSize: newSize);
                  });
                  setModalState(() {}); // Update modal UI
                  _settingsService.save(_settings);
                },
                icon: const Icon(Icons.add, color: Colors.white70),
                padding: const EdgeInsets.all(8),
                constraints: const BoxConstraints(),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildBoldSwitch(StateSetter setModalState) {
    return SwitchListTile(
      value: _settings.isBold,
      onChanged: (v) {
        setState(() {
          _settings = _settings.copyWith(isBold: v);
        });
        setModalState(() {}); // Update modal UI
        _settingsService.save(_settings);
      },
      title: const Text('Chữ đậm', style: TextStyle(color: Colors.white70)),
    );
  }
}

