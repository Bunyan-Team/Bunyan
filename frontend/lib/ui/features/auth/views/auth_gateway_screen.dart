import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import '../../../core/motion/bunyan_motion.dart';
import '../../../core/theme/bunyan_colors.dart';
import '../../pro_setup/views/pro_profile_setup_screen.dart';
import '../view_models/auth_session_controller.dart';
import 'email_auth_screen.dart';
import 'usage_selection_screen.dart';

/// الشاشة (02): بوابة الدخول والمتابعة — مطابقة للإصدار 03 (الصفحتان 2 و 6) ولقطة Houzz (01):
/// - شعار بُنيان الأصلي (PNG) كامل النسب والألوان في الأعلى بالمنتصف على خلفية فاتحة صافية (#FFFFFF).
/// - عنوان «مرحبًا بك في بُنيان» يتبعه فراغ بصري متزن قبل منطقة إجراءات الدخول.
/// - روابط الشروط والخصوصية في منطقة إجراءات الدخول.
/// - زرا «المتابعة بالبريد الإلكتروني» و«المتابعة باستخدام Google» بعرض متساوٍ وتسميات واضحة.
/// - الحفاظ على وجهة الزائر المحفوظة حتى عند إلغاء مسار Google بزر الرجوع.
class AuthGatewayScreen extends StatefulWidget {
  const AuthGatewayScreen({
    required this.session,
    this.onContinueWithEmail,
    this.onContinueWithGoogle,
    this.onGoogleAccountSelected,
    this.showCloseButton = true,
    super.key,
  });

  final AuthSessionController session;
  final VoidCallback? onContinueWithEmail;
  final VoidCallback? onContinueWithGoogle;
  final void Function(String email, String fullName)? onGoogleAccountSelected;
  final bool showCloseButton;

  @override
  State<AuthGatewayScreen> createState() => _AuthGatewayScreenState();
}

class _AuthGatewayScreenState extends State<AuthGatewayScreen> {
  late final TapGestureRecognizer _termsRecognizer;
  late final TapGestureRecognizer _privacyRecognizer;

  @override
  void initState() {
    super.initState();
    _termsRecognizer = TapGestureRecognizer()
      ..onTap = () => _openLegalSheet(
            title: 'شروط الاستخدام العامة',
            body:
                'تنظم هذه الشروط استخدام منصة بُنيان لأصحاب المنازل ومقدمي خدمات البناء والتجديد، وتوضح التزامات الأطراف عند نشر الطلبات، تقديم العروض، وإبرام العقود الإلكترونية.',
          );
    _privacyRecognizer = TapGestureRecognizer()
      ..onTap = () => _openLegalSheet(
            title: 'سياسة الخصوصية',
            body:
                'يحمي بُنيان بيانات الحساب والمراسلات ومرفقات المشاريع ووثائق الاعتماد المهني، ولا تُعرض في الدليل العام سوى بيانات الملف المهني المخصصة للنشر.',
          );
  }

  @override
  void dispose() {
    _termsRecognizer.dispose();
    _privacyRecognizer.dispose();
    super.dispose();
  }

