import 'package:flutter/material.dart';

import 'bunyan_colors.dart';

/// السلم التيبوغرافي الرسمي المبني على عائلة خط IBM Plex Sans Arabic.
abstract final class BunyanTypography {
  static const String fontFamily = 'IBMPlexSansArabic';

  /// خاصية رصف الأرقام عمودياً في جداول الأسعار والتواريخ والنسب المئوية.
  static const List<FontFeature> tabularNums = <FontFeature>[
    FontFeature.tabularFigures(),
  ];

  static TextTheme get textTheme => const TextTheme(
        headlineLarge: TextStyle(
          fontFamily: fontFamily,
          fontSize: 26,
          fontWeight: FontWeight.w700,
          height: 1.3,
          color: BunyanColors.inkPrimary,
        ),
        headlineMedium: TextStyle(
          fontFamily: fontFamily,
          fontSize: 22,
          fontWeight: FontWeight.w700,
          height: 1.35,
          color: BunyanColors.inkPrimary,
        ),
        headlineSmall: TextStyle(
          fontFamily: fontFamily,
          fontSize: 19,
          fontWeight: FontWeight.w700,
          height: 1.4,
          color: BunyanColors.inkPrimary,
        ),
        titleLarge: TextStyle(
          fontFamily: fontFamily,
          fontSize: 17,
          fontWeight: FontWeight.w600,
          height: 1.45,
          color: BunyanColors.inkPrimary,
        ),
        titleMedium: TextStyle(
          fontFamily: fontFamily,
          fontSize: 15.5,
          fontWeight: FontWeight.w600,
          height: 1.45,
          color: BunyanColors.inkPrimary,
        ),
        titleSmall: TextStyle(
          fontFamily: fontFamily,
          fontSize: 14,
          fontWeight: FontWeight.w600,
          height: 1.45,
          color: BunyanColors.inkPrimary,
        ),
        bodyLarge: TextStyle(
          fontFamily: fontFamily,
          fontSize: 15,
          fontWeight: FontWeight.w400,
          height: 1.65,
          color: BunyanColors.inkPrimary,
        ),
        bodyMedium: TextStyle(
          fontFamily: fontFamily,
          fontSize: 13.5,
          fontWeight: FontWeight.w400,
          height: 1.6,
          color: BunyanColors.inkMuted,
        ),
        bodySmall: TextStyle(
          fontFamily: fontFamily,
          fontSize: 12,
          fontWeight: FontWeight.w400,
          height: 1.5,
          color: BunyanColors.inkHint,
        ),
        labelLarge: TextStyle(
          fontFamily: fontFamily,
          fontSize: 14,
          fontWeight: FontWeight.w600,
          height: 1.3,
          color: BunyanColors.inkPrimary,
        ),
        labelMedium: TextStyle(
          fontFamily: fontFamily,
          fontSize: 12.5,
          fontWeight: FontWeight.w600,
          height: 1.3,
          color: BunyanColors.inkPrimary,
        ),
      );
}

