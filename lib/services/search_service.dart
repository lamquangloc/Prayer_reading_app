import 'package:flutter/services.dart';
import '../models/prayer_data.dart';
import '../models/prayer_type.dart';
import 'prayer_service.dart';

class SearchResult {
  final PrayerData prayer;
  final String? matchedText; // Highlighted text if keyword search
  final double? relevance; // For sorting

  SearchResult({
    required this.prayer,
    this.matchedText,
    this.relevance,
  });
}

class SearchService {
  static final SearchService _instance = SearchService._internal();
  factory SearchService() => _instance;
  SearchService._internal();

  final PrayerService _prayerService = PrayerService();

  /// Search prayers by query
  /// Supports:
  /// - "kinh sáng 24/10" or "kinh sáng 24-10" -> finds morning prayer on 24/10
  /// - "teraxa" or any keyword -> finds prayers containing that keyword
  Future<List<SearchResult>> search(String query) async {
    if (query.trim().isEmpty) {
      return [];
    }

    final normalizedQuery = query.trim().toLowerCase();

    // Try to parse as prayer type + date pattern
    // Pattern: "kinh [type] [day]/[month]" or "kinh [type] [day]-[month]"
    final prayerTypePattern = RegExp(
      r'kinh\s+(sáng|chiều|sách|tối|trưa)\s+(\d{1,2})\s*[/-]\s*(\d{1,2})',
      caseSensitive: false,
    );

    final match = prayerTypePattern.firstMatch(normalizedQuery);
    if (match != null) {
      // Found prayer type + date pattern
      final typeName = match.group(1)!;
      final day = int.parse(match.group(2)!);
      final month = int.parse(match.group(3)!);
      
      // Map Vietnamese type names to PrayerType
      PrayerType? type;
      switch (typeName.toLowerCase()) {
        case 'sáng':
          type = PrayerType.sang;
          break;
        case 'chiều':
          type = PrayerType.chieu;
          break;
        case 'sách':
          type = PrayerType.sach;
          break;
        case 'tối':
          type = PrayerType.toi;
          break;
        case 'trưa':
          type = PrayerType.trua;
          break;
      }

      if (type != null && day >= 1 && day <= 31 && month >= 1 && month <= 12) {
        final dateStr = '2025-${month.toString().padLeft(2, '0')}-${day.toString().padLeft(2, '0')}';
        // For trua, search all sub-hours
        if (type == PrayerType.trua) {
          final results = await _searchByDateAndNoonType(dateStr);
          return results;
        } else {
          final result = await _searchByDateAndType(dateStr, type);
          if (result != null) {
            return [result];
          }
        }
      }
    }

    // If not a date+type pattern, search by keyword in content
    return await _searchByKeyword(normalizedQuery);
  }

  /// Search for a specific prayer by date and type
  Future<SearchResult?> _searchByDateAndType(String date, PrayerType type) async {
    try {
      final prayer = await _prayerService.loadPrayer(date, type);
      if (prayer != null) {
        return SearchResult(
          prayer: prayer,
          relevance: 1.0, // Exact match has highest relevance
        );
      }
    } catch (e) {
      print('Error searching by date and type: $e');
    }
    return null;
  }

  /// Search for all noon prayers by date
  Future<List<SearchResult>> _searchByDateAndNoonType(String date) async {
    final results = <SearchResult>[];
    for (final noonType in NoonPrayerType.values) {
      try {
        final mm = date.split('-')[1];
        final m = int.tryParse(mm)?.toString() ?? mm;
        final base = 'assets/kinh_thang_${m}/assets_khung_thang_${mm}_2025';
        final path = '$base/$date/kinh_trua/${noonType.fileName}';
        final content = await rootBundle.loadString(path);
        final prayer = PrayerData(
          date: date,
          type: PrayerType.trua,
          content: content,
          fullPath: path,
        );
        results.add(SearchResult(
          prayer: prayer,
          relevance: 1.0,
        ));
      } catch (e) {
        // Continue to next
      }
    }
    return results;
  }

