import 'package:flutter/material.dart';
import 'package:clash_app/utils/constants.dart';

/// A small coloured badge displaying a Town Hall level number.
///
/// Uses [townHallColour] from constants.dart so the colour matches the
/// official TH tier for that level.
class ThBadge extends StatelessWidget {
  const ThBadge({
    super.key,
    required this.level,
    this.isBuilder = false,
    this.size = BadgeSize.medium,
  });

  final int level;
  final bool isBuilder;
  final BadgeSize size;

  @override
  Widget build(BuildContext context) {
    final color = townHallColour(level, isBuilder: isBuilder);
    final (double fontSize, double padH, double padV, double radius) =
        switch (size) {
      BadgeSize.small  => (9.0,  5.0,  2.0, 4.0),
      BadgeSize.medium => (11.0, 7.0,  3.0, 6.0),
      BadgeSize.large  => (14.0, 10.0, 5.0, 8.0),
    };

    return Container(
      padding: EdgeInsets.symmetric(horizontal: padH, vertical: padV),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(radius),
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.4),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Text(
        '${isBuilder ? 'BH' : 'TH'}$level',
        style: TextStyle(
          fontSize: fontSize,
          fontWeight: FontWeight.w800,
          color: _contrastColour(color),
          letterSpacing: 0.3,
        ),
      ),
    );
  }

  /// Returns black or white depending on background luminance.
  Color _contrastColour(Color bg) =>
      bg.computeLuminance() > 0.4 ? Colors.black87 : Colors.white;
}

enum BadgeSize { small, medium, large }