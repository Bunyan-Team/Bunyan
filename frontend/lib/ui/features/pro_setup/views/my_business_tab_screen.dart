import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../data/repositories/pro_directory_repository.dart';
import '../../../../data/repositories/service_requests_repository.dart';
import '../../../../data/repositories/yemen_locations_repository.dart';
import '../../../../domain/models/directory_pro_profile.dart';
import '../../../../domain/models/price_offer.dart';
import '../../../../domain/models/pro_profile_draft.dart';
import '../../../../domain/models/service_request.dart';
import '../../../core/motion/bunyan_motion.dart';
import '../../../core/theme/bunyan_colors.dart';
import '../../../core/theme/bunyan_spacing.dart';
import '../../../core/theme/bunyan_typography.dart';
import '../../../core/widgets/bunyan_status_badge.dart';
import '../../auth/view_models/auth_session_controller.dart';
import '../../pro_directory/views/public_pro_profile_screen.dart';
import '../../requests/views/request_details_thread_screen.dart';
import 'pro_profile_setup_screen.dart';

enum _BusinessWorkspaceTab {
  leads,
  offers,
  projects,
}

enum _ProLeadFilter {
  all,
  unreplied,
  direct,
  published,
}

/// شاشة تبويب «أعمالي» للمهني (مستوحاة من Houzz Pro M06 & M16):
/// - قبل الاعتماد: رسالة واحدة واضحة وإجراء أساسي يجيب: «ماذا أفعل الآن؟»
///   (incomplete / underReview / needsCompletion).
/// - بعد الاعتماد (`verified`): مركز عمل متكامل يضم شريط مؤشرات، أزرار الملف والمعاينة،
///   وتبويبات العمل السريعة («الفرص الواردة» مع الفلاتر والأولوية + «عروض الأسعار» + «المشاريع الجارية»).
class MyBusinessTabScreen extends StatefulWidget {
  const MyBusinessTabScreen({
    required this.session,
    required this.requestsRepository,
    super.key,
  });

  final AuthSessionController session;
  final ServiceRequestsRepository requestsRepository;

  @override
  State<MyBusinessTabScreen> createState() => _MyBusinessTabScreenState();
}

class _MyBusinessTabScreenState extends State<MyBusinessTabScreen> {
  _BusinessWorkspaceTab _selectedTab = _BusinessWorkspaceTab.leads;
  _ProLeadFilter _leadFilter = _ProLeadFilter.all;
  int _previousTabIndex = 0;

  void _selectWorkspaceTab(_BusinessWorkspaceTab tab) {
    if (_selectedTab == tab) return;
    HapticFeedback.selectionClick();
    setState(() {
      _previousTabIndex = _selectedTab.index;
      _selectedTab = tab;
    });
  }

  void _openSetupScreen(BuildContext context) {
    Navigator.of(context).push(
      BunyanPageRoute<void>(
        style: BunyanTransitionStyle.slideUpModal,
        fullscreenDialog: true,
        builder: (context) => ProProfileSetupScreen(session: widget.session),
      ),
    );
  }

  void _openPublicProfilePreview(
    BuildContext context,
    DirectoryProProfile activePro,
  ) {
    Navigator.of(context).push(
      BunyanPageRoute<void>(
        style: BunyanTransitionStyle.slideDirectional,
        builder: (previewCtx) => PublicProProfileScreen(
          profile: activePro,
          onContactPro: () {
            ScaffoldMessenger.of(previewCtx)
              ..hideCurrentSnackBar()
              ..showSnackBar(
                const SnackBar(
                  behavior: SnackBarBehavior.floating,
                  backgroundColor: BunyanColors.primary900,
                  content: Text(
                    'هذه معاينة لملفك العام كما يراه المالك؛ يستخدم الملاك هذا الزر لمراسلتك.',
                    style: TextStyle(color: Colors.white, fontSize: 12.8),
                  ),
                ),
              );
          },
        ),
      ),
    );
  }

