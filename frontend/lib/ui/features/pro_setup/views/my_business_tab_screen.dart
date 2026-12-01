import 'package:flutter/material.dart';

import '../../../../data/repositories/yemen_locations_repository.dart';
import '../../../../domain/models/pro_profile_draft.dart';
import '../../../core/theme/bunyan_colors.dart';
import '../../../core/theme/bunyan_spacing.dart';
import '../../../core/theme/bunyan_typography.dart';
import '../../../core/widgets/bunyan_status_badge.dart';
import '../../auth/view_models/auth_session_controller.dart';
import 'pro_profile_setup_screen.dart';

/// شاشة تبويب «أعمالي» للمهني (قبل التوثيق وأثناء المراجعة) وفق الإصدار 03 (الصفحتان 5 و 7):
/// - في حالة incomplete: تعرض نسبة اكتمال الملف وإجراء «أكمل ملفك المهني».
/// - في حالة needsCompletion: تعرض ملاحظات الإدارة وما يلزم استكماله.
/// - في حالة underReview: تعرض حالة «قيد مراجعة الإدارة» مع ملخص البيانات المرسلة.
/// - تعرض معاينة واضحة لأدوات العمل (الفرص، العروض، العقود والتنفيذ) التي تُفتح فور الاعتماد.
class MyBusinessTabScreen extends StatelessWidget {
  const MyBusinessTabScreen({
    required this.session,
    super.key,
  });

  final AuthSessionController session;

