import 'package:flutter/material.dart';

import '../motion/bunyan_motion.dart';
import '../theme/bunyan_colors.dart';

/// بطاقة قسم بيضاء نقية بإطار شعري هادئ على طراز Houzz Pro (بدون ظلال ثقيلة).
class HouzzSectionCard extends StatelessWidget {
  const HouzzSectionCard({
    required this.child,
    this.title,
    this.trailing,
    this.padding = const EdgeInsets.all(16),
    this.headerBottomSpacing = 12,
    super.key,
  });

  final Widget child;
  final String? title;
  final Widget? trailing;
  final EdgeInsetsGeometry padding;
  final double headerBottomSpacing;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: BunyanColors.proBorder),
      ),
      padding: padding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (title != null || trailing != null) ...[
            Row(
              children: [
                if (title != null)
                  Expanded(
                    child: Text(
                      title!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 15.2,
                        fontWeight: FontWeight.w800,
                        color: BunyanColors.proCharcoal,
                        letterSpacing: -0.2,
                      ),
                    ),
                  )
                else
                  const Spacer(),
                ?trailing,
              ],
            ),
            SizedBox(height: headerBottomSpacing),
          ],
          child,
        ],
      ),
    );
  }
}

/// كبسولة حالة هادئة بنقطة لونية صغيرة (`• مسودة` / `• جديد` / `• مقبول`)
/// بدلاً من الشارات الملونة المتزاحمة.
class HouzzDotPill extends StatelessWidget {
  const HouzzDotPill({
    required this.label,
    required this.dotColor,
    this.backgroundColor = BunyanColors.proPillBg,
    this.textColor = BunyanColors.proCharcoal,
    this.fontSize = 11.4,
    this.pillKey,
    super.key,
  });

  final String label;
  final Color dotColor;
  final Color backgroundColor;
  final Color textColor;
  final double fontSize;
  final Key? pillKey;

