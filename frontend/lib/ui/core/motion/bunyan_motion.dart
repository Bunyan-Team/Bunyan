import 'package:flutter/material.dart';

/// منظومة الحركة والانتقالات الموحّدة لتطبيق «بُنيان»:
/// توازن معماري بين السرعة والنعومة (180ms–300ms) مع احترام كامل لاتجاه الواجهة (RTL).
abstract final class BunyanMotion {
  static const Duration fast = Duration(milliseconds: 180);
  static const Duration medium = Duration(milliseconds: 260);
  static const Duration modal = Duration(milliseconds: 300);

  static const Curve curve = Curves.easeOutCubic;
  static const Curve reverseCurve = Curves.easeInCubic;
}

/// أنماط الانتقال المعتمدة عبر التطبيق.
enum BunyanTransitionStyle {
  /// انزلاق أفقي ناعم يحترم RTL للتعمّق (ملف المهني، المحادثة، خطوات البريد).
  slideDirectional,

  /// صعود رشيق من الأسفل مع تلاشي للشاشات المنبثقة (البحث، اختيار الخدمة، المعالج، راسل المهني).
  slideUpModal,

  /// تلاشي وتكبير لطيف للتبديلات السريعة.
  fadeScale,
}

/// مسار صفحات مخصص لتطبيق بُنيان يمنح التنقل نعومة متجانسة دون قفزات مفاجئة.
class BunyanPageRoute<T> extends PageRouteBuilder<T> {
  BunyanPageRoute({
    required WidgetBuilder builder,
    this.style = BunyanTransitionStyle.slideDirectional,
    super.settings,
    bool? fullscreenDialog,
  }) : super(
          fullscreenDialog:
              fullscreenDialog ?? (style == BunyanTransitionStyle.slideUpModal),
          transitionDuration: style == BunyanTransitionStyle.slideUpModal
              ? BunyanMotion.modal
              : BunyanMotion.medium,
          reverseTransitionDuration: const Duration(milliseconds: 220),
          pageBuilder: (context, animation, secondaryAnimation) =>
              builder(context),
          transitionsBuilder: (context, animation, secondaryAnimation, child) {
            return _buildTransition(
              context: context,
              style: style,
              animation: animation,
              secondaryAnimation: secondaryAnimation,
              child: child,
            );
          },
        );

  final BunyanTransitionStyle style;

  static Widget _buildTransition({
    required BuildContext context,
    required BunyanTransitionStyle style,
    required Animation<double> animation,
    required Animation<double> secondaryAnimation,
    required Widget child,
  }) {
    final curved = CurvedAnimation(
      parent: animation,
      curve: BunyanMotion.curve,
      reverseCurve: BunyanMotion.reverseCurve,
    );

    switch (style) {
      case BunyanTransitionStyle.slideUpModal:
        final offsetAnim = Tween<Offset>(
          begin: const Offset(0, 0.08),
          end: Offset.zero,
        ).animate(curved);
        final fadeAnim = Tween<double>(begin: 0.0, end: 1.0).animate(
          CurvedAnimation(
            parent: animation,
            curve: const Interval(0.0, 0.72, curve: Curves.easeOut),
            reverseCurve: Curves.easeIn,
          ),
        );
        return FadeTransition(
          opacity: fadeAnim,
          child: SlideTransition(
            position: offsetAnim,
            child: child,
          ),
        );

      case BunyanTransitionStyle.fadeScale:
        final scaleAnim = Tween<double>(begin: 0.96, end: 1.0).animate(curved);
        return FadeTransition(
          opacity: curved,
          child: ScaleTransition(
            scale: scaleAnim,
            child: child,
          ),
        );

      case BunyanTransitionStyle.slideDirectional:
        final isRtl = Directionality.of(context) == TextDirection.rtl;
        final enterOffset = Tween<Offset>(
          begin: Offset(isRtl ? -0.12 : 0.12, 0),
          end: Offset.zero,
        ).animate(curved);
        final secondaryCurved = CurvedAnimation(
          parent: secondaryAnimation,
          curve: BunyanMotion.curve,
          reverseCurve: BunyanMotion.reverseCurve,
        );
        final exitOffset = Tween<Offset>(
          begin: Offset.zero,
          end: Offset(isRtl ? 0.04 : -0.04, 0),
        ).animate(secondaryCurved);

        return SlideTransition(
          position: exitOffset,
          child: FadeTransition(
            opacity: Tween<double>(begin: 0.25, end: 1.0).animate(
              CurvedAnimation(
                parent: animation,
                curve: const Interval(0.0, 0.78, curve: Curves.easeOut),
                reverseCurve: Curves.easeIn,
              ),
            ),
            child: SlideTransition(
              position: enterOffset,
              child: child,
            ),
          ),
        );
    }
  }
}

/// مُنشئ انتقالات افتراضي على مستوى الثيم لتطبيق نفس السلاسة على أي Route قياسي.
class BunyanPageTransitionsBuilder extends PageTransitionsBuilder {
  const BunyanPageTransitionsBuilder();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    return BunyanPageRoute._buildTransition(
      context: context,
      style: route.fullscreenDialog
          ? BunyanTransitionStyle.slideUpModal
          : BunyanTransitionStyle.slideDirectional,
      animation: animation,
      secondaryAnimation: secondaryAnimation,
      child: child,
    );
  }
}

/// غلاف لمسي خفيف يضيف ضغطة مرنة دقيقة (0.978) عند اللمس دون سرقة أحداث اللمس أو التمرير.
class BunyanTapScale extends StatefulWidget {
  const BunyanTapScale({
    required this.child,
    this.pressedScale = 0.978,
    super.key,
  });

  final Widget child;
  final double pressedScale;

  @override
  State<BunyanTapScale> createState() => _BunyanTapScaleState();
}

class _BunyanTapScaleState extends State<BunyanTapScale> {
  bool _pressed = false;

  void _setPressed(bool value) {
    if (_pressed == value) return;
    setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: (_) => _setPressed(true),
      onPointerUp: (_) => _setPressed(false),
      onPointerCancel: (_) => _setPressed(false),
      child: AnimatedScale(
        scale: _pressed ? widget.pressedScale : 1.0,
        duration: const Duration(milliseconds: 110),
        curve: BunyanMotion.curve,
        child: widget.child,
      ),
    );
  }
}

/// سلوك تمرير حديث يعتمد التمدد المرن (Stretching Overscroll) في Material 3 بدون توهّج قديم.
class BunyanScrollBehavior extends MaterialScrollBehavior {
  const BunyanScrollBehavior();

  @override
  Widget buildOverscrollIndicator(
    BuildContext context,
    Widget child,
    ScrollableDetails details,
  ) {
    return StretchingOverscrollIndicator(
      axisDirection: details.direction,
      child: child,
    );
  }
}
