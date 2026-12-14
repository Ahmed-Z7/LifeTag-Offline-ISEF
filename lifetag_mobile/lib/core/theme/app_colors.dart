import 'package:flutter/material.dart';

class AppColors {
  static const Color background = Color(0xFFF8FBFF);
  static const Color text = Color(0xFF1A1C1E);
  static const Color primaryBlue = Color(0xFF005ADC);
  static const Color lightBlue = Color(0xFF8CDCFE);
  static const Color accentBlue = Color(0xFF0062FF);
  static const Color cardShadow = Color(0x3398A7C5); // rgba(152, 167, 197, 0.2)
  static const Color buttonShadow = Color(0xCCACCBFA); // rgba(172, 203, 250, 0.8)
}

class AppGradients {
  static const LinearGradient primary = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      AppColors.lightBlue,
      AppColors.primaryBlue,
    ],
    stops: [0.0, 1.0],
    transform: GradientRotation(333 * 3.1415927 / 180),
  );
}
