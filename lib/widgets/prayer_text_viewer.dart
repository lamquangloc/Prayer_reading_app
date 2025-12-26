import 'package:flutter/material.dart';
import '../models/reader_settings.dart';

class PrayerTextViewer extends StatelessWidget {
  final String content;
  final ReaderSettings settings;

  const PrayerTextViewer({super.key, required this.content, required this.settings});

  @override
  Widget build(BuildContext context) {
    final baseStyle = TextStyle(
      fontSize: settings.fontSize,
      color: settings.textColor,
      fontWeight: settings.isBold ? FontWeight.w600 : FontWeight.w400,
      height: 1.6,
    );

    return Container(
      color: settings.backgroundColor,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: DefaultTextStyle.merge(
          style: baseStyle,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: _buildLines(content, baseStyle),
          ),
        ),
      ),
    );
  }

  List<Widget> _buildLines(String text, TextStyle baseStyle) {
    final List<Widget> widgets = [];
    final lines = text.split('\n');
    
    for (final line in lines) {
      if (line.trim().isEmpty) {
        widgets.add(const SizedBox(height: 8));
        continue;
      }
      
      widgets.add(_buildLine(line));
    }
    
    return widgets;
  }

  Widget _buildLine(String line) {
    // Handle #CENTER_RED#
    if (line.contains('#CENTER_RED#')) {
      final text = _cleanTags(line, ['#CENTER_RED#', '#END#']);
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Text(
          text,
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: Colors.red,
            fontWeight: FontWeight.bold,
          ),
        ),
      );
    }
    
    // Handle #CENTER#
    if (line.contains('#CENTER#')) {
      final text = _cleanTags(line, ['#CENTER#', '#END#']);
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Text(
          text,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
          ),
        ),
      );
    }
    
    // Handle regular line - remove all tags and display
    final cleanedLine = _cleanTags(line, ['#RED#', '#END#', '#CENTER_RED#', '#CENTER#', '#EMD#']);
    final textWithoutBrackets = cleanedLine
        .replaceAll('[B]', '')
        .replaceAll('[/B]', '');
    
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Text(
        textWithoutBrackets,
      ),
    );
  }
  
  String _cleanTags(String text, List<String> tags) {
    String cleaned = text;
    for (final tag in tags) {
      cleaned = cleaned.replaceAll(tag, '');
    }
    return cleaned.trim();
  }
}

