import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../motion/bunyan_motion.dart';
import '../theme/bunyan_colors.dart';
import '../theme/bunyan_spacing.dart';
import '../theme/bunyan_typography.dart';

enum BunyanTab {
  explore,
  myProjects,
  myBusiness,
  messages,
  account,
}

class BunyanNavItem {
  const BunyanNavItem({
    required this.tab,
    required this.label,
    required this.icon,
    required this.selectedIcon,
    this.badgeCount,
    this.customIconBuilder,
  });

  final BunyanTab tab;
  final String label;
  final IconData icon;
  final IconData selectedIcon;
  final int? badgeCount;
  final Widget Function(Color color, bool selected)? customIconBuilder;
}

/// الغلاف المتجاوب المعتمد وفق الإصدار 03 (صفحة التنقل بين شاشات بُنيان):
/// - صاحب مشروع / زائر (4 تبويبات): استكشف، مشاريعي، الرسائل، حسابي.
/// - مقدم خدمة عند بدء ملف مهني (5 تبويبات): استكشف، مشاريعي، أعمالي (في المنتصف)، الرسائل، حسابي.
class BunyanAdaptiveShell extends StatelessWidget {
  const BunyanAdaptiveShell({
    required this.hasProWorkspace,
    required this.selectedTab,
    required this.onTabSelected,
    required this.body,
    this.unreadMessagesCount = 0,
    super.key,
  });

  final bool hasProWorkspace;
  final BunyanTab selectedTab;
  final ValueChanged<BunyanTab> onTabSelected;
  final Widget body;
  final int unreadMessagesCount;

  List<BunyanNavItem> get _destinations => [
        const BunyanNavItem(
          tab: BunyanTab.explore,
          label: 'استكشف',
          icon: Icons.home_outlined,
          selectedIcon: Icons.home_rounded,
        ),
        const BunyanNavItem(
          tab: BunyanTab.myProjects,
          label: 'مشاريعي',
          icon: Icons.assignment_outlined,
          selectedIcon: Icons.assignment_rounded,
        ),
        if (hasProWorkspace)
          BunyanNavItem(
            tab: BunyanTab.myBusiness,
            label: 'أعمالي',
            icon: Icons.handyman_outlined,
            selectedIcon: Icons.handyman_rounded,
            customIconBuilder: (color, selected) => _HouzzProToolsIcon(
              color: color,
              filled: selected,
            ),
          ),
        BunyanNavItem(
          tab: BunyanTab.messages,
          label: 'الرسائل',
          icon: Icons.chat_bubble_outline_rounded,
          selectedIcon: Icons.chat_bubble_rounded,
          badgeCount: unreadMessagesCount > 0 ? unreadMessagesCount : null,
        ),
        const BunyanNavItem(
          tab: BunyanTab.account,
          label: 'حسابي',
          icon: Icons.person_outline_rounded,
          selectedIcon: Icons.person_rounded,
        ),
      ];

