import 'package:shared_preferences/shared_preferences.dart';
import '../models/reader_settings.dart';

class ReaderSettingsService {
  static const String _prefix = 'reader_settings_';
  static const String _keyBackground = '${_prefix}bg_level';
  static const String _keyFontSize = '${_prefix}font_size';
  static const String _keyBold = '${_prefix}bold';

  Future<ReaderSettings> load() async {
    final prefs = await SharedPreferences.getInstance();
    final bg = prefs.getDouble(_keyBackground) ?? 0.0;
    final size = prefs.getDouble(_keyFontSize) ?? 15.0;
    final bold = prefs.getBool(_keyBold) ?? false;
    return ReaderSettings(backgroundLevel: bg, fontSize: size, isBold: bold);
  }

  Future<void> save(ReaderSettings settings) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble(_keyBackground, settings.backgroundLevel);
    await prefs.setDouble(_keyFontSize, settings.fontSize);
    await prefs.setBool(_keyBold, settings.isBold);
  }
}


