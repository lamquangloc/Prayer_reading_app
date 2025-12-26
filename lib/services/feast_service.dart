import 'package:flutter/services.dart';

class FeastService {
  /// Phát hiện ngày lễ dựa trên thư mục assets hiện có.
  /// Quy ước: nếu tồn tại bất kỳ file txt nào trong
  /// - assets/kinh_thang_10/le_kinh_cong_giao_thang_10_2025/<date>/
  /// - assets/kinh_thang_10/le_nho_cong_giao_thang_10_2025/<date>/
  /// - assets/kinh_thang_10/le_trong_ton_giao_thang_10_2025/<date>/
  /// thì coi đó là ngày lễ. Tên lễ sẽ lấy từ dòng đầu tiên của file `kinh_sang.txt`
  /// nếu có, nếu không có thì trả về tên mặc định theo nhóm.
  static Future<String?> detectFeast(String ymd) async {
    final parts = ymd.split('-');
    final mm = parts.length == 3 ? parts[1] : '10';
    final m = int.tryParse(mm)?.toString() ?? mm;
    final paths = <String>[
      'assets/kinh_thang_${m}/le_kinh_cong_giao_thang_${mm}_2025/$ymd/kinh_sang.txt',
      'assets/kinh_thang_${m}/le_nho_cong_giao_thang_${mm}_2025/$ymd/kinh_sang.txt',
      'assets/kinh_thang_${m}/le_trong_ton_giao_thang_${mm}_2025/$ymd/kinh_sang.txt',
    ];

    for (final path in paths) {
      try {
        final content = await rootBundle.loadString(path);
        // Lấy dòng đầu tiên làm tiêu đề lễ (nếu phù hợp). Nếu rỗng, dùng tên nhóm.
        final firstLine = content.split('\n').firstWhere(
          (l) => l.trim().isNotEmpty,
          orElse: () => '',
        );
        if (firstLine.isNotEmpty) {
          // Clean formatting tags từ tên lễ
          return _cleanFormattingTags(firstLine.trim());
        }
        if (path.contains('le_kinh_cong_giao')) return 'Lễ Kinh Công Giáo';
        if (path.contains('le_nho_cong_giao')) return 'Lễ Nhỏ Công Giáo';
        if (path.contains('le_trong_ton_giao')) return 'Lễ Trọng Tôn Giáo';
        return 'Ngày lễ';
      } catch (_) {
        // Không có file -> thử path tiếp theo
      }
    }
    return null;
  }

  /// Xóa các formatting tags khỏi text
  static String _cleanFormattingTags(String text) {
    return text
        .replaceAll('#CENTER_RED#', '')
        .replaceAll('#CENTER#', '')
        .replaceAll('#RED#', '')
        .replaceAll('#END#', '')
        .replaceAll('#EMD#', '')
        .replaceAll('[B]', '')
        .replaceAll('[/B]', '')
        .trim();
  }
}


