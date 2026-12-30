import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../data/repositories/service_requests_repository.dart';
import '../../../../domain/models/price_offer.dart';
import '../../../../domain/models/project_contract.dart';
import '../../../../domain/models/service_request.dart';
import '../../../core/motion/bunyan_motion.dart';
import '../../../core/theme/bunyan_colors.dart';
import '../../../core/theme/bunyan_typography.dart';
import '../../../core/widgets/houzz_pro_widgets.dart';
import 'contract_agreement_screen.dart';

enum _WorkspaceSectionTab {
  stages,
  photos,
  addenda,
  activity,
}

const List<({String asset, String label})> _kSitePhotoPresets =
    <({String asset, String label})>[
  (asset: 'assets/images/cat_contracting.jpg', label: 'أعمال إنشائية وموقع'),
  (asset: 'assets/images/cat_supervision.jpg', label: 'فحص ومعاينة ميدانية'),
  (asset: 'assets/images/cat_MEP.jpg', label: 'تأسيسات سباكة وكهرباء'),
  (asset: 'assets/images/cat_finishing.jpg', label: 'تشطيبات نهائية ومواد'),
];

const List<String> _kReviewQualityTags = <String>[
  'الالتزام بالوقت',
  'جودة التنفيذ',
  'وضوح التواصل',
  'احترافية التعامل',
  'الالتزام بنطاق العقد',
];

/// مساحة المشروع النشط المشتركة (الشاشات `12–14`) على طراز Houzz Pro (`M02`, `M15`, `06`, `09`):
/// - متابعة المراحل التنفيذية `0–100%` والصور الميدانية المؤرخة.
/// - تسليم واستلام المراحل (`استلمت المرحلة` / `أطلب تصحيحاً`).
/// - ملاحق التغيير المعتمدة من الطرفين (`Change Agreements`).
/// - إغلاق المشروع، طلب الإنهاء بالتراضي، تصعيد خلاف للإدارة، وتقييم ما بعد العقد مع رد رسمي واحد.
class ActiveProjectWorkspaceScreen extends StatefulWidget {
  const ActiveProjectWorkspaceScreen({
    required this.requestId,
    required this.requestsRepository,
    required this.asPro,
    required this.viewerName,
    this.viewerEmail = '',
    this.onOpenChat,
    super.key,
  });

  final String requestId;
  final ServiceRequestsRepository requestsRepository;
  final bool asPro;
  final String viewerName;
  final String viewerEmail;
  final VoidCallback? onOpenChat;

  @override
  State<ActiveProjectWorkspaceScreen> createState() =>
      _ActiveProjectWorkspaceScreenState();
}

