import 'package:flutter/material.dart';

import '../../../../data/repositories/pro_directory_repository.dart';
import '../../../../data/repositories/service_requests_repository.dart';
import '../../../../data/repositories/yemen_locations_repository.dart';
import '../../../../domain/models/directory_pro_profile.dart';
import '../../../../domain/models/pro_profile_draft.dart';
import '../../../../domain/models/service_request.dart';
import '../../../core/motion/bunyan_motion.dart';
import '../../../core/theme/bunyan_colors.dart';
import '../../../core/theme/bunyan_spacing.dart';
import '../../../core/theme/bunyan_typography.dart';
import '../../../core/widgets/bunyan_status_badge.dart';
import '../../auth/view_models/auth_session_controller.dart';
import '../../requests/views/request_details_thread_screen.dart';
import 'pro_profile_setup_screen.dart';

/// شاشة تبويب «أعمالي» للمهني وفق ملاحظات المراجعة:
/// - لكل حالة رسالة واحدة واضحة وإجراء أساسي يجيب: «ماذا أفعل الآن؟»
///   - incomplete: أكمل ملفك
///   - underReview: عرض الملف المرسل
///   - needsCompletion: تعديل المطلوب
///   - verified: مساحة العمل الفعّالة وعرض «الطلبات الواردة» للرد عليها!
class MyBusinessTabScreen extends StatelessWidget {
  const MyBusinessTabScreen({
    required this.session,
    required this.requestsRepository,
    super.key,
  });

  final AuthSessionController session;
  final ServiceRequestsRepository requestsRepository;

