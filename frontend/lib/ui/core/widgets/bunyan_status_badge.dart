import 'package:flutter/material.dart';

import '../theme/bunyan_colors.dart';
import '../theme/bunyan_spacing.dart';
import '../theme/bunyan_typography.dart';

enum BunyanBadgeType {
  verified,
  info,
  warning,
  danger,
  smartMatch,
}

/// شارة دلالية موحدة لتوثيق المهني، حالات العروض والمشاريع، ونسبة المطابقة الذكية.
class BunyanStatusBadge extends StatelessWidget {
  const BunyanStatusBadge({
    required this.label,
    this.type = BunyanBadgeType.info,
    this.icon,
    super.key,
  });

  final String label;
  final BunyanBadgeType type;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final (bg, ink, border) = switch (type) {
      BunyanBadgeType.verified => (
          BunyanColors.verifiedBg,
          BunyanColors.verifiedInk,
          BunyanColors.verifiedBorder,
        ),
      BunyanBadgeType.info => (
          BunyanColors.infoBg,
          BunyanColors.infoInk,
          BunyanColors.infoBorder,
        ),
      BunyanBadgeType.warning => (
          BunyanColors.warningBg,
          BunyanColors.warningInk,
          BunyanColors.warningBorder,
        ),
      BunyanBadgeType.danger => (
          BunyanColors.dangerBg,
          BunyanColors.dangerInk,
          BunyanColors.dangerBorder,
        ),
      BunyanBadgeType.smartMatch => (
          BunyanColors.accent100,
          BunyanColors.accent700,
          BunyanColors.accent300,
        ),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(BunyanSpacing.radiusSm),
        border: Border.all(color: border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 14, color: ink),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: TextStyle(
              fontFamily: BunyanTypography.fontFamily,
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: ink,
              fontFeatures: BunyanTypography.tabularNums,
            ),
          ),
        ],
      ),
    );
  }
}

