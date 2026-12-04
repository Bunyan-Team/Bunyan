import 'package:flutter/material.dart';

import '../motion/bunyan_motion.dart';
import '../theme/bunyan_colors.dart';
import '../theme/bunyan_typography.dart';
import 'bunyan_status_badge.dart';

/// بطاقة المهني البانورامية المصقولة بمعايير Houzz العالمية (H03 / H04) والإصدار 03:
/// - صور أعمال نقية من الحافة للحافة بدون تدرجات قاتمة أو شارات طافية تحجب العمارة.
/// - تباعد هندسي مدروس يفصل الشعار الدائري المتداخل عن اسم المهني دون أي تزاحم بصري.
/// - سطر التقييم والتوثيق التحريري الأنيق على طراز Houzz: «★ 4.8 (51 تقييم) · 🛡️ مهني موثّق».
/// - شارات أسباب الظهور بحواف 4px معمارية وأيقونات دلالية دقيقة (موقع / خدمة / أعمال).
/// - زر «راسل المهني» بعرض كامل وحواف 4px متزنة.
class BunyanProCard extends StatefulWidget {
  const BunyanProCard({
    required this.name,
    required this.specialty,
    required this.location,
    required this.merits,
    this.headquartersNote,
    this.rating,
    this.reviewCount = 0,
    this.coverAsset,
    this.portfolioAssets,
    this.isVerified = true,
    this.showSpecialtySubtitle = false,
    this.matchScorePercent,
    this.matchExplanation,
    this.heroTag,
    this.contactLabel = 'راسل المهني',
    this.onContactPressed,
    this.onTap,
    super.key,
  });

  final String name;
  final String specialty;
  final String location;
  final String? headquartersNote;
  final double? rating;
  final int reviewCount;
  final List<String> merits;
  final String? coverAsset;
  final List<String>? portfolioAssets;
  final bool isVerified;
  final bool showSpecialtySubtitle;
  final int? matchScorePercent;
  final String? matchExplanation;
  final String? heroTag;
  final String contactLabel;
  final VoidCallback? onContactPressed;
  final VoidCallback? onTap;

  @override
  State<BunyanProCard> createState() => _BunyanProCardState();
}

class _BunyanProCardState extends State<BunyanProCard> {
  int _activeSlide = 0;

  List<String> get _slides {
    if (widget.portfolioAssets != null && widget.portfolioAssets!.isNotEmpty) {
      return widget.portfolioAssets!;
    }
    if (widget.coverAsset != null && widget.coverAsset!.isNotEmpty) {
      return [widget.coverAsset!];
    }
    return const [];
  }

  IconData _meritIconFor(String text) {
    if (text.contains('منجز') || text.contains('على بُنيان')) {
      return Icons.handshake_outlined;
    }
    if (text.startsWith('خبرة')) {
      return Icons.workspace_premium_outlined;
    }
    if (text.contains('حديثاً') || text.contains('جديد')) {
      return Icons.fiber_new_outlined;
    }
    return Icons.check_circle_outline_rounded;
  }

