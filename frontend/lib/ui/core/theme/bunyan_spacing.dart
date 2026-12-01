/// ثوابت المسافات، الحواف، ونقاط التوقف للتصميم المتجاوب (جوال + تابلت + ويب).
abstract final class BunyanSpacing {
  // المسافات القياسية
  static const double xs = 4.0;
  static const double sm = 8.0;
  static const double md = 12.0;
  static const double lg = 16.0;
  static const double xl = 24.0;
  static const double xxl = 32.0;

  // أنصاف أقطار الحواف (مستوحاة من نظافة بطاقات وأزرار Houzz)
  static const double radiusSm = 6.0;
  static const double radiusMd = 8.0;
  static const double radiusLg = 12.0;
  static const double radiusXl = 16.0;

  // نقاط التوقف للتخطيط المتجاوب (Adaptive Breakpoints)
  static const double tabletBreakpoint = 720.0;
  static const double desktopBreakpoint = 1080.0;
  static const double maxContentWidth = 1180.0;
}

