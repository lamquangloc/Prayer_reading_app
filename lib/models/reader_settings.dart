import 'dart:ui';

class ReaderSettings {
  final double backgroundLevel; // 0.0 (white) -> 1.0 (black)
  final double fontSize; // base size for normal text
  final bool isBold;

  const ReaderSettings({
    this.backgroundLevel = 0.0,
    this.fontSize = 15.0,
    this.isBold = false,
  });

  ReaderSettings copyWith({double? backgroundLevel, double? fontSize, bool? isBold}) {
    return ReaderSettings(
      backgroundLevel: backgroundLevel ?? this.backgroundLevel,
      fontSize: fontSize ?? this.fontSize,
      isBold: isBold ?? this.isBold,
    );
  }

  // Background color transitions: white -> warm yellow -> black
  Color get backgroundColor {
    // Split interpolation: [0, 0.5] white->yellow, [0.5,1] yellow->black
    final Color white = const Color(0xFFFFFFFF);
    final Color warm = const Color(0xFFF3E1B5); // warm yellow-ish
    final Color black = const Color(0xFF121212);

    if (backgroundLevel <= 0.5) {
      final t = backgroundLevel / 0.5;
      return _lerpColor(white, warm, t);
    } else {
      final t = (backgroundLevel - 0.5) / 0.5;
      return _lerpColor(warm, black, t);
    }
  }

  // Auto text color based on luminance for contrast
  Color get textColor {
    // If near dark end, switch to light text
    final luminance = backgroundColor.computeLuminance();
    return luminance < 0.35 ? const Color(0xFFF6E8C6) : const Color(0xFF1B1B1B);
  }

  Map<String, Object> toMap() => {
        'backgroundLevel': backgroundLevel,
        'fontSize': fontSize,
        'isBold': isBold,
      };

  static ReaderSettings fromMap(Map<String, Object?> map) {
    return ReaderSettings(
      backgroundLevel: (map['backgroundLevel'] as num?)?.toDouble() ?? 0.0,
      fontSize: (map['fontSize'] as num?)?.toDouble() ?? 15.0,
      isBold: (map['isBold'] as bool?) ?? false,
    );
  }

  static Color _lerpColor(Color a, Color b, double t) {
    return Color.lerp(a, b, t.clamp(0.0, 1.0))!;
  }
}


