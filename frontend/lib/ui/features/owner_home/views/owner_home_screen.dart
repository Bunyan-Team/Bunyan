import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../domain/models/service_category.dart';
import '../../../core/motion/bunyan_motion.dart';
import '../../../core/theme/bunyan_colors.dart';
import '../../../core/theme/bunyan_spacing.dart';
import '../view_models/owner_home_view_model.dart';

/// الواجهة الرئيسية لصاحب المنزل — مطابقة بدقة ملليمترية لتخطيط ونِسَب Houzz (H01)
/// ولمرجع تصميم وتنفيذ واجهات بُنيان MVP (الإصدار 01 — 2026-11-27):
/// 1. «ابحث عن مهني» يفتح الدليل.
/// 2. «أطلب خدمة» يفتح نموذج الطلب مع نقل نوع العمل المختار.
/// 3. فئات البناء الأربع تظهر كاملة معاً في شاشة واحدة بدون قصّ.
class OwnerHomeScreen extends StatefulWidget {
  const OwnerHomeScreen({
    required this.viewModel,
    this.onOpenDirectory,
    this.onCategorySelected,
    this.onRequestService,
    super.key,
  });

  final OwnerHomeViewModel viewModel;
  final VoidCallback? onOpenDirectory;
  final ValueChanged<ServiceCategory>? onCategorySelected;
  final ValueChanged<String?>? onRequestService;

  @override
  State<OwnerHomeScreen> createState() => _OwnerHomeScreenState();
}

class _OwnerHomeScreenState extends State<OwnerHomeScreen> {
  void _handleStartMatching() {
    if (widget.onRequestService != null) {
      widget.onRequestService!(null);
    } else {
      _showStepFeedback('فتح شاشة اختيار الخدمة المطلوبة');
    }
  }