  void _openLeadThread(
    BuildContext context,
    ServiceRequest request,
    DirectoryProProfile? activePro,
  ) {
    Navigator.of(context).push(
      BunyanPageRoute<void>(
        style: BunyanTransitionStyle.slideDirectional,
        builder: (ctx) => RequestDetailsThreadScreen(
          requestId: request.id,
          requestsRepository: widget.requestsRepository,
          session: widget.session,
          activeProProfile: activePro,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([widget.session, widget.requestsRepository]),
      builder: (context, _) {
        final draft = widget.session.proDraft;
        final state = widget.session.proProfileState;
        final isVerified = state == ProProfileState.verified;
        final isUnderReview = state == ProProfileState.underReview;
        final needsCompletion = state == ProProfileState.needsCompletion;
        final locationsRepo = const YemenLocationsRepository();
        final coverageText =
            locationsRepo.formatCoverageSummary(draft.coverages);
        final progressPercent = (draft.completionRatio * 100).round();

        final activePro = widget.session.resolveActiveProProfile(
          const ProDirectoryRepository(),
        );
        final incomingRequests = isVerified
            ? widget.requestsRepository.incomingRequestsForPro(activePro)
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
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'أعمالي',
                                style:
                                    Theme.of(context).textTheme.headlineMedium,
                              ),
                              if (isVerified && activePro != null)
                                Padding(
                                  padding: const EdgeInsets.only(top: 2),
                                  child: Text(
                                    activePro.name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 12.4,
                                      color: BunyanColors.inkMuted,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        BunyanStatusBadge(
                          label: badgeLabel,
                          type: badgeType,
                          icon: badgeIcon,
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),

                    if (isVerified) ...[
                      _buildVerifiedWorkspace(
                        context: context,
                        activePro: activePro,
                        incomingRequests: incomingRequests,
                        fallbackBusinessName: draft.businessName,
                      ),
                    ] else ...[
                      // بطاقة حالة الملف المهني قبل الاعتماد والإجراء الوحيد الواضح لكل حالة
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
                                  widget.session.adminReviewNote != null) ...[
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
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      const Icon(
                                        Icons.admin_panel_settings_outlined,
                                        size: 18,
                                        color: BunyanColors.warningInk,
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Text(
                                          'ملاحظة الإدارة: ${widget.session.adminReviewNote}',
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
                                icon: Icon(ctaIcon, size: 18),
                                label: Text(ctaLabel),
                              ),
                            ],
                          ),
                        ),
                      ),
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

  Widget _buildVerifiedWorkspace({
    required BuildContext context,
    required DirectoryProProfile? activePro,
    required List<ServiceRequest> incomingRequests,
    required String fallbackBusinessName,
  }) {
    final unrepliedCount = incomingRequests
        .where((r) => r.status == ServiceRequestStatus.awaitingProReply)
        .length;
    final directCount = incomingRequests
        .where((r) => r.visibility == ServiceRequestVisibility.direct)
        .length;
    final publishedCount = incomingRequests
        .where((r) => r.visibility == ServiceRequestVisibility.published)
        .length;
    final proOffers = widget.requestsRepository.offersByPro(activePro?.id);

    final filteredLeads = switch (_leadFilter) {
      _ProLeadFilter.all => incomingRequests,
      _ProLeadFilter.unreplied => incomingRequests
          .where((r) => r.status == ServiceRequestStatus.awaitingProReply)
          .toList(),
      _ProLeadFilter.direct => incomingRequests
          .where((r) => r.visibility == ServiceRequestVisibility.direct)
          .toList(),
      _ProLeadFilter.published => incomingRequests
          .where((r) => r.visibility == ServiceRequestVisibility.published)
          .toList(),
    };

    String? priorityLeadId;
    for (final r in incomingRequests) {
      if (r.status == ServiceRequestStatus.awaitingProReply) {
        priorityLeadId = r.id;
        break;
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // 1. أزرار إدارة الملف ومعاينة الملف العام في الدليل
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                key: const ValueKey<String>(
                  'open_pro_setup_from_business_btn',
                ),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(0, 40),
                  backgroundColor: BunyanColors.cardBg,
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(6),
                  ),
                ),
                onPressed: () => _openSetupScreen(context),
                icon: const Icon(Icons.edit_note_rounded, size: 17),
                label: const Text(
                  'ملفي ومعرض أعمالي',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 12.2, fontWeight: FontWeight.w700),
                ),
              ),
            ),
            if (activePro != null) ...[
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(
                  key: const ValueKey<String>(
                    'preview_public_pro_profile_btn',
                  ),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 40),
                    backgroundColor: BunyanColors.cardBg,
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(6),
                    ),
                  ),
                  onPressed: () =>
                      _openPublicProfilePreview(context, activePro),
                  icon: const Icon(Icons.visibility_outlined, size: 17),
                  label: const Text(
                    'معاينة ملفي العام',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12.2,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 12),

        // 2. شريط مؤشرات الأداء السريعة (3 بطاقات متساوية العرض على 360dp)
        Row(
          children: [
            Expanded(
              child: _ProKpiTile(
                label: 'فرص بانتظار ردّك',
                value: '$unrepliedCount',
                highlight: unrepliedCount > 0,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _ProKpiTile(
                label: 'عروض الأسعار',
                value: '${proOffers.length}',
              ),
            ),
            const SizedBox(width: 8),
            const Expanded(
              child: _ProKpiTile(
                label: 'مشاريع جارية',
                value: '0',
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),

        // 3. شريط تبويب مساحة العمل (الفرص الواردة | عروض الأسعار | المشاريع الجارية)
        Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: const Color(0xFFEDE9E1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Row(
            children: [
              _WorkspaceTabChip(
                tabKey: const ValueKey<String>('pro_tab_leads'),
                label: 'الفرص الواردة (${incomingRequests.length})',
                selected: _selectedTab == _BusinessWorkspaceTab.leads,
                onTap: () => _selectWorkspaceTab(_BusinessWorkspaceTab.leads),
              ),
              _WorkspaceTabChip(
                tabKey: const ValueKey<String>('pro_tab_offers'),
                label: proOffers.isNotEmpty
                    ? 'عروض الأسعار (${proOffers.length})'
                    : 'عروض الأسعار',
                selected: _selectedTab == _BusinessWorkspaceTab.offers,
                onTap: () => _selectWorkspaceTab(_BusinessWorkspaceTab.offers),
              ),
              _WorkspaceTabChip(
                tabKey: const ValueKey<String>('pro_tab_projects'),
                label: 'المشاريع الجارية',
                selected: _selectedTab == _BusinessWorkspaceTab.projects,
                onTap: () =>
                    _selectWorkspaceTab(_BusinessWorkspaceTab.projects),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // 4. محتوى التبويب المختار بانتقال أفقي ناعم عبر SharedAxisTransition
        PageTransitionSwitcher(
          duration: BunyanMotion.medium,
          reverse: _selectedTab.index < _previousTabIndex,
          transitionBuilder: (child, primaryAnimation, secondaryAnimation) {
            return SharedAxisTransition(
              animation: primaryAnimation,
              secondaryAnimation: secondaryAnimation,
              transitionType: SharedAxisTransitionType.horizontal,
              fillColor: BunyanColors.scaffoldBg,
              child: child,
            );
          },
          child: KeyedSubtree(
            key: ValueKey<_BusinessWorkspaceTab>(_selectedTab),
            child: switch (_selectedTab) {
              _BusinessWorkspaceTab.leads => _buildLeadsSection(
                  context: context,
                  activePro: activePro,
                  allLeads: incomingRequests,
                  filteredLeads: filteredLeads,
                  priorityLeadId: priorityLeadId,
                  unrepliedCount: unrepliedCount,
                  directCount: directCount,
                  publishedCount: publishedCount,
                  fallbackBusinessName: fallbackBusinessName,
                ),
              _BusinessWorkspaceTab.offers => proOffers.isEmpty
                  ? _WorkspaceEmptyStateCard(
                      icon: Icons.request_quote_outlined,
                      title: 'لا توجد عروض أسعار مرسلة بعد',
                      subtitle:
                          'افتح أي فرصة واردة من تبويب «الفرص الواردة» واضغط «قدّم عرض سعر» لإرسال عرضك المفصل للمالك.',
                      ctaLabel: 'الانتقال إلى الفرص الواردة',
                      onCtaTap: () =>
                          _selectWorkspaceTab(_BusinessWorkspaceTab.leads),
                    )
                  : _buildOffersSection(
                      context: context,
                      proOffers: proOffers,
                      activePro: activePro,
                    ),
              _BusinessWorkspaceTab.projects => _WorkspaceEmptyStateCard(
                  icon: Icons.engineering_outlined,
                  title: 'لا توجد مشاريع جارية حالياً',
                  subtitle:
                      'بمجرد قبول المالك لعرض سعرك وتوقيع العقد من الطرفين، يتحول العمل تلقائياً إلى مشروع نشط بمراحل تسليم وتقارير مصوّرة.',
                  ctaLabel: 'استعراض الفرص الواردة',
                  onCtaTap: () =>
                      _selectWorkspaceTab(_BusinessWorkspaceTab.leads),
                ),
            },
          ),
        ),
      ],
    );
  }

  Widget _buildLeadsSection({
    required BuildContext context,
    required DirectoryProProfile? activePro,
    required List<ServiceRequest> allLeads,
    required List<ServiceRequest> filteredLeads,
    required String? priorityLeadId,
    required int unrepliedCount,
    required int directCount,
    required int publishedCount,
    required String fallbackBusinessName,
  }) {
    if (allLeads.isEmpty) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            children: [
              const Icon(
                Icons.inbox_outlined,
                size: 34,
                color: BunyanColors.inkMuted,
              ),
              const SizedBox(height: 8),
              const Text(
                'لا توجد فرص واردة حالياً',
                style: TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w700,
                  color: BunyanColors.inkPrimary,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'ستظهر هنا الطلبات الموجهة إلى «${activePro?.name ?? fallbackBusinessName}» والطلبات المتاحة في مناطق تغطيتك.',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 12.6,
                  height: 1.45,
                  color: BunyanColors.inkMuted,
                ),
              ),
              if (activePro != null) ...[
                const SizedBox(height: 14),
                OutlinedButton.icon(
                  key: const ValueKey<String>('seed_demo_pro_leads_btn'),
                  onPressed: () {
                    widget.requestsRepository.seedDemoLeadsForPro(activePro);
                  },
                  icon: const Icon(Icons.auto_awesome_outlined, size: 17),
                  label: const Text('إدراج فرص تجريبية للمعاينة'),
                ),
              ],
            ],
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'الطلبات الواردة (${allLeads.length})',
                style: const TextStyle(
                  fontSize: 13.8,
                  fontWeight: FontWeight.w700,
                  color: BunyanColors.inkPrimary,
                  fontFeatures: BunyanTypography.tabularNums,
                ),
              ),
              Text(
                unrepliedCount > 0
                    ? '$unrepliedCount بانتظار ردّك'
                    : 'تم الرد على الكل',
                style: TextStyle(
                  fontSize: 11.8,
                  fontWeight: FontWeight.w700,
                  color: unrepliedCount > 0
                      ? BunyanColors.accent700
                      : BunyanColors.verifiedInk,
                  fontFeatures: BunyanTypography.tabularNums,
                ),
              ),
            ],
          ),
        ),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              _LeadFilterPill(
                pillKey: const ValueKey<String>('pro_leads_filter_all'),
                label: 'الكل (${allLeads.length})',
                selected: _leadFilter == _ProLeadFilter.all,
                onTap: () => setState(() => _leadFilter = _ProLeadFilter.all),
              ),
              const SizedBox(width: 6),
              _LeadFilterPill(
                pillKey: const ValueKey<String>('pro_leads_filter_unreplied'),
                label: 'بانتظار ردّك ($unrepliedCount)',
                selected: _leadFilter == _ProLeadFilter.unreplied,
                onTap: () =>
                    setState(() => _leadFilter = _ProLeadFilter.unreplied),
              ),
              const SizedBox(width: 6),
              _LeadFilterPill(
                pillKey: const ValueKey<String>('pro_leads_filter_direct'),
                label: 'موجّه إليك ($directCount)',
                selected: _leadFilter == _ProLeadFilter.direct,
                onTap: () =>
                    setState(() => _leadFilter = _ProLeadFilter.direct),
              ),
              const SizedBox(width: 6),
              _LeadFilterPill(
                pillKey: const ValueKey<String>('pro_leads_filter_published'),
                label: 'طلب متاح ($publishedCount)',
                selected: _leadFilter == _ProLeadFilter.published,
                onTap: () =>
                    setState(() => _leadFilter = _ProLeadFilter.published),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        if (filteredLeads.isEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  const Text(
                    'لا توجد فرص مطابقة لهذا الفلتر',
                    style: TextStyle(
                      fontSize: 13.8,
                      fontWeight: FontWeight.w700,
                      color: BunyanColors.inkPrimary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextButton(
                    onPressed: () =>
                        setState(() => _leadFilter = _ProLeadFilter.all),
                    child: const Text('عرض كل الفرص'),
                  ),
                ],
              ),
            ),
          )
        else
          for (var i = 0; i < filteredLeads.length; i++) ...[
            BunyanEntranceItem(
              index: i,
              child: _IncomingLeadCard(
                request: filteredLeads[i],
                isTopPriority: filteredLeads[i].id == priorityLeadId,
                onTap: () =>
                    _openLeadThread(context, filteredLeads[i], activePro),
              ),
            ),
            const SizedBox(height: 10),
          ],
      ],
    );
  }

  Widget _buildOffersSection({
    required BuildContext context,
    required List<PriceOffer> proOffers,
    required DirectoryProProfile? activePro,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < proOffers.length; i++) ...[
          BunyanEntranceItem(
            index: i,
            child: _ProOfferListCard(
              offer: proOffers[i],
              request: widget.requestsRepository.findById(
                proOffers[i].requestId,
              ),
              onTap: () {
                final req =
                    widget.requestsRepository.findById(proOffers[i].requestId);
                if (req != null) {
                  _openLeadThread(context, req, activePro);
                }
              },
            ),
          ),
          const SizedBox(height: 10),
        ],
      ],
    );
  }
}

