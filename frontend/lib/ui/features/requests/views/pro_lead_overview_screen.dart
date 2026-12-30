import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../data/repositories/service_requests_repository.dart';
import '../../../../domain/models/directory_pro_profile.dart';
import '../../../../domain/models/price_offer.dart';
import '../../../../domain/models/project_contract.dart';
import '../../../../domain/models/service_request.dart';
import '../../../core/motion/bunyan_motion.dart';
import '../../../core/theme/bunyan_colors.dart';
import '../../../core/theme/bunyan_typography.dart';
import '../../../core/widgets/houzz_pro_widgets.dart';
import '../../auth/view_models/auth_session_controller.dart';
import 'active_project_workspace_screen.dart';
import 'contract_agreement_screen.dart';
import 'estimate_composer_screen.dart';

/// شاشة نظرة عامة على الفرصة للمهني على طراز Houzz Pro (`M14 Lead Overview` & `M13 Estimates`):
/// تعرض مرحلة الفرصة، أزرار الإجراءات السريعة، بيانات التواصل للعميل، عروض الأسعار،
/// وسجل النطاق الكامل في واجهة بيضاء هادئة بنقاط لونية واضحة.
class ProLeadOverviewScreen extends StatefulWidget {
  const ProLeadOverviewScreen({
    required this.requestId,
    required this.requestsRepository,
    required this.session,
    required this.activeProProfile,
    this.onOpenChatPressed,
    super.key,
  });

  final String requestId;
  final ServiceRequestsRepository requestsRepository;
  final AuthSessionController session;
  final DirectoryProProfile activeProProfile;
  final VoidCallback? onOpenChatPressed;

  @override
  State<ProLeadOverviewScreen> createState() => _ProLeadOverviewScreenState();
}

class _ProLeadOverviewScreenState extends State<ProLeadOverviewScreen> {
  final GlobalKey _scopeCardKey = GlobalKey();
  final TextEditingController _noteController = TextEditingController();

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _openEstimateComposer(
    ServiceRequest req,
    PriceOffer? existingOffer,
  ) async {
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    final savedOffer = await Navigator.of(context).push<PriceOffer>(
      BunyanPageRoute<PriceOffer>(
        style: BunyanTransitionStyle.slideUpModal,
        fullscreenDialog: true,
        builder: (ctx) => EstimateComposerScreen(
          request: req,
          proProfile: widget.activeProProfile,
          requestsRepository: widget.requestsRepository,
          proContractTemplateName: widget.session.proDraft.contractTemplateName,
          proEmail: widget.session.userEmail ?? '',
          existingOffer: existingOffer,
        ),
      ),
    );
    if (savedOffer != null && mounted) {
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

  void _copyPhone(String phone) {
    if (phone.trim().isEmpty) return;
    Clipboard.setData(ClipboardData(text: phone));
    HapticFeedback.selectionClick();
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: BunyanColors.proCharcoal,
          content: Text(
            'تم نسخ رقم العميل: $phone',
            style: const TextStyle(color: Colors.white, fontSize: 12.6),
          ),
        ),
      );
  }

  void _scrollToScope() {
    final ctx = _scopeCardKey.currentContext;
    if (ctx != null) {
      Scrollable.ensureVisible(
        ctx,
        duration: BunyanMotion.medium,
        curve: BunyanMotion.curve,
      );
    }
  }

  Color _stageColor(ProLeadStage stage) {
    return switch (stage) {
      ProLeadStage.newLead => BunyanColors.proTerracotta,
      ProLeadStage.contacted => BunyanColors.proBlue,
      ProLeadStage.siteVisitScheduled => BunyanColors.proAmber,
      ProLeadStage.estimateSent => BunyanColors.proAmber,
      ProLeadStage.won => BunyanColors.proEmerald,
      ProLeadStage.archived => BunyanColors.inkHint,
    };
  }

