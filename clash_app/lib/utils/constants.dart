import 'package:flutter/material.dart';

/// Town hall level range supported by the app.
const int kMinTownHall = 3;
const int kMaxTownHall = 18;

/// Returns a display colour for a given town hall or builder hall level.
/// Pass [isBuilder] true for Builder Base levels, which always use gold.
Color townHallColour(int level, {bool isBuilder = false}) {
  if (isBuilder) return const Color(0xFFC8A96E); // Builder Hall gold
  switch (level) {
    case 18: return const Color(0xFF4B6EAF); // Meteor Blue
    case 17: return const Color(0xFF3B2F1E); // Black Gold
    case 16: return const Color(0xFFC2673A); // Red Sand
    case 15: return const Color(0xFF5B2D8E); // Deep Purple
    case 14: return const Color(0xFF2D6A2D); // Forest Green
    case 13: return const Color(0xFF5BB8C8); // Ice Blue
    case 12: return const Color(0xFF1B6FE8); // Electro Blue
    case 11: return const Color(0xFF6B6865); // Castle Grey
    case 10: return const Color(0xFFCC3B1E); // Lava Red
    case 9:  return const Color(0xFF4A4845); // Dark Grey
    default: return const Color(0xFF3B6D11); // Green (TH3–8)
  }
}

/// App colour palette.
class AppColours {
  AppColours._();

  static const Color primary = Color(0xFF1A1A2E);
  static const Color gold = Color(0xFFC8A96E);
  static const Color accent = Color(0xFF4A90D9);
  static const Color surface = Color(0xFFF5F0E8);
  static const Color error = Color(0xFFE24B4A);
}