  @override
  Widget build(BuildContext context) {
    final items = _destinations;
    final currentIndex = items.indexWhere((item) => item.tab == selectedTab);
    final safeIndex = currentIndex >= 0 ? currentIndex : 0;

    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= BunyanSpacing.tabletBreakpoint;

        if (isWide) {
          return Scaffold(
            body: Row(
              children: [
                Container(
                  width: 236,
                  decoration: const BoxDecoration(
                    color: BunyanColors.cardBg,
                    border: BorderDirectional(
                      end: BorderSide(color: BunyanColors.border),
                    ),
                  ),
                  child: SafeArea(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Padding(
                          padding: const EdgeInsets.all(16),
                          child: Row(
                            children: [
                              Container(
                                width: 36,
                                height: 36,
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(
                                    color: BunyanColors.border,
                                  ),
                                ),
                                padding: const EdgeInsets.all(3),
                                alignment: Alignment.center,
                                child: Image.asset(
                                  'assets/images/bunyan_logo.png',
                                  fit: BoxFit.contain,
                                ),
                              ),
                              const SizedBox(width: 10),
                              const Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'بُنيان',
                                      style: TextStyle(
                                        fontWeight: FontWeight.w700,
                                        fontSize: 16,
                                      ),
                                    ),
                                    Text(
                                      'رحلة البناء والتجديد',
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        color: BunyanColors.inkMuted,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        const Divider(),
                        Expanded(
                          child: ListView.separated(
                            padding: const EdgeInsets.all(10),
                            itemCount: items.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(height: 3),
                            itemBuilder: (context, i) {
                              final item = items[i];
                              final selected = i == safeIndex;
                              return Material(
                                color: selected
                                    ? BunyanColors.primary50
                                    : Colors.transparent,
                                borderRadius: BorderRadius.circular(6),
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(6),
                                  onTap: () => onTabSelected(item.tab),
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 10,
                                    ),
                                    child: Row(
                                      children: [
                                        Icon(
                                          selected
                                              ? item.selectedIcon
                                              : item.icon,
                                          size: 20,
                                          color: selected
                                              ? BunyanColors.primary800
                                              : BunyanColors.inkMuted,
                                        ),
                                        const SizedBox(width: 10),
                                        Expanded(
                                          child: Text(
                                            item.label,
                                            style: TextStyle(
                                              fontSize: 13.5,
                                              fontWeight: selected
                                                  ? FontWeight.w700
                                                  : FontWeight.w500,
                                              color: selected
                                                  ? BunyanColors.primary800
                                                  : BunyanColors.inkPrimary,
                                            ),
                                          ),
                                        ),
                                        if (item.badgeCount != null)
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 6,
                                              vertical: 1.5,
                                            ),
                                            decoration: BoxDecoration(
                                              color: BunyanColors.accent500,
                                              borderRadius:
                                                  BorderRadius.circular(99),
                                            ),
                                            child: Text(
                                              '${item.badgeCount}',
                                              style: const TextStyle(
                                                color: Colors.white,
                                                fontSize: 10.5,
                                                fontWeight: FontWeight.w700,
                                                fontFeatures: BunyanTypography
                                                    .tabularNums,
                                              ),
                                            ),
                                          ),
                                      ],
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                Expanded(child: body),
              ],
            ),
          );
        }

        return Scaffold(
          backgroundColor: BunyanColors.cardBg,
          body: body,
          bottomNavigationBar: _HouzzSlimBottomBar(
            items: items,
            selectedIndex: safeIndex,
            onTap: (index) => onTabSelected(items[index].tab),
          ),
        );
      },
    );
  }
}

class _HouzzSlimBottomBar extends StatelessWidget {
  const _HouzzSlimBottomBar({
    required this.items,
    required this.selectedIndex,
    required this.onTap,
  });

  final List<BunyanNavItem> items;
  final int selectedIndex;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: BunyanColors.cardBg,
        border: Border(top: BorderSide(color: BunyanColors.border, width: 1)),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 52,
          child: Row(
            children: List.generate(items.length, (index) {
              final item = items[index];
              final isSelected = index == selectedIndex;
              final color =
                  isSelected ? BunyanColors.primary800 : BunyanColors.inkMuted;

              Widget iconWidget = item.customIconBuilder != null
                  ? item.customIconBuilder!(color, isSelected)
                  : Icon(
                      isSelected ? item.selectedIcon : item.icon,
                      size: 22,
                      color: color,
                    );

              if (item.badgeCount != null) {
                iconWidget = Stack(
                  clipBehavior: Clip.none,
                  children: [
                    iconWidget,
                    PositionedDirectional(
                      top: -4,
                      start: -7,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 4.5,
                          vertical: 0.5,
                        ),
                        decoration: BoxDecoration(
                          color: BunyanColors.accent500,
                          borderRadius: BorderRadius.circular(99),
                          border: Border.all(
                            color: BunyanColors.cardBg,
                            width: 1.2,
                          ),
                        ),
                        child: Text(
                          '${item.badgeCount}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 9.5,
                            fontWeight: FontWeight.w700,
                            height: 1.1,
                            fontFeatures: BunyanTypography.tabularNums,
                          ),
                        ),
                      ),
                    ),
                  ],
                );
              }

              return Expanded(
                child: Semantics(
                  selected: isSelected,
                  button: true,
                  label: item.label,
                  child: InkWell(
                    onTap: () {
                      if (!isSelected) {
                        HapticFeedback.selectionClick();
                      }
                      onTap(index);
                    },
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        Positioned(
                          top: 0,
                          child: AnimatedContainer(
                            duration: BunyanMotion.fast,
                            curve: BunyanMotion.curve,
                            width: isSelected ? 24 : 0,
                            height: 2.5,
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? BunyanColors.primary800
                                  : Colors.transparent,
                              borderRadius: const BorderRadius.vertical(
                                bottom: Radius.circular(3),
                              ),
                            ),
                          ),
                        ),
                        Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            ExcludeSemantics(
                              child: AnimatedScale(
                                scale: isSelected ? 1.06 : 1.0,
                                duration: BunyanMotion.fast,
                                curve: BunyanMotion.curve,
                                child: iconWidget,
                              ),
                            ),
                            const SizedBox(height: 3),
                            ExcludeSemantics(
                              child: AnimatedDefaultTextStyle(
                                duration: BunyanMotion.fast,
                                curve: BunyanMotion.curve,
                                style: TextStyle(
                                  fontFamily: BunyanTypography.fontFamily,
                                  fontSize: 10.8,
                                  height: 1.1,
                                  fontWeight: isSelected
                                      ? FontWeight.w700
                                      : FontWeight.w400,
                                  color: color,
                                ),
                                child: Text(
                                  item.label,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }),
          ),
        ),
      ),
    );
  }
}

/// أيقونة المسطرة والمطرقة الهندسية في المنتصف مطابقة لأيقونة For Pros في Houzz (لقطة 07).
class _HouzzProToolsIcon extends StatelessWidget {
  const _HouzzProToolsIcon({
    required this.color,
    required this.filled,
  });

  final Color color;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 22,
      height: 22,
      child: CustomPaint(
        painter: _HouzzProToolsPainter(color: color, filled: filled),
      ),
    );
  }
}