  @override
  Widget build(BuildContext context) {
    final trimmedName = widget.name.trim();
    final initial =
        trimmedName.isNotEmpty ? trimmedName.characters.first : 'ب';
    final slides = _slides;
    final hasReviews = widget.rating != null && widget.reviewCount > 0;

    return Container(
      decoration: BoxDecoration(
        color: BunyanColors.cardBg,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: BunyanColors.border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.025),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: widget.onTap,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // 1. معرض الصور البانورامي النقي مع الشعار الدائري المتداخل (مطابق للقطتَي H03 و H04)
              Stack(
                clipBehavior: Clip.none,
                children: [
                  Container(
                    height: slides.isNotEmpty ? 142 : 92,
                    width: double.infinity,
                    decoration: const BoxDecoration(
                      border: Border(
                        bottom: BorderSide(color: BunyanColors.border, width: 0.8),
                      ),
                    ),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        if (slides.isNotEmpty)
                          PageView.builder(
                            itemCount: slides.length,
                            onPageChanged: (idx) =>
                                setState(() => _activeSlide = idx),
                            itemBuilder: (context, idx) {
                              final img = BunyanAssetImage(
                                slides[idx],
                                logicalWidth: 380,
                                fit: BoxFit.cover,
                                errorBuilder: (_, _, _) => _buildFallbackCover(),
                              );
                              if (idx == 0 && widget.heroTag != null) {
                                return Hero(
                                  tag: widget.heroTag!,
                                  flightShuttleBuilder: (
                                    flightContext,
                                    animation,
                                    flightDirection,
                                    fromHeroContext,
                                    toHeroContext,
                                  ) {
                                    return ClipRRect(
                                      borderRadius: BorderRadius.circular(4),
                                      child: toHeroContext.widget,
                                    );
                                  },
                                  child: img,
                                );
                              }
                              return img;
                            },
                          )
                        else if (widget.heroTag != null)
                          Hero(
                            tag: widget.heroTag!,
                            child: Material(
                              type: MaterialType.transparency,
                              child: _buildFallbackCover(isNewProfile: true),
                            ),
                          )
                        else
                          _buildFallbackCover(isNewProfile: true),
                        if (widget.matchScorePercent != null)
                          PositionedDirectional(
                            top: 10,
                            start: 12,
                            child: BunyanStatusBadge(
                              label: 'توافق ${widget.matchScorePercent}%',
                              type: BunyanBadgeType.smartMatch,
                              icon: Icons.auto_awesome,
                            ),
                          ),
                      ],
                    ),
                  ),

                  // الشعار الدائري المتداخل على الحافة اليمنى بأبعاد متوازنة (52dp، بروز سفلي 22dp)
                  PositionedDirectional(
                    bottom: -22,
                    start: 16,
                    child: Container(
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(
                        color: BunyanColors.primary900,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 2.5),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.10),
                            blurRadius: 6,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        initial,
                        style: const TextStyle(
                          color: BunyanColors.accent300,
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ],
              ),

              // منطقة النقاط والفراغ المحسوب بدقة (30dp كاملة) ليبدأ اسم المهني أسفل الدائرة بوضوح تام
              SizedBox(
                height: 30,
                child: slides.length > 1
                    ? Center(
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: List.generate(slides.length, (index) {
                            final active = index == _activeSlide;
                            return AnimatedContainer(
                              duration: const Duration(milliseconds: 180),
                              width: active ? 6.5 : 5.0,
                              height: active ? 6.5 : 5.0,
                              margin:
                                  const EdgeInsets.symmetric(horizontal: 2.6),
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: active
                                    ? BunyanColors.inkPrimary
                                    : const Color(0xFFD0CCC4),
                              ),
                            );
                          }),
                        ),
                      )
                    : null,
              ),

              // 2. المحتوى النصي التحريري المنظم بنمط Houzz (H03 / H04)
              Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(16, 0, 16, 15),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // اسم النشاط المهني
                    Text(
                      widget.name,
                      style: const TextStyle(
                        fontSize: 16.0,
                        fontWeight: FontWeight.w700,
                        height: 1.28,
                        color: BunyanColors.inkPrimary,
                      ),
                    ),
                    if (widget.showSpecialtySubtitle) ...[
                      const SizedBox(height: 2),
                      Text(
                        widget.specialty,
                        style: const TextStyle(
                          fontSize: 12.2,
                          fontWeight: FontWeight.w500,
                          color: BunyanColors.inkMuted,
                        ),
                      ),
                    ],
                    const SizedBox(height: 6),

