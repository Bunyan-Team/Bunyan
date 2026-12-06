import 'package:flutter/material.dart';

/// لوحة الألوان الرسمية المعتمدة نهائياً لمشروع «بُنيان» (الخيار الأول:
/// أزرق المخططات الهندسية الكحلي + الآجري المعماري اليمني + خلفية الحجر الرملي الدافئ).
abstract final class BunyanColors {
  // 1. اللون الأساسي للهوية والأزرار (Primary — Blueprint Navy)
  static const Color primary900 = Color(0xFF0F2439);
  static const Color primary800 = Color(0xFF16324F); // Main CTA & Brand Core
  static const Color primary700 = Color(0xFF1E4368);
  static const Color primary600 = Color(0xFF295887);
  static const Color primary100 = Color(0xFFDCE6F2);
  static const Color primary50 = Color(0xFFF0F4F9);

  // 2. اللون المميز المعماري (Secondary Accent — Yemeni Terracotta)
  static const Color accent700 = Color(0xFF9C4522);
  static const Color accent500 = Color(0xFFC4623A); // Main Architectural Accent
  static const Color accent300 = Color(0xFFE59A78);
  static const Color accent100 = Color(0xFFFCEEE8);

  // لون مخصص لنجوم التقييم
  static const Color starGold = Color(0xFFE59819);

  // 3. أسطح الحجر الرملي والنصوص والحدود (Warm Limestone Surfaces & Neutrals)
  static const Color scaffoldBg = Color(0xFFF7F5F2);
  static const Color cardBg = Color(0xFFFFFFFF);
  static const Color subtleBg = Color(0xFFEFECE6);
  static const Color border = Color(0xFFE4DFD7);
  static const Color inkPrimary = Color(0xFF14212E);
  static const Color inkMuted = Color(0xFF5A6775);
  static const Color inkHint = Color(0xFF8592A0);

  // 4. ألوان الحالات الدلالية المنفصلة كلياً عن لون الهوية
  static const Color verifiedInk = Color(0xFF15803D);
  static const Color verifiedBg = Color(0xFFDCFCE7);
  static const Color verifiedBorder = Color(0xFFBBF7D0);

  static const Color infoInk = Color(0xFF0369A1);
  static const Color infoBg = Color(0xFFE0F2FE);
  static const Color infoBorder = Color(0xFFBAE6FD);

  static const Color warningInk = Color(0xFFB45309);
  static const Color warningBg = Color(0xFFFEF3C7);
  static const Color warningBorder = Color(0xFFFDE68A);

  static const Color dangerInk = Color(0xFFB91C1C);
  static const Color dangerBg = Color(0xFFFEE2E2);
  static const Color dangerBorder = Color(0xFFFECACA);

  // 5. لمسات Houzz Pro الاحترافية لشاشات المهني (أسطح هادئة مع نقاط لونية حيوية مدروسة)
  static const Color proCanvas = Color(0xFFF6F5F2);
  static const Color proTileBg = Color(0xFFF8F7F4);
  static const Color proSquircleBg = Color(0xFFF4F3EF);
  static const Color proPillBg = Color(0xFFF2F1ED);
  static const Color proBorder = Color(0xFFE8E5DE);
  static const Color proCharcoal = Color(0xFF18181B);
  static const Color proEmerald = Color(0xFF149E73);
  static const Color proTerracotta = Color(0xFFD96B38);
  static const Color proBlue = Color(0xFF2563EB);
  static const Color proAmber = Color(0xFFD99B16);

  static const List<Color> proAvatarPalette = <Color>[
    Color(0xFF2E6F5E),
    Color(0xFF8C4A32),
    Color(0xFF355987),
    Color(0xFF6B4E71),
    Color(0xFF9A6B2F),
  ];
}
