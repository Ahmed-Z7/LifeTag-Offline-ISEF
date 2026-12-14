import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'app_colors.dart';

class AppTypography {
  static TextStyle get body => GoogleFonts.inter(
        color: AppColors.text,
        fontSize: 16,
      );

  static TextStyle get display => GoogleFonts.plusJakartaSans(
        color: AppColors.text,
        fontWeight: FontWeight.bold,
      );

  static TextStyle get displayMedium => display.copyWith(
        fontSize: 24,
        fontWeight: FontWeight.bold,
      );

  static TextStyle get labelLarge => display.copyWith(
        fontSize: 16,
        fontWeight: FontWeight.w600,
      );

  static TextTheme get textTheme => TextTheme(
        bodyLarge: body,
        bodyMedium: body.copyWith(fontSize: 14),
        displayLarge: display.copyWith(fontSize: 32, fontWeight: FontWeight.w900),
        displayMedium: displayMedium,
        titleLarge: display.copyWith(fontSize: 20, fontWeight: FontWeight.bold),
        labelLarge: labelLarge,
      );
}
