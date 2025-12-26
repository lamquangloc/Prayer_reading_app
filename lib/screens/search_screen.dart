import 'package:flutter/material.dart';
import '../services/search_service.dart';
import '../models/prayer_data.dart';
import '../models/prayer_type.dart';
import '../services/prayer_service.dart';
import '../widgets/vietnamese_text_field.dart';
import '../services/keyboard_service.dart';

class SearchScreen extends StatefulWidget {
  final String initialQuery;
  final Function(PrayerData) onPrayerSelected;

  const SearchScreen({
    super.key,
    required this.initialQuery,
    required this.onPrayerSelected,
  });

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final TextEditingController _searchController = TextEditingController();
  final SearchService _searchService = SearchService();
  final PrayerService _prayerService = PrayerService();
  
  List<SearchResult> _results = [];
  bool _isSearching = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _searchController.text = widget.initialQuery;
    if (widget.initialQuery.isNotEmpty) {
      _performSearch(widget.initialQuery);
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _performSearch(String query) async {
    if (query.trim().isEmpty) {
      setState(() {
        _results = [];
        _isSearching = false;
      });
      return;
    }

    setState(() {
      _isSearching = true;
      _error = null;
      _results = [];
    });

    try {
      final results = await _searchService.search(query);
      setState(() {
        _results = results;
        _isSearching = false;
        if (results.isEmpty) {
          _error = 'Không tìm thấy kết quả nào';
        }
      });
    } catch (e) {
      setState(() {
        _isSearching = false;
        _error = 'Lỗi tìm kiếm: $e';
      });
    }
  }

  Future<void> _openPrayer(SearchResult result) async {
    widget.onPrayerSelected(result.prayer);
    Navigator.pop(context);
  }

  String _getPrayerTitle(PrayerData prayer) {
    final dateStr = _prayerService.formatDate(prayer.date);
    return '${prayer.type.displayName} - $dateStr';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Tìm kiếm'),
      ),
      body: Column(
        children: [
          // Search bar - Wrapped in RepaintBoundary to prevent rebuilds
          RepaintBoundary(
            child: VietnameseTextField(
              key: const ValueKey('search_text_field'),
              controller: _searchController,
              hintText: 'Tìm kiếm (ví dụ: "kinh sáng 24/10" hoặc "teraxa")',
              prefixIcon: Icons.search,
              onSubmitted: (query) {
                _performSearch(query);
              },
              onClear: () {
                // Use a scheduler to avoid interrupting IME
                Future.microtask(() {
                  if (mounted) {
                    setState(() {
                      _results = [];
                      _error = null;
                    });
                  }
                });
              },
            ),
          ),

          // Quick actions for keyboard picker / settings
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0),
            child: Row(
              children: [
                TextButton.icon(
                  onPressed: KeyboardService.showInputMethodPicker,
                  icon: const Icon(Icons.keyboard),
                  label: const Text('Chọn bàn phím'),
                ),
                const SizedBox(width: 8),
                TextButton.icon(
                  onPressed: KeyboardService.openInputMethodSettings,
                  icon: const Icon(Icons.settings),
                  label: const Text('Cài đặt bàn phím'),
                ),
              ],
            ),
          ),

          // Search button
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0),
            child: SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _isSearching
                    ? null
                    : () => _performSearch(_searchController.text),
                icon: const Icon(Icons.search),
                label: const Text('Tìm kiếm'),
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
              ),
            ),
          ),

          const SizedBox(height: 16),

          // Results
          Expanded(
            child: _buildResults(),
          ),
        ],
      ),
    );
  }

  Widget _buildResults() {
    if (_isSearching) {
      return const Center(
        child: CircularProgressIndicator(),
      );
    }

    if (_error != null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.search_off, size: 64, color: Colors.grey[400]),
            const SizedBox(height: 16),
            Text(
              _error!,
              style: TextStyle(color: Colors.grey[600], fontSize: 16),
            ),
          ],
        ),
      );
    }

    if (_results.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.search, size: 64, color: Colors.grey[400]),
            const SizedBox(height: 16),
            Text(
              'Nhập từ khóa để tìm kiếm',
              style: TextStyle(color: Colors.grey[600], fontSize: 16),
            ),
            const SizedBox(height: 8),
            Text(
              'Hoặc thử: "kinh sáng 24/10"',
              style: TextStyle(color: Colors.grey[500], fontSize: 14),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _results.length,
      itemBuilder: (context, index) {
        final result = _results[index];
        return _buildResultCard(result);
      },
    );
  }

  Widget _buildResultCard(SearchResult result) {
    final prayer = result.prayer;
    final title = _getPrayerTitle(prayer);

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 2,
      child: InkWell(
        onTap: () => _openPrayer(result),
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Title row
              Row(
                children: [
                  Icon(
                    _getPrayerIcon(prayer.type),
                    color: _getPrayerColor(prayer.type),
                    size: 24,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      title,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
              
              // Matched text snippet (if keyword search)
              if (result.matchedText != null) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.blue[50],
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.blue[200]!),
                  ),
                  child: Text(
                    result.matchedText!,
                    style: TextStyle(
                      fontSize: 13,
                      color: Colors.grey[800],
                      fontStyle: FontStyle.italic,
                    ),
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],

              const SizedBox(height: 8),
              
              // View button
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  onPressed: () => _openPrayer(result),
                  icon: const Icon(Icons.arrow_forward, size: 18),
                  label: const Text('Xem bài kinh'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  IconData _getPrayerIcon(PrayerType type) {
    switch (type) {
      case PrayerType.sang:
        return Icons.wb_sunny;
      case PrayerType.chieu:
        return Icons.wb_twilight;
      case PrayerType.trua:
        return Icons.access_time;
      case PrayerType.sach:
        return Icons.menu_book;
      case PrayerType.toi:
        return Icons.nightlight;
    }
  }

  Color _getPrayerColor(PrayerType type) {
    switch (type) {
      case PrayerType.sang:
        return Colors.orange;
      case PrayerType.chieu:
        return Colors.deepOrange;
      case PrayerType.trua:
        return Colors.blue;
      case PrayerType.sach:
        return Colors.purple;
      case PrayerType.toi:
        return Colors.indigo;
    }
  }
}