  void _openSetupScreen(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        fullscreenDialog: true,
        builder: (context) => ProProfileSetupScreen(session: session),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: session,
      builder: (context, _) {
        final draft = session.proDraft;
        final state = session.proProfileState;
        final isUnderReview = state == ProProfileState.underReview;
        final needsCompletion = state == ProProfileState.needsCompletion;
        final locationsRepo = const YemenLocationsRepository();
        final coverageText =
            locationsRepo.formatCoverageSummary(draft.coverages);
        final progressPercent = (draft.completionRatio * 100).round();

        final (badgeLabel, badgeType, badgeIcon) = switch (state) {
          ProProfileState.underReview => (
              'قيد مراجعة الإدارة',
              BunyanBadgeType.warning,
              Icons.schedule_rounded,
            ),
          ProProfileState.needsCompletion => (
              'يحتاج استكمالاً',
              BunyanBadgeType.danger,
              Icons.info_outline_rounded,
            ),
          ProProfileState.verified => (
              'موثّق',
              BunyanBadgeType.verified,
              Icons.verified_rounded,
            ),
          _ => (
              'أكمل ملفك',
              BunyanBadgeType.info,
              Icons.edit_note_rounded,
            ),
        };

        return ColoredBox(
          color: BunyanColors.scaffoldBg,
          child: SafeArea(
            child: Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 680),
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(
                    BunyanSpacing.md,
                    BunyanSpacing.md,
                    BunyanSpacing.md,
                    BunyanSpacing.lg,
                  ),
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'أعمالي',
                          style: Theme.of(context).textTheme.headlineMedium,
                        ),
                        BunyanStatusBadge(
                          label: badgeLabel,
                          type: badgeType,
                          icon: badgeIcon,
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),

                    // بطاقة حالة الملف المهني والإجراء الرئيسي
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              isUnderReview
                                  ? 'طلب توثيق ملفك المهني قيد المراجعة'
                                  : needsCompletion
                                      ? 'يرجى استكمال ملاحظات الإدارة لاعتماد ملفك'
                                      : 'أكمل ملفك المهني لبدء استقبال الفرص',
                              style: Theme.of(context).textTheme.titleLarge,
                            ),
                            const SizedBox(height: 6),
                            Text(
                              isUnderReview
                                  ? 'تراجع إدارة بُنيان حالياً بيانات نشاطك ووثيقة الهوية وصيغة العقد الخاصة بك. فور اعتماد الملف ستظهر لك شارة «موثّق» وتُفتح أدوات الفرص والعروض.'
                                  : 'أكمل بيانات نشاطك، الخدمات التي تقدّمها، مناطق تغطيتك، وارفق وثائق التوثيق وصيغة العقد لتفعيل مساحة عملك المهنية.',
                              style: Theme.of(context).textTheme.bodyMedium,
                            ),

                            if (needsCompletion &&
                                session.adminReviewNote != null) ...[
                              const SizedBox(height: 12),
                              Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: BunyanColors.warningBg,
                                  borderRadius: BorderRadius.circular(6),
                                  border: Border.all(
                                    color: BunyanColors.warningBorder,
                                  ),
                                ),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Icon(
                                      Icons.admin_panel_settings_outlined,
                                      size: 18,
                                      color: BunyanColors.warningInk,
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        'ملاحظة الإدارة: ${session.adminReviewNote}',
                                        style: const TextStyle(
                                          fontSize: 12.6,
                                          height: 1.45,
                                          fontWeight: FontWeight.w600,
                                          color: BunyanColors.warningInk,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],

                            if (!isUnderReview) ...[
                              const SizedBox(height: 14),
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  const Text(
                                    'نسبة اكتمال الملف المهني',
                                    style: TextStyle(
                                      fontSize: 12.2,
                                      fontWeight: FontWeight.w600,
                                      color: BunyanColors.inkMuted,
                                    ),
                                  ),
                                  Text(
                                    '$progressPercent% • ${draft.completedSteps} من ${ProProfileDraft.totalSteps}',
                                    style: const TextStyle(
                                      fontSize: 12.2,
                                      fontWeight: FontWeight.w700,
                                      color: BunyanColors.primary800,
                                      fontFeatures:
                                          BunyanTypography.tabularNums,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(99),
                                child: LinearProgressIndicator(
                                  value: draft.completionRatio,
                                  minHeight: 6,
                                  backgroundColor: const Color(0xFFE6E2DA),
                                  valueColor:
                                      const AlwaysStoppedAnimation<Color>(
                                    BunyanColors.primary800,
                                  ),
                                ),
                              ),
                            ],

                            if (draft.businessName.isNotEmpty ||
                                draft.categoryTitle != null ||
                                coverageText.isNotEmpty) ...[
                              const SizedBox(height: 14),
                              const Divider(),
                              const SizedBox(height: 10),
                              if (draft.businessName.isNotEmpty)
                                _SummaryRow(
                                  label: 'النشاط',
                                  value: draft.businessName,
                                ),
                              if (draft.categoryTitle != null)
                                _SummaryRow(
                                  label: 'الفئة',
                                  value: draft.categoryTitle!,
                                ),
                              if (draft.selectedServices.isNotEmpty)
                                _SummaryRow(
                                  label: 'الخدمات',
                                  value:
                                      '${draft.selectedServices.length} خدمات محددة',
                                ),
                              if (coverageText.isNotEmpty)
                                _SummaryRow(
                                  label: 'نطاق الخدمة',
                                  value: coverageText,
                                ),
                            ],

                            const SizedBox(height: 14),
                            FilledButton.icon(
                              key: const ValueKey<String>(
                                'open_pro_setup_from_business_btn',
                              ),
                              style: FilledButton.styleFrom(
                                minimumSize: const Size(double.infinity, 44),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(4),
                                ),
                              ),
                              onPressed: () => _openSetupScreen(context),
                              icon: Icon(
                                isUnderReview
                                    ? Icons.visibility_outlined
                                    : Icons.edit_outlined,
                                size: 18,
                              ),
                              label: Text(
                                isUnderReview
                                    ? 'مراجعة أو تعديل بيانات الملف'
                                    : 'أكمل ملفك المهني',
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    const SizedBox(height: 18),

                    // معاينة أدوات العمل المستوحاة من مدخل Houzz Pro (اللقطة 06)
                    const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 2),
                      child: Text(
                        'أدوات العمل التي ستُفعّل بعد التوثيق',
                        style: TextStyle(
                          fontSize: 14.2,
                          fontWeight: FontWeight.w700,
                          color: BunyanColors.inkPrimary,
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    const _ProToolPreviewTile(
                      icon: Icons.inbox_outlined,
                      title: 'الفرص وطلبات الخدمة',
                      subtitle:
                          'استقبال الطلبات الموجهة إليك والطلبات المنشورة في مناطق تغطيتك وتخصصك.',
                    ),
                    const SizedBox(height: 8),
                    const _ProToolPreviewTile(
                      icon: Icons.request_quote_outlined,
                      title: 'إعداد وتقديم عروض الأسعار',
                      subtitle:
                          'تسعير الأعمال (إجمالي أو تفصيلي بالكمية) وتحديد المدة ومراحل التسليم.',
                    ),
                    const SizedBox(height: 8),
                    const _ProToolPreviewTile(
                      icon: Icons.draw_outlined,
                      title: 'توقيع العقود وإدارة مراحل التنفيذ',
                      subtitle:
                          'ربط العرض بصيغة عقدك المعتمدة، التوقيع الإلكتروني، وتحديث نسب الإنجاز.',
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 82,
            child: Text(
              '$label:',
              style: const TextStyle(
                fontSize: 12.6,
                fontWeight: FontWeight.w600,
                color: BunyanColors.inkMuted,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: BunyanColors.inkPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ProToolPreviewTile extends StatelessWidget {
  const _ProToolPreviewTile({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: BunyanColors.cardBg,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: BunyanColors.border),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: BunyanColors.subtleBg,
              borderRadius: BorderRadius.circular(6),
            ),
            alignment: Alignment.center,
            child: Icon(icon, size: 19, color: BunyanColors.primary800),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        title,
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: BunyanColors.inkPrimary,
                        ),
                      ),
                    ),
                    const Icon(
                      Icons.lock_outline_rounded,
                      size: 15,
                      color: BunyanColors.inkHint,
                    ),
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontSize: 12.2,
                    height: 1.45,
                    color: BunyanColors.inkMuted,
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
