import 'package:flutter/material.dart';

class MochiTheme {
  static const Color bgDark = Color(0xFF07071C);
  static const Color bgPurple = Color(0xFF1A0B3B);
  static const Color neonPurple = Color(0xFFA855F7);
  static const Color neonPink = Color(0xFFEC4899);
  static const Color neonBlue = Color(0xFF3B82F6);
  static const Color goldTop = Color(0xFFFFE033);
  static const Color goldBottom = Color(0xFFF59E0B);

  static const BoxDecoration mainGradient = BoxDecoration(
    gradient: RadialGradient(
      center: Alignment(0.0, -0.2),
      radius: 1.1,
      colors: [
        Color(0xFF1D1042),
        Color(0xFF0A0922),
        Color(0xFF050514),
      ],
    ),
  );
}