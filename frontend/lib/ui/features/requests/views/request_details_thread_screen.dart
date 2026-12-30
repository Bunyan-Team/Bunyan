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
import 'offer_comparison_screen.dart';
import 'pro_lead_overview_screen.dart';

/// شاشة تفاصيل الفرصة/الطلب والمحادثة السياقية المرتبطة به (`1-to-1`):
/// - مستوحاة من شاشات Houzz Pro على الهاتف (`M17 Lead Thread` + ربط مباشر بـ `M14 Lead Overview`).
/// - رأس هادئ غير مزدحم: اسم المشروع والعميل + رقم الهاتف والموقع + زر نظرة عامة وزر عرض السعر.
class RequestDetailsThreadScreen extends StatefulWidget {
  const RequestDetailsThreadScreen({
    required this.requestId,
    required this.requestsRepository,
    required this.session,
    this.activeProProfile,
    this.initialProThreadId,
    super.key,
  });

  final String requestId;
  final ServiceRequestsRepository requestsRepository;
  final AuthSessionController session;
  final DirectoryProProfile? activeProProfile;
  final String? initialProThreadId;

  @override
  State<RequestDetailsThreadScreen> createState() =>
      _RequestDetailsThreadScreenState();
}

class _RequestDetailsThreadScreenState
    extends State<RequestDetailsThreadScreen> {
  static const List<String> _proQuickReplies = <String>[
    'أهلاً بك، يرجى إرفاق المخطط أو صور واضحة للموقع.',
    'كم المساحة التقريبية المطلوب تنفيذها بالمتر المربع؟',
    'هل المطلوب تسعير مصنعية فقط أم شامل المواد؟',
    'يسعدنا خدمتك، متى يناسبك موعد لمعاينة الموقع ميدانياً؟',
  ];

  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final FocusNode _messageFocusNode = FocusNode();

  bool _detailsExpanded = false;
  bool _showQuickRepliesAfterFirstReply = false;
  String? _pendingAttachmentName;
  String? _selectedOwnerProThreadId;

  bool get _actingAsPro {
    final req = widget.requestsRepository.findById(widget.requestId);
    final email = widget.session.userEmail?.trim().toLowerCase();
    if (req == null || email == null) return false;
    return req.ownerEmail != email && widget.activeProProfile != null;
  }

  ({String? proId, String? proName}) _resolveActiveThread(ServiceRequest? req) {
    if (req == null) return (proId: null, proName: null);
    if (_actingAsPro) {
      return (
        proId: widget.activeProProfile?.id,
        proName: widget.activeProProfile?.name,
      );
    }
    final threads = req.activeProThreads();
    if (threads.isEmpty) {
      return (proId: req.targetProId, proName: req.targetProName);
    }
    final selected = _selectedOwnerProThreadId;
    if (selected != null) {
      for (final t in threads) {
        if (t.proId == selected) {
          return (proId: t.proId, proName: t.proName);
        }
      }
    }
    return (proId: threads.first.proId, proName: threads.first.proName);
  }

  @override
  void initState() {
    super.initState();
    _selectedOwnerProThreadId = widget.initialProThreadId;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ScaffoldMessenger.maybeOf(context)?.hideCurrentSnackBar();
      final req = widget.requestsRepository.findById(widget.requestId);
      final activeThread = _resolveActiveThread(req);
      widget.requestsRepository.markThreadRead(
        requestId: widget.requestId,
        asPro: _actingAsPro,
        proParticipantId: activeThread.proId,
      );
    });
  }

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    _messageFocusNode.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _sendReply() {
    final text = _messageController.text.trim();
    final attachment = _pendingAttachmentName;
    if (text.isEmpty && attachment == null) return;

    final asPro = _actingAsPro;
    final req = widget.requestsRepository.findById(widget.requestId);
    final activeThread = _resolveActiveThread(req);
    final senderEmail = widget.session.userEmail ?? 'user@bunyan.ye';
    final senderName = asPro
        ? widget.activeProProfile!.name
        : (widget.session.userFullName ?? 'صاحب المشروع');

    widget.requestsRepository.sendMessage(
      requestId: widget.requestId,
      senderEmail: senderEmail,
      senderName: senderName,
      isFromPro: asPro,
      text: text,
      attachmentName: attachment,
      proParticipantId: activeThread.proId,
      proParticipantName: activeThread.proName,
    );

    _messageController.clear();
    setState(() {
      _pendingAttachmentName = null;
      _showQuickRepliesAfterFirstReply = false;
    });
    FocusScope.of(context).unfocus();
    _scrollToBottom();
  }

  void _applyQuickReplyTemplate(String template) {
    HapticFeedback.selectionClick();
    _messageController.value = TextEditingValue(
      text: template,
      selection: TextSelection.collapsed(offset: template.length),
    );
    _messageFocusNode.requestFocus();
  }

  Future<void> _openAttachmentPicker() async {
    FocusScope.of(context).unfocus();
    final chosen = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (sheetCtx) => _AttachmentPickerSheet(
        initialCustomName: _pendingAttachmentName ?? '',
      ),
    );
    if (chosen != null && chosen.trim().isNotEmpty && mounted) {
      setState(() {
        _pendingAttachmentName = chosen.trim();
      });
    }
  }

  Future<void> _openUpdateScopeSheet(ServiceRequest req) async {
    FocusScope.of(context).unfocus();
    final result = await showModalBottomSheet<({String note, String? attachment})>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (sheetCtx) => _UpdateScopeSheet(
        currentVersion: req.scopeVersion,
      ),
    );

    if (result != null && mounted) {
      widget.requestsRepository.updateRequestScope(
        requestId: req.id,
        ownerEmail: widget.session.userEmail ?? req.ownerEmail,
        ownerName: widget.session.userFullName ?? req.ownerName,
        clarificationNote: result.note,
        newAttachmentName: result.attachment,
      );
      _scrollToBottom();
    }
  }

  Future<void> _openEstimateComposer(
    ServiceRequest req,
    PriceOffer? existingOffer,
  ) async {
    final pro = widget.activeProProfile;
    if (pro == null) return;
    FocusScope.of(context).unfocus();
    final savedOffer = await Navigator.of(context).push<PriceOffer>(
      BunyanPageRoute<PriceOffer>(
        style: BunyanTransitionStyle.slideUpModal,
        fullscreenDialog: true,
        builder: (ctx) => EstimateComposerScreen(
          request: req,
          proProfile: pro,
          requestsRepository: widget.requestsRepository,
          proContractTemplateName: widget.session.proDraft.contractTemplateName,
          proEmail: widget.session.userEmail ?? '',
          existingOffer: existingOffer,
        ),
      ),
    );
    if (savedOffer != null && mounted) {
      _scrollToBottom();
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

  void _openLeadOverview(ServiceRequest req) {
    final pro = widget.activeProProfile;
    if (pro == null) return;
    FocusScope.of(context).unfocus();
    Navigator.of(context).push(
      BunyanPageRoute<void>(
        style: BunyanTransitionStyle.slideDirectional,
        builder: (ctx) => ProLeadOverviewScreen(
          requestId: req.id,
          requestsRepository: widget.requestsRepository,
          session: widget.session,
          activeProProfile: pro,
          onOpenChatPressed: () => _messageFocusNode.requestFocus(),
        ),
      ),
    );
  }

  void _openOffersComparison(ServiceRequest req) {
    FocusScope.of(context).unfocus();
    Navigator.of(context).push(
      BunyanPageRoute<void>(
        style: BunyanTransitionStyle.slideDirectional,
        builder: (ctx) => OfferComparisonScreen(
          requestId: req.id,
          requestsRepository: widget.requestsRepository,
          isOwnerView: !_actingAsPro,
          viewerEmail: widget.session.userEmail ?? '',
          viewerName: _actingAsPro
              ? (widget.activeProProfile?.name ?? '')
              : (widget.session.userFullName ?? req.ownerName),
        ),
      ),
    );
  }

  void _openContractScreen(ServiceRequest req) {
    FocusScope.of(context).unfocus();
    final asPro = _actingAsPro;
    Navigator.of(context).push(
      BunyanPageRoute<void>(
        style: BunyanTransitionStyle.slideDirectional,
        builder: (ctx) => ContractAgreementScreen(
          requestId: req.id,
          requestsRepository: widget.requestsRepository,
          asPro: asPro,
          viewerEmail: widget.session.userEmail ?? '',
          viewerName: asPro
              ? (widget.activeProProfile?.name ?? req.acceptedOffer?.proName ?? '')
              : (widget.session.userFullName ?? req.ownerName),
        ),
      ),
    );
  }

  void _openProjectWorkspace(ServiceRequest req) {
    FocusScope.of(context).unfocus();
    final asPro = _actingAsPro;
    Navigator.of(context).push(
      BunyanPageRoute<void>(
        style: BunyanTransitionStyle.slideDirectional,
        builder: (ctx) => ActiveProjectWorkspaceScreen(
          requestId: req.id,
          requestsRepository: widget.requestsRepository,
          asPro: asPro,
          viewerEmail: widget.session.userEmail ?? '',
          viewerName: asPro
              ? (widget.activeProProfile?.name ?? req.acceptedOffer?.proName ?? '')
              : (widget.session.userFullName ?? req.ownerName),
          onOpenChat: () => Navigator.of(ctx).pop(),
        ),
      ),
    );
  }

  Future<void> _openThreadFilesSheet(
    ServiceRequest req,
    String? activeProId,
  ) async {
    FocusScope.of(context).unfocus();
    final files = req.allFilesForProThread(activeProId);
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
                        'ملفات ومخططات المحادثة',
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
                const SizedBox(height: 8),
                if (files.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 16),
                    child: Text(
                      'لا توجد ملفات مرفقة في هذه المحادثة بعد.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 12.6,
                        color: BunyanColors.inkMuted,
                      ),
                    ),
                  )
                else
                  for (final fileName in files)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: HouzzStripeTile(
                        stripeColor: BunyanColors.proBlue,
                        child: Row(
                          children: [
                            const Icon(
                              Icons.insert_drive_file_outlined,
                              size: 17,
                              color: BunyanColors.proBlue,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                fileName,
                                style: const TextStyle(
                                  fontSize: 12.8,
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
        );
      },
    );
  }

  String _formatTime(DateTime dt) {
    final h = dt.hour.toString().padLeft(2, '0');
    final m = dt.minute.toString().padLeft(2, '0');
    return '$h:$m';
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
            appBar: AppBar(title: const Text('تفاصيل الطلب')),
            body: const Center(child: Text('لم يُعثر على الطلب المحدد.')),
          );
        }

        final asPro = _actingAsPro;
        final isDirect = req.visibility == ServiceRequestVisibility.direct;
        final isReplied = req.status != ServiceRequestStatus.awaitingProReply;
        final activeThread = _resolveActiveThread(req);
        final proThreads = req.activeProThreads();
        final visibleMessages = req.messagesForProThread(activeThread.proId);
        final visibleOwnerOffers = req.visibleOffersForOwner;
        final proOffer =
            asPro ? req.findOfferForPro(widget.activeProProfile?.id) : null;
        final hasProReplied = visibleMessages.any(
          (m) => m.isFromPro && !m.isSystemScopeNotice,
        );
        final showQuickReplies =
            asPro && (!hasProReplied || _showQuickRepliesAfterFirstReply);
        final isOutdatedOffer =
            proOffer != null && proOffer.isOutdatedForScope(req.scopeVersion);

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
              key: const ValueKey<String>('thread_back_btn'),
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
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: BunyanColors.proCharcoal,
                  ),
                ),
                Text(
                  asPro
                      ? req.ownerName
                      : (req.targetProName ?? 'طلب منشور للمهنيين المناسبين'),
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
              IconButton(
                key: const ValueKey<String>('thread_files_drawer_btn'),
                tooltip: 'ملفات المحادثة',
                onPressed: () =>
                    _openThreadFilesSheet(req, activeThread.proId),
                icon: const Icon(
                  Icons.folder_open_outlined,
                  size: 20,
                  color: BunyanColors.proCharcoal,
                ),
              ),
              Padding(
                padding: const EdgeInsetsDirectional.only(end: 10),
                child: Center(
                  child: HouzzDotPill(
                    pillKey: const ValueKey<String>('request_scope_badge'),
                    label: 'النطاق #${req.scopeVersion}',
                    dotColor: BunyanColors.proBlue,
                  ),
                ),
              ),
            ],
          ),
          body: Column(
            children: [
              // 1. شريط سياق نظيف على طراز Houzz Pro (`M17`) بدون زحام شارات
              Container(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
                decoration: const BoxDecoration(
                  color: Colors.white,
                  border: Border(
                    bottom: BorderSide(color: BunyanColors.proBorder),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        if (asPro) ...[
                          HouzzClientAvatar(name: req.ownerName, size: 34),
                          const SizedBox(width: 10),
                        ],
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                req.locationLabel,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 12.2,
                                  fontWeight: FontWeight.w600,
                                  color: BunyanColors.proCharcoal,
                                ),
                              ),
                              if (asPro && req.ownerPhone.isNotEmpty)
                                Padding(
                                  padding: const EdgeInsets.only(top: 1),
                                  child: Directionality(
                                    textDirection: TextDirection.ltr,
                                    child: Text(
                                      req.ownerPhone,
                                      style: const TextStyle(
                                        fontSize: 12,
                                        color: BunyanColors.inkMuted,
                                        fontWeight: FontWeight.w600,
                                        fontFeatures:
                                            BunyanTypography.tabularNums,
                                      ),
                                    ),
                                  ),
                                )
                              else if (!asPro)
                                Padding(
                                  padding: const EdgeInsets.only(top: 3),
                                  child: HouzzDotPill(
                                    label: req.statusLabel,
                                    dotColor: isReplied
                                        ? BunyanColors.proEmerald
                                        : BunyanColors.proAmber,
                                    fontSize: 10.8,
                                  ),
                                ),
                            ],
                          ),
                        ),
                        TextButton.icon(
                          key: const ValueKey<String>(
                            'toggle_request_details_btn',
                          ),
                          style: TextButton.styleFrom(
                            foregroundColor: BunyanColors.inkMuted,
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                            minimumSize: const Size(0, 32),
                          ),
                          onPressed: () {
                            setState(
                              () => _detailsExpanded = !_detailsExpanded,
                            );
                          },
                          icon: Icon(
                            _detailsExpanded
                                ? Icons.keyboard_arrow_up_rounded
                                : Icons.keyboard_arrow_down_rounded,
                            size: 18,
                          ),
                          label: Text(
                            _detailsExpanded ? 'إخفاء' : 'التفاصيل',
                            style: const TextStyle(
                              fontSize: 11.8,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                    AnimatedSize(
                      duration: BunyanMotion.fast,
                      curve: BunyanMotion.curve,
                      alignment: Alignment.topCenter,
                      child: !_detailsExpanded
                          ? const SizedBox.shrink()
                          : Container(
                              margin: const EdgeInsets.only(top: 10),
                              padding: const EdgeInsets.all(12),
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
                                  Text(
                                    req.description,
                                    style: const TextStyle(
                                      fontSize: 12.6,
                                      height: 1.5,
                                      color: BunyanColors.proCharcoal,
                                    ),
                                  ),
                                  if (req.neighborhoodNote.isNotEmpty) ...[
                                    const SizedBox(height: 5),
                                    Text(
                                      'تفصيل العنوان: ${req.neighborhoodNote}',
                                      style: const TextStyle(
                                        fontSize: 11.8,
                                        color: BunyanColors.inkMuted,
                                      ),
                                    ),
                                  ],
                                  if (req.quickSpecs.isNotEmpty ||
                                      req.attachmentName != null) ...[
                                    const SizedBox(height: 8),
                                    Wrap(
                                      spacing: 6,
                                      runSpacing: 6,
                                      children: [
                                        for (final spec in req.quickSpecs)
                                          HouzzDotPill(
                                            label: spec,
                                            dotColor: BunyanColors.inkHint,
                                            backgroundColor: Colors.white,
                                          ),
                                        if (req.attachmentName != null)
                                          HouzzDotPill(
                                            label: 'مرفق: ${req.attachmentName}',
                                            dotColor: BunyanColors.proBlue,
                                            backgroundColor: Colors.white,
                                          ),
                                      ],
                                    ),
                                  ],
                                  if (req.scopeHistory.isNotEmpty) ...[
                                    const SizedBox(height: 8),
                                    const Divider(color: BunyanColors.proBorder),
                                    const SizedBox(height: 4),
                                    for (var i = 0;
                                        i < req.scopeHistory.length;
                                        i++)
                                      Text(
                                        '• تحديث #${i + 2}: ${req.scopeHistory[i]}',
                                        style: const TextStyle(
                                          fontSize: 11.6,
                                          height: 1.45,
                                          color: BunyanColors.warningInk,
                                        ),
                                      ),
                                  ],
                                ],
                              ),
                            ),
                    ),
                    const SizedBox(height: 10),
                    if (asPro)
                      proOffer?.status == PriceOfferStatus.accepted
                          ? HouzzStripeTile(
                              stripeColor: BunyanColors.proEmerald,
                              backgroundColor: const Color(0xFFEEF9F4),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 9,
                              ),
                              onTap: () =>
                                  (req.contract?.status.isPostActivation ??
                                          false)
                                      ? _openProjectWorkspace(req)
                                      : _openContractScreen(req),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      (req.contract?.status.isPostActivation ??
                                              false)
                                          ? 'مشروع نشط (${proOffer!.formattedTotal}) — إنجاز ${req.contract!.overallProgressPercent}%'
                                          : 'تم قبول عرضك (${proOffer!.formattedTotal}) — جاهز للعقد.',
                                      style: const TextStyle(
                                        fontSize: 12.2,
                                        fontWeight: FontWeight.w700,
                                        color: BunyanColors.verifiedInk,
                                        fontFeatures:
                                            BunyanTypography.tabularNums,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  if (req.contract?.status.isPostActivation ??
                                      false)
                                    TextButton(
                                      key: const ValueKey<String>(
                                        'thread_open_workspace_btn',
                                      ),
                                      style: TextButton.styleFrom(
                                        foregroundColor:
                                            BunyanColors.proEmerald,
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 6,
                                          vertical: 4,
                                        ),
                                        minimumSize: Size.zero,
                                        tapTargetSize:
                                            MaterialTapTargetSize.shrinkWrap,
                                      ),
                                      onPressed: () =>
                                          _openProjectWorkspace(req),
                                      child: const Text(
                                        'مساحة المشروع',
                                        style: TextStyle(
                                          fontSize: 11.8,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                    ),
                                  TextButton(
                                    key: const ValueKey<String>(
                                      'thread_open_contract_btn',
                                    ),
                                    style: TextButton.styleFrom(
                                      foregroundColor: BunyanColors.proCharcoal,
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 6,
                                        vertical: 4,
                                      ),
                                      minimumSize: Size.zero,
                                      tapTargetSize:
                                          MaterialTapTargetSize.shrinkWrap,
                                    ),
                                    onPressed: () => _openContractScreen(req),
                                    child: Text(
                                      (req.contract?.status.isPostActivation ??
                                              false)
                                          ? 'العقد'
                                          : 'وثيقة العقد',
                                      style: const TextStyle(
                                        fontSize: 11.8,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            )
                          : Row(
                              children: [
                                Expanded(
                                  child: FilledButton.icon(
                                    key: const ValueKey<String>(
                                      'pro_prepare_offer_btn',
                                    ),
                                    style: FilledButton.styleFrom(
                                      backgroundColor: isOutdatedOffer
                                          ? BunyanColors.proAmber
                                          : BunyanColors.proCharcoal,
                                      foregroundColor: Colors.white,
                                      minimumSize: const Size(0, 40),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                    ),
                                    onPressed: () =>
                                        _openEstimateComposer(req, proOffer),
                                    icon: const Icon(
                                      Icons.calculate_outlined,
                                      size: 17,
                                    ),
                                    label: Text(
                                      proOffer == null
                                          ? 'قدّم عرض سعر'
                                          : (proOffer.status ==
                                                  PriceOfferStatus.draft
                                              ? 'متابعة مسودة العرض'
                                              : (isOutdatedOffer
                                                  ? 'تأكيد العرض للنطاق #${req.scopeVersion}'
                                                  : 'تعديل أو تأكيد عرض السعر')),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 12.8,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                OutlinedButton.icon(
                                  key: const ValueKey<String>(
                                    'open_pro_lead_overview_btn',
                                  ),
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: BunyanColors.proCharcoal,
                                    minimumSize: const Size(0, 40),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                    ),
                                    side: const BorderSide(
                                      color: BunyanColors.proBorder,
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                  ),
                                  onPressed: () => _openLeadOverview(req),
                                  icon: const Icon(
                                    Icons.badge_outlined,
                                    size: 17,
                                  ),
                                  label: const Text(
                                    'نظرة عامة',
                                    style: TextStyle(
                                      fontSize: 12.2,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ],
                            )
                    else
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          if (req.contract?.status.isPostActivation ?? false)
                            FilledButton.icon(
                              key: const ValueKey<String>(
                                'thread_open_workspace_btn',
                              ),
                              style: FilledButton.styleFrom(
                                backgroundColor: BunyanColors.proEmerald,
                                foregroundColor: Colors.white,
                                minimumSize: const Size(0, 38),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(8),
                                ),
                              ),
                              onPressed: () => _openProjectWorkspace(req),
                              icon: const Icon(
                                Icons.view_timeline_outlined,
                                size: 17,
                              ),
                              label: Text(
                                'مساحة المشروع (${req.contract!.overallProgressPercent}%)',
                                style: const TextStyle(
                                  fontSize: 12.4,
                                  fontWeight: FontWeight.w700,
                                  fontFeatures: BunyanTypography.tabularNums,
                                ),
                              ),
                            ),
                          if (req.status == ServiceRequestStatus.offerAccepted)
                            FilledButton.icon(
                              key: const ValueKey<String>(
                                'thread_open_contract_btn',
                              ),
                              style: FilledButton.styleFrom(
                                backgroundColor: req.contract?.status ==
                                        ContractStatus.active
                                    ? BunyanColors.proEmerald
                                    : BunyanColors.proCharcoal,
                                foregroundColor: Colors.white,
                                minimumSize: const Size(0, 38),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(8),
                                ),
                              ),
                              onPressed: () => _openContractScreen(req),
                              icon: const Icon(
                                Icons.description_outlined,
                                size: 17,
                              ),
                              label: Text(
                                req.contract?.status == ContractStatus.active
                                    ? 'العقد المعتمد'
                                    : 'وثيقة العقد والتوقيع',
                                style: const TextStyle(
                                  fontSize: 12.4,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          if (visibleOwnerOffers.isNotEmpty)
                            FilledButton.icon(
                              key: const ValueKey<String>(
                                'open_offers_comparison_header_btn',
                              ),
                              style: FilledButton.styleFrom(
                                backgroundColor: BunyanColors.proCharcoal,
                                foregroundColor: Colors.white,
                                minimumSize: const Size(0, 38),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(8),
                                ),
                              ),
                              onPressed: () => _openOffersComparison(req),
                              icon: const Icon(
                                Icons.compare_arrows_rounded,
                                size: 17,
                              ),
                              label: Text(
                                'مقارنة العروض (${visibleOwnerOffers.length})',
                                style: const TextStyle(
                                  fontSize: 12.4,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          if (isDirect)
                            OutlinedButton.icon(
                              key: const ValueKey<String>('promote_request_btn'),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: BunyanColors.proCharcoal,
                                minimumSize: const Size(0, 38),
                                side: const BorderSide(
                                  color: BunyanColors.proBorder,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(8),
                                ),
                              ),
                              onPressed: () {
                                widget.requestsRepository
                                    .promoteToPublished(req.id);
                                ScaffoldMessenger.of(context)
                                  ..hideCurrentSnackBar()
                                  ..showSnackBar(
                                    const SnackBar(
                                      behavior: SnackBarBehavior.floating,
                                      backgroundColor: BunyanColors.proCharcoal,
                                      content: Text(
                                        'تم نشر الطلب للمهنيين المناسبين مع الحفاظ على السجل والمحادثة.',
                                        style: TextStyle(color: Colors.white),
                                      ),
                                    ),
                                  );
                              },
                              icon: const Icon(Icons.campaign_outlined, size: 17),
                              label: const Text(
                                'نشر الطلب للمهنيين المناسبين أيضاً',
                                style: TextStyle(fontSize: 12),
                              ),
                            ),
                          OutlinedButton.icon(
                            key: const ValueKey<String>(
                              'owner_update_scope_btn',
                            ),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: BunyanColors.proCharcoal,
                              minimumSize: const Size(0, 38),
                              side: const BorderSide(
                                color: BunyanColors.proBorder,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                            onPressed: () => _openUpdateScopeSheet(req),
                            icon: const Icon(Icons.edit_note_rounded, size: 18),
                            label: const Text(
                              'تحديث النطاق',
                              style: TextStyle(
                                fontSize: 12.2,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
              ),

              // 1.5 شريط تبديل المحادثات الخاصة للمالك (1-to-1) عند وجود أكثر من مهني
              if (!asPro && proThreads.length > 1)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                  decoration: const BoxDecoration(
                    color: BunyanColors.proTileBg,
                    border: Border(
                      bottom: BorderSide(color: BunyanColors.proBorder),
                    ),
                  ),
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        for (final t in proThreads) ...[
                          ChoiceChip(
                            key: ValueKey<String>(
                              'owner_thread_switch_${t.proId}',
                            ),
                            label: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(t.proName),
                                if (req
                                    .messagesForProThread(t.proId)
                                    .any(
                                      (m) => m.isFromPro && !m.isReadByOwner,
                                    )) ...[
                                  const SizedBox(width: 5),
                                  Container(
                                    width: 7,
                                    height: 7,
                                    decoration: const BoxDecoration(
                                      color: BunyanColors.proTerracotta,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                            selected: activeThread.proId == t.proId,
                            showCheckmark: false,
                            selectedColor: BunyanColors.proCharcoal,
                            backgroundColor: Colors.white,
                            labelStyle: TextStyle(
                              fontSize: 11.8,
                              fontWeight: FontWeight.w700,
                              color: activeThread.proId == t.proId
                                  ? Colors.white
                                  : BunyanColors.proCharcoal,
                            ),
                            onSelected: (_) {
                              setState(() {
                                _selectedOwnerProThreadId = t.proId;
                              });
                              widget.requestsRepository.markThreadRead(
                                requestId: req.id,
                                asPro: false,
                                proParticipantId: t.proId,
                              );
                            },
                          ),
                          const SizedBox(width: 8),
                        ],
                      ],
                    ),
                  ),
                ),

              // 2. سجل المحادثة المرتبط بهذا الطلب + بطاقات تحديث النطاق + بطاقات عروض الأسعار
              Expanded(
                child: Align(
                  alignment: Alignment.topCenter,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 680),
                    child: ListView.builder(
                      controller: _scrollController,
                      padding: const EdgeInsets.all(16),
                      itemCount: visibleMessages.length,
                      itemBuilder: (context, idx) {
                        final msg = visibleMessages[idx];
                        if (msg.isSystemScopeNotice) {
                          return BunyanEntranceItem(
                            index: idx,
                            child: _ScopeNoticeTimelineCard(
                              message: msg,
                              timeLabel: _formatTime(msg.createdAt),
                            ),
                          );
                        }

                        final linkedOffer = msg.offerId != null
                            ? req.findOfferById(msg.offerId!)
                            : null;
                        if (linkedOffer != null) {
                          if (!asPro &&
                              linkedOffer.status == PriceOfferStatus.draft) {
                            return const SizedBox.shrink();
                          }
                          return BunyanEntranceItem(
                            index: idx,
                            child: _ThreadOfferCard(
                              offer: linkedOffer,
                              currentScopeVersion: req.scopeVersion,
                              asPro: asPro,
                              timeLabel: _formatTime(msg.createdAt),
                              onProEditOffer: () =>
                                  _openEstimateComposer(req, linkedOffer),
                              onOwnerOpenComparison: () =>
                                  _openOffersComparison(req),
                              onOpenContract: () => _openContractScreen(req),
                            ),
                          );
                        }

                        final isMine = asPro ? msg.isFromPro : !msg.isFromPro;
                        final isReadByOther = isMine &&
                            (asPro ? msg.isReadByOwner : msg.isReadByPro);
                        return BunyanEntranceItem(
                          index: idx,
                          child: Align(
                            alignment: isMine
                                ? AlignmentDirectional.centerStart
                                : AlignmentDirectional.centerEnd,
                            child: Container(
                              constraints: const BoxConstraints(maxWidth: 300),
                              margin: const EdgeInsets.only(bottom: 10),
                              padding: const EdgeInsets.fromLTRB(13, 10, 13, 8),
                              decoration: BoxDecoration(
                                color: isMine
                                    ? BunyanColors.primary800
                                    : Colors.white,
                                borderRadius: BorderRadius.circular(12),
                                border: isMine
                                    ? null
                                    : Border.all(
                                        color: BunyanColors.proBorder,
                                      ),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    msg.senderName,
                                    style: TextStyle(
                                      fontSize: 11.2,
                                      fontWeight: FontWeight.w700,
                                      color: isMine
                                          ? BunyanColors.primary100
                                          : BunyanColors.proBlue,
                                    ),
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    msg.text,
                                    style: TextStyle(
                                      fontSize: 13.4,
                                      height: 1.45,
                                      color: isMine
                                          ? Colors.white
                                          : BunyanColors.proCharcoal,
                                    ),
                                  ),
                                  if (msg.attachmentName != null) ...[
                                    const SizedBox(height: 6),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 4,
                                      ),
                                      decoration: BoxDecoration(
                                        color: isMine
                                            ? Colors.white
                                                .withValues(alpha: 0.14)
                                            : BunyanColors.proTileBg,
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(
                                            Icons.attach_file_rounded,
                                            size: 13.5,
                                            color: isMine
                                                ? Colors.white
                                                : BunyanColors.proBlue,
                                          ),
                                          const SizedBox(width: 4),
                                          Flexible(
                                            child: Text(
                                              msg.attachmentName!,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                fontSize: 11.4,
                                                fontWeight: FontWeight.w600,
                                                color: isMine
                                                    ? Colors.white
                                                    : BunyanColors.proBlue,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                  const SizedBox(height: 4),
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        _formatTime(msg.createdAt),
                                        style: TextStyle(
                                          fontSize: 10.6,
                                          color: isMine
                                              ? BunyanColors.primary100
                                              : BunyanColors.inkHint,
                                          fontFeatures:
                                              BunyanTypography.tabularNums,
                                        ),
                                      ),
                                      if (isMine) ...[
                                        const SizedBox(width: 4),
                                        Icon(
                                          isReadByOther
                                              ? Icons.done_all_rounded
                                              : Icons.done_rounded,
                                          size: 13.5,
                                          color: isReadByOther
                                              ? const Color(0xFF93C5FD)
                                              : BunyanColors.primary100,
                                        ),
                                      ],
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
              ),

              // 3. شرائح الردود السريعة للمهني + معاينة المرفق + شريط الكتابة والإرسال
              Container(
                decoration: const BoxDecoration(
                  color: Colors.white,
                  border: Border(
                    top: BorderSide(color: BunyanColors.proBorder),
                  ),
                ),
                child: SafeArea(
                  top: false,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (showQuickReplies)
                        Container(
                          padding: const EdgeInsets.fromLTRB(12, 8, 12, 6),
                          color: BunyanColors.proTileBg,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Row(
                                children: [
                                  Icon(
                                    Icons.bolt_rounded,
                                    size: 14,
                                    color: BunyanColors.proTerracotta,
                                  ),
                                  SizedBox(width: 4),
                                  Text(
                                    'ردود سريعة قابلة للتعديل',
                                    style: TextStyle(
                                      fontSize: 11.4,
                                      fontWeight: FontWeight.w700,
                                      color: BunyanColors.proCharcoal,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              SizedBox(
                                height: 34,
                                child: ListView.separated(
                                  scrollDirection: Axis.horizontal,
                                  itemCount: _proQuickReplies.length,
                                  separatorBuilder: (_, _) =>
                                      const SizedBox(width: 6),
                                  itemBuilder: (context, idx) {
                                    final template = _proQuickReplies[idx];
                                    return ActionChip(
                                      key: ValueKey<String>(
                                        'pro_quick_reply_$idx',
                                      ),
                                      backgroundColor: Colors.white,
                                      side: const BorderSide(
                                        color: BunyanColors.proBorder,
                                      ),
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 6,
                                      ),
                                      label: Text(
                                        template,
                                        style: const TextStyle(
                                          fontSize: 11.6,
                                          fontWeight: FontWeight.w600,
                                          color: BunyanColors.proCharcoal,
                                        ),
                                      ),
                                      onPressed: () =>
                                          _applyQuickReplyTemplate(template),
                                    );
                                  },
                                ),
                              ),
                            ],
                          ),
                        ),
                      if (_pendingAttachmentName != null)
                        Padding(
                          padding: const EdgeInsets.fromLTRB(12, 6, 12, 0),
                          child: Align(
                            alignment: AlignmentDirectional.centerStart,
                            child: Chip(
                              backgroundColor: BunyanColors.proTileBg,
                              side: const BorderSide(
                                color: BunyanColors.proBorder,
                              ),
                              avatar: const Icon(
                                Icons.attach_file_rounded,
                                size: 16,
                                color: BunyanColors.proBlue,
                              ),
                              label: Text(
                                _pendingAttachmentName!,
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: BunyanColors.proCharcoal,
                                ),
                              ),
                              onDeleted: () {
                                setState(() => _pendingAttachmentName = null);
                              },
                            ),
                          ),
                        ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
                        child: Row(
                          children: [
                            IconButton(
                              key: const ValueKey<String>('thread_attach_btn'),
                              tooltip: 'إرفاق ملف أو صورة',
                              onPressed: _openAttachmentPicker,
                              icon: const Icon(
                                Icons.attach_file_rounded,
                                size: 21,
                                color: BunyanColors.proCharcoal,
                              ),
                            ),
                            if (asPro && hasProReplied)
                              IconButton(
                                key: const ValueKey<String>(
                                  'toggle_quick_replies_btn',
                                ),
                                tooltip: 'ردود سريعة',
                                onPressed: () {
                                  setState(
                                    () => _showQuickRepliesAfterFirstReply =
                                        !_showQuickRepliesAfterFirstReply,
                                  );
                                },
                                icon: Icon(
                                  Icons.bolt_rounded,
                                  size: 21,
                                  color: _showQuickRepliesAfterFirstReply
                                      ? BunyanColors.proTerracotta
                                      : BunyanColors.inkMuted,
                                ),
                              ),
                            Expanded(
                              child: TextField(
                                key: const ValueKey<String>(
                                  'thread_message_input',
                                ),
                                controller: _messageController,
                                focusNode: _messageFocusNode,
                                textInputAction: TextInputAction.send,
                                onSubmitted: (_) => _sendReply(),
                                decoration: InputDecoration(
                                  hintText: asPro
                                      ? 'اكتب ردّك أو استفسارك للمالك...'
                                      : 'اكتب رسالة أو توضيحاً للمهني...',
                                  filled: true,
                                  fillColor: BunyanColors.proTileBg,
                                  contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 10,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            BunyanTapScale(
                              pressedScale: 0.94,
                              child: FilledButton(
                                key: const ValueKey<String>('thread_send_btn'),
                                style: FilledButton.styleFrom(
                                  backgroundColor: BunyanColors.proCharcoal,
                                  minimumSize: const Size(46, 46),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                ),
                                onPressed: _sendReply,
                                child: const Icon(
                                  Icons.send_rounded,
                                  size: 18,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _ScopeNoticeTimelineCard extends StatelessWidget {
  const _ScopeNoticeTimelineCard({
    required this.message,
    required this.timeLabel,
  });

  final RequestMessage message;
  final String timeLabel;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: HouzzStripeTile(
        stripeColor: BunyanColors.proAmber,
        backgroundColor: const Color(0xFFFEF8EC),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              message.text,
              style: const TextStyle(
                fontSize: 12.4,
                height: 1.45,
                fontWeight: FontWeight.w700,
                color: BunyanColors.warningInk,
              ),
            ),
            if (message.attachmentName != null) ...[
              const SizedBox(height: 4),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.attach_file_rounded,
                    size: 13.5,
                    color: BunyanColors.warningInk,
                  ),
                  const SizedBox(width: 4),
                  Flexible(
                    child: Text(
                      'مرفق محدّث: ${message.attachmentName}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11.4,
                        fontWeight: FontWeight.w600,
                        color: BunyanColors.warningInk,
                      ),
                    ),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 3),
            Text(
              'سجل النطاق • $timeLabel',
              style: const TextStyle(
                fontSize: 10.6,
                color: BunyanColors.inkMuted,
                fontFeatures: BunyanTypography.tabularNums,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AttachmentPickerSheet extends StatefulWidget {
  const _AttachmentPickerSheet({required this.initialCustomName});

  final String initialCustomName;

  @override
  State<_AttachmentPickerSheet> createState() => _AttachmentPickerSheetState();
}

class _AttachmentPickerSheetState extends State<_AttachmentPickerSheet> {
  static const List<({String name, IconData icon, String subtitle})> _presets =
      [
    (
      name: 'مخطط_توضيحي.pdf',
      icon: Icons.architecture_rounded,
      subtitle: 'مخطط معماري أو إنشائي بصيغة PDF',
    ),
    (
      name: 'صورة_ميدانية.jpg',
      icon: Icons.photo_camera_outlined,
      subtitle: 'صورة واضحة لحالة الموقع الحالية',
    ),
    (
      name: 'جدول_كميات.pdf',
      icon: Icons.table_chart_outlined,
      subtitle: 'جدول كميات أو قائمة أعمال أولية',
    ),
  ];

  late final TextEditingController _customController;

  @override
  void initState() {
    super.initState();
    _customController = TextEditingController(text: widget.initialCustomName);
  }

  @override
  void dispose() {
    _customController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(16, 12, 16, 16 + bottomInset),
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
                    'إرفاق ملف أو صورة للمحادثة',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: BunyanColors.proCharcoal,
                    ),
                  ),
                ),
              ],
            ),
            const Divider(color: BunyanColors.proBorder),
            const SizedBox(height: 6),
            for (final preset in _presets)
              ListTile(
                key: ValueKey<String>('preset_attach_${preset.name}'),
                contentPadding: EdgeInsets.zero,
                leading: Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: BunyanColors.proSquircleBg,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  alignment: Alignment.center,
                  child: Icon(
                    preset.icon,
                    size: 19,
                    color: BunyanColors.proCharcoal,
                  ),
                ),
                title: Text(
                  preset.name,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                subtitle: Text(
                  preset.subtitle,
                  style: const TextStyle(fontSize: 11.8),
                ),
                onTap: () => Navigator.of(context).pop(preset.name),
              ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    key: const ValueKey<String>('custom_attach_name_input'),
                    controller: _customController,
                    decoration: const InputDecoration(
                      labelText: 'أو اكتب اسم ملف مخصص',
                      hintText: 'مثال: واجهة_المنزل.jpg',
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                FilledButton(
                  key: const ValueKey<String>('confirm_custom_attach_btn'),
                  style: FilledButton.styleFrom(
                    backgroundColor: BunyanColors.proCharcoal,
                  ),
                  onPressed: () {
                    final text = _customController.text.trim();
                    if (text.isNotEmpty) {
                      Navigator.of(context).pop(text);
                    }
                  },
                  child: const Text('إرفاق'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _UpdateScopeSheet extends StatefulWidget {
  const _UpdateScopeSheet({required this.currentVersion});

  final int currentVersion;

  @override
  State<_UpdateScopeSheet> createState() => _UpdateScopeSheetState();
}

class _UpdateScopeSheetState extends State<_UpdateScopeSheet> {
  final TextEditingController _noteController = TextEditingController();
  final TextEditingController _attachmentController = TextEditingController();
  String? _errorText;

  @override
  void dispose() {
    _noteController.dispose();
    _attachmentController.dispose();
    super.dispose();
  }

  void _submit() {
    final note = _noteController.text.trim();
    if (note.length < 4) {
      setState(() {
        _errorText = 'يرجى كتابة التوضيح الإضافي للنطاق (4 أحرف على الأقل).';
      });
      return;
    }
    final att = _attachmentController.text.trim();
    Navigator.of(context).pop((
      note: note,
      attachment: att.isNotEmpty ? att : null,
    ));
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(16, 12, 16, 16 + bottomInset),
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
                Expanded(
                  child: Text(
                    'تحديث نطاق الطلب (من #${widget.currentVersion} إلى #${widget.currentVersion + 1})',
                    style: const TextStyle(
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
            const Text(
              'يُضاف هذا التوضيح إلى سجل النطاق العام ويظهر تلقائياً في المحادثة لتسعير العمل على بيانات محدثة.',
              style: TextStyle(
                fontSize: 12.4,
                height: 1.45,
                color: BunyanColors.inkMuted,
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              key: const ValueKey<String>('scope_clarification_input'),
              controller: _noteController,
              maxLines: 3,
              onChanged: (_) {
                if (_errorText != null) setState(() => _errorText = null);
              },
              decoration: const InputDecoration(
                labelText: 'التوضيح أو التعديل الجديد في النطاق *',
                hintText:
                    'مثال: إجمالي المساحة 320 م² مع خزان أرضي سعة 20 ألف لتر',
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              key: const ValueKey<String>('scope_attachment_input'),
              controller: _attachmentController,
              decoration: const InputDecoration(
                labelText: 'مرفق محدّث (اختياري)',
                hintText: 'مثال: المخطط_المعدل_v2.pdf',
              ),
            ),
            if (_errorText != null) ...[
              const SizedBox(height: 6),
              Text(
                _errorText!,
                style: const TextStyle(
                  fontSize: 12.2,
                  color: BunyanColors.dangerInk,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
            const SizedBox(height: 14),
            FilledButton(
              key: const ValueKey<String>('confirm_scope_update_btn'),
              style: FilledButton.styleFrom(
                backgroundColor: BunyanColors.proCharcoal,
                minimumSize: const Size(double.infinity, 46),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              onPressed: _submit,
              child: const Text(
                'اعتماد تحديث النطاق',
                style: TextStyle(fontSize: 14.2, fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ThreadOfferCard extends StatelessWidget {
  const _ThreadOfferCard({
    required this.offer,
    required this.currentScopeVersion,
    required this.asPro,
    required this.timeLabel,
    required this.onProEditOffer,
    required this.onOwnerOpenComparison,
    required this.onOpenContract,
  });

  final PriceOffer offer;
  final int currentScopeVersion;
  final bool asPro;
  final String timeLabel;
  final VoidCallback onProEditOffer;
  final VoidCallback onOwnerOpenComparison;
  final VoidCallback onOpenContract;

  @override
  Widget build(BuildContext context) {
    final isAccepted = offer.status == PriceOfferStatus.accepted;
    final isDeclined = offer.status == PriceOfferStatus.declined;
    final isOutdated = offer.isOutdatedForScope(currentScopeVersion);

    final (statusText, dotColor, stripeColor) = isAccepted
        ? (
            'تم قبول العرض — جاهز للعقد',
            BunyanColors.proEmerald,
            BunyanColors.proEmerald,
          )
        : isDeclined
            ? ('مغلق', BunyanColors.inkHint, BunyanColors.inkHint)
            : isOutdated
                ? (
                    'يحتاج تأكيد النطاق المحدّث',
                    BunyanColors.proAmber,
                    BunyanColors.proAmber,
                  )
                : (
                    'مطابق للنطاق #$currentScopeVersion',
                    BunyanColors.proBlue,
                    BunyanColors.proBlue,
                  );

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: HouzzStripeTile(
        tileKey: ValueKey<String>('thread_offer_card_${offer.id}'),
        stripeColor: stripeColor,
        backgroundColor: Colors.white,
        borderColor: BunyanColors.proBorder,
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Text(
                  'عرض سعر • ${offer.code}',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: BunyanColors.inkMuted,
                    fontFeatures: BunyanTypography.tabularNums,
                  ),
                ),
                const Spacer(),
                HouzzDotPill(label: statusText, dotColor: dotColor),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                HouzzClientAvatar(name: offer.proName, size: 32),
                const SizedBox(width: 9),
                Expanded(
                  child: Text(
                    offer.proName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13.4,
                      fontWeight: FontWeight.w800,
                      color: BunyanColors.proCharcoal,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  offer.formattedTotal,
                  style: const TextStyle(
                    fontSize: 17.5,
                    fontWeight: FontWeight.w800,
                    color: BunyanColors.proCharcoal,
                    fontFeatures: BunyanTypography.tabularNums,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              '${offer.coverageType.shortLabel} • ${offer.durationDays} يوم • ${offer.milestones.length} مراحل تسليم • $timeLabel',
              style: const TextStyle(
                fontSize: 11.6,
                color: BunyanColors.inkMuted,
                fontFeatures: BunyanTypography.tabularNums,
              ),
            ),
            if (isAccepted) ...[
              const SizedBox(height: 10),
              FilledButton.icon(
                key: ValueKey<String>(
                  'thread_offer_open_contract_btn_${offer.id}',
                ),
                style: FilledButton.styleFrom(
                  backgroundColor: BunyanColors.proEmerald,
                  foregroundColor: Colors.white,
                  minimumSize: const Size(double.infinity, 40),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                onPressed: onOpenContract,
                icon: const Icon(Icons.description_outlined, size: 17),
                label: const Text(
                  'مراجعة وتوقيع العقد',
                  style: TextStyle(
                    fontSize: 12.6,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ] else if (!isDeclined) ...[
              const SizedBox(height: 10),
              if (asPro)
                OutlinedButton.icon(
                  key: ValueKey<String>('thread_offer_edit_${offer.id}'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: BunyanColors.proCharcoal,
                    side: const BorderSide(color: BunyanColors.proBorder),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  onPressed: onProEditOffer,
                  icon: Icon(
                    isOutdated ? Icons.refresh_rounded : Icons.edit_outlined,
                    size: 16,
                  ),
                  label: Text(
                    isOutdated
                        ? 'تحديث وتأكيد للنطاق #$currentScopeVersion'
                        : 'تعديل العرض',
                    style: const TextStyle(
                      fontSize: 12.4,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                )
              else
                FilledButton.icon(
                  key: ValueKey<String>('thread_offer_compare_${offer.id}'),
                  style: FilledButton.styleFrom(
                    backgroundColor: BunyanColors.proCharcoal,
                    foregroundColor: Colors.white,
                    minimumSize: const Size(double.infinity, 40),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  onPressed: onOwnerOpenComparison,
                  icon: const Icon(Icons.compare_arrows_rounded, size: 17),
                  label: Text(
                    isOutdated
                        ? 'عرض التفاصيل (بانتظار تأكيد المهني)'
                        : 'مقارنة وقبول العرض',
                    style: const TextStyle(
                      fontSize: 12.6,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }
}
