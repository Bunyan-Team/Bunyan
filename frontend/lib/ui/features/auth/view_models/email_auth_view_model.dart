import 'package:flutter/foundation.dart';

enum EmailAuthMode {
  signIn,
  signUp,
}

enum EmailAuthErrorType {
  none,
  invalidCredentials,
  networkFailure,
}

/// نموذج إدارة حالة وحقول شاشة الدخول وإنشاء الحساب بالبريد الإلكتروني (الشاشة 03).
class EmailAuthViewModel extends ChangeNotifier {
  EmailAuthViewModel({
    EmailAuthMode initialMode = EmailAuthMode.signIn,
  }) : _mode = initialMode;

  EmailAuthMode _mode;
  EmailAuthMode get mode => _mode;
  bool get isSignUp => _mode == EmailAuthMode.signUp;

  bool _obscurePassword = true;
  bool get obscurePassword => _obscurePassword;

  bool _isSubmitting = false;
  bool get isSubmitting => _isSubmitting;

  String? _emailError;
  String? get emailError => _emailError;

  String? _passwordError;
  String? get passwordError => _passwordError;

  EmailAuthErrorType _bannerErrorType = EmailAuthErrorType.none;
  EmailAuthErrorType get bannerErrorType => _bannerErrorType;

  String? _bannerErrorMessage;
  String? get bannerErrorMessage => _bannerErrorMessage;

  static final RegExp _emailRegex = RegExp(
    r'^[a-zA-Z0-9._%+\-]+@[a-zA-Z0-9.\-]+\.[a-zA-Z]{2,}$',
  );

  void toggleMode() {
    _mode = isSignUp ? EmailAuthMode.signIn : EmailAuthMode.signUp;
    clearErrors();
    notifyListeners();
  }

  void setMode(EmailAuthMode targetMode) {
    if (_mode == targetMode) return;
    _mode = targetMode;
    clearErrors();
    notifyListeners();
  }

  void togglePasswordVisibility() {
    _obscurePassword = !_obscurePassword;
    notifyListeners();
  }

  void clearErrors() {
    if (_emailError == null &&
        _passwordError == null &&
        _bannerErrorMessage == null) {
      return;
    }
    _emailError = null;
    _passwordError = null;
    _bannerErrorType = EmailAuthErrorType.none;
    _bannerErrorMessage = null;
    notifyListeners();
  }

  void onEmailChanged(String _) {
    if (_emailError != null || _bannerErrorMessage != null) {
      _emailError = null;
      _bannerErrorType = EmailAuthErrorType.none;
      _bannerErrorMessage = null;
      notifyListeners();
    }
  }

  void onPasswordChanged(String _) {
    if (_passwordError != null || _bannerErrorMessage != null) {
      _passwordError = null;
      _bannerErrorType = EmailAuthErrorType.none;
      _bannerErrorMessage = null;
      notifyListeners();
    }
  }

  bool validateInputs({
    required String rawEmail,
    required String password,
  }) {
    final email = rawEmail.trim();
    String? nextEmailErr;
    String? nextPassErr;

    if (email.isEmpty) {
      nextEmailErr = 'يرجى إدخال البريد الإلكتروني.';
    } else if (!_emailRegex.hasMatch(email)) {
      nextEmailErr = 'صيغة البريد الإلكتروني غير صحيحة (مثال: name@domain.com).';
    }

    if (password.isEmpty) {
      nextPassErr = 'يرجى إدخال كلمة المرور.';
    } else if (isSignUp && password.length < 8) {
      nextPassErr = 'يجب أن تتكون كلمة المرور من 8 أحرف أو أرقام على الأقل.';
    } else if (!isSignUp && password.length < 6) {
      nextPassErr = 'كلمة المرور المدخلة قصيرة جداً.';
    }

    _emailError = nextEmailErr;
    _passwordError = nextPassErr;
    _bannerErrorType = EmailAuthErrorType.none;
    _bannerErrorMessage = null;
    notifyListeners();

    return nextEmailErr == null && nextPassErr == null;
  }

  /// تنفيذ محاكاة دقيقة للدخول أو إنشاء الحساب مع دعم اختبار خطأ البيانات وتعذر الاتصال
  /// مع بقاء جميع البيانات المدخلة محفوظة عند الفشل لإعادة المحاولة.
  Future<bool> submit({
    required String rawEmail,
    required String password,
  }) async {
    if (_isSubmitting) return false;
    if (!validateInputs(rawEmail: rawEmail, password: password)) {
      return false;
    }

    _isSubmitting = true;
    notifyListeners();

    await Future<void>.delayed(const Duration(milliseconds: 280));

    final normalizedEmail = rawEmail.trim().toLowerCase();

    // دعم اختبار حالة تعذر الاتصال كما نص مرجع الإصدار 03
    if (normalizedEmail.contains('offline')) {
      _isSubmitting = false;
      _bannerErrorType = EmailAuthErrorType.networkFailure;
      _bannerErrorMessage =
          'تعذر الاتصال بالخادم. تحقق من اتصال الإنترنت وحاول مرة أخرى.';
      notifyListeners();
      return false;
    }

    // دعم اختبار خطأ بيانات الدخول لحساب قائم
    if (!isSignUp && password == 'wrongpass') {
      _isSubmitting = false;
      _bannerErrorType = EmailAuthErrorType.invalidCredentials;
      _bannerErrorMessage =
          'البريد الإلكتروني أو كلمة المرور غير صحيحة. يرجى التحقق والمحاولة مجدداً.';
      notifyListeners();
      return false;
    }

    _isSubmitting = false;
    notifyListeners();
    return true;
  }

  static bool isValidEmail(String rawEmail) {
    return _emailRegex.hasMatch(rawEmail.trim());
  }
}

