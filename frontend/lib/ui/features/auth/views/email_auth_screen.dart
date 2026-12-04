import 'package:flutter/material.dart';

import '../../../core/motion/bunyan_motion.dart';
import '../../../core/theme/bunyan_colors.dart';
import '../view_models/auth_session_controller.dart';
import '../view_models/email_auth_view_model.dart';

/// الشاشة (03): الدخول وإنشاء الحساب بالبريد الإلكتروني — مطابقة للإصدار 03 (الصفحة 2):
/// - للحساب القائم: حقلا البريد وكلمة المرور وإجراء «نسيت كلمة المرور؟».
/// - للحساب الجديد: رابط «إنشاء حساب» يفتح إدخال البريد وكلمة المرور دون أي حقول موقع جغرافي.
/// - عرض رسائل واضحة عند خطأ الإدخال أو تعذر الاتصال مع حفظ ما كتبه المستخدم.
/// - شاشة مستقلة كاملة (Full-Screen) بدون شريط تنقل سفلي، ومعزولة الاتجاه (LTR) للبريد وكلمة المرور.
class EmailAuthScreen extends StatefulWidget {
  const EmailAuthScreen({
    required this.session,
    this.initialMode = EmailAuthMode.signIn,
    this.onSignInSuccess,
    this.onSignUpSuccess,
    super.key,
  });

  final AuthSessionController session;
  final EmailAuthMode initialMode;
  final ValueChanged<PendingAuthIntent?>? onSignInSuccess;
  final ValueChanged<String>? onSignUpSuccess;

  @override
  State<EmailAuthScreen> createState() => _EmailAuthScreenState();
}

class _EmailAuthScreenState extends State<EmailAuthScreen> {
  late final EmailAuthViewModel _viewModel;
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final FocusNode _emailFocus = FocusNode();
  final FocusNode _passwordFocus = FocusNode();

  @override
  void initState() {
    super.initState();
    _viewModel = EmailAuthViewModel(initialMode: widget.initialMode);
  }

  @override
  void dispose() {
    _viewModel.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _emailFocus.dispose();
    _passwordFocus.dispose();
    super.dispose();
  }

  Future<void> _handleSubmit() async {
    FocusScope.of(context).unfocus();
    final email = _emailController.text.trim();
    final password = _passwordController.text;

    final ok = await _viewModel.submit(
      rawEmail: email,
      password: password,
    );
    if (!ok || !mounted) return;

    if (_viewModel.isSignUp) {
      if (widget.onSignUpSuccess != null) {
        widget.onSignUpSuccess!(email);
      } else {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            const SnackBar(
              behavior: SnackBarBehavior.floating,
              backgroundColor: BunyanColors.primary900,
              content: Text(
                'تم التحقق من بيانات الحساب الجديد — الشاشة التالية (04): اختيار الاستخدام',
                style: TextStyle(color: Colors.white, fontSize: 13),
              ),
              duration: Duration(seconds: 2),
            ),
          );
      }
      return;
    }