                    // سطر التقييم وشارة التوثيق المدمجة على خط أساسي واحد (كما في Houzz: ★ 5.0 (114 Reviews) · 🛡️ Verified License)
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        if (hasReviews)
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.star_rounded,
                                size: 17,
                                color: BunyanColors.starGold,
                              ),
                              const SizedBox(width: 3),
                              Directionality(
                                textDirection: TextDirection.ltr,
                                child: Text(
                                  widget.rating!.toStringAsFixed(1),
                                  style: const TextStyle(
                                    fontSize: 13.4,
                                    fontWeight: FontWeight.w700,
                                    color: BunyanColors.inkPrimary,
                                    fontFeatures: BunyanTypography.tabularNums,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 4),
                              Text(
                                '(${widget.reviewCount} تقييم)',
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  color: BunyanColors.inkMuted,
                                ),
                              ),
                            ],
                          )
                        else
                          const Text(
                            'انضم حديثاً',
                            style: TextStyle(
                              fontSize: 12.4,
                              fontWeight: FontWeight.w500,
                              color: BunyanColors.inkMuted,
                            ),
                          ),
                      ],
                    ),

                    // شارات المزايا وأسباب الظهور في صف أفقي واحد متزن دون اقتطاع غير مبرر لاسم «بُنيان»
                    if (widget.merits.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          _MeritBadgeChip(
                            text: widget.merits.first,
                            icon: _meritIconFor(widget.merits.first),
                          ),
                          if (widget.merits.length > 1) ...[
                            const SizedBox(width: 6),
                            Flexible(
                              child: _MeritBadgeChip(
                                text: widget.merits[1],
                                icon: _meritIconFor(widget.merits[1]),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ],

                    const SizedBox(height: 8),

                    // سطر نطاق الخدمة الجغرافي ومقر النشاط (عندما يكون خارج المديرية المبحوثة)
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Padding(
                          padding: EdgeInsets.only(top: 2),
                          child: Icon(
                            Icons.location_on_outlined,
                            size: 15.5,
                            color: BunyanColors.inkMuted,
                          ),
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            widget.location,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 12.4,
                              height: 1.35,
                              color: BunyanColors.inkMuted,
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (widget.matchExplanation != null &&
                        widget.matchExplanation!.isNotEmpty) ...[
                      const SizedBox(height: 5),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Padding(
                            padding: EdgeInsets.only(top: 2),
                            child: Icon(
                              Icons.auto_awesome_outlined,
                              size: 14,
                              color: BunyanColors.accent700,
                            ),
                          ),
                          const SizedBox(width: 5),
                          Expanded(
                            child: Text(
                              widget.matchExplanation!,
                              style: const TextStyle(
                                fontSize: 12,
                                height: 1.35,
                                fontWeight: FontWeight.w600,
                                color: BunyanColors.primary800,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                    if (widget.headquartersNote != null &&
                        widget.headquartersNote!.isNotEmpty) ...[
                      const SizedBox(height: 3),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Padding(
                            padding: EdgeInsets.only(top: 2),
                            child: Icon(
                              Icons.storefront_outlined,
                              size: 14.5,
                              color: BunyanColors.inkHint,
                            ),
                          ),
                          const SizedBox(width: 5),
                          Expanded(
                            child: Text(
                              'المقر: ${widget.headquartersNote}',
                              style: const TextStyle(
                                fontSize: 11.8,
                                height: 1.35,
                                color: BunyanColors.inkHint,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],

                    const SizedBox(height: 12),

                    // الزر الأساسي بعرض كامل وحواف 4px (مطابق لـ Send Message في H04)
                    SizedBox(
                      width: double.infinity,
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(minHeight: 42),
                        child: FilledButton.icon(
                          style: FilledButton.styleFrom(
                            backgroundColor: BunyanColors.primary800,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 9,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(4),
                            ),
                          ),
                          onPressed: widget.onContactPressed ?? () {},
                          icon:
                              const Icon(Icons.mail_outline_rounded, size: 17),
                          label: Text(
                            widget.contactLabel,
                            style: const TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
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
        ),
      ),
    );
  }

  Widget _buildFallbackCover({bool isNewProfile = false}) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: Color(0xFFECE9E2),
      ),
      child: isNewProfile
          ? const Center(
              child: Padding(
                padding: EdgeInsets.only(bottom: 10),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.architecture_rounded,
                      size: 17,
                      color: BunyanColors.inkMuted,
                    ),
                    SizedBox(width: 6),
                    Text(
                      'ملف مهني مؤهل جديد',
                      style: TextStyle(
                        fontSize: 12.2,
                        fontWeight: FontWeight.w600,
                        color: BunyanColors.inkMuted,
                      ),
                    ),
                  ],
                ),
              ),
            )
          : null,
    );
  }
}

class _MeritBadgeChip extends StatelessWidget {
  const _MeritBadgeChip({
    required this.text,
    required this.icon,
  });

  final String text;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(maxWidth: 215),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4.5),
      decoration: BoxDecoration(
        color: const Color(0xFFF4F2EE),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            size: 13.5,
            color: BunyanColors.primary800,
          ),
          const SizedBox(width: 4.5),
          Flexible(
            child: Text(
              text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 11.6,
                fontWeight: FontWeight.w600,
                color: BunyanColors.inkPrimary,
                fontFeatures: BunyanTypography.tabularNums,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
