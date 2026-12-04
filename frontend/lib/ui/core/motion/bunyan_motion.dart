import 'dart:async';

import 'package:flutter/material.dart';

export 'package:animations/animations.dart';

/// منظومة الحركة والانتقالات الموحّدة لتطبيق «بُنيان»:
/// حركات سريعة، واضحة، ومرنة (180ms–310ms) مع احترام كامل لاتجاه الواجهة (RTL).
abstract final class BunyanMotion {
  static const Duration fast = Duration(milliseconds: 180);
  static const Duration medium = Duration(milliseconds: 280);
  static const Duration modal = Duration(milliseconds: 310);

  static const Curve curve = Curves.easeOutQuart;
  static const Curve reverseCurve = Curves.easeInCubic;
}

/// أنماط الانتقال المعتمدة عبر التطبيق.
enum BunyanTransitionStyle {
  /// انزلاق أفقي واضح وناعم يحترم RTL للتعمّق (ملف المهني، المحادثة، خطوات البريد).
  slideDirectional,

  /// صعود انسيابي من الأسفل مع تلاشي وتكبير خفيف للشاشات المنبثقة (البحث، اختيار الخدمة، المعالج، راسل المهني).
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
          reverseTransitionDuration: const Duration(milliseconds: 240),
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
          begin: const Offset(0, 0.16),
          end: Offset.zero,
        ).animate(curved);
        final scaleAnim = Tween<double>(begin: 0.98, end: 1.0).animate(curved);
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
            child: ScaleTransition(
              scale: scaleAnim,
              child: child,
            ),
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
          begin: Offset(isRtl ? -0.26 : 0.26, 0),
          end: Offset.zero,
        ).animate(curved);
        final secondaryCurved = CurvedAnimation(
          parent: secondaryAnimation,
          curve: BunyanMotion.curve,
          reverseCurve: BunyanMotion.reverseCurve,
        );
        final exitOffset = Tween<Offset>(
          begin: Offset.zero,
          end: Offset(isRtl ? 0.07 : -0.07, 0),
        ).animate(secondaryCurved);

        return SlideTransition(
          position: exitOffset,
          child: FadeTransition(
            opacity: Tween<double>(begin: 0.15, end: 1.0).animate(
              CurvedAnimation(
                parent: animation,
                curve: const Interval(0.0, 0.76, curve: Curves.easeOut),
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

/// دخول متدرج خفيف للبطاقات والعناصر لمرة واحدة فقط (240ms) لتألق بصري دون أي ثقل.
class BunyanEntranceItem extends StatefulWidget {
  const BunyanEntranceItem({
    required this.child,
    this.index = 0,
    super.key,
  });

  final Widget child;
  final int index;

  @override
  State<BunyanEntranceItem> createState() => _BunyanEntranceItemState();
}

class _BunyanEntranceItemState extends State<BunyanEntranceItem>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _opacity;
  late final Animation<Offset> _slide;
  Timer? _delayTimer;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 240),
    );
    final curved = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutCubic,
    );
    _opacity = curved;
    _slide = Tween<Offset>(
      begin: const Offset(0, 0.045),
      end: Offset.zero,
    ).animate(curved);

    final delayMs = widget.index.clamp(0, 5) * 30;
    if (delayMs == 0) {
      _controller.forward();
    } else {
      _delayTimer = Timer(Duration(milliseconds: delayMs), () {
        if (mounted) _controller.forward();
      });
    }
  }

  @override
  void dispose() {
    _delayTimer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _opacity,
      child: SlideTransition(
        position: _slide,
        child: widget.child,
      ),
    );
  }
}

/// عارض صور أصول محسّن بالذاكرة يحدد `cacheWidth` بدقة حسب العرض الفعلي للجهاز
/// لمنع فك ضغط الصور الضخمة كاملةً وتفادي أي تقطيع أثناء الانتقالات.
class BunyanAssetImage extends StatelessWidget {
  const BunyanAssetImage(
    this.assetPath, {
    required this.logicalWidth,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.errorBuilder,
    super.key,
  });

  final String assetPath;
  final double logicalWidth;
  final double? width;
  final double? height;
  final BoxFit fit;
  final ImageErrorWidgetBuilder? errorBuilder;

  @override
  Widget build(BuildContext context) {
    final dpr = MediaQuery.devicePixelRatioOf(context);
    final cacheW = (logicalWidth * dpr).round().clamp(96, 1080);

    return Image.asset(
      assetPath,
      width: width,
      height: height,
      fit: fit,
      cacheWidth: cacheW,
      gaplessPlayback: true,
      filterQuality: FilterQuality.medium,
      errorBuilder: errorBuilder,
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
