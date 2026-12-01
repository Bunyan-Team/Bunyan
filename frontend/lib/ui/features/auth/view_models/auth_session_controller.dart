import 'package:flutter/foundation.dart';

import '../../../../domain/models/pro_profile_draft.dart';
import '../../../core/layout/adaptive_shell.dart';

/// نموذج الوجهة المحفوظة عندما يضغط الزائر على إجراء أو تبويب يتطلب تسجيل الدخول
/// ليعود إليها تلقائياً فور إتمام الدخول.
class PendingAuthIntent {
  const PendingAuthIntent({
    required this.actionLabel,
    this.workType,
    this.targetProId,
    this.targetTab,
  });

  final String actionLabel;
  final String? workType;
  final String? targetProId;
  final BunyanTab? targetTab;
}

/// حالات الملف المهني التي تحدد ظهور الأيقونة الخامسة «أعمالي» في المنتصف ومحتواها.
enum ProProfileState {
  none,
  incomplete,
  underReview,
  needsCompletion,
  verified,
}

/// خيارات سؤال «كيف تريد استخدام بُنيان؟» مرة واحدة عند التسجيل الجديد.
enum BunyanUsageChoice {
  seekingService,
  offeringServices,
}

/// مدير جلسة الحساب الموحد وحالة الملف المهني وسياق الوجهة المحفوظة وفق الإصدار 03.
class AuthSessionController extends ChangeNotifier {
  bool _isAuthenticated = false;
  bool get isAuthenticated => _isAuthenticated;

  String? _userEmail;
  String? get userEmail => _userEmail;

  String? _userFullName;
  String? get userFullName => _userFullName;

  ProProfileState _proProfileState = ProProfileState.none;
  ProProfileState get proProfileState => _proProfileState;

  ProProfileDraft _proDraft = const ProProfileDraft();
  ProProfileDraft get proDraft => _proDraft;

  String? _adminReviewNote;
  String? get adminReviewNote => _adminReviewNote;

  /// تظهر الأيقونة الخامسة «أعمالي» في منتصف شريط الشاشة الرئيسية فقط عند الدخول كمهني.
  bool get hasProWorkspace =>
      _isAuthenticated && _proProfileState != ProProfileState.none;

  PendingAuthIntent? _pendingIntent;
  PendingAuthIntent? get pendingIntent => _pendingIntent;

  void savePendingIntent(PendingAuthIntent intent) {
    _pendingIntent = intent;
    notifyListeners();
  }

  void clearPendingIntent() {
    if (_pendingIntent == null) return;
    _pendingIntent = null;
    notifyListeners();
  }

  PendingAuthIntent? completeSignIn({
    required String email,
    String? fullName,
    ProProfileState proState = ProProfileState.none,
  }) {
    _isAuthenticated = true;
    _userEmail = email;
    if (fullName != null && fullName.trim().isNotEmpty) {
      _userFullName = fullName.trim();
    }
    _proProfileState = proState;
    final resolvedIntent = _pendingIntent;
    _pendingIntent = null;
    notifyListeners();
    return resolvedIntent;
  }

  void startProProfile() {
    _isAuthenticated = true;
    if (_proProfileState == ProProfileState.none) {
      _proProfileState = ProProfileState.incomplete;
    }
    notifyListeners();
  }

  /// حفظ مسودة الملف المهني دون إرسال الوثائق بعد (الحالة تبقى incomplete: «أكمل ملفك»).
  void saveProDraft(ProProfileDraft draft) {
    _proDraft = draft;
    if (_proProfileState == ProProfileState.none) {
      _proProfileState = ProProfileState.incomplete;
    }
    notifyListeners();
  }

  /// إرسال الملف المهني مع وثائق التوثيق وصيغة العقد للمراجعة من قِبل الإدارة.
  void submitProForReview(ProProfileDraft draft) {
    _proDraft = draft;
    _proProfileState = ProProfileState.underReview;
    _adminReviewNote = null;
    notifyListeners();
  }

  /// تسجيل ملاحظة إدارية تطلب من المهني استكمال وثيقة أو بيان قبل الاعتماد.
  void requestProCompletion(String note) {
    _proProfileState = ProProfileState.needsCompletion;
    _adminReviewNote = note;
    notifyListeners();
  }

  void signOut() {
    _isAuthenticated = false;
    _userEmail = null;
    _userFullName = null;
    _proProfileState = ProProfileState.none;
    _proDraft = const ProProfileDraft();
    _adminReviewNote = null;
    _pendingIntent = null;
    notifyListeners();
  }
}