  void _showStepFeedback(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: BunyanColors.primary900,
          content: Text(
            message,
            style: const TextStyle(color: Colors.white, fontSize: 13),
          ),
          duration: const Duration(seconds: 2),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.viewModel,
      builder: (context, _) {
        return ColoredBox(
          color: BunyanColors.cardBg,
          child: SafeArea(
            bottom: false,
            child: LayoutBuilder(
              builder: (context, constraints) {
                final isWide =
                    constraints.maxWidth >= BunyanSpacing.tabletBreakpoint;
                final viewportHeight = constraints.maxHeight;
                final isCompactHeight = viewportHeight < 620;

                // حساب دقيق لارتفاع صور الفئات الأربع بحيث تملأ الشاشة بتوازن ذهبي (هامش سفلي ~14dp فقط)
                // وتظهر الشبكة (2×2) كاملة مع عناوينها في شاشة واحدة على 360×640 والشاشات الأطول.
                final reservedVertical = isCompactHeight ? 324.0 : 356.0;
                final computedPhotoHeight =
                    ((viewportHeight - reservedVertical) / 2)
                        .clamp(96.0, isWide ? 172.0 : 148.0);

                return Column(
                  children: [
                    _HouzzSearchBarHeader(
                      isWide: isWide,
                      onSearchTap: () {
                        if (widget.onOpenDirectory != null) {
                          widget.onOpenDirectory!();
                        } else {
                          _showStepFeedback(
                            'فتح دليل المهنيين (الخطوة التالية في التصميم)',
                          );
                        }
                      },
                    ),
                    Expanded(
                      child: Align(
                        alignment: Alignment.topCenter,
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 880),
                          child: SingleChildScrollView(
                            padding: isWide
                                ? const EdgeInsets.fromLTRB(20, 12, 20, 20)
                                : EdgeInsets.zero,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                _RequestServiceHeroBanner(
                                  isRounded: isWide,
                                  isCompact: isCompactHeight,
                                  onStartMatchingTap: _handleStartMatching,
                                ),
                                _FourCategoriesSection(
                                  categories: widget.viewModel.categories,
                                  photoHeight: computedPhotoHeight,
                                  isCompact: isCompactHeight,
                                  onCategoryTap: (category) {
                                    if (widget.onCategorySelected != null) {
                                      widget.onCategorySelected!(category);
                                    } else {
                                      _showStepFeedback(
                                        'فتح الدليل على فئة: ${category.title}',
                                      );
                                    }
                                  },
                                ),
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

/// شريط البحث العلوي الرشيق على طراز Houzz (H01 / P01):
/// خلفية بيضاء صافية، حقل بحث مستطيل ناعم الحواف (4px) بدون عناصر مشتتة أو أزرار وهمية.
class _HouzzSearchBarHeader extends StatelessWidget {
  const _HouzzSearchBarHeader({
    required this.isWide,
    required this.onSearchTap,
  });

  final bool isWide;
  final VoidCallback onSearchTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: BunyanColors.cardBg,
      padding: EdgeInsets.symmetric(
        horizontal: isWide ? 20 : 14,
        vertical: 5,
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 880),
          child: Semantics(
            button: true,
            label: 'ابحث عن مهني في الدليل',
            child: Material(
              color: const Color(0xFFF3F2EE),
              borderRadius: BorderRadius.circular(4),
              child: InkWell(
                key: const ValueKey<String>('home_search_bar_tap'),
                borderRadius: BorderRadius.circular(4),
                onTap: onSearchTap,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 36),
                  child: const Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: 11,
                      vertical: 6,
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.search_rounded,
                          size: 18,
                          color: BunyanColors.inkMuted,
                        ),
                        SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'ابحث في بُنيان',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 13.4,
                              color: BunyanColors.inkMuted,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// البانر العلوي الداكن لطلب الخدمة — مطابق لنِسَب وحواف Houzz (H01):
/// كامل الصندوق الأبيض مدخل واحد موحّد ينتقل مباشرة إلى شاشة اختيار الفئة والخدمة.
class _RequestServiceHeroBanner extends StatelessWidget {
  const _RequestServiceHeroBanner({
    required this.isRounded,
    required this.isCompact,
    required this.onStartMatchingTap,
  });

  final bool isRounded;
  final bool isCompact;
  final VoidCallback onStartMatchingTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [
            BunyanColors.primary900,
            BunyanColors.primary800,
          ],
        ),
        borderRadius:
            isRounded ? BorderRadius.circular(10) : BorderRadius.zero,
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          const Positioned.fill(
            child: IgnorePointer(
              child: CustomPaint(
                painter: _BlueprintGridPainter(),
              ),
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(
              16,
              isCompact ? 14 : 18,
              16,
              isCompact ? 15 : 20,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'تواصل مع مهنيين محليين لمشروعك',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: isCompact ? 17.5 : 19,
                    fontWeight: FontWeight.w700,
                    height: 1.22,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  'حدد الخدمة وموقع مشروعك وسنوصلك بالمهنيين المناسبين.',
                  style: TextStyle(
                    color: BunyanColors.primary100,
                    fontSize: isCompact ? 12.0 : 12.8,
                    height: 1.34,
                  ),
                ),
                SizedBox(height: isCompact ? 9 : 14),
                // الصندوق الأبيض الموحّد: نقرة واحدة على الحقل أو الزر تفتح شاشة اختيار الخدمة بنبضة لمسية لطيفة
                BunyanTapScale(
                  pressedScale: 0.985,
                  child: Material(
                    color: BunyanColors.cardBg,
                    borderRadius: BorderRadius.circular(5),
                    child: InkWell(
                      key: const ValueKey<String>('home_get_matched_box'),
                      borderRadius: BorderRadius.circular(5),
                      onTap: () {
                        HapticFeedback.selectionClick();
                        onStartMatchingTap();
                      },
                      child: Padding(
                        padding: EdgeInsets.all(isCompact ? 7 : 9),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Container(
                              height: isCompact ? 35 : 39,
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 10),
                              decoration: BoxDecoration(
                                color: BunyanColors.cardBg,
                                borderRadius: BorderRadius.circular(4),
                                border:
                                    Border.all(color: const Color(0xFFDCD7CE)),
                              ),
                              child: const Row(
                                children: [
                                  Icon(
                                    Icons.search_rounded,
                                    size: 17,
                                    color: BunyanColors.inkMuted,
                                  ),
                                  SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      'ما الخدمة التي تحتاجها؟',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 12.6,
                                        color: BunyanColors.inkMuted,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            SizedBox(height: isCompact ? 6 : 8),
                            Container(
                              height: isCompact ? 35 : 39,
                              decoration: BoxDecoration(
                                color: BunyanColors.primary800,
                                borderRadius: BorderRadius.circular(4),
                              ),
                              alignment: Alignment.center,
                              child: const Text(
                                'اطلب خدمة',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 13.2,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// توقيع هندسي معماري خفيف لخلفية البانر الرئيسي مستوحى من المخططات الإنشائية (Blueprint Grid).
class _BlueprintGridPainter extends CustomPainter {
  const _BlueprintGridPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final linePaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.045)
      ..strokeWidth = 0.7;

    const step = 22.0;
    for (var x = 0.0; x <= size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), linePaint);
    }
    for (var y = 0.0; y <= size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), linePaint);
    }

    final accentGlow = Paint()
      ..shader = RadialGradient(
        colors: [
          BunyanColors.accent500.withValues(alpha: 0.12),
          Colors.transparent,
        ],
      ).createShader(
        Rect.fromCircle(center: Offset(0, size.height * 0.25), radius: 140),
      );
    canvas.drawCircle(
      Offset(0, size.height * 0.25),
      140,
      accentGlow,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// قسم فئات البناء الأربع المعتمدة — معروض بشبكة تحريرية بدون إطارات ثقيلة (Frameless 2×2)
/// مطابقة حرفياً للقطة H01 في Houzz بحيث تظهر الفئات الـ 4 كاملة معاً في شاشة واحدة.
class _FourCategoriesSection extends StatelessWidget {
  const _FourCategoriesSection({
    required this.categories,
    required this.photoHeight,
    required this.isCompact,
    required this.onCategoryTap,
  });

  final List<ServiceCategory> categories;
  final double photoHeight;
  final bool isCompact;
  final ValueChanged<ServiceCategory> onCategoryTap;

  @override
  Widget build(BuildContext context) {
    final rows = <List<ServiceCategory>>[];
    for (var i = 0; i < categories.length; i += 2) {
      rows.add(
        categories.sublist(
          i,
          (i + 2 > categories.length) ? categories.length : i + 2,
        ),
      );
    }

    return Container(
      color: BunyanColors.cardBg,
      padding: EdgeInsets.fromLTRB(
        16,
        isCompact ? 10 : 16,
        16,
        isCompact ? 8 : 16,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'خدمات البناء والتجديد',
            style: TextStyle(
              fontSize: isCompact ? 15.0 : 16.2,
              fontWeight: FontWeight.w700,
              height: 1.2,
              color: BunyanColors.inkPrimary,
            ),
          ),
          SizedBox(height: isCompact ? 8 : 12),
          for (var r = 0; r < rows.length; r++) ...[
            if (r > 0) SizedBox(height: isCompact ? 8 : 14),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: _FramelessCategoryTile(
                    category: rows[r][0],
                    photoHeight: photoHeight,
                    onTap: () => onCategoryTap(rows[r][0]),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: rows[r].length > 1
                      ? _FramelessCategoryTile(
                          category: rows[r][1],
                          photoHeight: photoHeight,
                          onTap: () => onCategoryTap(rows[r][1]),
                        )
                      : const SizedBox.shrink(),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _FramelessCategoryTile extends StatelessWidget {
  const _FramelessCategoryTile({
    required this.category,
    required this.photoHeight,
    required this.onTap,
  });

  final ServiceCategory category;
  final double photoHeight;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return BunyanTapScale(
      pressedScale: 0.974,
      child: InkWell(
        borderRadius: BorderRadius.circular(4),
        onTap: () {
          HapticFeedback.selectionClick();
          onTap();
        },
        child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            height: photoHeight,
            width: double.infinity,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(3),
              border: Border.all(
                color: const Color(0x14000000),
                width: 0.6,
              ),
            ),
            clipBehavior: Clip.antiAlias,
            child: BunyanAssetImage(
              category.imageAsset,
              logicalWidth: 190,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => const ColoredBox(
                color: BunyanColors.subtleBg,
                child: Icon(
                  Icons.architecture_rounded,
                  color: BunyanColors.primary700,
                  size: 28,
                ),
              ),
            ),
          ),
          const SizedBox(height: 5),
          Text(
            category.title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 12.8,
              fontWeight: FontWeight.w500,
              height: 1.25,
              color: BunyanColors.inkPrimary,
            ),
          ),
        ],
      ),
    ),
    );
  }
}