  void _openSetupScreen(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        fullscreenDialog: true,
        builder: (context) => ProProfileSetupScreen(session: session),
      ),
    );
  }

  DirectoryProProfile? _resolveActiveProProfile() {
    final linkedId = session.linkedDirectoryProId;
    if (linkedId != null) {
      for (final p in const ProDirectoryRepository().getAllProfiles()) {
        if (p.id == linkedId) return p;
      }
    }
    final draft = session.proDraft;
    if (session.proProfileState == ProProfileState.verified &&
        draft.categoryId != null) {
      return DirectoryProProfile(
        id: 'pro_custom_${session.userEmail ?? 'user'}',
        name: draft.businessName.isNotEmpty
            ? draft.businessName
            : (session.userFullName ?? 'مهني بُنيان'),
        categoryId: draft.categoryId!,
        categoryTitle: draft.categoryTitle ?? '',
        servicesProvided: draft.selectedServices.toList(),
        headquarters: 'أمانة العاصمة',
        coverages: draft.coverages,
        portfolioAssets: const [],
        yearsExperience: 5,
        completedProjectsCount: 0,
        bio: '',
        isVerified: true,
      );
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([session, requestsRepository]),
      builder: (context, _) {
        final draft = session.proDraft;
        final state = session.proProfileState;
        final isVerified = state == ProProfileState.verified;
        final isUnderReview = state == ProProfileState.underReview;
        final needsCompletion = state == ProProfileState.needsCompletion;
        final locationsRepo = const YemenLocationsRepository();
        final coverageText =
            locationsRepo.formatCoverageSummary(draft.coverages);
        final progressPercent = (draft.completionRatio * 100).round();

        final activePro = _resolveActiveProProfile();
        final incomingRequests = isVerified
            ? requestsRepository.incomingRequestsForPro(activePro)
            : const <ServiceRequest>[];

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
              'معتمد',
              BunyanBadgeType.verified,
              Icons.verified_rounded,
            ),
          _ => (
              'أكمل ملفك',
              BunyanBadgeType.info,
              Icons.edit_note_rounded,
            ),
        };

        final (cardTitle, cardSubtitle, ctaLabel, ctaIcon) = switch (state) {
          ProProfileState.verified => (
              'ملفك المهني معتمد وجاهز لاستقبال الفرص',
              'يمكن للملاك الآن العثور عليك في الدليل وإرسال طلبات الخدمة إليك مباشرة.',
              'عرض أو تعديل الملف المهني',
              Icons.visibility_outlined,
            ),
          ProProfileState.underReview => (
              'طلب اعتماد ملفك المهني قيد المراجعة',
              'تراجع إدارة بُنيان بيانات نشاطك والوثائق المرفقة قبل تفعيل حسابك في الدليل.',
              'عرض الملف المرسل',
              Icons.visibility_outlined,
            ),
          ProProfileState.needsCompletion => (
              'مطلوب تعديل واستكمال بيانات الاعتماد',
              'راجع ملاحظة الإدارة أدناه وأعد إرسال الملف للاعتماد.',
              'تعديل المطلوب',
              Icons.edit_outlined,
            ),
          _ => (
              'أكمل ملفك المهني لبدء استقبال الفرص',
              'أكمل بيانات نشاطك، الخدمات، مناطق التغطية، وارفق الهوية وصيغة العقد.',
              'أكمل ملفك',
              Icons.edit_outlined,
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

                    if (isVerified) ...[
                      // القسم الرئيسي للمهني الموثّق: الطلبات الواردة («عرض الطلبات» والرد عليها)
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'الطلبات الواردة (${incomingRequests.length})',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: BunyanColors.inkPrimary,
                              fontFeatures: BunyanTypography.tabularNums,
                            ),
                          ),
                          TextButton.icon(
                            key: const ValueKey<String>(
                              'open_pro_setup_from_business_btn',
                            ),
                            onPressed: () => _openSetupScreen(context),
                            icon: const Icon(Icons.settings_outlined, size: 17),
                            label: const Text('ملفي المهني'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      if (incomingRequests.isEmpty)
                        Card(
                          child: Padding(
                            padding: const EdgeInsets.all(18),
                            child: Column(
                              children: [
                                const Icon(
                                  Icons.inbox_outlined,
                                  size: 32,
                                  color: BunyanColors.inkMuted,
                                ),
                                const SizedBox(height: 8),
                                const Text(
                                  'لا توجد طلبات واردة حالياً',
                                  style: TextStyle(
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.w700,
                                    color: BunyanColors.inkPrimary,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'ستظهر هنا الطلبات الموجهة إلى «${activePro?.name ?? draft.businessName}» والطلبات المنشورة في مناطق تغطيتك.',
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    fontSize: 12.6,
                                    color: BunyanColors.inkMuted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        )
                      else
                        for (var i = 0; i < incomingRequests.length; i++) ...[
                          BunyanEntranceItem(
                            index: i,
                            child: _IncomingLeadCard(
                              request: incomingRequests[i],
                              onTap: () {
                                Navigator.of(context).push(
                                  BunyanPageRoute<void>(
                                    style: BunyanTransitionStyle.slideDirectional,
                                    builder: (ctx) =>
                                        RequestDetailsThreadScreen(
                                      requestId: incomingRequests[i].id,
                                      requestsRepository: requestsRepository,
                                      session: session,
                                      activeProProfile: activePro,
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                          const SizedBox(height: 10),
                        ],
                      const SizedBox(height: 10),
                    ],

                    // بطاقة حالة الملف المهني والإجراء الوحيد الواضح لكل حالة
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              cardTitle,
                              style: Theme.of(context).textTheme.titleLarge,
                            ),
                            const SizedBox(height: 6),
                            Text(
                              cardSubtitle,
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

                            if (!isUnderReview && !isVerified) ...[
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

                            if (!isVerified) ...[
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
                                icon: Icon(ctaIcon, size: 18),
                                label: Text(ctaLabel),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),

                    if (!isVerified) ...[
                      const SizedBox(height: 18),
                      const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 2),
                        child: Text(
                          'أدوات العمل التي ستُفعّل بعد اعتماد الإدارة',
                          style: TextStyle(
                            fontSize: 14.2,
                            fontWeight: FontWeight.w700,
                            color: BunyanColors.inkPrimary,
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      const BunyanEntranceItem(
                        index: 0,
                        child: _ProToolPreviewTile(
                          icon: Icons.inbox_outlined,
                          title: 'الفرص وطلبات الخدمة',
                          subtitle:
                              'استقبال الطلبات الموجهة إليك والطلبات المنشورة في مناطق تغطيتك وتخصصك.',
                        ),
                      ),
                      const SizedBox(height: 8),
                      const BunyanEntranceItem(
                        index: 1,
                        child: _ProToolPreviewTile(
                          icon: Icons.request_quote_outlined,
                          title: 'إعداد وتقديم عروض الأسعار',
                          subtitle:
                              'تسعير الأعمال (إجمالي أو تفصيلي بالكمية) وتحديد المدة ومراحل التسليم.',
                        ),
                      ),
                      const SizedBox(height: 8),
                      const BunyanEntranceItem(
                        index: 2,
                        child: _ProToolPreviewTile(
                          icon: Icons.draw_outlined,
                          title: 'توقيع العقود وإدارة مراحل التنفيذ',
                          subtitle:
                              'ربط العرض بصيغة عقدك المعتمدة، التوقيع الإلكتروني، وتحديث نسب الإنجاز.',
                        ),
                      ),
                    ],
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

class _IncomingLeadCard extends StatelessWidget {
  const _IncomingLeadCard({
    required this.request,
    required this.onTap,
  });

  final ServiceRequest request;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isDirect = request.visibility == ServiceRequestVisibility.direct;
    final hasProReply = request.status == ServiceRequestStatus.replied;

    return Card(
      child: InkWell(
        key: ValueKey<String>('pro_lead_card_${request.id}'),
        borderRadius: BorderRadius.circular(10),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      request.workType,
                      style: const TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                        color: BunyanColors.inkPrimary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  BunyanStatusBadge(
                    label: isDirect ? 'طلب مباشر' : 'طلب منشور',
                    type: isDirect
                        ? BunyanBadgeType.info
                        : BunyanBadgeType.verified,
                  ),
                ],
              ),
              const SizedBox(height: 5),
              Text(
                'من المالك: ${request.ownerName} • ${request.locationLabel}',
                style: const TextStyle(
                  fontSize: 12.4,
                  color: BunyanColors.inkMuted,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                request.description,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 13,
                  height: 1.4,
                  color: BunyanColors.inkPrimary,
                ),
              ),
              const SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    hasProReply ? 'تم الرد منك' : 'بانتظار ردّك',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: hasProReply
                          ? BunyanColors.verifiedInk
                          : BunyanColors.accent700,
                    ),
                  ),
                  const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'عرض الطلب والرد',
                        style: TextStyle(
                          fontSize: 12.6,
                          fontWeight: FontWeight.w700,
                          color: BunyanColors.primary800,
                        ),
                      ),
                      SizedBox(width: 4),
                      Icon(
                        Icons.arrow_forward_ios_rounded,
                        size: 13,
                        color: BunyanColors.primary800,
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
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
            width: 88,
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 12.2,
                color: BunyanColors.inkMuted,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 12.8,
                color: BunyanColors.inkPrimary,
                fontWeight: FontWeight.w600,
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
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: BunyanColors.primary50,
                borderRadius: BorderRadius.circular(8),
              ),
              alignment: Alignment.center,
              child: Icon(icon, size: 20, color: BunyanColors.primary800),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 13.8,
                      fontWeight: FontWeight.w700,
                      color: BunyanColors.inkPrimary,
                    ),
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
      ),
    );
  }
}
