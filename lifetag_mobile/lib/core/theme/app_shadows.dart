import 'package:flutter/material.dart';

class AppShadows {
  static List<BoxShadow> get clayButton => [
        BoxShadow(
          color: const Color(0xFFACCBFA).withOpacity(0.8),
          offset: const Offset(0, 20),
          blurRadius: 40,
        ),
        // Inset shadows are hard in Flutter, but we can use gradients and borders to simulate
      ];

  static List<BoxShadow> get clayCard => [
        BoxShadow(
          color: const Color(0xFF98A7C5).withOpacity(0.2),
          offset: const Offset(0, 10),
          blurRadius: 30,
        ),
        BoxShadow(
          color: const Color(0xFF98A7C5).withOpacity(0.15),
          offset: const Offset(0, 40),
          blurRadius: 80,
        ),
      ];
}
