import 'package:flutter/material.dart';

/// Town hall level range supported by the app.
const int kMinTownHall = 3;
const int kMaxTownHall = 18;

/// Returns a display colour for a given town hall level.
/// Groups: 1-6 gray, 7-9 green, 10-12 blue, 13-17 gold.
Color townHallColour(int level) {
  if (level <= 6) return const Color(0xFF888780);
  if (level <= 9) return const Color(0xFF3B6D11);
  if (level <= 12) return const Color(0xFF185FA5);
  return const Color(0xFF854F0B);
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