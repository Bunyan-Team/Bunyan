import 'package:flutter/material.dart';

import '../../core/theme/bunyan_colors.dart';
import '../../core/theme/bunyan_spacing.dart';
import '../../core/theme/bunyan_typography.dart';
import '../../core/widgets/bunyan_pro_card.dart';
import '../../core/widgets/bunyan_status_badge.dart';

/// شاشة الكتالوج التفاعلي داخل Flutter لمعاينة الهوية المعتمدة نهائياً:
/// أزرق المخططات الهندسية (#16324F) + الآجري المعماري اليمني (#C4623A) + خط IBM Plex Sans Arabic.
class DesignSystemScreen extends StatelessWidget {
  const DesignSystemScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          maxWidth: BunyanSpacing.maxContentWidth,
        ),
        child: ListView(
          padding: const EdgeInsets.all(BunyanSpacing.lg),
          children: [
            _buildHeroBanner(context),
            const SizedBox(height: BunyanSpacing.xl),
            _buildSectionTitle(
              context,
              title: '1. لوحة الألوان المعتمدة (Color Tokens)',
              subtitle:
                  'كحلي المخططات الهندسية + الآجري المعماري اليمني + سطح الحجر الرملي',
            ),
            const SizedBox(height: BunyanSpacing.md),
            const Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                _ColorChipCard(
                  name: 'Primary 900 (Deep)',
                  hex: '#0F2439',
                  color: BunyanColors.primary900,
                  darkText: false,
                ),
                _ColorChipCard(
                  name: 'Primary 800 (Main CTA)',
                  hex: '#16324F',
                  color: BunyanColors.primary800,
                  darkText: false,
                ),
                _ColorChipCard(
                  name: 'Accent 500 (Terracotta)',
                  hex: '#C4623A',
                  color: BunyanColors.accent500,
                  darkText: false,
                ),
                _ColorChipCard(
                  name: 'Scaffold Limestone',
                  hex: '#F7F5F2',
                  color: BunyanColors.scaffoldBg,
                  darkText: true,
                ),
                _ColorChipCard(
                  name: 'Card Surface',
                  hex: '#FFFFFF',
                  color: BunyanColors.cardBg,
                  darkText: true,
                ),
              ],
            ),
            const SizedBox(height: BunyanSpacing.xl),
            _buildSectionTitle(
              context,
              title: '2. شارات الحالات والاعتماد (Semantic Badges)',
              subtitle: 'تباين كامل بين كحلي الهوية وأخضر الاعتماد وآجري المطابقة',
            ),
            const SizedBox(height: BunyanSpacing.md),
            const Card(
              child: Padding(
                padding: EdgeInsets.all(BunyanSpacing.lg),
                child: Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    BunyanStatusBadge(
                      label: 'ملف معتمد · نشط',
                      type: BunyanBadgeType.verified,
                      icon: Icons.verified_outlined,
                    ),
                    BunyanStatusBadge(
                      label: 'مُرسل · مشروع قيد التنفيذ',
                      type: BunyanBadgeType.info,
                      icon: Icons.send_outlined,
                    ),
                    BunyanStatusBadge(
                      label: 'بانتظار قرار العميل / التوقيع',
                      type: BunyanBadgeType.warning,
                      icon: Icons.schedule_outlined,
                    ),
                    BunyanStatusBadge(
                      label: 'بند مرفوض · تنبيه',
                      type: BunyanBadgeType.danger,
                      icon: Icons.close_rounded,
                    ),
                    BunyanStatusBadge(
                      label: 'توافق مع الطلب 94%',
                      type: BunyanBadgeType.smartMatch,
                      icon: Icons.tune_rounded,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: BunyanSpacing.xl),
            _buildSectionTitle(
              context,
              title: '3. الخط الرسمي (IBM Plex Sans Arabic)',
              subtitle: 'أوزان متكاملة وأرقام متراصة هندسياً في الجداول',
            ),
            const SizedBox(height: BunyanSpacing.md),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(BunyanSpacing.lg),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'ابحث عن مهنيين معتمدين لبناء عقارك',
                      style: Theme.of(context).textTheme.headlineMedium,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'تجمع منصة بُنيان بين صاحب المنزل والمهندس والمقاول من الفكرة وحتى تسليم المفتاح.',
                      style: Theme.of(context).textTheme.bodyLarge,
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'اختبار اصطفاف الأرقام المالية:  4,200.00 USD  |  15,750 SAR  |  94%',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: BunyanColors.primary800,
                        fontFeatures: BunyanTypography.tabularNums,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: BunyanSpacing.xl),
            _buildSectionTitle(
              context,
              title: '4. معاينة بطاقة المهني (تخطيط Houzz × هوية بُنيان)',
              subtitle: 'المكون الموحد لشاشات الدليل ونتائج المطابقة الذكية',
            ),
            const SizedBox(height: BunyanSpacing.md),
            const BunyanProCard(
              name: 'مكتب معمار اليمن للاستشارات الهندسية',
              specialty: 'تصميم معماري وإشراف هندسي',
              location: 'صنعاء — حي حدة، جولة المصباحي',
              rating: 4.9,
              reviewCount: 38,
              coverAsset: 'assets/images/pro_cover_1.jpg',
              matchScorePercent: 94,
              merits: [
                '11 سنة خبرة',
                '24 مشروع منفذ في صنعاء',
                'معاينة مجانية للموقع',
              ],
            ),
            const SizedBox(height: BunyanSpacing.xxl),
          ],
        ),
      ),
    );
  }

  Widget _buildHeroBanner(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(BunyanSpacing.xl),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [BunyanColors.primary900, BunyanColors.primary800],
        ),
        borderRadius: BorderRadius.circular(BunyanSpacing.radiusXl),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const BunyanStatusBadge(
            label: 'الهوية المعتمدة نهائياً — MVP v1.0',
            type: BunyanBadgeType.smartMatch,
            icon: Icons.verified_rounded,
          ),
          const SizedBox(height: 12),
          Text(
            'بُنيان للإنشاء والتعمير',
            style: Theme.of(context)
                .textTheme
                .headlineLarge
                ?.copyWith(color: Colors.white),
          ),
          const SizedBox(height: 6),
          Text(
            'أزرق المخططات الهندسية (#16324F) مع الآجري المعماري اليمني (#C4623A) وخط IBM Plex Sans Arabic.',
            style: Theme.of(context)
                .textTheme
                .bodyLarge
                ?.copyWith(color: BunyanColors.primary100),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(
    BuildContext context, {
    required String title,
    required String subtitle,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: Theme.of(context).textTheme.headlineSmall),
        const SizedBox(height: 2),
        Text(subtitle, style: Theme.of(context).textTheme.bodyMedium),
      ],
    );
  }
}

class _ColorChipCard extends StatelessWidget {
  const _ColorChipCard({
    required this.name,
    required this.hex,
    required this.color,
    required this.darkText,
  });

  final String name;
  final String hex;
  final Color color;
  final bool darkText;

  @override
  Widget build(BuildContext context) {
    final textColor = darkText ? BunyanColors.inkPrimary : Colors.white;
    return Container(
      width: 172,
      decoration: BoxDecoration(
        color: BunyanColors.cardBg,
        borderRadius: BorderRadius.circular(BunyanSpacing.radiusMd),
        border: Border.all(color: BunyanColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            height: 54,
            color: color,
            alignment: AlignmentDirectional.bottomStart,
            padding: const EdgeInsets.all(8),
            child: Text(
              hex,
              textDirection: TextDirection.ltr,
              style: TextStyle(
                color: textColor,
                fontSize: 12,
                fontWeight: FontWeight.w700,
                fontFeatures: BunyanTypography.tabularNums,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(10),
            child: Text(
              name,
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