class _ProKpiTile extends StatelessWidget {
  const _ProKpiTile({
    required this.label,
    required this.value,
    this.highlight = false,
  });

  final String label;
  final String value;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
      decoration: BoxDecoration(
        color: highlight ? BunyanColors.accent100 : BunyanColors.cardBg,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: highlight
              ? BunyanColors.accent500.withValues(alpha: 0.45)
              : BunyanColors.border,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color:
                  highlight ? BunyanColors.accent700 : BunyanColors.primary800,
              fontFeatures: BunyanTypography.tabularNums,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 11.2,
              fontWeight: FontWeight.w600,
              color:
                  highlight ? BunyanColors.accent700 : BunyanColors.inkMuted,
            ),
          ),
        ],
      ),
    );
  }
}

class _WorkspaceTabChip extends StatelessWidget {
  const _WorkspaceTabChip({
    required this.tabKey,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final Key tabKey;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          key: tabKey,
          borderRadius: BorderRadius.circular(6),
          onTap: onTap,
          child: AnimatedContainer(
            duration: BunyanMotion.fast,
            curve: BunyanMotion.curve,
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
            decoration: BoxDecoration(
              color: selected ? BunyanColors.cardBg : Colors.transparent,
              borderRadius: BorderRadius.circular(6),
              boxShadow: selected
                  ? const [
                      BoxShadow(
                        color: Color(0x14000000),
                        blurRadius: 4,
                        offset: Offset(0, 1),
                      ),
                    ]
                  : null,
            ),
            alignment: Alignment.center,
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11.8,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                color: selected
                    ? BunyanColors.primary900
                    : BunyanColors.inkMuted,
                fontFeatures: BunyanTypography.tabularNums,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _LeadFilterPill extends StatelessWidget {
  const _LeadFilterPill({
    required this.pillKey,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final Key pillKey;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? BunyanColors.primary800 : BunyanColors.cardBg,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(99),
        side: BorderSide(
          color: selected ? BunyanColors.primary800 : BunyanColors.border,
        ),
      ),
      child: InkWell(
        key: pillKey,
        borderRadius: BorderRadius.circular(99),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: selected ? Colors.white : BunyanColors.inkPrimary,
              fontFeatures: BunyanTypography.tabularNums,
            ),
          ),
        ),
      ),
    );
  }
}