  Future<void> _openStageSelectorSheet(
    ServiceRequest req,
    ProLeadStage currentStage,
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
                        'تحديث مرحلة الفرصة (CRM)',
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
                for (final stage in ProLeadStage.values)
                  ListTile(
                    key: ValueKey<String>('select_lead_stage_${stage.name}'),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 6),
                    leading: Container(
                      width: 10,
                      height: 10,
                      decoration: BoxDecoration(
                        color: _stageColor(stage),
                        shape: BoxShape.circle,
                      ),
                    ),
                    title: Text(
                      stage.label,
                      style: TextStyle(
                        fontSize: 13.8,
                        fontWeight: stage == currentStage
                            ? FontWeight.w800
                            : FontWeight.w600,
                        color: BunyanColors.proCharcoal,
                      ),
                    ),
                    trailing: stage == currentStage
                        ? const Icon(
                            Icons.check_rounded,
                            color: BunyanColors.proEmerald,
                          )
                        : null,
                    onTap: () {
                      widget.requestsRepository.updateProLeadStage(
                        requestId: req.id,
                        proId: widget.activeProProfile.id,
                        stage: stage,
                      );
                      Navigator.of(sheetCtx).pop();
                    },
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _openAddFileDialog(ServiceRequest req) async {
    final fileName = await showDialog<String>(
      context: context,
      builder: (dlgCtx) => const _AddLeadFileDialog(),
    );
    if (fileName == null || fileName.isEmpty || !mounted) return;
    widget.requestsRepository.addSharedLeadFile(
      requestId: req.id,
      proId: widget.activeProProfile.id,
      fileName: fileName,
    );
  }

  void _savePrivateNote(ServiceRequest req) {
    final note = _noteController.text.trim();
    if (note.isEmpty) return;
    FocusScope.of(context).unfocus();
    widget.requestsRepository.addProPrivateNote(
      requestId: req.id,
      proId: widget.activeProProfile.id,
      note: note,
    );
    _noteController.clear();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.requestsRepository,
      builder: (context, _) {
        final req = widget.requestsRepository.findById(widget.requestId);
        if (req == null) {
          return Scaffold(
            backgroundColor: BunyanColors.proCanvas,
            appBar: AppBar(title: const Text('تفاصيل الفرصة')),
            body: const Center(child: Text('لم يُعثر على الفرصة المحددة.')),
          );
        }

        final proOffer = req.findOfferForPro(widget.activeProProfile.id);
        final isDirect = req.visibility == ServiceRequestVisibility.direct;
        final currentStage = req.stageForPro(widget.activeProProfile.id);
        final stageLabel = (proOffer != null &&
                proOffer.isOutdatedForScope(req.scopeVersion) &&
                currentStage != ProLeadStage.won)
            ? 'يحتاج تأكيد السعر'
            : currentStage.label;
        final stageDot = (proOffer != null &&
                proOffer.isOutdatedForScope(req.scopeVersion) &&
                currentStage != ProLeadStage.won)
            ? BunyanColors.proAmber
            : _stageColor(currentStage);

        final threadFiles =
            req.allFilesForProThread(widget.activeProProfile.id);
        final privateNotes =
            req.proPrivateNotes[widget.activeProProfile.id] ?? const <String>[];
        final threadMessages =
            req.messagesForProThread(widget.activeProProfile.id);

        return Scaffold(
          backgroundColor: BunyanColors.proCanvas,
          appBar: AppBar(
            backgroundColor: Colors.white,
            elevation: 0,
            scrolledUnderElevation: 0.5,
            shape: const Border(
              bottom: BorderSide(color: BunyanColors.proBorder),
            ),
            leading: IconButton(
              key: const ValueKey<String>('lead_overview_back_btn'),
              tooltip: 'رجوع',
              onPressed: () => Navigator.of(context).pop(),
              icon: const Icon(
                Icons.arrow_back_rounded,
                color: BunyanColors.proCharcoal,
              ),
            ),
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  req.workType,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 15.2,
                    fontWeight: FontWeight.w800,
                    color: BunyanColors.proCharcoal,
                  ),
                ),
                Text(
                  req.projectTitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11.6,
                    color: BunyanColors.inkMuted,
                  ),
                ),
              ],
            ),
            actions: [
              Padding(
                padding: const EdgeInsetsDirectional.only(end: 12),
                child: Center(
                  child: Material(
                    color: BunyanColors.proTileBg,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(99),
                      side: const BorderSide(color: BunyanColors.proBorder),
                    ),
                    child: InkWell(
                      key: const ValueKey<String>('lead_stage_selector_btn'),
                      borderRadius: BorderRadius.circular(99),
                      onTap: () => _openStageSelectorSheet(req, currentStage),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 7,
                              height: 7,
                              decoration: BoxDecoration(
                                color: stageDot,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              stageLabel,
                              style: const TextStyle(
                                fontSize: 11.4,
                                fontWeight: FontWeight.w700,
                                color: BunyanColors.proCharcoal,
                              ),
                            ),
                            const SizedBox(width: 2),
                            const Icon(
                              Icons.keyboard_arrow_down_rounded,
                              size: 16,
                              color: BunyanColors.inkMuted,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          body: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 680),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
                children: [
                  // 1. أزرار الإجراءات السريعة للفرصة (`M14`)
                  HouzzSectionCard(
                    child: Row(
                      children: [
                        Expanded(
                          child: HouzzQuickActionSquircle(
                            actionKey: const ValueKey<String>(
                              'lead_overview_chat_btn',
                            ),
                            icon: Icons.chat_bubble_outline_rounded,
                            label: 'المحادثة',
                            accentColor: BunyanColors.proBlue,
                            onTap: () {
                              Navigator.of(context).pop();
                              widget.onOpenChatPressed?.call();
                            },
                          ),
                        ),
                        Expanded(
                          child: HouzzQuickActionSquircle(
                            actionKey: const ValueKey<String>(
                              'lead_overview_estimate_btn',
                            ),
                            icon: Icons.calculate_outlined,
                            label: proOffer == null ? 'عرض سعر' : 'تعديل العرض',
                            accentColor: BunyanColors.proTerracotta,
                            onTap: () => _openEstimateComposer(req, proOffer),
                          ),
                        ),
                        Expanded(
                          child: HouzzQuickActionSquircle(
                            icon: Icons.phone_outlined,
                            label: 'اتصال بالعميل',
                            accentColor: BunyanColors.proEmerald,
                            onTap: () => _copyPhone(req.ownerPhone),
                          ),
                        ),
                        Expanded(
                          child: HouzzQuickActionSquircle(
                            icon: Icons.history_edu_outlined,
                            label: 'سجل النطاق',
                            onTap: _scrollToScope,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),

                  // 2. بطاقة العميل والموقع (`M14 Client Card`)
                  HouzzSectionCard(
                    title: 'بيانات العميل والموقع',
                    trailing: HouzzDotPill(
                      label: isDirect ? 'طلب مباشر لك' : 'طلب متاح',
                      dotColor: isDirect
                          ? BunyanColors.proBlue
                          : BunyanColors.proEmerald,
                    ),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            HouzzClientAvatar(name: req.ownerName, size: 42),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    req.ownerName,
                                    style: const TextStyle(
                                      fontSize: 14.8,
                                      fontWeight: FontWeight.w800,
                                      color: BunyanColors.proCharcoal,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    req.ownerEmail,
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: BunyanColors.inkMuted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        const Divider(color: BunyanColors.proBorder, height: 1),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            const Icon(
                              Icons.location_on_outlined,
                              size: 17,
                              color: BunyanColors.inkMuted,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                req.neighborhoodNote.isNotEmpty
                                    ? '${req.locationLabel} (${req.neighborhoodNote})'
                                    : req.locationLabel,
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: BunyanColors.proCharcoal,
                                ),
                              ),
                            ),
                          ],
                        ),
                        if (req.ownerPhone.isNotEmpty) ...[
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              const Icon(
                                Icons.phone_outlined,
                                size: 17,
                                color: BunyanColors.inkMuted,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Directionality(
                                  textDirection: TextDirection.ltr,
                                  child: Align(
                                    alignment: AlignmentDirectional.centerStart,
                                    child: Text(
                                      req.ownerPhone,
                                      style: const TextStyle(
                                        fontSize: 13.4,
                                        fontWeight: FontWeight.w700,
                                        color: BunyanColors.proCharcoal,
                                        fontFeatures:
                                            BunyanTypography.tabularNums,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              OutlinedButton.icon(
                                style: OutlinedButton.styleFrom(
                                  minimumSize: const Size(0, 32),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                  ),
                                  foregroundColor: BunyanColors.proCharcoal,
                                  side: const BorderSide(
                                    color: BunyanColors.proBorder,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                ),
                                onPressed: () => _copyPhone(req.ownerPhone),
                                icon: const Icon(Icons.copy_rounded, size: 14),
                                label: const Text(
                                  'نسخ',
                                  style: TextStyle(fontSize: 11.8),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),

                  // 3. بطاقة عروض الأسعار الاحترافية (`M13 Estimates`)
                  HouzzSectionCard(
                    title: 'عروض الأسعار الاحترافية',
                    trailing: HouzzDotPill(
                      label: 'النطاق #${req.scopeVersion}',
                      dotColor: BunyanColors.proBlue,
                    ),
                    child: proOffer == null
                        ? Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: BunyanColors.proTileBg,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: BunyanColors.proBorder,
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                const Text(
                                  'لم ترسل عرض سعر لهذه الفرصة بعد',
                                  style: TextStyle(
                                    fontSize: 13.4,
                                    fontWeight: FontWeight.w700,
                                    color: BunyanColors.proCharcoal,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                const Text(
                                  'أنشئ عرضاً احترافياً بالبنود والكميات ومراحل الدفع والتسليم.',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: BunyanColors.inkMuted,
                                  ),
                                ),
                                const SizedBox(height: 12),
                                FilledButton.icon(
                                  style: FilledButton.styleFrom(
                                    backgroundColor: BunyanColors.proCharcoal,
                                    foregroundColor: Colors.white,
                                    minimumSize: const Size(double.infinity, 42),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                  ),
                                  onPressed: () =>
                                      _openEstimateComposer(req, null),
                                  icon: const Icon(
                                    Icons.calculate_outlined,
                                    size: 18,
                                  ),
                                  label: const Text('إنشاء عرض سعر'),
                                ),
                              ],
                            ),
                          )
                        : Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              HouzzStripeTile(
                                stripeColor:
                                    proOffer.status == PriceOfferStatus.accepted
                                        ? BunyanColors.proEmerald
                                        : (proOffer.isOutdatedForScope(
                                            req.scopeVersion,
                                          )
                                            ? BunyanColors.proAmber
                                            : BunyanColors.proBlue),
                                onTap: () =>
                                    _openEstimateComposer(req, proOffer),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            proOffer.code,
                                            style: const TextStyle(
                                              fontSize: 12.2,
                                              fontWeight: FontWeight.w700,
                                              color: BunyanColors.inkMuted,
                                              fontFeatures:
                                                  BunyanTypography.tabularNums,
                                            ),
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            proOffer.formattedTotal,
                                            style: const TextStyle(
                                              fontSize: 18,
                                              fontWeight: FontWeight.w800,
                                              color: BunyanColors.proCharcoal,
                                              fontFeatures:
                                                  BunyanTypography.tabularNums,
                                            ),
                                          ),
                                          const SizedBox(height: 3),
                                          Text(
                                            '${proOffer.coverageType.shortLabel} • ${proOffer.durationDays} يوم • ${proOffer.milestones.length} مراحل',
                                            style: const TextStyle(
                                              fontSize: 11.8,
                                              color: BunyanColors.inkMuted,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    HouzzDotPill(
                                      label: switch (proOffer.status) {
                                        PriceOfferStatus.accepted => 'مقبول',
                                        PriceOfferStatus.declined => 'مرفوض',
                                        PriceOfferStatus.draft => 'مسودة خاصة',
                                        PriceOfferStatus.sent ||
                                        PriceOfferStatus.needsReconfirmation =>
                                          proOffer.isOutdatedForScope(
                                            req.scopeVersion,
                                          )
                                              ? 'يحتاج تأكيد'
                                              : (proOffer.viewedByOwnerAt !=
                                                      null
                                                  ? 'اطّلع المالك'
                                                  : 'مُرسل'),
                                      },
                                      dotColor: switch (proOffer.status) {
                                        PriceOfferStatus.accepted =>
                                          BunyanColors.proEmerald,
                                        PriceOfferStatus.declined =>
                                          BunyanColors.dangerInk,
                                        PriceOfferStatus.draft =>
                                          BunyanColors.inkHint,
                                        PriceOfferStatus.sent ||
                                        PriceOfferStatus.needsReconfirmation =>
                                          proOffer.isOutdatedForScope(
                                            req.scopeVersion,
                                          )
                                              ? BunyanColors.proAmber
                                              : (proOffer.viewedByOwnerAt !=
                                                      null
                                                  ? BunyanColors.proEmerald
                                                  : BunyanColors.proBlue),
                                      },
                                    ),
                                  ],
                                ),
                              ),
                              if (proOffer.status ==
                                      PriceOfferStatus.declined &&
                                  (proOffer.declineReason?.isNotEmpty ??
                                      false)) ...[
                                const SizedBox(height: 8),
                                HouzzStripeTile(
                                  stripeColor: BunyanColors.dangerInk,
                                  backgroundColor: BunyanColors.dangerBg,
                                  child: Text(
                                    'سبب الرفض من المالك: ${proOffer.declineReason}',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      color: BunyanColors.dangerInk,
                                    ),
                                  ),
                                ),
                              ],
                              if (proOffer.status ==
                                  PriceOfferStatus.accepted) ...[
                                if (req.contract?.status.isPostActivation ??
                                    false) ...[
                                  const SizedBox(height: 10),
                                  FilledButton.icon(
                                    key: const ValueKey<String>(
                                      'lead_overview_open_workspace_btn',
                                    ),
                                    style: FilledButton.styleFrom(
                                      backgroundColor: BunyanColors.proEmerald,
                                      foregroundColor: Colors.white,
                                      minimumSize:
                                          const Size(double.infinity, 42),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                    ),
                                    onPressed: () {
                                      Navigator.of(context).push(
                                        BunyanPageRoute<void>(
                                          style: BunyanTransitionStyle
                                              .slideDirectional,
                                          builder: (ctx) =>
                                              ActiveProjectWorkspaceScreen(
                                            requestId: req.id,
                                            requestsRepository:
                                                widget.requestsRepository,
                                            asPro: true,
                                            viewerName:
                                                widget.activeProProfile.name,
                                            viewerEmail:
                                                widget.session.userEmail ?? '',
                                            onOpenChat: () =>
                                                Navigator.of(ctx).pop(),
                                          ),
                                        ),
                                      );
                                    },
                                    icon: const Icon(
                                      Icons.view_timeline_outlined,
                                      size: 18,
                                    ),
                                    label: Text(
                                      'فتح مساحة المشروع (${req.contract!.overallProgressPercent}%)',
                                      style: const TextStyle(
                                        fontSize: 13.4,
                                        fontWeight: FontWeight.w700,
                                        fontFeatures:
                                            BunyanTypography.tabularNums,
                                      ),
                                    ),
                                  ),
                                ],
                                const SizedBox(height: 10),
                                FilledButton.icon(
                                  key: const ValueKey<String>(
                                    'lead_overview_open_contract_btn',
                                  ),
                                  style: FilledButton.styleFrom(
                                    backgroundColor: req.contract?.status ==
                                            ContractStatus.active
                                        ? BunyanColors.proEmerald
                                        : BunyanColors.proCharcoal,
                                    foregroundColor: Colors.white,
                                    minimumSize: const Size(double.infinity, 42),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                  ),
                                  onPressed: () {
                                    Navigator.of(context).push(
                                      BunyanPageRoute<void>(
                                        style: BunyanTransitionStyle
                                            .slideDirectional,
                                        builder: (ctx) =>
                                            ContractAgreementScreen(
                                          requestId: req.id,
                                          requestsRepository:
                                              widget.requestsRepository,
                                          asPro: true,
                                          viewerName:
                                              widget.activeProProfile.name,
                                          viewerEmail:
                                              widget.session.userEmail ?? '',
                                        ),
                                      ),
                                    );
                                  },
                                  icon: const Icon(
                                    Icons.description_outlined,
                                    size: 18,
                                  ),
                                  label: Text(
                                    req.contract?.status ==
                                            ContractStatus.active
                                        ? 'عرض العقد المعتمد'
                                        : 'فتح وثيقة العقد والتوقيع',
                                    style: const TextStyle(
                                      fontSize: 13.4,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ] else ...[
                                const SizedBox(height: 10),
                                OutlinedButton.icon(
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: BunyanColors.proCharcoal,
                                    side: const BorderSide(
                                      color: BunyanColors.proBorder,
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                  ),
                                  onPressed: () =>
                                      _openEstimateComposer(req, proOffer),
                                  icon: const Icon(Icons.edit_outlined, size: 17),
                                  label: Text(
                                    proOffer.isOutdatedForScope(req.scopeVersion)
                                        ? 'تحديث وتأكيد للنطاق #${req.scopeVersion}'
                                        : 'تعديل عرض السعر',
                                  ),
                                ),
                              ],
                            ],
                          ),
                  ),
                  const SizedBox(height: 12),

                  // 4. بطاقة الملفات والمخططات (`M13 Files`)
                  HouzzSectionCard(
                    title: 'الملفات والمخططات',
                    trailing: TextButton.icon(
                      key: const ValueKey<String>('lead_add_file_btn'),
                      style: TextButton.styleFrom(
                        foregroundColor: BunyanColors.proBlue,
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      onPressed: () => _openAddFileDialog(req),
                      icon: const Icon(Icons.upload_file_outlined, size: 16),
                      label: const Text(
                        'إرفاق ملف',
                        style: TextStyle(
                          fontSize: 12.2,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    child: threadFiles.isEmpty
                        ? const Text(
                            'لا توجد ملفات أو مخططات مرفقة لهذه الفرصة حتى الآن.',
                            style: TextStyle(
                              fontSize: 12.4,
                              color: BunyanColors.inkMuted,
                            ),
                          )
                        : Column(
                            children: [
                              for (final f in threadFiles)
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 6),
                                  child: HouzzStripeTile(
                                    stripeColor: BunyanColors.proBlue,
                                    child: Row(
                                      children: [
                                        const Icon(
                                          Icons.insert_drive_file_outlined,
                                          size: 16,
                                          color: BunyanColors.proBlue,
                                        ),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          child: Text(
                                            f,
                                            style: const TextStyle(
                                              fontSize: 12.6,
                                              fontWeight: FontWeight.w600,
                                              color: BunyanColors.proCharcoal,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                            ],
                          ),
                  ),
                  const SizedBox(height: 12),

                  // 5. ملاحظات المعاينة الخاصة بالمهني (`L16`)
                  HouzzSectionCard(
                    title: 'ملاحظات المعاينة الخاصة',
                    trailing: const HouzzDotPill(
                      label: 'لا تظهر للمالك',
                      dotColor: BunyanColors.proAmber,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (privateNotes.isNotEmpty) ...[
                          for (var i = 0; i < privateNotes.length; i++)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 6),
                              child: HouzzStripeTile(
                                stripeColor: BunyanColors.proAmber,
                                backgroundColor: const Color(0xFFFEF8EC),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        privateNotes[i],
                                        style: const TextStyle(
                                          fontSize: 12.4,
                                          height: 1.4,
                                          color: BunyanColors.proCharcoal,
                                        ),
                                      ),
                                    ),
                                    IconButton(
                                      key: ValueKey<String>(
                                        'delete_private_note_$i',
                                      ),
                                      visualDensity: VisualDensity.compact,
                                      icon: const Icon(
                                        Icons.delete_outline_rounded,
                                        size: 17,
                                        color: BunyanColors.inkMuted,
                                      ),
                                      onPressed: () => widget.requestsRepository
                                          .deleteProPrivateNote(
                                        requestId: req.id,
                                        proId: widget.activeProProfile.id,
                                        index: i,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          const SizedBox(height: 6),
                        ],
                        Row(
                          children: [
                            Expanded(
                              child: TextField(
                                key: const ValueKey<String>(
                                  'lead_private_note_input',
                                ),
                                controller: _noteController,
                                decoration: const InputDecoration(
                                  isDense: true,
                                  hintText:
                                      'أضف ملاحظة فنية أو تذكير لمعاينة الموقع...',
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            FilledButton(
                              key: const ValueKey<String>(
                                'lead_save_private_note_btn',
                              ),
                              style: FilledButton.styleFrom(
                                backgroundColor: BunyanColors.proCharcoal,
                                foregroundColor: Colors.white,
                                minimumSize: const Size(0, 42),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(8),
                                ),
                              ),
                              onPressed: () => _savePrivateNote(req),
                              child: const Text('حفظ'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),

                  // 6. سجل النشاط الأخير (`M14 Recent Activity`)
                  HouzzSectionCard(
                    title: 'النشاط الأخير',
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _LeadActivityRow(
                          dotColor: BunyanColors.proEmerald,
                          title: 'تم فتح فرصة: ${req.workType}',
                          subtitle: 'المرحلة الحالية: ${currentStage.label}',
                        ),
                        if (proOffer != null)
                          _LeadActivityRow(
                            dotColor: BunyanColors.proAmber,
                            title:
                                'عرض السعر ${proOffer.code} (${proOffer.formattedTotal})',
                            subtitle: proOffer.viewedByOwnerAt != null
                                ? 'اطّلع المالك على العرض'
                                : proOffer.status.label,
                          ),
                        for (final m in threadMessages.reversed.take(3))
                          _LeadActivityRow(
                            dotColor: m.isFromPro
                                ? BunyanColors.proBlue
                                : BunyanColors.proTerracotta,
                            title: m.senderName,
                            subtitle: m.text,
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),

                  // 7. تفاصيل الطلب وسجل النطاق
                  HouzzSectionCard(
                    key: _scopeCardKey,
                    title: 'وصف العمل ونطاقه',
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          req.description,
                          style: const TextStyle(
                            fontSize: 13.2,
                            height: 1.55,
                            color: BunyanColors.proCharcoal,
                          ),
                        ),
                        if (req.quickSpecs.isNotEmpty ||
                            req.attachmentName != null) ...[
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: [
                              for (final spec in req.quickSpecs)
                                HouzzDotPill(
                                  label: spec,
                                  dotColor: BunyanColors.inkHint,
                                ),
                              if (req.attachmentName != null)
                                HouzzDotPill(
                                  label: 'مرفق: ${req.attachmentName}',
                                  dotColor: BunyanColors.proBlue,
                                ),
                            ],
                          ),
                        ],
                        if (req.scopeHistory.isNotEmpty) ...[
                          const SizedBox(height: 12),
                          const Divider(color: BunyanColors.proBorder, height: 1),
                          const SizedBox(height: 10),
                          const Text(
                            'سجل تحديثات النطاق',
                            style: TextStyle(
                              fontSize: 12.6,
                              fontWeight: FontWeight.w800,
                              color: BunyanColors.proCharcoal,
                            ),
                          ),
                          const SizedBox(height: 6),
                          for (var i = 0; i < req.scopeHistory.length; i++)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 4),
                              child: Text(
                                '• النطاق #${i + 2}: ${req.scopeHistory[i]}',
                                style: const TextStyle(
                                  fontSize: 12.2,
                                  height: 1.45,
                                  color: BunyanColors.inkMuted,
                                ),
                              ),
                            ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _LeadActivityRow extends StatelessWidget {
  const _LeadActivityRow({
    required this.dotColor,
    required this.title,
    required this.subtitle,
  });

  final Color dotColor;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 5),
            child: Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                color: dotColor,
                shape: BoxShape.circle,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 12.6,
                    fontWeight: FontWeight.w700,
                    color: BunyanColors.proCharcoal,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11.8,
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

class _AddLeadFileDialog extends StatefulWidget {
  const _AddLeadFileDialog();

  @override
  State<_AddLeadFileDialog> createState() => _AddLeadFileDialogState();
}

class _AddLeadFileDialogState extends State<_AddLeadFileDialog> {
  static const List<String> _presets = <String>[
    'مقايسة_المواد_المبدئية.pdf',
    'صور_المعاينة_الميدانية.jpg',
    'مخطط_التنفيذ_المعدل.dwg',
  ];

  final TextEditingController _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text(
        'إرفاق ملف أو مخطط للفرصة',
        style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800),
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final p in _presets)
                  ActionChip(
                    label: Text(p, style: const TextStyle(fontSize: 11.4)),
                    onPressed: () => _controller.text = p,
                  ),
              ],
            ),
            const SizedBox(height: 10),
            TextField(
              key: const ValueKey<String>('lead_file_name_input'),
              controller: _controller,
              decoration: const InputDecoration(
                labelText: 'اسم الملف أو المخطط',
                hintText: 'مثال: جدول_الكميات.pdf',
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('إلغاء'),
        ),
        FilledButton(
          key: const ValueKey<String>('confirm_lead_add_file_btn'),
          style: FilledButton.styleFrom(
            backgroundColor: BunyanColors.proCharcoal,
          ),
          onPressed: () => Navigator.of(context).pop(_controller.text.trim()),
          child: const Text('إرفاق'),
        ),
      ],
    );
  }
}


