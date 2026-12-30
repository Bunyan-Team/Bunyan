import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../data/repositories/pro_directory_repository.dart';
import '../../../../data/repositories/service_requests_repository.dart';
import '../../../../data/repositories/yemen_locations_repository.dart';
import '../../../../domain/models/directory_pro_profile.dart';
import '../../../../domain/models/price_offer.dart';
import '../../../../domain/models/pro_profile_draft.dart';
import '../../../../domain/models/project_contract.dart';
import '../../../../domain/models/service_request.dart';
import '../../../core/motion/bunyan_motion.dart';
import '../../../core/theme/bunyan_colors.dart';
import '../../../core/theme/bunyan_typography.dart';
import '../../../core/widgets/houzz_pro_widgets.dart';
import '../../auth/view_models/auth_session_controller.dart';
import '../../pro_directory/views/public_pro_profile_screen.dart';
import '../../requests/views/active_project_workspace_screen.dart';
import '../../requests/views/estimate_composer_screen.dart';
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
  archived,
}

/// شاشة تبويب «أعمالي» للمهني على طراز Houzz Pro (`M06` و`G02` و`M16`):
/// - قبل الاعتماد: بطاقة واحدة نظيفة مع إمكانية الاعتماد الفوري للتجربة عند حالة المراجعة.
/// - بعد الاعتماد: رأس هادئ + بطاقة «إجراءات سريعة» بـ 4 أيقونات squircle + بطاقة الفرص/العروض/المشاريع
///   بخطوط لونية جانبية (`4px`) وصور عملاء دائرية وكبسولات نقطة (`•`) دون ضوضاء بصرية.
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
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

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
    final enriched =
        widget.requestsRepository.enrichProProfileWithContractStats(activePro);
    Navigator.of(context).push(
      BunyanPageRoute<void>(
        style: BunyanTransitionStyle.slideDirectional,
        builder: (previewCtx) => PublicProProfileScreen(
          profile: enriched,
          onContactPro: () {
            ScaffoldMessenger.of(previewCtx)
              ..hideCurrentSnackBar()
              ..showSnackBar(
                const SnackBar(
                  behavior: SnackBarBehavior.floating,
                  backgroundColor: BunyanColors.proCharcoal,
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

  Future<void> _openQuickEstimateAction(
    BuildContext context,
    DirectoryProProfile? activePro,
    List<ServiceRequest> incomingRequests,
  ) async {
    if (activePro == null) return;
    if (incomingRequests.isEmpty) {
      widget.requestsRepository.seedDemoLeadsForPro(activePro);
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            behavior: SnackBarBehavior.floating,
            backgroundColor: BunyanColors.proCharcoal,
            content: Text(
              'تم إدراج فرص تجريبية — اختر أي فرصة لإعداد عرض سعر لها.',
              style: TextStyle(color: Colors.white, fontSize: 12.6),
            ),
          ),
        );
      _selectWorkspaceTab(_BusinessWorkspaceTab.leads);
      return;
    }

    ServiceRequest? chosen = incomingRequests.first;
    if (incomingRequests.length > 1) {
      chosen = await showModalBottomSheet<ServiceRequest>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        backgroundColor: Colors.white,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
        ),
        builder: (sheetCtx) => _QuickEstimateLeadPickerSheet(
          leads: incomingRequests,
        ),
      );
    }

    if (chosen == null || !context.mounted) return;
    final existingOffer = chosen.findOfferForPro(activePro.id);
    final savedOffer = await Navigator.of(context).push<PriceOffer>(
      BunyanPageRoute<PriceOffer>(
        style: BunyanTransitionStyle.slideUpModal,
        fullscreenDialog: true,
        builder: (ctx) => EstimateComposerScreen(
          request: chosen!,
          proProfile: activePro,
          requestsRepository: widget.requestsRepository,
          proContractTemplateName: widget.session.proDraft.contractTemplateName,
          proEmail: widget.session.userEmail ?? '',
          existingOffer: existingOffer,
        ),
      ),
    );
    if (savedOffer != null && context.mounted) {
      final isDraft = savedOffer.status == PriceOfferStatus.draft;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            behavior: SnackBarBehavior.floating,
            backgroundColor: BunyanColors.proCharcoal,
            content: Text(
              isDraft
                  ? 'تم حفظ مسودة العرض (${savedOffer.code}) الخاصة بك.'
                  : 'تم إرسال عرض السعر (${savedOffer.code}) بقيمة ${savedOffer.formattedTotal}.',
              style: const TextStyle(color: Colors.white, fontSize: 12.8),
            ),
          ),
        );
    }
  }

  Future<void> _openCreateNewSheet(
    BuildContext context,
    DirectoryProProfile? activePro,
    List<ServiceRequest> incomingRequests,
  ) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (sheetCtx) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(18, 14, 18, 22),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'إنشاء جديد',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: BunyanColors.proCharcoal,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(sheetCtx).pop(),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                ListTile(
                  key: const ValueKey<String>('create_sheet_estimate_btn'),
                  contentPadding: EdgeInsets.zero,
                  leading: const CircleAvatar(
                    backgroundColor: BunyanColors.proSquircleBg,
                    child: Icon(
                      Icons.calculate_outlined,
                      color: BunyanColors.proTerracotta,
                    ),
                  ),
                  title: const Text(
                    'إعداد عرض سعر لفرصة',
                    style: TextStyle(fontSize: 13.8, fontWeight: FontWeight.w700),
                  ),
                  subtitle: const Text(
                    'تسعير بنود أو مقطوعية أو استيراد قالب تسعير جاهز',
                    style: TextStyle(fontSize: 11.8, color: BunyanColors.inkMuted),
                  ),
                  onTap: () {
                    Navigator.of(sheetCtx).pop();
                    _openQuickEstimateAction(context, activePro, incomingRequests);
                  },
                ),
                ListTile(
                  key: const ValueKey<String>('create_sheet_portfolio_btn'),
                  contentPadding: EdgeInsets.zero,
                  leading: const CircleAvatar(
                    backgroundColor: BunyanColors.proSquircleBg,
                    child: Icon(
                      Icons.photo_library_outlined,
                      color: BunyanColors.proBlue,
                    ),
                  ),
                  title: const Text(
                    'إضافة أعمال لمعرضك المهني',
                    style: TextStyle(fontSize: 13.8, fontWeight: FontWeight.w700),
                  ),
                  subtitle: const Text(
                    'تحديث ألبومات الأعمال ومناطق التغطية وصيغة العقد',
                    style: TextStyle(fontSize: 11.8, color: BunyanColors.inkMuted),
                  ),
                  onTap: () {
                    Navigator.of(sheetCtx).pop();
                    _openSetupScreen(context);
                  },
                ),
                if (activePro != null)
                  ListTile(
                    key: const ValueKey<String>('create_sheet_preview_btn'),
                    contentPadding: EdgeInsets.zero,
                    leading: const CircleAvatar(
                      backgroundColor: BunyanColors.proSquircleBg,
                      child: Icon(
                        Icons.storefront_outlined,
                        color: BunyanColors.proEmerald,
                      ),
                    ),
                    title: const Text(
                      'معاينة ملفك العام في الدليل',
                      style: TextStyle(fontSize: 13.8, fontWeight: FontWeight.w700),
                    ),
                    subtitle: const Text(
                      'عرض الصفحة كما تظهر لأصحاب المشاريع في بُنيان',
                      style: TextStyle(
                        fontSize: 11.8,
                        color: BunyanColors.inkMuted,
                      ),
                    ),
                    onTap: () {
                      Navigator.of(sheetCtx).pop();
                      _openPublicProfilePreview(context, activePro);
                    },
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _activateDemoApproval(BuildContext context) {
    HapticFeedback.mediumImpact();
    widget.session.approveProForDemo();
    final pro = widget.session.resolveActiveProProfile(
      const ProDirectoryRepository(),
    );
    if (pro != null &&
        widget.requestsRepository.incomingRequestsForPro(pro).isEmpty) {
      widget.requestsRepository.seedDemoLeadsForPro(pro);
    }
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(
          backgroundColor: BunyanColors.proCharcoal,
          content: Text(
            'تم اعتماد حسابك المهني في وضع التجربة وتفعيل الفرص وعروض الأسعار.',
            style: TextStyle(color: Colors.white, fontSize: 12.6),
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
        const locationsRepo = YemenLocationsRepository();
        final coverageText =
            locationsRepo.formatCoverageSummary(draft.coverages);
        final progressPercent = (draft.completionRatio * 100).round();

        final activePro = widget.session.resolveActiveProProfile(
          const ProDirectoryRepository(),
        );
        final incomingRequests = isVerified
            ? widget.requestsRepository.incomingRequestsForPro(activePro)
            : const <ServiceRequest>[];

        final (badgeLabel, dotColor) = switch (state) {
          ProProfileState.underReview => (
              'قيد مراجعة الإدارة',
              BunyanColors.proAmber,
            ),
          ProProfileState.needsCompletion => (
              'يحتاج استكمالاً',
              BunyanColors.dangerInk,
            ),
          ProProfileState.verified => (
              'معتمد',
              BunyanColors.proEmerald,
            ),
          _ => (
              'أكمل ملفك',
              BunyanColors.proBlue,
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
          color: BunyanColors.proCanvas,
          child: Column(
            children: [
              // رأس علوي نظيف على طراز Houzz Pro (`M06`)
              Container(
                color: Colors.white,
                child: SafeArea(
                  bottom: false,
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 680),
                      child: Container(
                        padding: const EdgeInsets.fromLTRB(16, 9, 16, 9),
                        decoration: const BoxDecoration(
                          border: Border(
                            bottom: BorderSide(color: BunyanColors.proBorder),
                          ),
                        ),
                        child: Row(
                          children: [
                            if (isVerified && activePro != null) ...[
                              HouzzClientAvatar(
                                name: activePro.name,
                                size: 36,
                              ),
                              const SizedBox(width: 10),
                            ],
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Wrap(
                                    spacing: 6,
                                    runSpacing: 4,
                                    crossAxisAlignment:
                                        WrapCrossAlignment.center,
                                    children: [
                                      const Text(
                                        'أعمالي',
                                        style: TextStyle(
                                          fontSize: 19,
                                          fontWeight: FontWeight.w800,
                                          color: BunyanColors.proCharcoal,
                                          letterSpacing: -0.3,
                                        ),
                                      ),
                                      HouzzDotPill(
                                        label: badgeLabel,
                                        dotColor: dotColor,
                                      ),
                                    ],
                                  ),
                                  if (isVerified && activePro != null)
                                    Padding(
                                      padding: const EdgeInsets.only(top: 2),
                                      child: Text(
                                        activePro.name,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontSize: 12,
                                          color: BunyanColors.inkMuted,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            if (isVerified) ...[
                              FilledButton.icon(
                                key: const ValueKey<String>(
                                  'pro_create_new_sheet_btn',
                                ),
                                style: FilledButton.styleFrom(
                                  backgroundColor: BunyanColors.proCharcoal,
                                  foregroundColor: Colors.white,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 6,
                                  ),
                                  minimumSize: const Size(0, 34),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                ),
                                onPressed: () => _openCreateNewSheet(
                                  context,
                                  activePro,
                                  incomingRequests,
                                ),
                                icon: const Icon(Icons.add_rounded, size: 16),
                                label: const Text(
                                  'إنشاء',
                                  style: TextStyle(
                                    fontSize: 11.8,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 6),
                              if (activePro != null)
                                _HeaderCircleAction(
                                  buttonKey: const ValueKey<String>(
                                    'preview_public_pro_profile_btn',
                                  ),
                                  icon: Icons.storefront_outlined,
                                  tooltip: 'معاينة ملفي العام',
                                  onPressed: () => _openPublicProfilePreview(
                                    context,
                                    activePro,
                                  ),
                                ),
                              const SizedBox(width: 6),
                              _HeaderCircleAction(
                                buttonKey: const ValueKey<String>(
                                  'open_pro_setup_from_business_btn',
                                ),
                                icon: Icons.tune_rounded,
                                tooltip: 'إعدادات الملف ومعرض الأعمال',
                                onPressed: () => _openSetupScreen(context),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              Expanded(
                child: Align(
                  alignment: Alignment.topCenter,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 680),
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(16, 10, 16, 28),
                      children: [
                        if (isVerified) ...[
                          _buildVerifiedWorkspace(
                            context: context,
                            activePro: activePro,
                            incomingRequests: incomingRequests,
                            fallbackBusinessName: draft.businessName,
                          ),
                        ] else ...[
                          HouzzSectionCard(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Text(
                                  cardTitle,
                                  style: const TextStyle(
                                    fontSize: 16.5,
                                    fontWeight: FontWeight.w800,
                                    color: BunyanColors.proCharcoal,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  cardSubtitle,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    height: 1.5,
                                    color: BunyanColors.inkMuted,
                                  ),
                                ),
                                if (needsCompletion &&
                                    widget.session.adminReviewNote != null) ...[
                                  const SizedBox(height: 12),
                                  HouzzStripeTile(
                                    stripeColor: BunyanColors.proAmber,
                                    backgroundColor: const Color(0xFFFEF8EC),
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
                                          color: BunyanColors.proCharcoal,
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
                                      backgroundColor:
                                          BunyanColors.proSquircleBg,
                                      valueColor:
                                          const AlwaysStoppedAnimation<Color>(
                                        BunyanColors.proEmerald,
                                      ),
                                    ),
                                  ),
                                ],
                                if (draft.businessName.isNotEmpty ||
                                    draft.categoryTitle != null ||
                                    coverageText.isNotEmpty) ...[
                                  const SizedBox(height: 14),
                                  const Divider(color: BunyanColors.proBorder),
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
                                    backgroundColor: BunyanColors.proCharcoal,
                                    foregroundColor: Colors.white,
                                    minimumSize: const Size(double.infinity, 46),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                  ),
                                  onPressed: () => _openSetupScreen(context),
                                  icon: Icon(ctaIcon, size: 18),
                                  label: Text(
                                    ctaLabel,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                                if (isUnderReview) ...[
                                  const SizedBox(height: 10),
                                  OutlinedButton.icon(
                                    key: const ValueKey<String>(
                                      'demo_approve_pro_btn',
                                    ),
                                    style: OutlinedButton.styleFrom(
                                      minimumSize:
                                          const Size(double.infinity, 44),
                                      foregroundColor: BunyanColors.proEmerald,
                                      side: const BorderSide(
                                        color: BunyanColors.proEmerald,
                                      ),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                    ),
                                    onPressed: () =>
                                        _activateDemoApproval(context),
                                    icon: const Icon(
                                      Icons.verified_user_outlined,
                                      size: 18,
                                    ),
                                    label: const Text(
                                      'تفعيل الاعتماد الفوري (وضع التجربة)',
                                      style: TextStyle(
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  const Text(
                                    'لأغراض التجربة قبل ربط لوحة الإدارة: يعتمد ملفك فوراً ويفتح مركز أعمالك والفرص التجريبية.',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontSize: 11.4,
                                      height: 1.4,
                                      color: BunyanColors.inkMuted,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                          const SizedBox(height: 14),
                          HouzzSectionCard(
                            title: 'أدوات العمل بعد الاعتماد',
                            child: Column(
                              children: const [
                                BunyanEntranceItem(
                                  index: 0,
                                  child: HouzzStripeTile(
                                    stripeColor: BunyanColors.proTerracotta,
                                    child: _PreApprovalToolRow(
                                      icon: Icons.inbox_outlined,
                                      title: 'الفرص وطلبات الخدمة',
                                      subtitle:
                                          'استقبال الطلبات الموجهة إليك والطلبات المتاحة في مناطق تغطيتك.',
                                    ),
                                  ),
                                ),
                                SizedBox(height: 8),
                                BunyanEntranceItem(
                                  index: 1,
                                  child: HouzzStripeTile(
                                    stripeColor: BunyanColors.proBlue,
                                    child: _PreApprovalToolRow(
                                      icon: Icons.request_quote_outlined,
                                      title: 'إعداد وتقديم عروض الأسعار',
                                      subtitle:
                                          'تسعير الأعمال بالبند أو المقطوعية وتحديد المدة ومراحل التسليم.',
                                    ),
                                  ),
                                ),
                                SizedBox(height: 8),
                                BunyanEntranceItem(
                                  index: 2,
                                  child: HouzzStripeTile(
                                    stripeColor: BunyanColors.proEmerald,
                                    child: _PreApprovalToolRow(
                                      icon: Icons.apartment_rounded,
                                      title: 'توقيع العقود وإدارة المشاريع',
                                      subtitle:
                                          'متابعة نسب الإنجاز وحفظ تقارير وصور المراحل فور اعتماد العرض.',
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ],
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
    final activeProId = activePro?.id ?? '';
    final activeLeads = activeProId.isEmpty
        ? incomingRequests
        : incomingRequests
            .where((r) => r.stageForPro(activeProId) != ProLeadStage.archived)
            .toList();
    final archivedLeads = activeProId.isEmpty
        ? const <ServiceRequest>[]
        : incomingRequests
            .where((r) => r.stageForPro(activeProId) == ProLeadStage.archived)
            .toList();

    final unrepliedCount = activeLeads
        .where((r) => r.status == ServiceRequestStatus.awaitingProReply)
        .length;
    final directCount = activeLeads
        .where((r) => r.visibility == ServiceRequestVisibility.direct)
        .length;
    final publishedCount = activeLeads
        .where((r) => r.visibility == ServiceRequestVisibility.published)
        .length;

    final query = _searchQuery.trim().toLowerCase();
    bool matchesSearch(ServiceRequest r) {
      if (query.isEmpty) return true;
      return r.workType.toLowerCase().contains(query) ||
          r.projectTitle.toLowerCase().contains(query) ||
          r.ownerName.toLowerCase().contains(query) ||
          r.locationLabel.toLowerCase().contains(query);
    }

    final proOffers = widget.requestsRepository
        .offersByPro(activePro?.id)
        .where(
          (o) =>
              query.isEmpty ||
              o.workType.toLowerCase().contains(query) ||
              o.ownerName.toLowerCase().contains(query) ||
              o.code.toLowerCase().contains(query),
        )
        .toList();
    final acceptedProjects = activeLeads
        .where(
          (r) =>
              r.status == ServiceRequestStatus.offerAccepted &&
              matchesSearch(r),
        )
        .toList();

    final baseFilteredLeads = switch (_leadFilter) {
      _ProLeadFilter.all => activeLeads,
      _ProLeadFilter.unreplied => activeLeads
          .where((r) => r.status == ServiceRequestStatus.awaitingProReply)
          .toList(),
      _ProLeadFilter.direct => activeLeads
          .where((r) => r.visibility == ServiceRequestVisibility.direct)
          .toList(),
      _ProLeadFilter.published => activeLeads
          .where((r) => r.visibility == ServiceRequestVisibility.published)
          .toList(),
      _ProLeadFilter.archived => archivedLeads,
    };
    final filteredLeads = baseFilteredLeads.where(matchesSearch).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // 0. شريط البحث الموحّد في مساحة عمل المهني (`M06 Search`)
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: BunyanColors.proBorder),
          ),
          child: TextField(
            key: const ValueKey<String>('pro_workspace_search_input'),
            controller: _searchController,
            onChanged: (val) => setState(() => _searchQuery = val),
            decoration: InputDecoration(
              isDense: true,
              hintText: 'ابحث باسم العميل، نوع العمل، أو الموقع...',
              hintStyle: const TextStyle(
                fontSize: 12.4,
                color: BunyanColors.inkHint,
              ),
              prefixIconConstraints: const BoxConstraints(
                minWidth: 36,
                minHeight: 36,
              ),
              prefixIcon: const Icon(
                Icons.search_rounded,
                size: 19,
                color: BunyanColors.inkMuted,
              ),
              suffixIcon: _searchQuery.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.close_rounded, size: 18),
                      onPressed: () {
                        _searchController.clear();
                        setState(() => _searchQuery = '');
                      },
                    )
                  : null,
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 10,
                vertical: 8,
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),

        // 1. بطاقة الإجراءات السريعة على طراز Houzz Pro (`M06` Create New — 4 أزرار squircle)
        HouzzSectionCard(
          padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
          title: 'إجراءات سريعة',
          trailing: InkWell(
            onTap: () => _openSetupScreen(context),
            borderRadius: BorderRadius.circular(6),
            child: const Padding(
              padding: EdgeInsets.symmetric(horizontal: 4, vertical: 2),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'إضافة أعمال',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: BunyanColors.proBlue,
                    ),
                  ),
                  SizedBox(width: 2),
                  Icon(
                    Icons.chevron_right_rounded,
                    size: 16,
                    color: BunyanColors.proBlue,
                  ),
                ],
              ),
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child: HouzzQuickActionSquircle(
                  actionKey: const ValueKey<String>(
                    'quick_action_estimate_btn',
                  ),
                  icon: Icons.calculate_outlined,
                  label: 'عرض سعر',
                  accentColor: BunyanColors.proTerracotta,
                  onTap: () => _openQuickEstimateAction(
                    context,
                    activePro,
                    incomingRequests,
                  ),
                ),
              ),
              Expanded(
                child: HouzzQuickActionSquircle(
                  actionKey: const ValueKey<String>('pro_tab_leads'),
                  icon: Icons.inbox_outlined,
                  label: 'الفرص (${activeLeads.length})',
                  selected: _selectedTab == _BusinessWorkspaceTab.leads,
                  badgeCount: unrepliedCount,
                  onTap: () =>
                      _selectWorkspaceTab(_BusinessWorkspaceTab.leads),
                ),
              ),
              Expanded(
                child: HouzzQuickActionSquircle(
                  actionKey: const ValueKey<String>('pro_tab_offers'),
                  icon: Icons.request_quote_outlined,
                  label: proOffers.isNotEmpty
                      ? 'العروض (${proOffers.length})'
                      : 'العروض',
                  selected: _selectedTab == _BusinessWorkspaceTab.offers,
                  onTap: () =>
                      _selectWorkspaceTab(_BusinessWorkspaceTab.offers),
                ),
              ),
              Expanded(
                child: HouzzQuickActionSquircle(
                  actionKey: const ValueKey<String>('pro_tab_projects'),
                  icon: Icons.apartment_rounded,
                  label: acceptedProjects.isNotEmpty
                      ? 'المشاريع (${acceptedProjects.length})'
                      : 'المشاريع',
                  selected: _selectedTab == _BusinessWorkspaceTab.projects,
                  accentColor: BunyanColors.proEmerald,
                  onTap: () =>
                      _selectWorkspaceTab(_BusinessWorkspaceTab.projects),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),

        // 2. محتوى القسم النشط بانتقال أفقي ناعم (`SharedAxisTransition`)
        PageTransitionSwitcher(
          duration: BunyanMotion.medium,
          reverse: _selectedTab.index < _previousTabIndex,
          transitionBuilder: (child, primaryAnimation, secondaryAnimation) {
            return SharedAxisTransition(
              animation: primaryAnimation,
              secondaryAnimation: secondaryAnimation,
              transitionType: SharedAxisTransitionType.horizontal,
              fillColor: BunyanColors.proCanvas,
              child: child,
            );
          },
          child: KeyedSubtree(
            key: ValueKey<_BusinessWorkspaceTab>(_selectedTab),
            child: switch (_selectedTab) {
              _BusinessWorkspaceTab.leads => Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _buildLeadsSection(
                      context: context,
                      activePro: activePro,
                      hasAnyIncoming: incomingRequests.isNotEmpty,
                      allLeads: activeLeads,
                      archivedCount: archivedLeads.length,
                      filteredLeads: filteredLeads,
                      unrepliedCount: unrepliedCount,
                      directCount: directCount,
                      publishedCount: publishedCount,
                      fallbackBusinessName: fallbackBusinessName,
                    ),
                    if (acceptedProjects.isNotEmpty) ...[
                      const SizedBox(height: 14),
                      _buildProjectsSection(
                        context: context,
                        acceptedProjects: acceptedProjects,
                        activePro: activePro,
                      ),
                    ],
                  ],
                ),
              _BusinessWorkspaceTab.offers => proOffers.isEmpty
                  ? _WorkspaceEmptyStateCard(
                      icon: Icons.request_quote_outlined,
                      accentColor: BunyanColors.proBlue,
                      title: 'لا توجد عروض أسعار مرسلة بعد',
                      subtitle:
                          'افتح أي فرصة واردة واضغط «قدّم عرض سعر» لإرسال عرضك المفصل للمالك.',
                      ctaLabel: 'الانتقال إلى الفرص الواردة',
                      onCtaTap: () =>
                          _selectWorkspaceTab(_BusinessWorkspaceTab.leads),
                    )
                  : _buildOffersSection(
                      context: context,
                      proOffers: proOffers,
                      activePro: activePro,
                    ),
              _BusinessWorkspaceTab.projects => acceptedProjects.isEmpty
                  ? _WorkspaceEmptyStateCard(
                      icon: Icons.apartment_rounded,
                      accentColor: BunyanColors.proEmerald,
                      title: 'لا توجد مشاريع جارية حالياً',
                      subtitle:
                          'بمجرد قبول المالك لعرض سعرك وتوقيع العقد من الطرفين، يتحول العمل تلقائياً إلى مشروع نشط بمراحل تسليم وتقارير مصوّرة.',
                      ctaLabel: 'استعراض الفرص الواردة',
                      onCtaTap: () =>
                          _selectWorkspaceTab(_BusinessWorkspaceTab.leads),
                    )
                  : _buildProjectsSection(
                      context: context,
                      acceptedProjects: acceptedProjects,
                      activePro: activePro,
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
    required bool hasAnyIncoming,
    required List<ServiceRequest> allLeads,
    required int archivedCount,
    required List<ServiceRequest> filteredLeads,
    required int unrepliedCount,
    required int directCount,
    required int publishedCount,
    required String fallbackBusinessName,
  }) {
    if (!hasAnyIncoming) {
      return HouzzSectionCard(
        child: Column(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: BunyanColors.proSquircleBg,
                borderRadius: BorderRadius.circular(14),
              ),
              alignment: Alignment.center,
              child: const Icon(
                Icons.inbox_outlined,
                size: 24,
                color: BunyanColors.proCharcoal,
              ),
            ),
            const SizedBox(height: 10),
            const Text(
              'لا توجد فرص واردة حالياً',
              style: TextStyle(
                fontSize: 14.8,
                fontWeight: FontWeight.w800,
                color: BunyanColors.proCharcoal,
              ),
            ),
            const SizedBox(height: 5),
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
                style: OutlinedButton.styleFrom(
                  foregroundColor: BunyanColors.proCharcoal,
                  side: const BorderSide(color: BunyanColors.proBorder),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                onPressed: () {
                  widget.requestsRepository.seedDemoLeadsForPro(activePro);
                },
                icon: const Icon(Icons.playlist_add_rounded, size: 17),
                label: const Text('إدراج فرص تجريبية للمعاينة'),
              ),
            ],
          ],
        ),
      );
    }

    return HouzzSectionCard(
      title: 'الطلبات الواردة (${allLeads.length})',
      trailing: HouzzDotPill(
        label: unrepliedCount > 0 ? '$unrepliedCount بانتظار ردّك' : 'تم الرد على الكل',
        dotColor: unrepliedCount > 0
            ? BunyanColors.proTerracotta
            : BunyanColors.proEmerald,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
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
                  label: 'جديد ($unrepliedCount)',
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
                const SizedBox(width: 6),
                _LeadFilterPill(
                  pillKey: const ValueKey<String>('pro_leads_filter_archived'),
                  label: 'الأرشيف ($archivedCount)',
                  selected: _leadFilter == _ProLeadFilter.archived,
                  onTap: () =>
                      setState(() => _leadFilter = _ProLeadFilter.archived),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          if (filteredLeads.isEmpty)
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: BunyanColors.proTileBg,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Column(
                children: [
                  const Text(
                    'لا توجد فرص مطابقة لهذا الفلتر',
                    style: TextStyle(
                      fontSize: 13.4,
                      fontWeight: FontWeight.w700,
                      color: BunyanColors.proCharcoal,
                    ),
                  ),
                  const SizedBox(height: 6),
                  TextButton(
                    onPressed: () =>
                        setState(() => _leadFilter = _ProLeadFilter.all),
                    child: const Text('عرض كل الفرص'),
                  ),
                ],
              ),
            )
          else
            for (var i = 0; i < filteredLeads.length; i++) ...[
              BunyanEntranceItem(
                index: i,
                child: _IncomingLeadCard(
                  request: filteredLeads[i],
                  activeProId: activePro?.id,
                  onTap: () =>
                      _openLeadThread(context, filteredLeads[i], activePro),
                ),
              ),
              if (i != filteredLeads.length - 1) const SizedBox(height: 10),
            ],
        ],
      ),
    );
  }

  Widget _buildOffersSection({
    required BuildContext context,
    required List<PriceOffer> proOffers,
    required DirectoryProProfile? activePro,
  }) {
    return HouzzSectionCard(
      title: 'عروض الأسعار المرسلة (${proOffers.length})',
      child: Column(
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
            if (i != proOffers.length - 1) const SizedBox(height: 10),
          ],
        ],
      ),
    );
  }

  Widget _buildProjectsSection({
    required BuildContext context,
    required List<ServiceRequest> acceptedProjects,
    required DirectoryProProfile? activePro,
  }) {
    return HouzzSectionCard(
      title: 'المشاريع الجارية (${acceptedProjects.length})',
      trailing: const HouzzDotPill(
        label: 'نشط',
        dotColor: BunyanColors.proEmerald,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < acceptedProjects.length; i++) ...[
            BunyanEntranceItem(
              index: i,
              child: _IncomingLeadCard(
                request: acceptedProjects[i],
                activeProId: activePro?.id,
                keyPrefix: 'pro_project_card_',
                onTap: () {
                  final req = acceptedProjects[i];
                  if (req.contract?.status.isPostActivation ?? false) {
                    Navigator.of(context).push(
                      BunyanPageRoute<void>(
                        style: BunyanTransitionStyle.slideDirectional,
                        builder: (ctx) => ActiveProjectWorkspaceScreen(
                          requestId: req.id,
                          requestsRepository: widget.requestsRepository,
                          asPro: true,
                          viewerName:
                              activePro?.name ?? req.acceptedOffer?.proName ?? '',
                          viewerEmail: widget.session.userEmail ?? '',
                          onOpenChat: () {
                            Navigator.of(ctx).pop();
                            _openLeadThread(context, req, activePro);
                          },
                        ),
                      ),
                    );
                  } else {
                    _openLeadThread(context, req, activePro);
                  }
                },
              ),
            ),
            if (i != acceptedProjects.length - 1) const SizedBox(height: 10),
          ],
        ],
      ),
    );
  }
}

class _HeaderCircleAction extends StatelessWidget {
  const _HeaderCircleAction({
    required this.buttonKey,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  final Key buttonKey;
  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: BunyanColors.proSquircleBg,
      shape: const CircleBorder(
        side: BorderSide(color: BunyanColors.proBorder),
      ),
      child: IconButton(
        key: buttonKey,
        tooltip: tooltip,
        constraints: const BoxConstraints(minWidth: 38, minHeight: 38),
        padding: EdgeInsets.zero,
        onPressed: onPressed,
        icon: Icon(icon, size: 19, color: BunyanColors.proCharcoal),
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
      color: selected ? BunyanColors.proCharcoal : BunyanColors.proTileBg,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(99),
        side: BorderSide(
          color: selected ? BunyanColors.proCharcoal : BunyanColors.proBorder,
        ),
      ),
      child: InkWell(
        key: pillKey,
        borderRadius: BorderRadius.circular(99),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6.5),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 11.8,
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
    required this.accentColor,
    required this.title,
    required this.subtitle,
    required this.ctaLabel,
    required this.onCtaTap,
  });

  final IconData icon;
  final Color accentColor;
  final String title;
  final String subtitle;
  final String ctaLabel;
  final VoidCallback onCtaTap;

  @override
  Widget build(BuildContext context) {
    return HouzzSectionCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          Container(
            width: 50,
            height: 50,
            decoration: BoxDecoration(
              color: BunyanColors.proSquircleBg,
              borderRadius: BorderRadius.circular(14),
            ),
            alignment: Alignment.center,
            child: Icon(icon, size: 24, color: accentColor),
          ),
          const SizedBox(height: 12),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 14.8,
              fontWeight: FontWeight.w800,
              color: BunyanColors.proCharcoal,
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
            style: OutlinedButton.styleFrom(
              foregroundColor: BunyanColors.proCharcoal,
              side: const BorderSide(color: BunyanColors.proBorder),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            onPressed: onCtaTap,
            child: Text(
              ctaLabel,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}

class _IncomingLeadCard extends StatelessWidget {
  const _IncomingLeadCard({
    required this.request,
    required this.onTap,
    this.activeProId,
    this.keyPrefix = 'pro_lead_card_',
  });

  final ServiceRequest request;
  final VoidCallback onTap;
  final String? activeProId;
  final String keyPrefix;

  @override
  Widget build(BuildContext context) {
    final isDirect = request.visibility == ServiceRequestVisibility.direct;
    final hasProReply = request.status != ServiceRequestStatus.awaitingProReply;
    final isAccepted = request.status == ServiceRequestStatus.offerAccepted;
    final proOffer = activeProId != null
        ? request.findOfferForPro(activeProId!)
        : null;
    final stage = activeProId != null ? request.stageForPro(activeProId!) : null;
    final threadMessages = activeProId != null
        ? request.messagesForProThread(activeProId!)
        : request.messages;

    final Color stripeColor;
    final String statusLabel;
    final Color statusDotColor;

    if (stage == ProLeadStage.archived) {
      stripeColor = BunyanColors.inkHint;
      statusLabel = 'مؤرشفة';
      statusDotColor = BunyanColors.inkHint;
    } else if (isAccepted) {
      final con = request.contract;
      stripeColor = BunyanColors.proEmerald;
      statusLabel = con == null
          ? 'مقبول'
          : switch (con.status) {
              ContractStatus.active =>
                'عقد نشط • ${con.overallProgressPercent}%',
              ContractStatus.completed => 'مكتمل',
              ContractStatus.disputed => 'خلاف مرفوع',
              ContractStatus.mutuallyTerminated => 'مُنهى',
              _ => con.isSignedByProvider ? 'بانتظار المالك' : 'توقيع العقد',
            };
      statusDotColor = con == null
          ? BunyanColors.proEmerald
          : switch (con.status) {
              ContractStatus.active ||
              ContractStatus.completed =>
                BunyanColors.proEmerald,
              ContractStatus.disputed => BunyanColors.dangerInk,
              ContractStatus.mutuallyTerminated => BunyanColors.inkHint,
              _ => BunyanColors.proAmber,
            };
    } else if (proOffer?.status == PriceOfferStatus.draft) {
      stripeColor = BunyanColors.inkHint;
      statusLabel = 'مسودة عرض';
      statusDotColor = BunyanColors.inkHint;
    } else if (proOffer != null) {
      stripeColor = BunyanColors.proAmber;
      statusLabel = 'عرض مرسل';
      statusDotColor = BunyanColors.proAmber;
    } else if (stage == ProLeadStage.siteVisitScheduled) {
      stripeColor = BunyanColors.proAmber;
      statusLabel = 'معاينة';
      statusDotColor = BunyanColors.proAmber;
    } else if (!hasProReply && stage != ProLeadStage.contacted) {
      stripeColor = BunyanColors.proTerracotta;
      statusLabel = 'جديد';
      statusDotColor = BunyanColors.proTerracotta;
    } else {
      stripeColor =
          isDirect ? BunyanColors.proBlue : BunyanColors.primary600;
      statusLabel = 'قيد المتابعة';
      statusDotColor = BunyanColors.proBlue;
    }

    final snippet = threadMessages.isNotEmpty
        ? threadMessages.last.text
        : request.description;

    return HouzzStripeTile(
      tileKey: ValueKey<String>('$keyPrefix${request.id}'),
      stripeColor: stripeColor,
      onTap: onTap,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          HouzzClientAvatar(name: request.ownerName, size: 38),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  request.workType,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13.8,
                    fontWeight: FontWeight.w800,
                    color: BunyanColors.proCharcoal,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${request.ownerName} • ${request.locationLabel}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11.8,
                    fontWeight: FontWeight.w600,
                    color: BunyanColors.inkMuted,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  snippet,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11.8,
                    color: BunyanColors.inkHint,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 102),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              mainAxisSize: MainAxisSize.min,
              children: [
                HouzzDotPill(
                  label: statusLabel,
                  dotColor: statusDotColor,
                  fontSize: 10.8,
                ),
                const SizedBox(height: 6),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Flexible(
                      child: Text(
                        isDirect ? 'موجّه إليك' : 'طلب متاح',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 10.8,
                          fontWeight: FontWeight.w600,
                          color: BunyanColors.inkMuted,
                        ),
                      ),
                    ),
                    const SizedBox(width: 2),
                    const Icon(
                      Icons.chevron_right_rounded,
                      size: 16,
                      color: BunyanColors.inkHint,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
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
    final isDraft = offer.status == PriceOfferStatus.draft;
    final isAccepted = offer.status == PriceOfferStatus.accepted;
    final isDeclined = offer.status == PriceOfferStatus.declined;

    final (statusLabel, dotColor, stripeColor) = isDraft
        ? ('مسودة', BunyanColors.inkHint, BunyanColors.inkHint)
        : isAccepted
            ? ('مقبول', BunyanColors.proEmerald, BunyanColors.proEmerald)
            : isDeclined
                ? ('مغلق', BunyanColors.inkHint, BunyanColors.inkHint)
                : isOutdated
                    ? (
                        'يحتاج تأكيد #$currentScope',
                        BunyanColors.proAmber,
                        BunyanColors.proAmber,
                      )
                    : (
                        offer.viewedByOwnerAt != null
                            ? 'اطّلع المالك #$currentScope'
                            : 'مُرسل #$currentScope',
                        offer.viewedByOwnerAt != null
                            ? BunyanColors.proEmerald
                            : BunyanColors.proBlue,
                        BunyanColors.proBlue,
                      );

    return HouzzStripeTile(
      tileKey: ValueKey<String>('pro_offer_card_${offer.id}'),
      stripeColor: stripeColor,
      onTap: onTap,
      child: Row(
        children: [
          HouzzClientAvatar(name: offer.ownerName, size: 36),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  offer.workType,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13.6,
                    fontWeight: FontWeight.w800,
                    color: BunyanColors.proCharcoal,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${offer.code} • ${offer.ownerName} • ${formatBunyanDays(offer.durationDays)}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11.6,
                    color: BunyanColors.inkMuted,
                    fontFeatures: BunyanTypography.tabularNums,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                offer.formattedTotal,
                style: const TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w800,
                  color: BunyanColors.proCharcoal,
                  fontFeatures: BunyanTypography.tabularNums,
                ),
              ),
              const SizedBox(height: 4),
              HouzzDotPill(
                label: statusLabel,
                dotColor: dotColor,
                fontSize: 10.8,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _QuickEstimateLeadPickerSheet extends StatelessWidget {
  const _QuickEstimateLeadPickerSheet({required this.leads});

  final List<ServiceRequest> leads;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close_rounded),
                ),
                const Expanded(
                  child: Text(
                    'اختر الفرصة لإعداد عرض سعر',
                    style: TextStyle(
                      fontSize: 15.8,
                      fontWeight: FontWeight.w800,
                      color: BunyanColors.proCharcoal,
                    ),
                  ),
                ),
              ],
            ),
            const Divider(color: BunyanColors.proBorder),
            const SizedBox(height: 8),
            for (final req in leads) ...[
              HouzzStripeTile(
                stripeColor: req.visibility == ServiceRequestVisibility.direct
                    ? BunyanColors.proBlue
                    : BunyanColors.proTerracotta,
                onTap: () => Navigator.of(context).pop(req),
                child: Row(
                  children: [
                    HouzzClientAvatar(name: req.ownerName, size: 34),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            req.workType,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                              color: BunyanColors.proCharcoal,
                            ),
                          ),
                          Text(
                            '${req.ownerName} • ${req.locationLabel}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 11.6,
                              color: BunyanColors.inkMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Icon(
                      Icons.chevron_right_rounded,
                      color: BunyanColors.inkHint,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
            ],
          ],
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
                color: BunyanColors.proCharcoal,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PreApprovalToolRow extends StatelessWidget {
  const _PreApprovalToolRow({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: BunyanColors.proBorder),
          ),
          alignment: Alignment.center,
          child: Icon(icon, size: 19, color: BunyanColors.proCharcoal),
        ),
        const SizedBox(width: 11),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w800,
                  color: BunyanColors.proCharcoal,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: const TextStyle(
                  fontSize: 12,
                  height: 1.45,
                  color: BunyanColors.inkMuted,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