class _WorkspaceEmptyStateCard extends StatelessWidget {
  const _WorkspaceEmptyStateCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.ctaLabel,
    required this.onCtaTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final String ctaLabel;
  final VoidCallback onCtaTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: BunyanColors.primary50,
                borderRadius: BorderRadius.circular(12),
              ),
              alignment: Alignment.center,
              child: Icon(icon, size: 24, color: BunyanColors.primary800),
            ),
            const SizedBox(height: 12),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 14.8,
                fontWeight: FontWeight.w700,
                color: BunyanColors.inkPrimary,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 12.6,
                height: 1.5,
                color: BunyanColors.inkMuted,
              ),
            ),
            const SizedBox(height: 14),
            OutlinedButton(
              onPressed: onCtaTap,
              child: Text(ctaLabel),
            ),
          ],
        ),
      ),
    );
  }
}

class _IncomingLeadCard extends StatelessWidget {
  const _IncomingLeadCard({
    required this.request,
    required this.onTap,
    this.isTopPriority = false,
  });

  final ServiceRequest request;
  final VoidCallback onTap;
  final bool isTopPriority;

  @override
  Widget build(BuildContext context) {
    final isDirect = request.visibility == ServiceRequestVisibility.direct;
    final hasProReply = request.status != ServiceRequestStatus.awaitingProReply;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        key: ValueKey<String>('pro_lead_card_${request.id}'),
        onTap: onTap,
        child: Container(
          decoration: isTopPriority
              ? const BoxDecoration(
                  border: BorderDirectional(
                    start: BorderSide(
                      color: BunyanColors.accent500,
                      width: 4,
                    ),
                  ),
                )
              : null,
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (isTopPriority) ...[
                const Row(
                  children: [
                    Icon(
                      Icons.priority_high_rounded,
                      size: 14,
                      color: BunyanColors.accent700,
                    ),
                    SizedBox(width: 4),
                    Text(
                      'أولوية: بانتظار ردّك',
                      style: TextStyle(
                        fontSize: 11.4,
                        fontWeight: FontWeight.w700,
                        color: BunyanColors.accent700,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
              ],
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(
                      request.workType,
                      style: const TextStyle(
                        fontSize: 14.4,
                        fontWeight: FontWeight.w700,
                        color: BunyanColors.inkPrimary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  BunyanStatusBadge(
                    label: isDirect ? 'موجّه إليك' : 'طلب متاح',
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
                  fontSize: 12.3,
                  color: BunyanColors.inkMuted,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                request.description,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 12.8,
                  height: 1.4,
                  color: BunyanColors.inkPrimary,
                ),
              ),
              if (request.quickSpecs.isNotEmpty ||
                  request.attachmentName != null ||
                  request.scopeVersion > 1) ...[
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: [
                    if (request.scopeVersion > 1)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: BunyanColors.warningBg,
                          borderRadius: BorderRadius.circular(4),
                          border: Border.all(color: BunyanColors.warningBorder),
                        ),
                        child: Text(
                          'النطاق #${request.scopeVersion}',
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: BunyanColors.warningInk,
                            fontFeatures: BunyanTypography.tabularNums,
                          ),
                        ),
                      ),
                    for (final spec in request.quickSpecs.take(3))
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: BunyanColors.scaffoldBg,
                          borderRadius: BorderRadius.circular(4),
                          border: Border.all(color: BunyanColors.border),
                        ),
                        child: Text(
                          spec,
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: BunyanColors.inkPrimary,
                          ),
                        ),
                      ),
                    if (request.attachmentName != null)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: BunyanColors.infoBg,
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          '📎 ${request.attachmentName}',
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: BunyanColors.infoInk,
                          ),
                        ),
                      ),
                  ],
                ),
              ],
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
                        'عرض الفرصة والرد',
                        style: TextStyle(
                          fontSize: 12.4,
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

class _ProOfferListCard extends StatelessWidget {
  const _ProOfferListCard({
    required this.offer,
    required this.request,
    required this.onTap,
  });

  final PriceOffer offer;
  final ServiceRequest? request;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final currentScope = request?.scopeVersion ?? offer.scopeVersionAtSubmit;
    final isOutdated = offer.isOutdatedForScope(currentScope);
    final isAccepted = offer.status == PriceOfferStatus.accepted;
    final isDeclined = offer.status == PriceOfferStatus.declined;

    final (statusLabel, badgeType) = isAccepted
        ? ('مقبول — جاهز للعقد', BunyanBadgeType.verified)
        : isDeclined
            ? ('مغلق', BunyanBadgeType.info)
            : isOutdated
                ? ('يحتاج تأكيد النطاق #$currentScope', BunyanBadgeType.warning)
                : ('مُرسل • النطاق #$currentScope', BunyanBadgeType.info);

    return Card(
      child: InkWell(
        key: ValueKey<String>('pro_offer_card_${offer.id}'),
        borderRadius: BorderRadius.circular(10),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    offer.code,
                    style: const TextStyle(
                      fontSize: 12.2,
                      fontWeight: FontWeight.w700,
                      color: BunyanColors.primary800,
                      fontFeatures: BunyanTypography.tabularNums,
                    ),
                  ),
                  BunyanStatusBadge(label: statusLabel, type: badgeType),
                ],
              ),
              const SizedBox(height: 6),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      offer.workType,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 14.2,
                        fontWeight: FontWeight.w700,
                        color: BunyanColors.inkPrimary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    offer.formattedTotal,
                    style: const TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w800,
                      color: BunyanColors.primary800,
                      fontFeatures: BunyanTypography.tabularNums,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                'المالك: ${offer.ownerName} • ${offer.durationDays} يوم • ${offer.milestones.length} مراحل',
                style: const TextStyle(
                  fontSize: 12,
                  color: BunyanColors.inkMuted,
                  fontFeatures: BunyanTypography.tabularNums,
                ),
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Text(
                    isOutdated
                        ? 'تحديث وتأكيد العرض'
                        : 'فتح المحادثة والعرض',
                    style: const TextStyle(
                      fontSize: 12.2,
                      fontWeight: FontWeight.w700,
                      color: BunyanColors.primary800,
                    ),
                  ),
                  const SizedBox(width: 4),
                  const Icon(
                    Icons.arrow_forward_ios_rounded,
                    size: 13,
                    color: BunyanColors.primary800,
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