  /// Search for prayers containing keyword
  Future<List<SearchResult>> _searchByKeyword(String keyword) async {
    final results = <SearchResult>[];
    
    try {
      // Get all available dates
      final dates = await _prayerService.getAvailableDates();
      
      // Also check feast dates
      final feastDates = ['2025-10-01', '2025-10-18', '2025-10-28'];
      final allDates = [...dates, ...feastDates].toSet().toList();

      // Search through all dates and prayer types
      for (final date in allDates) {
        // Get available prayer types for this date
        final availableTypes = await _prayerService.getAvailablePrayers(date);
        
        for (final type in availableTypes) {
          try {
            // Try loading from regular directory
            PrayerData? prayer;
            String? matchedText;
            
            if (type == PrayerType.trua) {
              // Check all noon prayer subfolders
              for (final noonType in NoonPrayerType.values) {
                try {
                  final mm = date.split('-')[1];
                  final m = int.tryParse(mm)?.toString() ?? mm;
                  final base = 'assets/kinh_thang_${m}/assets_khung_thang_${mm}_2025';
                  final path = '$base/$date/kinh_trua/${noonType.fileName}';
                  final content = await rootBundle.loadString(path);
                  
                  if (_containsKeyword(content, keyword)) {
                    matchedText = _getMatchedText(content, keyword);
                    prayer = PrayerData(
                      date: date,
                      type: type,
                      content: content,
                      fullPath: path,
                    );
                    break;
                  }
                } catch (e) {
                  // Continue to next
                }
              }
            } else {
              // Regular prayer types
              try {
                final mm = date.split('-')[1];
                final m = int.tryParse(mm)?.toString() ?? mm;
                final base = 'assets/kinh_thang_${m}/assets_khung_thang_${mm}_2025';
                final path = '$base/$date/${type.fileName}';
                final content = await rootBundle.loadString(path);
                
                if (_containsKeyword(content, keyword)) {
                  matchedText = _getMatchedText(content, keyword);
                  prayer = PrayerData(
                    date: date,
                    type: type,
                    content: content,
                    fullPath: path,
                  );
                }
              } catch (e) {
                // Continue
              }
            }

            // Also check feast directories
            if (prayer == null) {
              if (type == PrayerType.trua) {
                for (final noonType in NoonPrayerType.values) {
                  try {
                    final mm = date.split('-')[1];
                    final m = int.tryParse(mm)?.toString() ?? mm;
                    final paths = [
                      'assets/kinh_thang_${m}/le_kinh_cong_giao_thang_${mm}_2025/$date/kinh_trua/${noonType.fileName}',
                      'assets/kinh_thang_${m}/le_nho_cong_giao_thang_${mm}_2025/$date/kinh_trua/${noonType.fileName}',
                      'assets/kinh_thang_${m}/le_trong_ton_giao_thang_${mm}_2025/$date/kinh_trua/${noonType.fileName}',
                    ];
                    for (final path in paths) {
                      try {
                        final content = await rootBundle.loadString(path);
                        if (_containsKeyword(content, keyword)) {
                          matchedText = _getMatchedText(content, keyword);
                          prayer = PrayerData(
                            date: date,
                            type: type,
                            content: content,
                            fullPath: path,
                          );
                          break;
                        }
                      } catch (e) {
                        // Continue
                      }
                    }
                    if (prayer != null) break;
                  } catch (e) {
                    // Continue
                  }
                }
              } else {
                final mm = date.split('-')[1];
                final m = int.tryParse(mm)?.toString() ?? mm;
                final paths = [
                  'assets/kinh_thang_${m}/le_kinh_cong_giao_thang_${mm}_2025/$date/${type.fileName}',
                  'assets/kinh_thang_${m}/le_nho_cong_giao_thang_${mm}_2025/$date/${type.fileName}',
                  'assets/kinh_thang_${m}/le_trong_ton_giao_thang_${mm}_2025/$date/${type.fileName}',
                ];
                for (final path in paths) {
                  try {
                    final content = await rootBundle.loadString(path);
                    if (_containsKeyword(content, keyword)) {
                      matchedText = _getMatchedText(content, keyword);
                      prayer = PrayerData(
                        date: date,
                        type: type,
                        content: content,
                        fullPath: path,
                      );
                      break;
                    }
                  } catch (e) {
                    // Continue
                  }
                }
              }
            }

            if (prayer != null) {
              // Calculate relevance based on keyword frequency and position
              final relevance = _calculateRelevance(prayer.content, keyword);
              results.add(SearchResult(
                prayer: prayer,
                matchedText: matchedText,
                relevance: relevance,
              ));
            }
          } catch (e) {
            // Continue to next type
          }
        }
      }

      // Sort by relevance (higher first)
      results.sort((a, b) {
        final aRel = a.relevance ?? 0.0;
        final bRel = b.relevance ?? 0.0;
        return bRel.compareTo(aRel);
      });
    } catch (e) {
      print('Error in keyword search: $e');
    }

    return results;
  }

  /// Check if content contains keyword (case-insensitive)
  bool _containsKeyword(String content, String keyword) {
    return content.toLowerCase().contains(keyword.toLowerCase());
  }

  /// Get a snippet of text around the keyword match
  String? _getMatchedText(String content, String keyword) {
    final lowerContent = content.toLowerCase();
    final lowerKeyword = keyword.toLowerCase();
    final index = lowerContent.indexOf(lowerKeyword);
    
    if (index == -1) return null;

    // Get 50 characters before and after the match
    final start = (index - 50).clamp(0, content.length);
    final end = (index + keyword.length + 50).clamp(0, content.length);
    final snippet = content.substring(start, end);
    
    // Add ellipsis if needed
    String result = snippet;
    if (start > 0) result = '...$result';
    if (end < content.length) result = '$result...';
    
    return result;
  }

  /// Calculate relevance score (0.0 to 1.0)
  double _calculateRelevance(String content, String keyword) {
    final lowerContent = content.toLowerCase();
    final lowerKeyword = keyword.toLowerCase();
    
    // Count occurrences
    final count = lowerKeyword.allMatches(lowerContent).length;
    
    // Base relevance on frequency (normalized)
    // Higher frequency = higher relevance
    final frequency = count / (content.length / 1000); // Normalize by content length
    
    // Cap at 1.0
    return (frequency * 0.1).clamp(0.0, 1.0);
  }
}

