/// المسارات المعتمدة للـ 13 شاشة الأساسية في نسخة الـ MVP لتطبيق بُنيان.
abstract final class AppRoutes {
  // مشترك
  static const String designSystem = '/design-system';
  static const String auth = '/auth';
  static const String inbox = '/inbox';

  // رحلة صاحب المنزل (المالك) — 5 شاشات
  static const String ownerDiscover = '/owner/discover';
  static const String proPublicProfile = '/owner/pro/:id';
  static const String smartMatchWizard = '/owner/smart-match';
  static const String clientDashboard = '/owner/projects/:id';
  static const String clientOfferReview = '/owner/offers/:id/review';

  // رحلة المهني (بُنيان برو) — 6 شاشات
  static const String proHome = '/pro/home';
  static const String proLeads = '/pro/leads';
  static const String proEstimateBuilder = '/pro/estimates/create';
  static const String proProjectWorkspace = '/pro/projects/:id';
  static const String proDailyLogEditor = '/pro/projects/:id/daily-log';
  static const String proProfileSetup = '/pro/profile-verification';
}