class _HouzzProToolsPainter extends CustomPainter {
  const _HouzzProToolsPainter({
    required this.color,
    required this.filled,
  });

  final Color color;
  final bool filled;

  @override
  void paint(Canvas canvas, Size size) {
    final strokePaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.7
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round;

    final fillPaint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    // 1. المسطرة الرأسية على اليسار مع علامات التدريج
    final rulerRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(2.2, 2.0, 6.4, size.height - 4.0),
      const Radius.circular(1.2),
    );
    if (filled) {
      canvas.drawRRect(rulerRect, fillPaint);
    } else {
      canvas.drawRRect(rulerRect, strokePaint);
      for (final y in [6.5, 11.0, 15.5]) {
        canvas.drawLine(Offset(2.5, y), Offset(5.5, y), strokePaint);
      }
    }

    // 2. المطرقة بجانبها على اليمين
    final headPath = Path()
      ..moveTo(11.2, 3.2)
      ..lineTo(18.6, 3.2)
      ..quadraticBezierTo(20.2, 4.8, 19.6, 6.8)
      ..lineTo(11.2, 6.8)
      ..close();
    canvas.drawPath(headPath, filled ? fillPaint : strokePaint);

    final handleRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(13.8, 6.8, 2.6, size.height - 8.8),
      const Radius.circular(1.0),
    );
    canvas.drawRRect(handleRect, filled ? fillPaint : strokePaint);
  }

  @override
  bool shouldRepaint(covariant _HouzzProToolsPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.filled != filled;
}