  @override
  Widget build(BuildContext context) {
    return Container(
      key: pillKey,
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(99),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(
              color: dotColor,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: fontSize,
                fontWeight: FontWeight.w600,
                color: textColor,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// صورة رمزية دائرية للعميل/المهني بلون معماري متزن وحرفين أولين من الاسم.
class HouzzClientAvatar extends StatelessWidget {
  const HouzzClientAvatar({
    required this.name,
    this.size = 38,
    super.key,
  });

  final String name;
  final double size;

  Color _resolveColor() {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return BunyanColors.proAvatarPalette.first;
    var hash = 0;
    for (final rune in trimmed.runes) {
      hash = (hash * 31 + rune) & 0x7fffffff;
    }
    return BunyanColors
        .proAvatarPalette[hash % BunyanColors.proAvatarPalette.length];
  }

  String _firstMeaningfulChar(String word) {
    if (word.startsWith('ال') && word.characters.length > 2) {
      return word.substring(2).characters.take(1).toString();
    }
    return word.characters.take(1).toString();
  }

  String _initials() {
    final parts = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return 'ب';
    if (parts.length == 1) {
      return _firstMeaningfulChar(parts.first);
    }
    return '${_firstMeaningfulChar(parts.first)} ${_firstMeaningfulChar(parts.last)}';
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: _resolveColor(),
        shape: BoxShape.circle,
      ),
      alignment: Alignment.center,
      child: Text(
        _initials(),
        textAlign: TextAlign.center,
        style: TextStyle(
          fontSize: size * 0.34,
          fontWeight: FontWeight.w700,
          color: Colors.white,
          height: 1.0,
        ),
      ),
    );
  }
}

/// صف قائمة داخلي بسطح حجري هادئ وشريط لوني عمودي `4px` في البداية (`Houzz Pro M06`).
class HouzzStripeTile extends StatelessWidget {
  const HouzzStripeTile({
    required this.stripeColor,
    required this.child,
    this.onTap,
    this.tileKey,
    this.backgroundColor = BunyanColors.proTileBg,
    this.borderColor,
    this.padding = const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
    super.key,
  });

  final Color stripeColor;
  final Widget child;
  final VoidCallback? onTap;
  final Key? tileKey;
  final Color backgroundColor;
  final Color? borderColor;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final effectiveBorder =
        borderColor ?? BunyanColors.proBorder.withValues(alpha: 0.75);

    return Material(
      color: backgroundColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: BorderSide(color: effectiveBorder),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        key: tileKey,
        onTap: onTap,
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(width: 4, color: stripeColor),
              Expanded(
                child: Padding(
                  padding: padding,
                  child: child,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// زر إجراء سريع مربع بحواف دائرية (`54×54dp` squircle) على طراز Houzz Pro (`M06` و`M14`).
class HouzzQuickActionSquircle extends StatelessWidget {
  const HouzzQuickActionSquircle({
    required this.icon,
    required this.label,
    required this.onTap,
    this.actionKey,
    this.selected = false,
    this.accentColor,
    this.badgeCount,
    super.key,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Key? actionKey;
  final bool selected;
  final Color? accentColor;
  final int? badgeCount;

  @override
  Widget build(BuildContext context) {
    final effectiveAccent = accentColor ?? BunyanColors.proCharcoal;

    return InkWell(
      key: actionKey,
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 2),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                AnimatedContainer(
                  duration: BunyanMotion.fast,
                  curve: BunyanMotion.curve,
                  width: 54,
                  height: 54,
                  decoration: BoxDecoration(
                    color: selected
                        ? BunyanColors.proCharcoal
                        : BunyanColors.proSquircleBg,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: selected
                          ? BunyanColors.proCharcoal
                          : BunyanColors.proBorder.withValues(alpha: 0.7),
                    ),
                  ),
                  alignment: Alignment.center,
                  child: Icon(
                    icon,
                    size: 22,
                    color: selected ? Colors.white : effectiveAccent,
                  ),
                ),
                if (badgeCount != null && badgeCount! > 0)
                  PositionedDirectional(
                    top: -4,
                    end: -4,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 5,
                        vertical: 1.5,
                      ),
                      constraints: const BoxConstraints(minWidth: 18),
                      decoration: BoxDecoration(
                        color: BunyanColors.proTerracotta,
                        borderRadius: BorderRadius.circular(99),
                        border: Border.all(color: Colors.white, width: 1.5),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        '$badgeCount',
                        style: const TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                          height: 1.1,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              label,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11.2,
                fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                color: selected
                    ? BunyanColors.proCharcoal
                    : BunyanColors.inkPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}


/// تنسيق عربي سليم لعدد الأيام (مفرد / مثنى / جمع / تمييز).
String formatBunyanDays(int days) {
  if (days <= 0) return '0 يوم';
  if (days == 1) return 'يوم واحد';
  if (days == 2) return 'يومان';
  if (days <= 10) return '$days أيام';
  return '$days يوماً';
}

/// تنسيق عربي سليم لفارق الأيام في ملاحق التغيير (`+5 أيام` / `-3 أيام`).
String formatBunyanSignedDays(int delta) {
  if (delta == 0) return 'بدون تغيير بالمدة';
  final sign = delta > 0 ? '+' : '-';
  final abs = delta.abs();
  final unit = abs == 1
      ? 'يوم'
      : (abs == 2 ? 'يومان' : (abs <= 10 ? 'أيام' : 'يوماً'));
  return '$sign$abs $unit';
}

/// تنسيق عربي سليم لعدد المراحل التنفيذية.
String formatBunyanStagesCount(int count) {
  if (count <= 0) return '0 مراحل';
  if (count == 1) return 'مرحلة واحدة';
  if (count == 2) return 'مرحلتان';
  if (count <= 10) return '$count مراحل';
  return '$count مرحلة';
}

/// تنسيق عربي مختصر لعدد المشاريع المنجزة داخل بطاقات المقارنة والعروض.
String formatBunyanCompletedShort(int count) {
  if (count <= 0) return 'انضم حديثاً';
  if (count == 1) return 'مشروع منجز';
  if (count == 2) return 'مشروعان منجزان';
  if (count <= 10) return '$count مشاريع منجزة';
  return '$count مشروعاً منجزاً';
}