    // في حالة تسجيل الدخول لحساب قائم: تفعيل الجلسة وإعادة المستخدم لوجهته المحفوظة
    final resolvedIntent = widget.session.completeSignIn(email: email);
    if (widget.onSignInSuccess != null) {
      widget.onSignInSuccess!(resolvedIntent);
    } else if (mounted) {
      Navigator.of(context).popUntil((route) => route.isFirst);
    }
  }

  Future<void> _openForgotPasswordSheet() async {
    FocusScope.of(context).unfocus();
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (sheetContext) => _ForgotPasswordSheet(
        initialEmail: _emailController.text.trim(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _viewModel,
      builder: (context, _) {
        final isSignUp = _viewModel.isSignUp;

        return Scaffold(
          backgroundColor: BunyanColors.cardBg,
          resizeToAvoidBottomInset: true,
          appBar: AppBar(
            backgroundColor: BunyanColors.cardBg,
            elevation: 0,
            scrolledUnderElevation: 0,
            leading: IconButton(
              tooltip: 'رجوع',
              onPressed: () => Navigator.of(context).maybePop(),
              icon: const Icon(
                Icons.arrow_back_rounded,
                size: 22,
                color: BunyanColors.inkPrimary,
              ),
            ),
          ),
          body: SafeArea(
            top: false,
            child: Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // 1. عنوان الشاشة المتغير بسلاسة بين الدخول وإنشاء الحساب
                      AnimatedSwitcher(
                        duration: BunyanMotion.fast,
                        switchInCurve: BunyanMotion.curve,
                        switchOutCurve: BunyanMotion.reverseCurve,
                        child: Align(
                          key: ValueKey<bool>(isSignUp),
                          alignment: AlignmentDirectional.centerStart,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text(
                                isSignUp
                                    ? 'إنشاء حساب في بُنيان'
                                    : 'تسجيل الدخول بالبريد الإلكتروني',
                                style: const TextStyle(
                                  fontSize: 21,
                                  fontWeight: FontWeight.w700,
                                  height: 1.28,
                                  color: BunyanColors.inkPrimary,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                isSignUp
                                    ? 'أدخل بريدك الإلكتروني وكلمة مرور قوية للمتابعة.'
                                    : 'أدخل بريدك الإلكتروني وكلمة المرور للمتابعة إلى حسابك.',
                                style: const TextStyle(
                                  fontSize: 13.5,
                                  height: 1.5,
                                  color: BunyanColors.inkMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 22),

                      // 2. شريط التنبيه الواضح عند خطأ بيانات الدخول أو تعذر الاتصال
                      AnimatedSize(
                        duration: BunyanMotion.fast,
                        curve: BunyanMotion.curve,
                        alignment: Alignment.topCenter,
                        child: _viewModel.bannerErrorMessage != null
                            ? Padding(
                                padding: const EdgeInsets.only(bottom: 16),
                                child: _AuthErrorBanner(
                                  message: _viewModel.bannerErrorMessage!,
                                  isNetworkError: _viewModel.bannerErrorType ==
                                      EmailAuthErrorType.networkFailure,
                                ),
                              )
                            : const SizedBox.shrink(),
                      ),

                      // 3. حقل البريد الإلكتروني (معزول الاتجاه LTR لقراءة البريد بدون انعكاس)
                      _FieldLabel(label: 'البريد الإلكتروني'),
                      const SizedBox(height: 6),
                      Directionality(
                        textDirection: TextDirection.ltr,
                        child: TextField(
                          key: const ValueKey<String>('email_input'),
                          controller: _emailController,
                          focusNode: _emailFocus,
                          keyboardType: TextInputType.emailAddress,
                          textInputAction: TextInputAction.next,
                          autocorrect: false,
                          enableSuggestions: false,
                          onChanged: _viewModel.onEmailChanged,
                          onSubmitted: (_) => _passwordFocus.requestFocus(),
                          style: const TextStyle(
                            fontSize: 14.5,
                            color: BunyanColors.inkPrimary,
                          ),
                          decoration: _houzzFieldDecoration(
                            hintText: 'name@example.com',
                            hasError: _viewModel.emailError != null,
                          ),
                        ),
                      ),
                      if (_viewModel.emailError != null) ...[
                        const SizedBox(height: 5),
                        _InlineFieldError(message: _viewModel.emailError!),
                      ],

                      const SizedBox(height: 16),

                      // 4. حقل كلمة المرور مع زر إظهار/إخفاء واضح لقارئ الشاشة
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const _FieldLabel(label: 'كلمة المرور'),
                          if (!isSignUp)
                            Semantics(
                              button: true,
                              child: InkWell(
                                borderRadius: BorderRadius.circular(4),
                                onTap: _openForgotPasswordSheet,
                                child: const Padding(
                                  padding: EdgeInsets.symmetric(
                                    horizontal: 2,
                                    vertical: 2,
                                  ),
                                  child: Text(
                                    'نسيت كلمة المرور؟',
                                    style: TextStyle(
                                      fontSize: 12.8,
                                      fontWeight: FontWeight.w600,
                                      color: BunyanColors.primary700,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Directionality(
                        textDirection: TextDirection.ltr,
                        child: TextField(
                          key: const ValueKey<String>('password_input'),
                          controller: _passwordController,
                          focusNode: _passwordFocus,
                          obscureText: _viewModel.obscurePassword,
                          textInputAction: TextInputAction.done,
                          autocorrect: false,
                          enableSuggestions: false,
                          onChanged: _viewModel.onPasswordChanged,
                          onSubmitted: (_) => _handleSubmit(),
                          style: const TextStyle(
                            fontSize: 14.5,
                            color: BunyanColors.inkPrimary,
                          ),
                          decoration: _houzzFieldDecoration(
                            hintText: isSignUp ? '8+ characters' : '••••••••',
                            hasError: _viewModel.passwordError != null,
                            suffixIcon: IconButton(
                              tooltip: _viewModel.obscurePassword
                                  ? 'إظهار كلمة المرور'
                                  : 'إخفاء كلمة المرور',
                              onPressed: _viewModel.togglePasswordVisibility,
                              icon: Icon(
                                _viewModel.obscurePassword
                                    ? Icons.visibility_outlined
                                    : Icons.visibility_off_outlined,
                                size: 20,
                                color: BunyanColors.inkMuted,
                              ),
                            ),
                          ),
                        ),
                      ),
                      if (_viewModel.passwordError != null) ...[
                        const SizedBox(height: 5),
                        _InlineFieldError(message: _viewModel.passwordError!),
                      ] else if (isSignUp) ...[
                        const SizedBox(height: 6),
                        const Text(
                          'استخدم 8 أحرف أو أرقام على الأقل لحماية حسابك.',
                          style: TextStyle(
                            fontSize: 12,
                            color: BunyanColors.inkMuted,
                          ),
                        ),
                      ],

                      const SizedBox(height: 24),

                      // 5. الزر الأساسي بعرض كامل وزوايا Houzz الدقيقة (4px)
                      SizedBox(
                        width: double.infinity,
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(minHeight: 46),
                          child: FilledButton(
                            key: const ValueKey<String>('email_submit_btn'),
                            style: FilledButton.styleFrom(
                              backgroundColor: BunyanColors.primary800,
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(4),
                              ),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 12,
                              ),
                            ),
                            onPressed:
                                _viewModel.isSubmitting ? null : _handleSubmit,
                            child: _viewModel.isSubmitting
                                ? const SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2.2,
                                      color: Colors.white,
                                    ),
                                  )
                                : Text(
                                    isSignUp ? 'إنشاء حساب' : 'تسجيل الدخول',
                                    style: const TextStyle(
                                      fontSize: 14.5,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                          ),
                        ),
                      ),

                      const SizedBox(height: 20),
                      const Divider(),
                      const SizedBox(height: 16),

                      // 6. رابط التبديل الواضح بين الدخول القائم و«إنشاء حساب»
                      Wrap(
                        alignment: WrapAlignment.center,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 4,
                        runSpacing: 4,
                        children: [
                          Text(
                            isSignUp
                                ? 'لديك حساب بالفعل في بُنيان؟'
                                : 'جديد في بُنيان؟',
                            style: const TextStyle(
                              fontSize: 13.5,
                              color: BunyanColors.inkMuted,
                            ),
                          ),
                          InkWell(
                            key: const ValueKey<String>('toggle_auth_mode_link'),
                            borderRadius: BorderRadius.circular(4),
                            onTap: _viewModel.toggleMode,
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 4,
                                vertical: 2,
                              ),
                              child: Text(
                                isSignUp ? 'تسجيل الدخول' : 'إنشاء حساب',
                                style: const TextStyle(
                                  fontSize: 13.8,
                                  fontWeight: FontWeight.w700,
                                  color: BunyanColors.primary800,
                                  decoration: TextDecoration.underline,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  InputDecoration _houzzFieldDecoration({
    required String hintText,
    required bool hasError,
    Widget? suffixIcon,
  }) {
    final borderColor =
        hasError ? BunyanColors.dangerInk : const Color(0xFFD2CEC7);
    final focusedColor =
        hasError ? BunyanColors.dangerInk : BunyanColors.primary800;

    return InputDecoration(
      filled: true,
      fillColor: BunyanColors.cardBg,
      hintText: hintText,
      hintStyle: const TextStyle(
        fontSize: 13.8,
        color: BunyanColors.inkHint,
      ),
      suffixIcon: suffixIcon,
      contentPadding: const EdgeInsets.symmetric(
        horizontal: 12,
        vertical: 12,
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(4),
        borderSide: BorderSide(color: borderColor),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(4),
        borderSide: BorderSide(color: borderColor),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(4),
        borderSide: BorderSide(color: focusedColor, width: 1.5),
      ),
    );
  }
}

class _FieldLabel extends StatelessWidget {
  const _FieldLabel({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Text(
      label,
      style: const TextStyle(
        fontSize: 13.2,
        fontWeight: FontWeight.w600,
        color: BunyanColors.inkPrimary,
      ),
    );
  }
}

class _InlineFieldError extends StatelessWidget {
  const _InlineFieldError({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.only(top: 2),
          child: Icon(
            Icons.error_outline_rounded,
            size: 15,
            color: BunyanColors.dangerInk,
          ),
        ),
        const SizedBox(width: 5),
        Expanded(
          child: Text(
            message,
            style: const TextStyle(
              fontSize: 12.2,
              height: 1.4,
              color: BunyanColors.dangerInk,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ],
    );
  }
}

class _AuthErrorBanner extends StatelessWidget {
  const _AuthErrorBanner({
    required this.message,
    required this.isNetworkError,
  });

  final String message;
  final bool isNetworkError;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: BunyanColors.dangerBg,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: BunyanColors.dangerBorder),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            isNetworkError
                ? Icons.wifi_off_rounded
                : Icons.warning_amber_rounded,
            size: 19,
            color: BunyanColors.dangerInk,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                fontSize: 12.8,
                height: 1.45,
                color: BunyanColors.dangerInk,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// نافذة استعادة كلمة المرور («نسيت كلمة المرور؟»).
class _ForgotPasswordSheet extends StatefulWidget {
  const _ForgotPasswordSheet({required this.initialEmail});

  final String initialEmail;

  @override
  State<_ForgotPasswordSheet> createState() => _ForgotPasswordSheetState();
}

class _ForgotPasswordSheetState extends State<_ForgotPasswordSheet> {
  late final TextEditingController _resetEmailController;
  String? _errorText;
  bool _sent = false;

  @override
  void initState() {
    super.initState();
    _resetEmailController = TextEditingController(text: widget.initialEmail);
  }

  @override
  void dispose() {
    _resetEmailController.dispose();
    super.dispose();
  }

  void _sendResetLink() {
    final email = _resetEmailController.text.trim();
    if (!EmailAuthViewModel.isValidEmail(email)) {
      setState(() {
        _errorText = 'يرجى إدخال بريد إلكتروني صحيح لإرسال رابط الاستعادة.';
      });
      return;
    }
    setState(() {
      _errorText = null;
      _sent = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(20, 14, 20, 24 + bottomInset),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Expanded(
                child: Text(
                  'استعادة كلمة المرور',
                  style: TextStyle(
                    fontSize: 17.5,
                    fontWeight: FontWeight.w700,
                    color: BunyanColors.inkPrimary,
                  ),
                ),
              ),
              IconButton(
                tooltip: 'إغلاق',
                onPressed: () => Navigator.of(context).pop(),
                icon: const Icon(Icons.close_rounded),
              ),
            ],
          ),
          const SizedBox(height: 6),
          if (_sent) ...[
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: BunyanColors.verifiedBg,
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: BunyanColors.verifiedBorder),
              ),
              child: Text(
                'أرسلنا تعليمات إعادة تعيين كلمة المرور إلى ${_resetEmailController.text.trim()} في حال كان مسجلاً لدينا.',
                style: const TextStyle(
                  fontSize: 13.5,
                  height: 1.5,
                  color: BunyanColors.verifiedInk,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('العودة لتسجيل الدخول'),
            ),
          ] else ...[
            const Text(
              'أدخل البريد الإلكتروني المرتبط بحسابك وسنرسل لك رابطاً لإعادة تعيين كلمة المرور.',
              style: TextStyle(
                fontSize: 13.2,
                height: 1.5,
                color: BunyanColors.inkMuted,
              ),
            ),
            const SizedBox(height: 14),
            Directionality(
              textDirection: TextDirection.ltr,
              child: TextField(
                controller: _resetEmailController,
                keyboardType: TextInputType.emailAddress,
                autocorrect: false,
                onChanged: (_) {
                  if (_errorText != null) {
                    setState(() => _errorText = null);
                  }
                },
                decoration: InputDecoration(
                  filled: true,
                  fillColor: BunyanColors.cardBg,
                  hintText: 'name@example.com',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
            ),
            if (_errorText != null) ...[
              const SizedBox(height: 6),
              _InlineFieldError(message: _errorText!),
            ],
            const SizedBox(height: 16),
            FilledButton(
              style: FilledButton.styleFrom(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              onPressed: _sendResetLink,
              child: const Text('إرسال رابط الاستعادة'),
            ),
          ],
        ],
      ),
    );
  }
}

