import 'package:flutter/services.dart';

class KeyboardService {
  static const MethodChannel _channel = MethodChannel('com.example.doanmonhocltdd/keyboard');

  static Future<void> showInputMethodPicker() async {
    try {
      await _channel.invokeMethod('showInputMethodPicker');
    } catch (_) {}
  }

  static Future<void> openInputMethodSettings() async {
    try {
      await _channel.invokeMethod('openInputMethodSettings');
    } catch (_) {}
  }
}