class _ActiveProjectWorkspaceScreenState
    extends State<ActiveProjectWorkspaceScreen> {
  _WorkspaceSectionTab _selectedTab = _WorkspaceSectionTab.stages;
  final Set<String> _expandedStageIds = <String>{};
  String? _photoFilterStageId;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ScaffoldMessenger.maybeOf(context)?.hideCurrentSnackBar();
    });
  }

  String _formatDate(DateTime? dt) {
    if (dt == null) return '—';
    final y = dt.year.toString().padLeft(4, '0');
    final m = dt.month.toString().padLeft(2, '0');
    final d = dt.day.toString().padLeft(2, '0');
    return '$y/$m/$d';
  }

  String _formatDateTime(DateTime dt) {
    final h = dt.hour.toString().padLeft(2, '0');
    final m = dt.minute.toString().padLeft(2, '0');
    return '${_formatDate(dt)} $h:$m';
  }

  String _formatAmount(double amount, OfferCurrency currency) {
    final rounded = amount.round();
    final isNeg = rounded < 0;
    final digits = rounded.abs().toString();
    final buf = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      final posFromEnd = digits.length - i;
      buf.write(digits[i]);
      if (posFromEnd > 1 && posFromEnd % 3 == 1) {
        buf.write(',');
      }
    }
    return '${isNeg ? '-' : ''}${buf.toString()} ${currency.symbol}';
  }

  void _showToast(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: BunyanColors.proCharcoal,
          content: Text(
            message,
            style: const TextStyle(color: Colors.white, fontSize: 12.6),
          ),
        ),
      );
  }

  void _openContractDoc() {
    Navigator.of(context).push(
      BunyanPageRoute<void>(
        style: BunyanTransitionStyle.slideDirectional,
        builder: (ctx) => ContractAgreementScreen(
          requestId: widget.requestId,
          requestsRepository: widget.requestsRepository,
          asPro: widget.asPro,
          viewerName: widget.viewerName,
          viewerEmail: widget.viewerEmail,
        ),
      ),
    );
  }

  void _openFullScreenPhoto(
    StagePhotoRecord photo, {
    required int stageSequence,
    required String stageName,
    required String authorName,
    required String notes,
  }) {
    Navigator.of(context).push(
      BunyanPageRoute<void>(
        style: BunyanTransitionStyle.slideUpModal,
        fullscreenDialog: true,
        builder: (ctx) => _FullScreenSitePhotoViewer(
          photo: photo,
          stageLabel: 'المرحلة $stageSequence — $stageName',
          authorName: authorName,
          notes: notes,
          timestamp: _formatDateTime(photo.capturedAt),
        ),
      ),
    );
  }

  Future<void> _openStageUpdateSheet(
    ServiceRequest req,
    ProjectStageRecord stage,
  ) async {
    HapticFeedback.selectionClick();
    final result = await showModalBottomSheet<_StageUpdateSheetResult>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (sheetCtx) => _StageProgressUpdateSheet(stage: stage),
    );
    if (result == null || !mounted) return;

    final updated = widget.requestsRepository.submitStageProgressUpdate(
      requestId: req.id,
      stageId: stage.stageId,
      proName: widget.viewerName,
      progressPercent: result.progressPercent,
      notes: result.notes,
      photos: result.photos,
    );
    if (updated != null) {
      _showToast(
        result.progressPercent >= 100
            ? 'تم رفع المرحلة ${stage.sequenceNo} بنسبة 100% وإرسال طلب الاستلام للمالك.'
            : 'تم حفظ تحديث المرحلة ${stage.sequenceNo} بنسبة ${result.progressPercent}%.',
      );
    }
  }

  Future<void> _acceptStageHandover(
    ServiceRequest req,
    ProjectStageRecord stage,
  ) async {
    HapticFeedback.mediumImpact();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dlgCtx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        title: const Text(
          'تأكيد استلام المرحلة',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w800,
            color: BunyanColors.proCharcoal,
          ),
        ),
        content: SingleChildScrollView(
          child: Text(
            'هل تمت معاينة أعمال المرحلة ${stage.sequenceNo} «${stage.name}» والموافقة على اعتماد استلامها رسمياً؟',
            style: const TextStyle(
              fontSize: 13.2,
              height: 1.55,
              color: BunyanColors.inkPrimary,
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dlgCtx).pop(false),
            child: const Text('تراجع'),
          ),
          FilledButton(
            key: const ValueKey<String>('confirm_accept_handover_dialog_btn'),
            style: FilledButton.styleFrom(
              backgroundColor: BunyanColors.proEmerald,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            onPressed: () => Navigator.of(dlgCtx).pop(true),
            child: const Text(
              'نعم، استلمت المرحلة',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    final updated = widget.requestsRepository.respondToStageHandover(
      requestId: req.id,
      stageId: stage.stageId,
      ownerName: widget.viewerName,
      accept: true,
    );
    if (updated != null) {
      _showToast(
        updated.allStagesAccepted
            ? 'تم استلام آخر مرحلة! يمكنك الآن إغلاق المشروع وتقييم المهني.'
            : 'تم اعتماد استلام المرحلة ${stage.sequenceNo} وفتح المرحلة التالية.',
      );
    }
  }

  Future<void> _openCorrectionSheet(
    ServiceRequest req,
    ProjectStageRecord stage,
  ) async {
    final result = await showModalBottomSheet<_CorrectionSheetResult>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (sheetCtx) => _RequestStageCorrectionSheet(stage: stage),
    );
    if (result == null || !mounted) return;

    final updated = widget.requestsRepository.respondToStageHandover(
      requestId: req.id,
      stageId: stage.stageId,
      ownerName: widget.viewerName,
      accept: false,
      notes: result.notes,
      defectPhoto: result.defectPhoto,
    );
    if (updated != null) {
      _showToast('تم إرسال طلب التصحيح إلى مقدّم الخدمة وإعادة فتح المرحلة.');
    }
  }

  Future<void> _openCreateChangeAgreementSheet(
    ServiceRequest req,
    ProjectContract contract,
    PriceOffer offer,
  ) async {
    final result = await showModalBottomSheet<_ChangeAgreementSheetResult>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (sheetCtx) => _CreateChangeAgreementSheet(
        currency: offer.currency,
        currentEffectiveTotal: offer.totalAmount + contract.approvedPriceDelta,
        nextSequenceNumber: contract.changeAgreements.length + 1,
      ),
    );
    if (result == null || !mounted) return;

    final updated = widget.requestsRepository.requestChangeAgreement(
      requestId: req.id,
      asPro: widget.asPro,
      requesterName: widget.viewerName,
      reason: result.reason,
      scopeDeltaText: result.scopeDeltaText,
      priceDelta: result.priceDelta,
      durationDeltaDays: result.durationDeltaDays,
    );
    if (updated != null) {
      setState(() => _selectedTab = _WorkspaceSectionTab.addenda);
      _showToast(
        'تم إرسال طلب ملحق التغيير — بانتظار موافقة الطرف الثاني لاعتماده.',
      );
    }
  }

  Future<void> _openGovernanceSheet({
    required ServiceRequest req,
    required bool isDispute,
  }) async {
    final result = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (sheetCtx) => _ContractGovernanceActionSheet(
        isDispute: isDispute,
      ),
    );
    if (result == null || !mounted) return;

    if (isDispute) {
      final updated = widget.requestsRepository.openContractDispute(
        requestId: req.id,
        asPro: widget.asPro,
        openerName: widget.viewerName,
        reason: result,
      );
      if (updated != null) {
        _showToast('تم رفع الخلاف لإدارة بُنيان وتجميد إجراءات الإغلاق مؤقتاً.');
      }
    } else {
      final updated = widget.requestsRepository.requestMutualTermination(
        requestId: req.id,
        asPro: widget.asPro,
        requesterName: widget.viewerName,
        reason: result,
      );
      if (updated != null) {
        _showToast(
          'تم إرسال طلب الإنهاء بالتراضي — بانتظار تأكيد الطرف الثاني.',
        );
      }
    }
  }

  Future<void> _closeProjectAndOpenReview(ServiceRequest req) async {
    final closed = widget.requestsRepository.closeCompletedContract(
      requestId: req.id,
      ownerName: widget.viewerName,
    );
    if (closed == null || !mounted) return;
    _showToast('تم إغلاق المشروع بنجاح كمكتمل!');
    await _openReviewSheet(req);
  }

  Future<void> _openReviewSheet(ServiceRequest req) async {
    final result = await showModalBottomSheet<_ReviewSheetResult>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (sheetCtx) => _PostContractReviewSheet(
        proName: req.acceptedOffer?.proName ?? 'مقدّم الخدمة',
      ),
    );
    if (result == null || !mounted) return;

    final updated = widget.requestsRepository.submitContractReview(
      requestId: req.id,
      reviewerName: widget.viewerName,
      rating: result.rating,
      qualityTags: result.qualityTags,
      comment: result.comment,
    );
    if (updated != null) {
      _showToast('شكراً لك — تم نشر تقييمك الرسمي في ملف المهني العام.');
    }
  }

  Future<void> _openProReplySheet(ServiceRequest req) async {
    final reply = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (sheetCtx) => const _ProReviewReplySheet(),
    );
    if (reply == null || !mounted) return;

    final updated = widget.requestsRepository.replyToContractReview(
      requestId: req.id,
      proName: widget.viewerName,
      reply: reply,
    );
    if (updated != null) {
      _showToast('تم نشر ردّك الرسمي أسفل تقييم العميل بنجاح.');
    }
  }

  (String, Color) _contractStatusPill(ContractStatus status) {
    return switch (status) {
      ContractStatus.active => ('نشط وقيد التنفيذ', BunyanColors.proEmerald),
      ContractStatus.completed => ('مكتمل ومغلق', BunyanColors.proEmerald),
      ContractStatus.disputed => ('متوقف لوجود خلاف', BunyanColors.dangerInk),
      ContractStatus.mutuallyTerminated => (
          'مُنهى بالتراضي',
          BunyanColors.inkHint,
        ),
      _ => ('بانتظار التوقيع', BunyanColors.proAmber),
    };
  }

  (String, Color) _stageVisuals(ProjectStageStatus status) {
    return switch (status) {
      ProjectStageStatus.accepted => ('مستلمة ومعتمدة', BunyanColors.proEmerald),
      ProjectStageStatus.awaitingHandover => (
          'بانتظار استلام المالك',
          BunyanColors.proAmber,
        ),
      ProjectStageStatus.correctionRequested => (
          'مطلوب تصحيح',
          BunyanColors.proTerracotta,
        ),
      ProjectStageStatus.inProgress => ('قيد التنفيذ', BunyanColors.proBlue),
      ProjectStageStatus.pending => ('بانتظار البدء', BunyanColors.inkHint),
    };
  }

  bool _isStageUnlocked(
    ProjectContract contract,
    ProjectStageRecord stage,
  ) {
    if (stage.status == ProjectStageStatus.inProgress ||
        stage.status == ProjectStageStatus.correctionRequested) {
      return true;
    }
    if (stage.status != ProjectStageStatus.pending) return false;
    return !contract.stages.any(
      (s) =>
          s.sequenceNo < stage.sequenceNo &&
          s.status != ProjectStageStatus.accepted,
    );
  }

  ProjectStageRecord? _primaryActionableStage(ProjectContract contract) {
    for (final s in contract.stages) {
      if (s.status == ProjectStageStatus.correctionRequested) return s;
    }
    for (final s in contract.stages) {
      if (s.status == ProjectStageStatus.inProgress) return s;
    }
    for (final s in contract.stages) {
      if (_isStageUnlocked(contract, s)) return s;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.requestsRepository,
      builder: (context, _) {
        final req = widget.requestsRepository.findById(widget.requestId);
        final offer = req?.acceptedOffer;
        final contract = req?.contract;

        if (req == null || offer == null || contract == null) {
          return Scaffold(
            backgroundColor: BunyanColors.proCanvas,
            appBar: AppBar(
              backgroundColor: Colors.white,
              leading: IconButton(
                key: const ValueKey<String>('workspace_back_btn'),
                onPressed: () => Navigator.of(context).pop(),
                icon: const Icon(Icons.arrow_back_rounded),
              ),
              title: const Text('مساحة المشروع'),
            ),
            body: const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'لا يوجد عقد مفعّل لهذا الطلب لعرض مساحة المشروع.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: BunyanColors.inkMuted),
                ),
              ),
            ),
          );
        }

        final isContractActive = contract.status == ContractStatus.active;
        final (statusLabel, statusDot) = _contractStatusPill(contract.status);
        final effectiveTotal = offer.totalAmount + contract.approvedPriceDelta;
        final effectiveDuration =
            offer.durationDays + contract.approvedDurationDeltaDays;
        final counterpartyName = widget.asPro ? req.ownerName : offer.proName;
        final counterpartyRole =
            widget.asPro ? 'صاحب المشروع' : offer.proCategoryTitle;
        final viewerRole = widget.asPro ? 'pro' : 'owner';
        final pendingAddendaForViewer = contract.changeAgreements
            .where(
              (c) =>
                  c.status == ChangeAgreementStatus.pendingCounterparty &&
                  c.requestedByRole != viewerRole,
            )
            .length;
        final allPhotos = contract.allSitePhotos;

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
              key: const ValueKey<String>('workspace_back_btn'),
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
                  req.projectTitle.isNotEmpty ? req.projectTitle : req.workType,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 15.2,
                    fontWeight: FontWeight.w800,
                    color: BunyanColors.proCharcoal,
                  ),
                ),
                Text(
                  '${contract.contractNumber} • ${req.locationLabel}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11.4,
                    color: BunyanColors.inkMuted,
                    fontFeatures: BunyanTypography.tabularNums,
                  ),
                ),
              ],
            ),
            actions: [
              PopupMenuButton<String>(
                key: const ValueKey<String>('workspace_more_actions_btn'),
                tooltip: 'خيارات العقد والمشروع',
                icon: const Icon(
                  Icons.more_horiz_rounded,
                  color: BunyanColors.proCharcoal,
                ),
                color: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                  side: const BorderSide(color: BunyanColors.proBorder),
                ),
                onSelected: (value) {
                  switch (value) {
                    case 'contract':
                      _openContractDoc();
                    case 'change':
                      _openCreateChangeAgreementSheet(req, contract, offer);
                    case 'terminate':
                      _openGovernanceSheet(req: req, isDispute: false);
                    case 'dispute':
                      _openGovernanceSheet(req: req, isDispute: true);
                  }
                },
                itemBuilder: (menuCtx) => <PopupMenuEntry<String>>[
                  if (isContractActive)
                    const PopupMenuItem<String>(
                      value: 'change',
                      child: Row(
                        children: [
                          Icon(
                            Icons.edit_note_rounded,
                            size: 18,
                            color: BunyanColors.proCharcoal,
                          ),
                          SizedBox(width: 8),
                          Text('طلب ملحق تغيير'),
                        ],
                      ),
                    ),
                  const PopupMenuItem<String>(
                    value: 'contract',
                    child: Row(
                      children: [
                        Icon(
                          Icons.description_outlined,
                          size: 18,
                          color: BunyanColors.proCharcoal,
                        ),
                        SizedBox(width: 8),
                        Text('وثيقة العقد ونسخة PDF'),
                      ],
                    ),
                  ),
                  if (isContractActive && contract.pendingTermination == null)
                    const PopupMenuItem<String>(
                      value: 'terminate',
                      child: Row(
                        children: [
                          Icon(
                            Icons.handshake_outlined,
                            size: 18,
                            color: BunyanColors.proAmber,
                          ),
                          SizedBox(width: 8),
                          Text('طلب إنهاء العقد بالتراضي'),
                        ],
                      ),
                    ),
                  if (isContractActive)
                    const PopupMenuItem<String>(
                      value: 'dispute',
                      child: Row(
                        children: [
                          Icon(
                            Icons.flag_outlined,
                            size: 18,
                            color: BunyanColors.dangerInk,
                          ),
                          SizedBox(width: 8),
                          Text(
                            'رفع خلاف لإدارة بُنيان',
                            style: TextStyle(color: BunyanColors.dangerInk),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ],
          ),
          body: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(14, 14, 14, 30),
                children: [
                  // 1. بطاقة الطرف المقابل وإجراءات الوصول السريع (Houzz Pro M02)
                  HouzzSectionCard(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            HouzzClientAvatar(name: counterpartyName, size: 42),
                            const SizedBox(width: 11),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    counterpartyName,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 14.4,
                                      fontWeight: FontWeight.w800,
                                      color: BunyanColors.proCharcoal,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    counterpartyRole,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: BunyanColors.inkMuted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            _CircleToolButton(
                              buttonKey: const ValueKey<String>(
                                'workspace_open_contract_doc_btn',
                              ),
                              icon: Icons.description_outlined,
                              tooltip: 'وثيقة العقد',
                              onTap: _openContractDoc,
                            ),
                            if (widget.onOpenChat != null) ...[
                              const SizedBox(width: 6),
                              _CircleToolButton(
                                buttonKey: const ValueKey<String>(
                                  'workspace_open_chat_btn',
                                ),
                                icon: Icons.chat_bubble_outline_rounded,
                                tooltip: 'المحادثة',
                                onTap: widget.onOpenChat!,
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            const Expanded(
                              child: Text(
                                'ملخص العقد والإنجاز',
                                style: TextStyle(
                                  fontSize: 13.4,
                                  fontWeight: FontWeight.w800,
                                  color: BunyanColors.proCharcoal,
                                ),
                              ),
                            ),
                            HouzzDotPill(
                              label: statusLabel,
                              dotColor: statusDot,
                              fontSize: 11,
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Expanded(
                              child: _WorkspaceKpiBox(
                                label: 'قيمة العقد',
                                value: _formatAmount(
                                  effectiveTotal,
                                  offer.currency,
                                ),
                                note: contract.approvedPriceDelta != 0
                                    ? 'شامل الملاحق'
                                    : offer.coverageType.shortLabel,
                                valueColor: BunyanColors.proCharcoal,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: _WorkspaceKpiBox(
                                label: 'المدة المعتمدة',
                                value: '$effectiveDuration يوماً',
                                note: contract.approvedDurationDeltaDays != 0
                                    ? 'معدّلة بملحق'
                                    : (contract.endDate != null
                                        ? _formatDate(contract.endDate)
                                        : 'تبدأ بالتوقيع'),
                                valueColor: BunyanColors.proCharcoal,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: _WorkspaceKpiBox(
                                label: 'الإنجاز الكلي',
                                value: '${contract.overallProgressPercent}%',
                                note:
                                    '${contract.acceptedStagesCount}/${contract.stages.length} مراحل',
                                valueColor: BunyanColors.proEmerald,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(99),
                          child: LinearProgressIndicator(
                            value: contract.overallProgressPercent / 100.0,
                            minHeight: 6,
                            backgroundColor: BunyanColors.proPillBg,
                            valueColor: AlwaysStoppedAnimation<Color>(
                              contract.status == ContractStatus.disputed
                                  ? BunyanColors.dangerInk
                                  : BunyanColors.proEmerald,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 14),

                  // 2. شريط التنقل الرباعي السريع بأيقونات مربعة ناعمة (Houzz Pro M02)
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: HouzzQuickActionSquircle(
                          actionKey:
                              const ValueKey<String>('workspace_tab_stages'),
                          icon: Icons.view_timeline_outlined,
                          label: 'المراحل',
                          selected:
                              _selectedTab == _WorkspaceSectionTab.stages,
                          onTap: () => setState(
                            () => _selectedTab = _WorkspaceSectionTab.stages,
                          ),
                        ),
                      ),
                      Expanded(
                        child: HouzzQuickActionSquircle(
                          actionKey:
                              const ValueKey<String>('workspace_tab_photos'),
                          icon: Icons.photo_library_outlined,
                          label: 'السجل المصوّر',
                          badgeCount: allPhotos.isNotEmpty
                              ? allPhotos.length
                              : null,
                          selected:
                              _selectedTab == _WorkspaceSectionTab.photos,
                          onTap: () => setState(
                            () => _selectedTab = _WorkspaceSectionTab.photos,
                          ),
                        ),
                      ),
                      Expanded(
                        child: HouzzQuickActionSquircle(
                          actionKey:
                              const ValueKey<String>('workspace_tab_addenda'),
                          icon: Icons.edit_document,
                          label: 'الملاحق',
                          badgeCount: pendingAddendaForViewer > 0
                              ? pendingAddendaForViewer
                              : null,
                          selected:
                              _selectedTab == _WorkspaceSectionTab.addenda,
                          onTap: () => setState(
                            () => _selectedTab = _WorkspaceSectionTab.addenda,
                          ),
                        ),
                      ),
                      Expanded(
                        child: HouzzQuickActionSquircle(
                          actionKey:
                              const ValueKey<String>('workspace_tab_activity'),
                          icon: Icons.history_rounded,
                          label: 'السجل الزمني',
                          selected:
                              _selectedTab == _WorkspaceSectionTab.activity,
                          onTap: () => setState(
                            () => _selectedTab = _WorkspaceSectionTab.activity,
                          ),
                        ),
                      ),
                    ],
                  ),

                  // 3. لافتات الحوكمة والإغلاق والتقييم السياقية
                  if (contract.status == ContractStatus.disputed) ...[
                    const SizedBox(height: 14),
                    _DisputeFrozenBanner(
                      dispute: contract.disputes.isNotEmpty
                          ? contract.disputes.last
                          : null,
                      formatDateTime: _formatDateTime,
                    ),
                  ],

                  if (contract.pendingTermination != null &&
                      isContractActive) ...[
                    const SizedBox(height: 14),
                    _PendingTerminationBanner(
                      termination: contract.pendingTermination!,
                      isCounterparty:
                          contract.pendingTermination!.requestedByRole !=
                              viewerRole,
                      onApprove: () {
                        final res = widget.requestsRepository
                            .respondToMutualTermination(
                          requestId: req.id,
                          asPro: widget.asPro,
                          responderName: widget.viewerName,
                          approve: true,
                        );
                        if (res != null) {
                          _showToast('تم اعتماد إنهاء العقد بالتراضي.');
                        }
                      },
                      onReject: () {
                        final res = widget.requestsRepository
                            .respondToMutualTermination(
                          requestId: req.id,
                          asPro: widget.asPro,
                          responderName: widget.viewerName,
                          approve: false,
                        );
                        if (res != null) {
                          _showToast(
                            'تم رفض طلب الإنهاء وبقي العقد نشطاً ومستمراً.',
                          );
                        }
                      },
                    ),
                  ],

                  if (contract.canOwnerCloseNaturally && !widget.asPro) ...[
                    const SizedBox(height: 14),
                    _AllStagesCompletedCard(
                      stagesCount: contract.stages.length,
                      onCloseAndReview: () => _closeProjectAndOpenReview(req),
                    ),
                  ],

                  if (contract.review != null ||
                      (contract.isEligibleForReview && !widget.asPro)) ...[
                    const SizedBox(height: 14),
                    _ReviewSectionCard(
                      contract: contract,
                      asPro: widget.asPro,
                      formatDate: _formatDate,
                      onWriteReview: () => _openReviewSheet(req),
                      onReplyReview: () => _openProReplySheet(req),
                    ),
                  ],

                  const SizedBox(height: 14),

                  // 4. محتوى التبويب النشط
                  switch (_selectedTab) {
                    _WorkspaceSectionTab.stages => _buildStagesTab(
                        req: req,
                        contract: contract,
                        offer: offer,
                        allPhotos: allPhotos,
                        isContractActive: isContractActive,
                      ),
                    _WorkspaceSectionTab.photos => _buildPhotosTab(
                        contract: contract,
                        allPhotos: allPhotos,
                      ),
                    _WorkspaceSectionTab.addenda => _buildAddendaTab(
                        req: req,
                        contract: contract,
                        offer: offer,
                        isContractActive: isContractActive,
                        viewerRole: viewerRole,
                      ),
                    _WorkspaceSectionTab.activity =>
                      _buildActivityTab(contract),
                  },
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildStagesTab({
    required ServiceRequest req,
    required ProjectContract contract,
    required PriceOffer offer,
    required List<
            ({
              StagePhotoRecord photo,
              String stageId,
              int stageSequence,
              String stageName,
              String authorName,
              String notes,
            })>
        allPhotos,
    required bool isContractActive,
  }) {
    final actionableStage = _primaryActionableStage(contract);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // شريط الصور الميدانية المؤرخة (مستلهم من Houzz Pro M02 Files strip)
        HouzzSectionCard(
          title: 'الصور الميدانية المؤرخة (${allPhotos.length})',
          trailing: allPhotos.isNotEmpty
              ? TextButton(
                  style: TextButton.styleFrom(
                    foregroundColor: BunyanColors.proCharcoal,
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  onPressed: () =>
                      setState(() => _selectedTab = _WorkspaceSectionTab.photos),
                  child: const Text(
                    'عرض الكل',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                  ),
                )
              : null,
          child: SizedBox(
            height: 82,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                if (widget.asPro &&
                    isContractActive &&
                    actionableStage != null) ...[
                  InkWell(
                    key: const ValueKey<String>('quick_add_stage_photo_tile'),
                    borderRadius: BorderRadius.circular(10),
                    onTap: () => _openStageUpdateSheet(req, actionableStage),
                    child: Container(
                      width: 82,
                      decoration: BoxDecoration(
                        color: BunyanColors.proTileBg,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: BunyanColors.proBorder,
                          width: 1.2,
                        ),
                      ),
                      child: const Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.add_a_photo_outlined,
                            size: 20,
                            color: BunyanColors.proCharcoal,
                          ),
                          SizedBox(height: 5),
                          Text(
                            'إضافة تحديث',
                            style: TextStyle(
                              fontSize: 10.6,
                              fontWeight: FontWeight.w700,
                              color: BunyanColors.proCharcoal,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                ],
                if (allPhotos.isEmpty)
                  Container(
                    width: 220,
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    decoration: BoxDecoration(
                      color: BunyanColors.proTileBg,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: BunyanColors.proBorder),
                    ),
                    alignment: Alignment.centerRight,
                    child: const Text(
                      'ستظهر هنا صور الإنجاز الميدانية المؤرخة لكل مرحلة فور رفعها.',
                      style: TextStyle(
                        fontSize: 11.8,
                        height: 1.4,
                        color: BunyanColors.inkMuted,
                      ),
                    ),
                  )
                else
                  for (final entry in allPhotos) ...[
                    InkWell(
                      borderRadius: BorderRadius.circular(10),
                      onTap: () => _openFullScreenPhoto(
                        entry.photo,
                        stageSequence: entry.stageSequence,
                        stageName: entry.stageName,
                        authorName: entry.authorName,
                        notes: entry.notes,
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: SizedBox(
                          width: 82,
                          height: 82,
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              Image.asset(
                                entry.photo.assetPath,
                                fit: BoxFit.cover,
                              ),
                              Positioned(
                                left: 0,
                                right: 0,
                                bottom: 0,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 5,
                                    vertical: 3,
                                  ),
                                  color: Colors.black.withValues(alpha: 0.62),
                                  child: Text(
                                    'م${entry.stageSequence} • ${_formatDate(entry.photo.capturedAt).substring(5)}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 9.4,
                                      fontWeight: FontWeight.w700,
                                      color: Colors.white,
                                      fontFeatures:
                                          BunyanTypography.tabularNums,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                  ],
              ],
            ),
          ),
        ),

        const SizedBox(height: 12),

        // بطاقات المراحل التنفيذية
        HouzzSectionCard(
          title: 'المراحل التنفيذية (${contract.stages.length})',
          trailing: Text(
            '${contract.acceptedStagesCount} مستلمة',
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: BunyanColors.proEmerald,
              fontFeatures: BunyanTypography.tabularNums,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var i = 0; i < contract.stages.length; i++) ...[
                _buildStageCard(
                  req: req,
                  contract: contract,
                  offer: offer,
                  stage: contract.stages[i],
                  isContractActive: isContractActive,
                ),
                if (i != contract.stages.length - 1) const SizedBox(height: 10),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildStageCard({
    required ServiceRequest req,
    required ProjectContract contract,
    required PriceOffer offer,
    required ProjectStageRecord stage,
    required bool isContractActive,
  }) {
    final (stLabel, stColor) = _stageVisuals(stage.status);
    final isUnlocked = _isStageUnlocked(contract, stage);
    final canProUpdate = widget.asPro &&
        isContractActive &&
        (stage.status == ProjectStageStatus.inProgress ||
            stage.status == ProjectStageStatus.correctionRequested ||
            isUnlocked);
    final canOwnerDecide = !widget.asPro &&
        isContractActive &&
        stage.status == ProjectStageStatus.awaitingHandover;
    final isExpanded = _expandedStageIds.contains(stage.stageId);
    final latestUpdate = stage.updates.isNotEmpty ? stage.updates.last : null;

    return HouzzStripeTile(
      tileKey: ValueKey<String>('stage_card_${stage.stageId}'),
      stripeColor: stColor,
      backgroundColor: BunyanColors.proTileBg,
      padding: const EdgeInsets.all(13),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 26,
                height: 26,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(7),
                  border: Border.all(color: BunyanColors.proBorder),
                ),
                alignment: Alignment.center,
                child: Text(
                  '${stage.sequenceNo}',
                  style: const TextStyle(
                    fontSize: 12.2,
                    fontWeight: FontWeight.w800,
                    color: BunyanColors.proCharcoal,
                    fontFeatures: BunyanTypography.tabularNums,
                  ),
                ),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      stage.name,
                      style: const TextStyle(
                        fontSize: 13.8,
                        fontWeight: FontWeight.w800,
                        color: BunyanColors.proCharcoal,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      children: [
                        Text(
                          '${stage.percentage}% من العقد',
                          style: const TextStyle(
                            fontSize: 11.4,
                            color: BunyanColors.inkMuted,
                            fontFeatures: BunyanTypography.tabularNums,
                          ),
                        ),
                        Text(
                          _formatAmount(stage.amount, offer.currency),
                          style: const TextStyle(
                            fontSize: 11.4,
                            fontWeight: FontWeight.w700,
                            color: BunyanColors.proCharcoal,
                            fontFeatures: BunyanTypography.tabularNums,
                          ),
                        ),
                        Text(
                          '${stage.estimatedDays} يوم',
                          style: const TextStyle(
                            fontSize: 11.4,
                            color: BunyanColors.inkMuted,
                            fontFeatures: BunyanTypography.tabularNums,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              HouzzDotPill(
                label: stLabel,
                dotColor: stColor,
                backgroundColor: Colors.white,
                fontSize: 10.6,
              ),
            ],
          ),

          const SizedBox(height: 10),

          Row(
            children: [
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(99),
                  child: LinearProgressIndicator(
                    value: stage.progress / 100.0,
                    minHeight: 5,
                    backgroundColor: Colors.white,
                    valueColor: AlwaysStoppedAnimation<Color>(stColor),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '${stage.progress}%',
                style: const TextStyle(
                  fontSize: 11.8,
                  fontWeight: FontWeight.w800,
                  color: BunyanColors.proCharcoal,
                  fontFeatures: BunyanTypography.tabularNums,
                ),
              ),
            ],
          ),

          if (stage.status == ProjectStageStatus.correctionRequested &&
              (stage.correctionNotes?.isNotEmpty ?? false)) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: BunyanColors.accent100,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: BunyanColors.proTerracotta.withValues(alpha: 0.35),
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.build_outlined,
                    size: 16,
                    color: BunyanColors.accent700,
                  ),
                  const SizedBox(width: 7),
                  Expanded(
                    child: Text(
                      'ملاحظة التصحيح المطلوبة من المالك: ${stage.correctionNotes}',
                      style: const TextStyle(
                        fontSize: 12,
                        height: 1.45,
                        fontWeight: FontWeight.w600,
                        color: BunyanColors.accent700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],

          if (latestUpdate != null) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: BunyanColors.proBorder),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${latestUpdate.updateType.label} • ${latestUpdate.authorName}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 11.4,
                            fontWeight: FontWeight.w700,
                            color: BunyanColors.proCharcoal,
                          ),
                        ),
                      ),
                      Text(
                        _formatDateTime(latestUpdate.createdAt),
                        style: const TextStyle(
                          fontSize: 10.6,
                          color: BunyanColors.inkHint,
                          fontFeatures: BunyanTypography.tabularNums,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    latestUpdate.notes,
                    style: const TextStyle(
                      fontSize: 12.2,
                      height: 1.45,
                      color: BunyanColors.inkPrimary,
                    ),
                  ),
                  if (latestUpdate.photos.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        for (final p in latestUpdate.photos)
                          InkWell(
                            borderRadius: BorderRadius.circular(6),
                            onTap: () => _openFullScreenPhoto(
                              p,
                              stageSequence: stage.sequenceNo,
                              stageName: stage.name,
                              authorName: latestUpdate.authorName,
                              notes: latestUpdate.notes,
                            ),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(6),
                              child: Image.asset(
                                p.assetPath,
                                width: 52,
                                height: 52,
                                fit: BoxFit.cover,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ],

          if (stage.updates.length > 1) ...[
            const SizedBox(height: 6),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton.icon(
                style: TextButton.styleFrom(
                  foregroundColor: BunyanColors.inkMuted,
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  minimumSize: const Size(0, 30),
                ),
                onPressed: () {
                  setState(() {
                    if (isExpanded) {
                      _expandedStageIds.remove(stage.stageId);
                    } else {
                      _expandedStageIds.add(stage.stageId);
                    }
                  });
                },
                icon: Icon(
                  isExpanded
                      ? Icons.keyboard_arrow_up_rounded
                      : Icons.keyboard_arrow_down_rounded,
                  size: 16,
                ),
                label: Text(
                  isExpanded
                      ? 'إخفاء السجل السابق'
                      : 'عرض كل التحديثات (${stage.updates.length})',
                  style: const TextStyle(
                    fontSize: 11.4,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
            if (isExpanded) ...[
              const SizedBox(height: 4),
              for (var u = stage.updates.length - 2; u >= 0; u--) ...[
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Text(
                    '• [${_formatDateTime(stage.updates[u].createdAt)}] ${stage.updates[u].authorName} (${stage.updates[u].progressPercentSnapshot}%): ${stage.updates[u].notes}',
                    style: const TextStyle(
                      fontSize: 11.4,
                      height: 1.4,
                      color: BunyanColors.inkMuted,
                      fontFeatures: BunyanTypography.tabularNums,
                    ),
                  ),
                ),
              ],
            ],
          ],

          if (canProUpdate) ...[
            const SizedBox(height: 10),
            FilledButton.icon(
              key: ValueKey<String>('stage_update_progress_btn_${stage.stageId}'),
              style: FilledButton.styleFrom(
                backgroundColor:
                    stage.status == ProjectStageStatus.correctionRequested
                        ? BunyanColors.proTerracotta
                        : BunyanColors.proCharcoal,
                foregroundColor: Colors.white,
                minimumSize: const Size(double.infinity, 40),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              onPressed: () => _openStageUpdateSheet(req, stage),
              icon: const Icon(Icons.add_a_photo_outlined, size: 17),
              label: Text(
                stage.status == ProjectStageStatus.correctionRequested
                    ? 'إرسال تحديث التصحيح وإعادة التسليم'
                    : 'تحديث التقدم وإرفاق صور',
                style: const TextStyle(
                  fontSize: 12.6,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],

          if (canOwnerDecide) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    key: ValueKey<String>(
                      'stage_request_correction_btn_${stage.stageId}',
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: BunyanColors.accent700,
                      backgroundColor: Colors.white,
                      minimumSize: const Size(0, 40),
                      side: BorderSide(
                        color: BunyanColors.proTerracotta.withValues(alpha: 0.5),
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    onPressed: () => _openCorrectionSheet(req, stage),
                    icon: const Icon(Icons.build_outlined, size: 16),
                    label: const Text(
                      'أطلب تصحيحاً',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12.2,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: FilledButton.icon(
                    key: ValueKey<String>(
                      'stage_accept_handover_btn_${stage.stageId}',
                    ),
                    style: FilledButton.styleFrom(
                      backgroundColor: BunyanColors.proEmerald,
                      foregroundColor: Colors.white,
                      minimumSize: const Size(0, 40),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    onPressed: () => _acceptStageHandover(req, stage),
                    icon: const Icon(Icons.check_circle_outline_rounded, size: 16),
                    label: const Text(
                      'استلمت المرحلة',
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
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildPhotosTab({
    required ProjectContract contract,
    required List<
            ({
              StagePhotoRecord photo,
              String stageId,
              int stageSequence,
              String stageName,
              String authorName,
              String notes,
            })>
        allPhotos,
  }) {
    final filtered = _photoFilterStageId == null
        ? allPhotos
        : allPhotos
            .where((entry) => entry.stageId == _photoFilterStageId)
            .toList();

    return HouzzSectionCard(
      title: 'السجل الميداني المصوّر (${filtered.length})',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (contract.stages.isNotEmpty) ...[
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  ChoiceChip(
                    label: const Text('الكل'),
                    selected: _photoFilterStageId == null,
                    onSelected: (_) =>
                        setState(() => _photoFilterStageId = null),
                  ),
                  const SizedBox(width: 6),
                  for (final s in contract.stages) ...[
                    ChoiceChip(
                      label: Text('المرحلة ${s.sequenceNo}'),
                      selected: _photoFilterStageId == s.stageId,
                      onSelected: (_) => setState(
                        () => _photoFilterStageId = s.stageId,
                      ),
                    ),
                    const SizedBox(width: 6),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 12),
          ],
          if (filtered.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 24),
              child: Text(
                'لا توجد صور ميدانية مرفوعة في هذا التصنيف بعد.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 12.8,
                  color: BunyanColors.inkMuted,
                ),
              ),
            )
          else
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: 10,
                mainAxisSpacing: 10,
                childAspectRatio: 0.92,
              ),
              itemCount: filtered.length,
              itemBuilder: (context, index) {
                final entry = filtered[index];
                return InkWell(
                  borderRadius: BorderRadius.circular(10),
                  onTap: () => _openFullScreenPhoto(
                    entry.photo,
                    stageSequence: entry.stageSequence,
                    stageName: entry.stageName,
                    authorName: entry.authorName,
                    notes: entry.notes,
                  ),
                  child: Container(
                    decoration: BoxDecoration(
                      color: BunyanColors.proTileBg,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: BunyanColors.proBorder),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(
                          child: Image.asset(
                            entry.photo.assetPath,
                            fit: BoxFit.cover,
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.all(8),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'المرحلة ${entry.stageSequence} • ${entry.photo.caption}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 11.4,
                                  fontWeight: FontWeight.w700,
                                  color: BunyanColors.proCharcoal,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                _formatDateTime(entry.photo.capturedAt),
                                style: const TextStyle(
                                  fontSize: 10.4,
                                  color: BunyanColors.inkHint,
                                  fontFeatures: BunyanTypography.tabularNums,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
        ],
      ),
    );
  }

  Widget _buildAddendaTab({
    required ServiceRequest req,
    required ProjectContract contract,
    required PriceOffer offer,
    required bool isContractActive,
    required String viewerRole,
  }) {
    final effectiveTotal = offer.totalAmount + contract.approvedPriceDelta;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        HouzzSectionCard(
          title: 'ملاحق التغيير على العقد (${contract.changeAgreements.length})',
          trailing: isContractActive
              ? TextButton.icon(
                  key: const ValueKey<String>('open_create_change_btn'),
                  style: TextButton.styleFrom(
                    foregroundColor: BunyanColors.proCharcoal,
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    minimumSize: const Size(0, 32),
                  ),
                  onPressed: () =>
                      _openCreateChangeAgreementSheet(req, contract, offer),
                  icon: const Icon(Icons.add_rounded, size: 17),
                  label: const Text(
                    'طلب ملحق',
                    style: TextStyle(
                      fontSize: 12.2,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                )
              : null,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                padding: const EdgeInsets.all(11),
                decoration: BoxDecoration(
                  color: BunyanColors.proTileBg,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: BunyanColors.proBorder),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: _AddendumSummaryItem(
                        label: 'العقد الأصلي',
                        value: _formatAmount(offer.totalAmount, offer.currency),
                      ),
                    ),
                    Expanded(
                      child: _AddendumSummaryItem(
                        label: 'صافي الملاحق',
                        value: contract.approvedPriceDelta == 0
                            ? '0 ${offer.currency.symbol}'
                            : '${contract.approvedPriceDelta > 0 ? '+' : ''}${_formatAmount(contract.approvedPriceDelta, offer.currency)}',
                        valueColor: contract.approvedPriceDelta > 0
                            ? BunyanColors.proBlue
                            : (contract.approvedPriceDelta < 0
                                ? BunyanColors.proEmerald
                                : BunyanColors.inkMuted),
                      ),
                    ),
                    Expanded(
                      child: _AddendumSummaryItem(
                        label: 'الإجمالي المعدّل',
                        value: _formatAmount(effectiveTotal, offer.currency),
                        valueColor: BunyanColors.proCharcoal,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              if (contract.changeAgreements.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 20),
                  child: Text(
                    'لا توجد ملاحق تغيير مسجّلة. يظل العقد الأصلي محفوظاً كما هو، وأي تعديل مستقبلي يتطلب موافقة الطرفين عبر ملحق مستقل.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 12.5,
                      height: 1.5,
                      color: BunyanColors.inkMuted,
                    ),
                  ),
                )
              else
                for (var i = contract.changeAgreements.length - 1;
                    i >= 0;
                    i--) ...[
                  _buildChangeCard(
                    req: req,
                    offer: offer,
                    item: contract.changeAgreements[i],
                    isContractActive: isContractActive,
                    viewerRole: viewerRole,
                  ),
                  if (i != 0) const SizedBox(height: 10),
                ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildChangeCard({
    required ServiceRequest req,
    required PriceOffer offer,
    required ChangeAgreementRecord item,
    required bool isContractActive,
    required String viewerRole,
  }) {
    final (label, dot) = switch (item.status) {
      ChangeAgreementStatus.approved => (
          'معتمد من الطرفين',
          BunyanColors.proEmerald,
        ),
      ChangeAgreementStatus.rejected => ('مرفوض', BunyanColors.dangerInk),
      ChangeAgreementStatus.pendingCounterparty => (
          item.requestedByRole == viewerRole
              ? 'بانتظار الطرف الثاني'
              : 'بانتظار موافقتك',
          BunyanColors.proAmber,
        ),
    };
    final canRespond = isContractActive &&
        item.status == ChangeAgreementStatus.pendingCounterparty &&
        item.requestedByRole != viewerRole;

    final priceText = item.priceDelta == 0
        ? 'بدون أثر مالي'
        : '${item.priceDelta > 0 ? '+' : ''}${_formatAmount(item.priceDelta, offer.currency)}';
    final durationText = item.durationDeltaDays == 0
        ? 'بدون تغيير بالمدة'
        : '${item.durationDeltaDays > 0 ? '+' : ''}${item.durationDeltaDays} يوم';

    return HouzzStripeTile(
      tileKey: ValueKey<String>('change_card_${item.id}'),
      stripeColor: dot,
      backgroundColor: BunyanColors.proTileBg,
      padding: const EdgeInsets.all(13),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'ملحق تغيير #${item.sequenceNumber} — ${item.reason}',
                  style: const TextStyle(
                    fontSize: 13.6,
                    fontWeight: FontWeight.w800,
                    color: BunyanColors.proCharcoal,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              HouzzDotPill(
                label: label,
                dotColor: dot,
                backgroundColor: Colors.white,
                fontSize: 10.6,
              ),
            ],
          ),
          const SizedBox(height: 5),
          Text(
            'مقدّم من: ${item.requestedByName} • ${_formatDateTime(item.createdAt)}',
            style: const TextStyle(
              fontSize: 11.4,
              color: BunyanColors.inkMuted,
              fontFeatures: BunyanTypography.tabularNums,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            item.scopeDeltaText,
            style: const TextStyle(
              fontSize: 12.6,
              height: 1.5,
              color: BunyanColors.inkPrimary,
            ),
          ),
          const SizedBox(height: 9),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              HouzzDotPill(
                label: 'الأثر المالي: $priceText',
                dotColor: item.priceDelta > 0
                    ? BunyanColors.proBlue
                    : BunyanColors.proEmerald,
                backgroundColor: Colors.white,
                fontSize: 11,
              ),
              HouzzDotPill(
                label: 'الأثر الزمني: $durationText',
                dotColor: BunyanColors.proAmber,
                backgroundColor: Colors.white,
                fontSize: 11,
              ),
            ],
          ),
          if (canRespond) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    key: ValueKey<String>('reject_change_btn_${item.id}'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: BunyanColors.dangerInk,
                      backgroundColor: Colors.white,
                      minimumSize: const Size(0, 38),
                      side: const BorderSide(color: BunyanColors.dangerBorder),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    onPressed: () {
                      final res =
                          widget.requestsRepository.respondToChangeAgreement(
                        requestId: req.id,
                        changeId: item.id,
                        asPro: widget.asPro,
                        responderName: widget.viewerName,
                        approve: false,
                      );
                      if (res != null) {
                        _showToast('تم رفض الملحق وبقي العقد الأصلي سارياً.');
                      }
                    },
                    child: const Text(
                      'رفض الملحق',
                      style: TextStyle(
                        fontSize: 12.2,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: FilledButton(
                    key: ValueKey<String>('approve_change_btn_${item.id}'),
                    style: FilledButton.styleFrom(
                      backgroundColor: BunyanColors.proEmerald,
                      foregroundColor: Colors.white,
                      minimumSize: const Size(0, 38),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    onPressed: () {
                      final res =
                          widget.requestsRepository.respondToChangeAgreement(
                        requestId: req.id,
                        changeId: item.id,
                        asPro: widget.asPro,
                        responderName: widget.viewerName,
                        approve: true,
                      );
                      if (res != null) {
                        _showToast(
                          'تم اعتماد ملحق التغيير #${item.sequenceNumber} وتحديث ملخص العقد.',
                        );
                      }
                    },
                    child: const Text(
                      'اعتماد الملحق',
                      style: TextStyle(
                        fontSize: 12.2,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildActivityTab(ProjectContract contract) {
    final events = contract.events.reversed.toList();
    return HouzzSectionCard(
      title: 'السجل الزمني للعمليات (${events.length})',
      child: Column(
        children: [
          for (var i = 0; i < events.length; i++)
            _WorkspaceActivityRow(
              event: events[i],
              isLast: i == events.length - 1,
              timestamp: _formatDateTime(events[i].createdAt),
            ),
        ],
      ),
    );
  }
}

class _CircleToolButton extends StatelessWidget {
  const _CircleToolButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
    this.buttonKey,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;
  final Key? buttonKey;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        key: buttonKey,
        borderRadius: BorderRadius.circular(10),
        onTap: onTap,
        child: Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            color: BunyanColors.proSquircleBg,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: BunyanColors.proBorder),
          ),
          alignment: Alignment.center,
          child: Icon(icon, size: 18, color: BunyanColors.proCharcoal),
        ),
      ),
    );
  }
}

class _WorkspaceKpiBox extends StatelessWidget {
  const _WorkspaceKpiBox({
    required this.label,
    required this.value,
    required this.note,
    required this.valueColor,
  });

  final String label;
  final String value;
  final String note;
  final Color valueColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 10),
      decoration: BoxDecoration(
        color: BunyanColors.proCanvas,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: BunyanColors.proBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 10.6,
              color: BunyanColors.inkMuted,
            ),
          ),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: AlignmentDirectional.centerStart,
            child: Text(
              value,
              style: TextStyle(
                fontSize: 13.8,
                fontWeight: FontWeight.w800,
                color: valueColor,
                fontFeatures: BunyanTypography.tabularNums,
              ),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            note,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 10,
              color: BunyanColors.inkHint,
              fontFeatures: BunyanTypography.tabularNums,
            ),
          ),
        ],
      ),
    );
  }
}

class _AddendumSummaryItem extends StatelessWidget {
  const _AddendumSummaryItem({
    required this.label,
    required this.value,
    this.valueColor = BunyanColors.proCharcoal,
  });

  final String label;
  final String value;
  final Color valueColor;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontSize: 10.4,
            color: BunyanColors.inkMuted,
          ),
        ),
        const SizedBox(height: 3),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: AlignmentDirectional.centerStart,
          child: Text(
            value,
            style: TextStyle(
              fontSize: 12.6,
              fontWeight: FontWeight.w800,
              color: valueColor,
              fontFeatures: BunyanTypography.tabularNums,
            ),
          ),
        ),
      ],
    );
  }
}

class _DisputeFrozenBanner extends StatelessWidget {
  const _DisputeFrozenBanner({
    required this.dispute,
    required this.formatDateTime,
  });

  final ContractDisputeRecord? dispute;
  final String Function(DateTime) formatDateTime;

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const ValueKey<String>('workspace_dispute_banner'),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: BunyanColors.dangerBg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: BunyanColors.dangerBorder),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.flag_rounded,
            size: 20,
            color: BunyanColors.dangerInk,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'العقد متوقف مؤقتاً لوجود خلاف مرفوع لإدارة بُنيان',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: BunyanColors.dangerInk,
                  ),
                ),
                if (dispute != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    'السبب: ${dispute!.reason}\nمقدّم البلاغ: ${dispute!.openedByName} • ${formatDateTime(dispute!.createdAt)}',
                    style: const TextStyle(
                      fontSize: 12,
                      height: 1.45,
                      color: BunyanColors.dangerInk,
                      fontFeatures: BunyanTypography.tabularNums,
                    ),
                  ),
                ],
                const SizedBox(height: 4),
                const Text(
                  'تم تجميد إجراءات الإغلاق والتعديلات مع الاحتفاظ بكامل سجل العقد والصور.',
                  style: TextStyle(
                    fontSize: 11.4,
                    color: BunyanColors.inkPrimary,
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

class _PendingTerminationBanner extends StatelessWidget {
  const _PendingTerminationBanner({
    required this.termination,
    required this.isCounterparty,
    required this.onApprove,
    required this.onReject,
  });

  final MutualTerminationRequest termination;
  final bool isCounterparty;
  final VoidCallback onApprove;
  final VoidCallback onReject;

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const ValueKey<String>('workspace_termination_banner'),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: BunyanColors.warningBg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: BunyanColors.warningBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(
                Icons.handshake_outlined,
                size: 19,
                color: BunyanColors.warningInk,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'طلب إنهاء العقد بالتراضي من ${termination.requestedByName}',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: BunyanColors.warningInk,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 5),
          Text(
            '${termination.reason} — (${termination.acceptedStagesSummary})',
            style: const TextStyle(
              fontSize: 12.2,
              height: 1.45,
              color: BunyanColors.inkPrimary,
            ),
          ),
          if (isCounterparty) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    key: const ValueKey<String>(
                      'reject_mutual_termination_btn',
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: BunyanColors.proCharcoal,
                      backgroundColor: Colors.white,
                      minimumSize: const Size(0, 38),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    onPressed: onReject,
                    child: const Text('رفض ومتابعة العقد'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: FilledButton(
                    key: const ValueKey<String>(
                      'confirm_mutual_termination_btn',
                    ),
                    style: FilledButton.styleFrom(
                      backgroundColor: BunyanColors.warningInk,
                      foregroundColor: Colors.white,
                      minimumSize: const Size(0, 38),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    onPressed: onApprove,
                    child: const Text('تأكيد الإنهاء'),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _AllStagesCompletedCard extends StatelessWidget {
  const _AllStagesCompletedCard({
    required this.stagesCount,
    required this.onCloseAndReview,
  });

  final int stagesCount;
  final VoidCallback onCloseAndReview;

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const ValueKey<String>('all_stages_completed_card'),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: BunyanColors.verifiedBg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: BunyanColors.verifiedBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(
                Icons.task_alt_rounded,
                size: 20,
                color: BunyanColors.verifiedInk,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'تم استلام جميع المراحل ($stagesCount من $stagesCount) بنسبة 100%',
                  style: const TextStyle(
                    fontSize: 13.4,
                    fontWeight: FontWeight.w800,
                    color: BunyanColors.verifiedInk,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          const Text(
            'يمكنك الآن إغلاق المشروع رسمياً وإضافة تقييم تجربتك ليظهر في ملف المهني العام.',
            style: TextStyle(
              fontSize: 12.2,
              height: 1.45,
              color: BunyanColors.inkPrimary,
            ),
          ),
          const SizedBox(height: 11),
          FilledButton.icon(
            key: const ValueKey<String>('close_project_and_review_btn'),
            style: FilledButton.styleFrom(
              backgroundColor: BunyanColors.proEmerald,
              foregroundColor: Colors.white,
              minimumSize: const Size(double.infinity, 42),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            onPressed: onCloseAndReview,
            icon: const Icon(Icons.star_outline_rounded, size: 18),
            label: const Text(
              'إغلاق المشروع وتقييم المهني',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
    );
  }
}

class _ReviewSectionCard extends StatelessWidget {
  const _ReviewSectionCard({
    required this.contract,
    required this.asPro,
    required this.formatDate,
    required this.onWriteReview,
    required this.onReplyReview,
  });

  final ProjectContract contract;
  final bool asPro;
  final String Function(DateTime?) formatDate;
  final VoidCallback onWriteReview;
  final VoidCallback onReplyReview;

  @override
  Widget build(BuildContext context) {
    final review = contract.review;
    if (review == null) {
      return HouzzSectionCard(
        key: const ValueKey<String>('contract_verified_review_card'),
        title: 'تقييم التجربة بعد إغلاق العقد',
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'أُغلق هذا العقد بنجاح — شارك تقييمك لمساعدة الملاك الآخرين في اختيار المهني المناسب.',
              style: TextStyle(
                fontSize: 12.4,
                height: 1.5,
                color: BunyanColors.inkMuted,
              ),
            ),
            const SizedBox(height: 10),
            FilledButton.icon(
              key: const ValueKey<String>('open_post_contract_review_btn'),
              style: FilledButton.styleFrom(
                backgroundColor: BunyanColors.proCharcoal,
                foregroundColor: Colors.white,
                minimumSize: const Size(double.infinity, 42),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              onPressed: onWriteReview,
              icon: const Icon(Icons.rate_review_outlined, size: 18),
              label: const Text(
                'إضافة تقييم التجربة للمهني',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
      );
    }

    return HouzzSectionCard(
      key: const ValueKey<String>('contract_verified_review_card'),
      title: 'تقييم العقد المكتمل',
      trailing: const HouzzDotPill(
        label: 'عميل متعاقد عبر بُنيان',
        dotColor: BunyanColors.proEmerald,
        fontSize: 10.6,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              for (var s = 1; s <= 5; s++)
                Icon(
                  s <= review.rating
                      ? Icons.star_rounded
                      : Icons.star_border_rounded,
                  size: 19,
                  color: BunyanColors.starGold,
                ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  '${review.reviewerName} • ${formatDate(review.createdAt)}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11.8,
                    color: BunyanColors.inkMuted,
                    fontFeatures: BunyanTypography.tabularNums,
                  ),
                ),
              ),
            ],
          ),
          if (review.qualityTags.isNotEmpty) ...[
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final tag in review.qualityTags)
                  HouzzDotPill(
                    label: tag,
                    dotColor: BunyanColors.proBlue,
                    fontSize: 10.6,
                  ),
              ],
            ),
          ],
          const SizedBox(height: 8),
          Text(
            review.comment,
            style: const TextStyle(
              fontSize: 13,
              height: 1.5,
              color: BunyanColors.inkPrimary,
            ),
          ),
          if (review.proReply != null) ...[
            const SizedBox(height: 10),
            HouzzStripeTile(
              stripeColor: BunyanColors.proCharcoal,
              backgroundColor: BunyanColors.proTileBg,
              padding: const EdgeInsets.all(11),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'رد مقدّم الخدمة • ${formatDate(review.proRepliedAt)}',
                    style: const TextStyle(
                      fontSize: 11.4,
                      fontWeight: FontWeight.w800,
                      color: BunyanColors.proCharcoal,
                      fontFeatures: BunyanTypography.tabularNums,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    review.proReply!,
                    style: const TextStyle(
                      fontSize: 12.4,
                      height: 1.45,
                      color: BunyanColors.inkPrimary,
                    ),
                  ),
                ],
              ),
            ),
          ] else if (asPro) ...[
            const SizedBox(height: 10),
            OutlinedButton.icon(
              key: const ValueKey<String>('pro_reply_review_btn'),
              style: OutlinedButton.styleFrom(
                foregroundColor: BunyanColors.proCharcoal,
                minimumSize: const Size(double.infinity, 40),
                side: const BorderSide(color: BunyanColors.proBorder),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              onPressed: onReplyReview,
              icon: const Icon(Icons.reply_rounded, size: 17),
              label: const Text(
                'إضافة رد رسمي على التقييم',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _WorkspaceActivityRow extends StatelessWidget {
  const _WorkspaceActivityRow({
    required this.event,
    required this.isLast,
    required this.timestamp,
  });

  final ContractAuditEvent event;
  final bool isLast;
  final String timestamp;

  @override
  Widget build(BuildContext context) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 22,
            child: Column(
              children: [
                const SizedBox(height: 4),
                Container(
                  width: 9,
                  height: 9,
                  decoration: const BoxDecoration(
                    color: BunyanColors.proCharcoal,
                    shape: BoxShape.circle,
                  ),
                ),
                if (!isLast)
                  Expanded(
                    child: Container(
                      width: 1.5,
                      margin: const EdgeInsets.symmetric(vertical: 3),
                      color: BunyanColors.proBorder,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: isLast ? 4 : 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    event.title,
                    style: const TextStyle(
                      fontSize: 12.8,
                      fontWeight: FontWeight.w700,
                      color: BunyanColors.proCharcoal,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${event.actorName} • $timestamp',
                    style: const TextStyle(
                      fontSize: 11.2,
                      color: BunyanColors.inkHint,
                      fontFeatures: BunyanTypography.tabularNums,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FullScreenSitePhotoViewer extends StatelessWidget {
  const _FullScreenSitePhotoViewer({
    required this.photo,
    required this.stageLabel,
    required this.authorName,
    required this.notes,
    required this.timestamp,
  });

  final StagePhotoRecord photo;
  final String stageLabel;
  final String authorName;
  final String notes;
  final String timestamp;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        leading: IconButton(
          onPressed: () => Navigator.of(context).pop(),
          icon: const Icon(Icons.close_rounded),
        ),
        title: Text(
          stageLabel,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 14, color: Colors.white),
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: InteractiveViewer(
              minScale: 1.0,
              maxScale: 4.0,
              child: Center(
                child: Image.asset(
                  photo.assetPath,
                  fit: BoxFit.contain,
                ),
              ),
            ),
          ),
          SafeArea(
            top: false,
            child: Container(
              width: double.infinity,
              color: const Color(0xFF121214),
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    photo.caption,
                    style: const TextStyle(
                      fontSize: 13.8,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '$authorName • $timestamp',
                    style: const TextStyle(
                      fontSize: 11.6,
                      color: Color(0xFFB5B5BE),
                      fontFeatures: BunyanTypography.tabularNums,
                    ),
                  ),
                  if (notes.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(
                      notes,
                      style: const TextStyle(
                        fontSize: 12.2,
                        height: 1.45,
                        color: Color(0xFFE4E4E7),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StageUpdateSheetResult {
  const _StageUpdateSheetResult({
    required this.progressPercent,
    required this.notes,
    required this.photos,
  });

  final int progressPercent;
  final String notes;
  final List<StagePhotoRecord> photos;
}

class _StageProgressUpdateSheet extends StatefulWidget {
  const _StageProgressUpdateSheet({required this.stage});

  final ProjectStageRecord stage;

  @override
  State<_StageProgressUpdateSheet> createState() =>
      _StageProgressUpdateSheetState();
}

class _StageProgressUpdateSheetState extends State<_StageProgressUpdateSheet> {
  late int _percent;
  late final TextEditingController _notesController;
  final Set<int> _selectedPhotoIndices = <int>{};

  @override
  void initState() {
    super.initState();
    _percent = widget.stage.progress > 0 ? widget.stage.progress : 50;
    _notesController = TextEditingController();
  }

  @override
  void dispose() {
    _notesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(18, 12, 18, 18 + bottomInset),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'تحديث المرحلة ${widget.stage.sequenceNo}: ${widget.stage.name}',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 15.2,
                      fontWeight: FontWeight.w800,
                      color: BunyanColors.proCharcoal,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'نسبة الإنجاز الحالية',
                    style: TextStyle(
                      fontSize: 12.8,
                      fontWeight: FontWeight.w700,
                      color: BunyanColors.proCharcoal,
                    ),
                  ),
                ),
                Text(
                  '$_percent%',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: BunyanColors.proEmerald,
                    fontFeatures: BunyanTypography.tabularNums,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final pct in const <int>[25, 50, 75, 100])
                  ChoiceChip(
                    key: ValueKey<String>('stage_pct_chip_$pct'),
                    label: Text(
                      '$pct%',
                      style: const TextStyle(
                        fontFeatures: BunyanTypography.tabularNums,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    selected: _percent == pct,
                    onSelected: (_) => setState(() => _percent = pct),
                  ),
              ],
            ),
            Slider(
              value: _percent.toDouble(),
              min: 0,
              max: 100,
              divisions: 20,
              activeColor: BunyanColors.proEmerald,
              onChanged: (v) => setState(() => _percent = v.round()),
            ),
            if (_percent >= 100) ...[
              const HouzzStripeTile(
                stripeColor: BunyanColors.proAmber,
                backgroundColor: BunyanColors.warningBg,
                padding: EdgeInsets.all(10),
                child: Text(
                  'عند اختيار 100% ستنتقل المرحلة تلقائياً إلى حالة «بانتظار استلام المالك».',
                  style: TextStyle(
                    fontSize: 11.8,
                    fontWeight: FontWeight.w700,
                    color: BunyanColors.warningInk,
                  ),
                ),
              ),
              const SizedBox(height: 10),
            ],
            const Text(
              'وصف ما تم إنجازه اليوم',
              style: TextStyle(
                fontSize: 12.6,
                fontWeight: FontWeight.w700,
                color: BunyanColors.proCharcoal,
              ),
            ),
            const SizedBox(height: 6),
            TextField(
              key: const ValueKey<String>('stage_update_notes_input'),
              controller: _notesController,
              maxLines: 3,
              decoration: const InputDecoration(
                hintText: 'مثال: تم الانتهاء من أعمال التنفيذ وجاهزة للمعاينة...',
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              'إرفاق صور ميدانية مؤرخة (اختياري)',
              style: TextStyle(
                fontSize: 12.6,
                fontWeight: FontWeight.w700,
                color: BunyanColors.proCharcoal,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (var i = 0; i < _kSitePhotoPresets.length; i++)
                  InkWell(
                    key: ValueKey<String>('stage_photo_preset_$i'),
                    borderRadius: BorderRadius.circular(10),
                    onTap: () {
                      setState(() {
                        if (_selectedPhotoIndices.contains(i)) {
                          _selectedPhotoIndices.remove(i);
                        } else {
                          _selectedPhotoIndices.add(i);
                        }
                      });
                    },
                    child: Container(
                      width: 148,
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: _selectedPhotoIndices.contains(i)
                            ? BunyanColors.verifiedBg
                            : BunyanColors.proTileBg,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: _selectedPhotoIndices.contains(i)
                              ? BunyanColors.proEmerald
                              : BunyanColors.proBorder,
                          width: _selectedPhotoIndices.contains(i) ? 1.5 : 1,
                        ),
                      ),
                      child: Row(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(6),
                            child: Image.asset(
                              _kSitePhotoPresets[i].asset,
                              width: 34,
                              height: 34,
                              fit: BoxFit.cover,
                            ),
                          ),
                          const SizedBox(width: 7),
                          Expanded(
                            child: Text(
                              _kSitePhotoPresets[i].label,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 10.6,
                                fontWeight: FontWeight.w700,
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
            const SizedBox(height: 16),
            FilledButton(
              key: const ValueKey<String>('confirm_stage_update_btn'),
              style: FilledButton.styleFrom(
                backgroundColor: BunyanColors.proCharcoal,
                foregroundColor: Colors.white,
                minimumSize: const Size(double.infinity, 44),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              onPressed: () {
                final now = DateTime.now();
                final photos = <StagePhotoRecord>[
                  for (final idx in _selectedPhotoIndices)
                    StagePhotoRecord(
                      photoId: 'ph_${now.microsecondsSinceEpoch}_$idx',
                      assetPath: _kSitePhotoPresets[idx].asset,
                      caption: _kSitePhotoPresets[idx].label,
                      capturedAt: now,
                    ),
                ];
                Navigator.of(context).pop(
                  _StageUpdateSheetResult(
                    progressPercent: _percent,
                    notes: _notesController.text,
                    photos: photos,
                  ),
                );
              },
              child: Text(
                _percent >= 100
                    ? 'حفظ وإرسال طلب الاستلام للمالك'
                    : 'حفظ تحديث المرحلة',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CorrectionSheetResult {
  const _CorrectionSheetResult({
    required this.notes,
    this.defectPhoto,
  });

  final String notes;
  final StagePhotoRecord? defectPhoto;
}

class _RequestStageCorrectionSheet extends StatefulWidget {
  const _RequestStageCorrectionSheet({required this.stage});

  final ProjectStageRecord stage;

  @override
  State<_RequestStageCorrectionSheet> createState() =>
      _RequestStageCorrectionSheetState();
}

class _RequestStageCorrectionSheetState
    extends State<_RequestStageCorrectionSheet> {
  final TextEditingController _noteController = TextEditingController();
  bool _attachPhoto = false;
  String? _errorText;

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(18, 12, 18, 18 + bottomInset),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'طلب تصحيح — المرحلة ${widget.stage.sequenceNo}',
                    style: const TextStyle(
                      fontSize: 15.6,
                      fontWeight: FontWeight.w800,
                      color: BunyanColors.proCharcoal,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
            const SizedBox(height: 6),
            const Text(
              'اذكر الملاحظات الفنية المطلوب معالجتها لتصل مباشرة إلى مقدّم الخدمة مع إعادة فتح المرحلة.',
              style: TextStyle(
                fontSize: 12.4,
                height: 1.5,
                color: BunyanColors.inkMuted,
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              key: const ValueKey<String>('stage_correction_note_input'),
              controller: _noteController,
              maxLines: 3,
              decoration: InputDecoration(
                hintText: 'مثال: توجد ملاحظة في استقامة الزاوية أو سماكة الطبقة...',
                errorText: _errorText,
              ),
              onChanged: (_) {
                if (_errorText != null) {
                  setState(() => _errorText = null);
                }
              },
            ),
            const SizedBox(height: 10),
            FilterChip(
              key: const ValueKey<String>('stage_correction_photo_chip'),
              selected: _attachPhoto,
              avatar: const Icon(Icons.photo_camera_outlined, size: 16),
              label: const Text('إرفاق صورة توضيحية للملاحظة'),
              onSelected: (v) => setState(() => _attachPhoto = v),
            ),
            const SizedBox(height: 16),
            FilledButton(
              key: const ValueKey<String>('confirm_stage_correction_btn'),
              style: FilledButton.styleFrom(
                backgroundColor: BunyanColors.proTerracotta,
                foregroundColor: Colors.white,
                minimumSize: const Size(double.infinity, 44),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              onPressed: () {
                final text = _noteController.text.trim();
                if (text.isEmpty) {
                  setState(() => _errorText = 'يرجى كتابة وصف التصحيح المطلوب');
                  return;
                }
                final photo = _attachPhoto
                    ? StagePhotoRecord(
                        photoId: 'def_${DateTime.now().microsecondsSinceEpoch}',
                        assetPath: 'assets/images/cat_supervision.jpg',
                        caption: 'صورة توضيحية لملاحظة التصحيح',
                        capturedAt: DateTime.now(),
                      )
                    : null;
                Navigator.of(context).pop(
                  _CorrectionSheetResult(notes: text, defectPhoto: photo),
                );
              },
              child: const Text(
                'إرسال طلب التصحيح',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ChangeAgreementSheetResult {
  const _ChangeAgreementSheetResult({
    required this.reason,
    required this.scopeDeltaText,
    required this.priceDelta,
    required this.durationDeltaDays,
  });

  final String reason;
  final String scopeDeltaText;
  final double priceDelta;
  final int durationDeltaDays;
}

class _CreateChangeAgreementSheet extends StatefulWidget {
  const _CreateChangeAgreementSheet({
    required this.currency,
    required this.currentEffectiveTotal,
    required this.nextSequenceNumber,
  });

  final OfferCurrency currency;
  final double currentEffectiveTotal;
  final int nextSequenceNumber;

  @override
  State<_CreateChangeAgreementSheet> createState() =>
      _CreateChangeAgreementSheetState();
}

class _CreateChangeAgreementSheetState
    extends State<_CreateChangeAgreementSheet> {
  final TextEditingController _reasonController = TextEditingController();
  final TextEditingController _scopeController = TextEditingController();
  final TextEditingController _priceController = TextEditingController(text: '0');
  final TextEditingController _daysController = TextEditingController(text: '0');
  bool _isDiscount = false;
  String? _errorText;

  @override
  void dispose() {
    _reasonController.dispose();
    _scopeController.dispose();
    _priceController.dispose();
    _daysController.dispose();
    super.dispose();
  }

  double _signedPriceDelta() {
    final raw = double.tryParse(_priceController.text.trim()) ?? 0.0;
    final abs = raw.abs();
    return _isDiscount ? -abs : abs;
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final projected = widget.currentEffectiveTotal + _signedPriceDelta();

    return Padding(
      padding: EdgeInsets.fromLTRB(18, 12, 18, 18 + bottomInset),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'طلب ملحق تغيير رقم #${widget.nextSequenceNumber}',
                    style: const TextStyle(
                      fontSize: 15.6,
                      fontWeight: FontWeight.w800,
                      color: BunyanColors.proCharcoal,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
            const Text(
              'لا يُعدّل العقد الأصلي؛ يُضاف هذا الملحق كاتفاق مستقل ولا يُطبق إلا بعد موافقة الطرف الثاني.',
              style: TextStyle(
                fontSize: 12.2,
                height: 1.45,
                color: BunyanColors.inkMuted,
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              key: const ValueKey<String>('change_reason_input'),
              controller: _reasonController,
              decoration: const InputDecoration(
                labelText: 'سبب التغيير',
                hintText: 'مثال: إضافة تعديل معماري بطلب المالك',
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              key: const ValueKey<String>('change_scope_delta_input'),
              controller: _scopeController,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'وصف التعديل في النطاق أو المراحل',
                hintText: 'اذكر البند المضاف أو المعدّل بدقة...',
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              children: [
                ChoiceChip(
                  label: const Text('زيادة في التكلفة (+)'),
                  selected: !_isDiscount,
                  onSelected: (_) => setState(() => _isDiscount = false),
                ),
                ChoiceChip(
                  label: const Text('خصم أو تخفيض (-)'),
                  selected: _isDiscount,
                  onSelected: (_) => setState(() => _isDiscount = true),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    key: const ValueKey<String>('change_price_delta_input'),
                    controller: _priceController,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
                    ],
                    onChanged: (_) => setState(() {}),
                    decoration: InputDecoration(
                      labelText: 'أثر التكلفة (${widget.currency.symbol})',
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    key: const ValueKey<String>('change_duration_delta_input'),
                    controller: _daysController,
                    keyboardType: const TextInputType.numberWithOptions(
                      signed: true,
                    ),
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(RegExp(r'[0-9-]')),
                    ],
                    decoration: const InputDecoration(
                      labelText: 'أثر المدة (أيام)',
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: BunyanColors.proTileBg,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: BunyanColors.proBorder),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'إجمالي العقد المتوقع بعد الاعتماد:',
                    style: TextStyle(
                      fontSize: 12,
                      color: BunyanColors.inkMuted,
                    ),
                  ),
                  Text(
                    '${projected.round()} ${widget.currency.symbol}',
                    style: const TextStyle(
                      fontSize: 13.4,
                      fontWeight: FontWeight.w800,
                      color: BunyanColors.proCharcoal,
                      fontFeatures: BunyanTypography.tabularNums,
                    ),
                  ),
                ],
              ),
            ),
            if (_errorText != null) ...[
              const SizedBox(height: 8),
              Text(
                _errorText!,
                style: const TextStyle(
                  fontSize: 12,
                  color: BunyanColors.dangerInk,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
            const SizedBox(height: 14),
            FilledButton(
              key: const ValueKey<String>('confirm_create_change_btn'),
              style: FilledButton.styleFrom(
                backgroundColor: BunyanColors.proCharcoal,
                foregroundColor: Colors.white,
                minimumSize: const Size(double.infinity, 44),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              onPressed: () {
                final reason = _reasonController.text.trim();
                final scope = _scopeController.text.trim();
                if (reason.isEmpty || scope.isEmpty) {
                  setState(
                    () => _errorText = 'يرجى تعبئة سبب التغيير ووصف التعديل.',
                  );
                  return;
                }
                final deltaDays = int.tryParse(_daysController.text.trim()) ?? 0;
                Navigator.of(context).pop(
                  _ChangeAgreementSheetResult(
                    reason: reason,
                    scopeDeltaText: scope,
                    priceDelta: _signedPriceDelta(),
                    durationDeltaDays: deltaDays,
                  ),
                );
              },
              child: const Text(
                'إرسال الملحق لموافقة الطرف الثاني',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ReviewSheetResult {
  const _ReviewSheetResult({
    required this.rating,
    required this.qualityTags,
    required this.comment,
  });

  final int rating;
  final List<String> qualityTags;
  final String comment;
}

class _PostContractReviewSheet extends StatefulWidget {
  const _PostContractReviewSheet({required this.proName});

  final String proName;

  @override
  State<_PostContractReviewSheet> createState() =>
      _PostContractReviewSheetState();
}

class _PostContractReviewSheetState extends State<_PostContractReviewSheet> {
  int _rating = 5;
  final Set<String> _selectedTags = <String>{'جودة التنفيذ'};
  final TextEditingController _commentController = TextEditingController();
  String? _errorText;

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(18, 12, 18, 18 + bottomInset),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'تقييم ${widget.proName}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 15.6,
                      fontWeight: FontWeight.w800,
                      color: BunyanColors.proCharcoal,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
            const Text(
              'التقييم النهائي يُسجّل مرة واحدة للعقد المكتمل ويظهر في ملف المهني العام.',
              style: TextStyle(
                fontSize: 12.2,
                color: BunyanColors.inkMuted,
              ),
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var s = 1; s <= 5; s++)
                  IconButton(
                    key: ValueKey<String>('review_star_$s'),
                    onPressed: () => setState(() => _rating = s),
                    icon: Icon(
                      s <= _rating
                          ? Icons.star_rounded
                          : Icons.star_border_rounded,
                      size: 32,
                      color: BunyanColors.starGold,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final tag in _kReviewQualityTags)
                  FilterChip(
                    label: Text(tag, style: const TextStyle(fontSize: 11.4)),
                    selected: _selectedTags.contains(tag),
                    onSelected: (selected) {
                      setState(() {
                        if (selected) {
                          _selectedTags.add(tag);
                        } else {
                          _selectedTags.remove(tag);
                        }
                      });
                    },
                  ),
              ],
            ),
            const SizedBox(height: 10),
            TextField(
              key: const ValueKey<String>('review_comment_input'),
              controller: _commentController,
              maxLines: 3,
              decoration: InputDecoration(
                hintText: 'اكتب خلاصة تجربتك في جودة التنفيذ والالتزام بالمواعيد...',
                errorText: _errorText,
              ),
              onChanged: (_) {
                if (_errorText != null) setState(() => _errorText = null);
              },
            ),
            const SizedBox(height: 14),
            FilledButton(
              key: const ValueKey<String>('confirm_submit_review_btn'),
              style: FilledButton.styleFrom(
                backgroundColor: BunyanColors.proEmerald,
                foregroundColor: Colors.white,
                minimumSize: const Size(double.infinity, 44),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              onPressed: () {
                final text = _commentController.text.trim();
                if (text.isEmpty) {
                  setState(
                    () => _errorText = 'يرجى كتابة تعليق مختصر عن التجربة.',
                  );
                  return;
                }
                Navigator.of(context).pop(
                  _ReviewSheetResult(
                    rating: _rating,
                    qualityTags: _selectedTags.toList(),
                    comment: text,
                  ),
                );
              },
              child: const Text(
                'نشر التقييم الرسمي',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProReviewReplySheet extends StatefulWidget {
  const _ProReviewReplySheet();

  @override
  State<_ProReviewReplySheet> createState() => _ProReviewReplySheetState();
}

class _ProReviewReplySheetState extends State<_ProReviewReplySheet> {
  final TextEditingController _controller = TextEditingController();
  String? _errorText;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(18, 12, 18, 18 + bottomInset),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'إضافة رد رسمي على التقييم',
                    style: TextStyle(
                      fontSize: 15.6,
                      fontWeight: FontWeight.w800,
                      color: BunyanColors.proCharcoal,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
            const Text(
              'يتاح لمقدّم الخدمة رد رسمي واحد يظهر أسفل تقييم العميل في ملفه العام.',
              style: TextStyle(fontSize: 12.2, color: BunyanColors.inkMuted),
            ),
            const SizedBox(height: 10),
            TextField(
              key: const ValueKey<String>('pro_review_reply_input'),
              controller: _controller,
              maxLines: 3,
              decoration: InputDecoration(
                hintText: 'اكتب ردّك المهني على تقييم العميل...',
                errorText: _errorText,
              ),
              onChanged: (_) {
                if (_errorText != null) setState(() => _errorText = null);
              },
            ),
            const SizedBox(height: 14),
            FilledButton(
              key: const ValueKey<String>('confirm_pro_review_reply_btn'),
              style: FilledButton.styleFrom(
                backgroundColor: BunyanColors.proCharcoal,
                foregroundColor: Colors.white,
                minimumSize: const Size(double.infinity, 44),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              onPressed: () {
                final text = _controller.text.trim();
                if (text.isEmpty) {
                  setState(() => _errorText = 'يرجى كتابة نص الرد أولاً.');
                  return;
                }
                Navigator.of(context).pop(text);
              },
              child: const Text(
                'نشر الرد الرسمي',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ContractGovernanceActionSheet extends StatefulWidget {
  const _ContractGovernanceActionSheet({required this.isDispute});

  final bool isDispute;

  @override
  State<_ContractGovernanceActionSheet> createState() =>
      _ContractGovernanceActionSheetState();
}

class _ContractGovernanceActionSheetState
    extends State<_ContractGovernanceActionSheet> {
  final TextEditingController _reasonController = TextEditingController();
  String? _errorText;

  @override
  void dispose() {
    _reasonController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(18, 12, 18, 18 + bottomInset),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    widget.isDispute
                        ? 'رفع خلاف لإدارة بُنيان'
                        : 'طلب إنهاء العقد بالتراضي',
                    style: const TextStyle(
                      fontSize: 15.6,
                      fontWeight: FontWeight.w800,
                      color: BunyanColors.proCharcoal,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
            Text(
              widget.isDispute
                  ? 'سيتم تجميد إجراءات الإغلاق وفتح ملف مراجعة إدارية مع حفظ سجل العقد والمراحل.'
                  : 'يُرسل طلب الإنهاء إلى الطرف الثاني ولا يُقفل العقد إلا بعد تأكيده رسمياً.',
              style: const TextStyle(
                fontSize: 12.2,
                height: 1.5,
                color: BunyanColors.inkMuted,
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              key: const ValueKey<String>('governance_reason_input'),
              controller: _reasonController,
              maxLines: 3,
              decoration: InputDecoration(
                hintText: widget.isDispute
                    ? 'اشرح سبب الخلاف والتفاصيل ذات الصلة...'
                    : 'اذكر سبب طلب الإنهاء وما تم الاتفاق عليه...',
                errorText: _errorText,
              ),
              onChanged: (_) {
                if (_errorText != null) setState(() => _errorText = null);
              },
            ),
            const SizedBox(height: 14),
            FilledButton(
              key: const ValueKey<String>('confirm_governance_action_btn'),
              style: FilledButton.styleFrom(
                backgroundColor: widget.isDispute
                    ? BunyanColors.dangerInk
                    : BunyanColors.warningInk,
                foregroundColor: Colors.white,
                minimumSize: const Size(double.infinity, 44),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              onPressed: () {
                final text = _reasonController.text.trim();
                if (text.isEmpty) {
                  setState(() => _errorText = 'يرجى كتابة السبب بوضوح.');
                  return;
                }
                Navigator.of(context).pop(text);
              },
              child: Text(
                widget.isDispute
                    ? 'رفع الخلاف رسمياً'
                    : 'إرسال طلب الإنهاء للطرف الثاني',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

