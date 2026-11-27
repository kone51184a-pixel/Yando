import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'app_colors.dart';

/// Styles de texte (police Manrope).
abstract final class AppText {
  static TextStyle _m(
    double size,
    FontWeight w,
    Color c, {
    double? height,
    double? letter,
  }) => GoogleFonts.manrope(
    fontSize: size,
    fontWeight: w,
    color: c,
    height: height,
    letterSpacing: letter,
  );

  static final display = _m(
    40,
    FontWeight.w800,
    Colors.white,
    height: 1.05,
    letter: -1,
  );
  static final title = _m(
    26,
    FontWeight.w800,
    AppColors.textPrimary,
    height: 1.2,
  );
  static final titleMedium = _m(20, FontWeight.w800, AppColors.textPrimary);
  static final heading = _m(17, FontWeight.w800, AppColors.textPrimary);
  static final body = _m(
    14,
    FontWeight.w500,
    AppColors.textSecondary,
    height: 1.5,
  );
  static final bodyOnNavy = _m(
    17,
    FontWeight.w500,
    AppColors.onNavyMuted,
    height: 1.5,
  );
  static final label = _m(12, FontWeight.w700, AppColors.textPrimary);
  static final labelMuted = _m(12, FontWeight.w500, AppColors.textSecondary);
  static final small = _m(11, FontWeight.w500, AppColors.textMuted);
  static final eyebrow = _m(11, FontWeight.w800, AppColors.orange, letter: 1.6);
  static final eyebrowMuted = _m(
    11,
    FontWeight.w800,
    AppColors.textMuted,
    letter: 1.4,
  );
  static final button = _m(15, FontWeight.w800, Colors.white);
  static final buttonDark = _m(15, FontWeight.w800, AppColors.navy);
  static final tab = _m(11, FontWeight.w700, AppColors.textMuted);
}
