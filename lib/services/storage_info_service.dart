import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'dart:io';

class StorageInfoService {
  static Future<String> getStoragePath() async {
    try {
      if (Platform.isAndroid) {
        final directory = await getApplicationDocumentsDirectory();
        return directory.path;
      } else if (Platform.isIOS) {
        final directory = await getApplicationDocumentsDirectory();
        return directory.path;
      }
      return 'Unknown platform';
    } catch (e) {
      return 'Error: $e';
    }
  }

  static Future<List<String>> getHiveBoxFiles() async {
    try {
      final directory = await getApplicationDocumentsDirectory();
      final dir = Directory(directory.path);
      
      if (!await dir.exists()) {
        return [];
      }
      
      final files = dir.listSync()
          .whereType<File>()
          .where((file) => 
              file.path.endsWith('.hive') || 
              file.path.endsWith('.lock'))
          .map((file) => file.path)
          .toList();
      
      return files;
    } catch (e) {
      return ['Error: $e'];
    }
  }
}