  void _openLegalSheet({required String title, required String body}) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (context) => SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      title,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    tooltip: 'إغلاق',
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
              const Divider(),
              const SizedBox(height: 12),
              Text(body, style: Theme.of(context).textTheme.bodyLarge),
              const SizedBox(height: 18),
              FilledButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('حسناً'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _handleGoogleFlow() async {
    if (widget.onContinueWithGoogle != null) {
      widget.onContinueWithGoogle!();
      return;
    }

    // نافذة اختيار حساب Google قابلة للإلغاء بزر الرجوع مع الحفاظ التام على وجهة الزائر المحفوظة
    final chosenGoogleAccount = await showDialog<(String, String)>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: BunyanColors.cardBg,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        title: const Row(
          children: [
            SizedBox(width: 22, height: 22, child: _GoogleBrandMark()),
            SizedBox(width: 10),
            Expanded(
              child: Text(
                'اختر حساباً للمتابعة إلى بُنيان',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const CircleAvatar(
                backgroundColor: BunyanColors.primary800,
                child: Text(
                  'ع',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              title: const Text(
                'علي محمد داهم',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
              ),
              subtitle: const Text(
                'ali.dahem@gmail.com',
                textDirection: TextDirection.ltr,
                style: TextStyle(fontSize: 12.5),
              ),
              onTap: () => Navigator.of(dialogContext).pop(
                ('ali.dahem@gmail.com', 'علي محمد داهم'),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('رجوع'),
          ),
        ],
      ),
    );

    if (chosenGoogleAccount != null && mounted) {
      if (widget.onGoogleAccountSelected != null) {
        widget.onGoogleAccountSelected!(
          chosenGoogleAccount.$1,
          chosenGoogleAccount.$2,
        );
        return;
      }
      await Navigator.of(context).push(
        BunyanPageRoute<void>(
          style: BunyanTransitionStyle.slideDirectional,
          builder: (usageCtx) => UsageSelectionScreen(
            session: widget.session,
            email: chosenGoogleAccount.$1,
            initialFullName: chosenGoogleAccount.$2,
            onCompletedForProvider: () {
              Navigator.of(usageCtx).push(
                BunyanPageRoute<void>(
                  style: BunyanTransitionStyle.slideUpModal,
                  fullscreenDialog: true,
                  builder: (setupCtx) => ProProfileSetupScreen(
                    session: widget.session,
                    onSavedOrSubmitted: () => Navigator.of(setupCtx)
                        .popUntil((route) => route.isFirst),
                  ),
                ),
              );
            },
          ),
        ),
      );
    }
  }

  void _handleEmailFlow() {
    if (widget.onContinueWithEmail != null) {
      widget.onContinueWithEmail!();
      return;
    }

    Navigator.of(context).push(
      BunyanPageRoute<void>(
        style: BunyanTransitionStyle.slideDirectional,
        builder: (emailCtx) => EmailAuthScreen(
          session: widget.session,
          onSignUpSuccess: (email) {
            Navigator.of(emailCtx).push(
              BunyanPageRoute<void>(
                style: BunyanTransitionStyle.slideDirectional,
                builder: (usageCtx) => UsageSelectionScreen(
                  session: widget.session,
                  email: email,
                  onCompletedForProvider: () {
                    Navigator.of(usageCtx).push(
                      BunyanPageRoute<void>(
                        style: BunyanTransitionStyle.slideUpModal,
                        fullscreenDialog: true,
                        builder: (setupCtx) => ProProfileSetupScreen(
                          session: widget.session,
                          onSavedOrSubmitted: () => Navigator.of(setupCtx)
                              .popUntil((route) => route.isFirst),
                        ),
                      ),
                    );
                  },
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.session,
      builder: (context, _) {
        return Scaffold(
          // شاشة دخول مستقلة بملء الشاشة بخلفية بيضاء صافية (#FFFFFF) بدون أي شريط سفلي
          // تماماً مثل لقطة Houzz (01)
          backgroundColor: BunyanColors.cardBg,
          body: SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final viewportHeight = constraints.maxHeight;
                final isCompact = viewportHeight < 600;
                final logoSize =
                    (viewportHeight * 0.29).clamp(152.0, 208.0);

                return CustomScrollView(
                  slivers: [
                    SliverFillRemaining(
                      hasScrollBody: false,
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 420),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 20,
                              vertical: 12,
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                // زر رجوع علوي بسيط فقط للعودة إلى الاستكشاف عند الرغبة
                                SizedBox(
                                  height: 36,
                                  child: Align(
                                    alignment: AlignmentDirectional.centerStart,
                                    child: (widget.showCloseButton &&
                                            Navigator.of(context).canPop())
                                        ? IconButton(
                                            padding: EdgeInsets.zero,
                                            constraints: const BoxConstraints(
                                              minWidth: 36,
                                              minHeight: 36,
                                            ),
                                            tooltip: 'رجوع',
                                            onPressed: () =>
                                                Navigator.of(context).pop(),
                                            icon: const Icon(
                                              Icons.arrow_back_rounded,
                                              size: 22,
                                              color: BunyanColors.inkPrimary,
                                            ),
                                          )
                                        : const SizedBox.shrink(),
                                  ),
                                ),

                                const Spacer(flex: 2),

                                // 1. الشعار الأصلي في الأعلى بالمنتصف بكامل نسبه وألوانه
                                Center(
                                  child: Semantics(
                                    image: true,
                                    label: 'شعار منصة بُنيان',
                                    child: Image.asset(
                                      'assets/images/bunyan_logo.png',
                                      width: logoSize,
                                      height: logoSize,
                                      cacheWidth: (logoSize *
                                              MediaQuery.devicePixelRatioOf(
                                                context,
                                              ))
                                          .round()
                                          .clamp(180, 720),
                                      fit: BoxFit.contain,
                                      filterQuality: FilterQuality.medium,
                                    ),
                                  ),
                                ),
                                SizedBox(height: isCompact ? 12 : 16),

                                // 2. عنوان الشاشة المعتمد
                                const Text(
                                  'مرحبًا بك في بُنيان',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 20.5,
                                    fontWeight: FontWeight.w700,
                                    height: 1.3,
                                    color: BunyanColors.inkPrimary,
                                  ),
                                ),

                                // مساحة واضحة قبل منطقة إجراءات الدخول كما في لقطة Houzz (01)
                                SizedBox(height: isCompact ? 26 : 38),

                                // 3. منطقة إجراءات الدخول: روابط الشروط والخصوصية ثم زرا المتابعة
                                Padding(
                                  padding:
                                      const EdgeInsets.symmetric(horizontal: 4),
                                  child: RichText(
                                    textAlign: TextAlign.center,
                                    text: TextSpan(
                                      style: TextStyle(
                                        fontFamily: Theme.of(context)
                                            .textTheme
                                            .bodyMedium
                                            ?.fontFamily,
                                        fontSize: 12.2,
                                        height: 1.55,
                                        color: BunyanColors.inkMuted,
                                      ),
                                      children: [
                                        const TextSpan(
                                          text:
                                              'بالمتابعة، فإنك تنشئ حسابًا أو تسجّل الدخول وتوافق على ',
                                        ),
                                        TextSpan(
                                          text: 'شروط الاستخدام',
                                          recognizer: _termsRecognizer,
                                          style: const TextStyle(
                                            color: BunyanColors.primary700,
                                            fontWeight: FontWeight.w600,
                                            decoration:
                                                TextDecoration.underline,
                                          ),
                                        ),
                                        const TextSpan(text: ' و'),
                                        TextSpan(
                                          text: 'سياسة الخصوصية',
                                          recognizer: _privacyRecognizer,
                                          style: const TextStyle(
                                            color: BunyanColors.primary700,
                                            fontWeight: FontWeight.w600,
                                            decoration:
                                                TextDecoration.underline,
                                          ),
                                        ),
                                        const TextSpan(text: ' الخاصة ببُنيان.'),
                                      ],
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 16),

                                // زر (1): المتابعة بالبريد الإلكتروني
                                _HouzzAuthOptionButton(
                                  label: 'المتابعة بالبريد الإلكتروني',
                                  leadingIcon: const Icon(
                                    Icons.email_rounded,
                                    size: 21,
                                    color: BunyanColors.primary800,
                                  ),
                                  onPressed: _handleEmailFlow,
                                ),
                                const SizedBox(height: 12),

                                // زر (2): المتابعة باستخدام Google
                                _HouzzAuthOptionButton(
                                  label: 'المتابعة باستخدام Google',
                                  leadingIcon: const SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: _GoogleBrandMark(),
                                  ),
                                  onPressed: _handleGoogleFlow,
                                ),

                                const Spacer(flex: 3),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        );
      },
    );
  }
}

/// زر متابعة مطابق تماماً لنسب وتصميم أزرار بوابة الدخول في Houzz (اللقطة 01):
/// - عرض كامل متساوٍ بين الخيارين، حواف حادة ناعمة (4px)، إطار رفيع واضح.
/// - الأيقونة مصطفة عمودياً على البداية، والنص متوسط أفقياً بدقة دون انكسار عند تكبير النص.
class _HouzzAuthOptionButton extends StatelessWidget {
  const _HouzzAuthOptionButton({
    required this.label,
    required this.leadingIcon,
    required this.onPressed,
  });

  final String label;
  final Widget leadingIcon;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: BunyanColors.cardBg,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(4),
        side: const BorderSide(color: Color(0xFFD2CEC7), width: 1),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(4),
        onTap: onPressed,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Row(
              children: [
                SizedBox(
                  width: 24,
                  child: Center(child: leadingIcon),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    label,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 14.2,
                      fontWeight: FontWeight.w600,
                      height: 1.3,
                      color: BunyanColors.inkPrimary,
                    ),
                  ),
                ),
                // موازنة أفقية مساوية لعرض الأيقونة ليبقى عنوان الزر في المنتصف الهندسي الدقيق
                const SizedBox(width: 32),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// رسم متجهي نظيف لشعار Google الرباعي الألوان (بدون الاعتماد على صور خارجية أو إنترنت).
class _GoogleBrandMark extends StatelessWidget {
  const _GoogleBrandMark();

  @override
  Widget build(BuildContext context) {
    return CustomPaint(painter: _GoogleLogoPainter());
  }
}

class _GoogleLogoPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final stroke = size.width * 0.19;
    final rect = Rect.fromLTWH(
      stroke / 2,
      stroke / 2,
      size.width - stroke,
      size.height - stroke,
    );

    Paint arcPaint(Color color) => Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.butt;

    // الأزرق (يمين وأسفل يمين)
    canvas.drawArc(
      rect,
      -0.12,
      math.pi * 0.48,
      false,
      arcPaint(const Color(0xFF4285F4)),
    );
    // الأخضر (أسفل)
    canvas.drawArc(
      rect,
      math.pi * 0.36,
      math.pi * 0.44,
      false,
      arcPaint(const Color(0xFF34A853)),
    );
    // الأصفر (يسار)
    canvas.drawArc(
      rect,
      math.pi * 0.80,
      math.pi * 0.40,
      false,
      arcPaint(const Color(0xFFFBBC05)),
    );
    // الأحمر (أعلى)
    canvas.drawArc(
      rect,
      math.pi * 1.20,
      math.pi * 0.56,
      false,
      arcPaint(const Color(0xFFEA4335)),
    );

    // الذراع الأفقية الزرقاء لحرف G
    final barPaint = Paint()
      ..color = const Color(0xFF4285F4)
      ..style = PaintingStyle.fill;
    canvas.drawRect(
      Rect.fromLTWH(
        size.width * 0.50,
        size.height * 0.41,
        size.width * 0.48,
        stroke * 0.96,
      ),
      barPaint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

