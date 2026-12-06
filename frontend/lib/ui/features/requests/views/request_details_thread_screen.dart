import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../data/repositories/service_requests_repository.dart';
import '../../../../domain/models/directory_pro_profile.dart';
import '../../../../domain/models/price_offer.dart';
import '../../../../domain/models/service_request.dart';
import '../../../core/motion/bunyan_motion.dart';
import '../../../core/theme/bunyan_colors.dart';
import '../../../core/theme/bunyan_typography.dart';
import '../../../core/widgets/bunyan_status_badge.dart';
import '../../auth/view_models/auth_session_controller.dart';
import 'estimate_composer_screen.dart';
import 'offer_comparison_screen.dart';

/// شاشة تفاصيل الفرصة/الطلب والمحادثة السياقية المرتبطة به (`1-to-1`):
/// - مستوحاة من شاشات Houzz Pro على الهاتف (`M14 Lead Overview` + `M17 Lead Thread`).
/// - للمهني المعتمد: بطاقة فرصة قابلة للتوسيع، زر «قدّم عرض سعر»، وشرائح ردود سريعة قابلة للتعديل (`⚡`).
/// - للمالك: ترقية الطلب المباشر إلى منشور، وتحديث النطاق (`scopeVersion++`) مع إشعار زمني واضح للطرفين.
class RequestDetailsThreadScreen extends StatefulWidget {
  const RequestDetailsThreadScreen({
    required this.requestId,
    required this.requestsRepository,
    required this.session,
    this.activeProProfile,
    super.key,
  });

  final String requestId;
  final ServiceRequestsRepository requestsRepository;
  final AuthSessionController session;
  final DirectoryProProfile? activeProProfile;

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

  bool get _actingAsPro {
    final req = widget.requestsRepository.findById(widget.requestId);
    final email = widget.session.userEmail?.trim().toLowerCase();
    if (req == null || email == null) return false;
    return req.ownerEmail != email && widget.activeProProfile != null;
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ScaffoldMessenger.maybeOf(context)?.hideCurrentSnackBar();
      widget.requestsRepository.markThreadRead(
        requestId: widget.requestId,
        asPro: _actingAsPro,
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
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            behavior: SnackBarBehavior.floating,
            backgroundColor: BunyanColors.primary900,
            content: Text(
              'تم إرسال عرض السعر (${savedOffer.code}) بقيمة ${savedOffer.formattedTotal}.',
              style: const TextStyle(color: Colors.white, fontSize: 12.8),
            ),
          ),
        );
    }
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
        ),
      ),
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
            appBar: AppBar(title: const Text('تفاصيل الطلب')),
            body: const Center(child: Text('لم يُعثر على الطلب المحدد.')),
          );
        }

        final asPro = _actingAsPro;
        final isDirect = req.visibility == ServiceRequestVisibility.direct;
        final isReplied = req.status != ServiceRequestStatus.awaitingProReply;
        final proOffer =
            asPro ? req.findOfferForPro(widget.activeProProfile?.id) : null;
        final hasProReplied =
            req.messages.any((m) => m.isFromPro && !m.isSystemScopeNotice);
        final showQuickReplies =
            asPro && (!hasProReplied || _showQuickRepliesAfterFirstReply);

        return Scaffold(
          backgroundColor: BunyanColors.scaffoldBg,
          appBar: AppBar(
            backgroundColor: BunyanColors.cardBg,
            elevation: 0,
            scrolledUnderElevation: 0.5,
            leading: IconButton(
              key: const ValueKey<String>('thread_back_btn'),
              tooltip: 'رجوع',
              onPressed: () => Navigator.of(context).pop(),
              icon: const Icon(
                Icons.arrow_back_rounded,
                color: BunyanColors.inkPrimary,
              ),
            ),
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  req.projectTitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 15.2,
                    fontWeight: FontWeight.w700,
                    color: BunyanColors.inkPrimary,
                  ),
                ),
                Text(
                  asPro
                      ? 'المالك: ${req.ownerName}'
                      : (req.targetProName ?? 'طلب منشور للمهنيين المناسبين'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11.8,
                    color: BunyanColors.inkMuted,
                  ),
                ),
              ],
            ),
          ),
          body: Column(
            children: [
              // 1. بطاقة ملخص سياق الفرصة/الطلب القابلة للتوسيع + الإجراءات السياقية
              Container(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                decoration: const BoxDecoration(
                  color: BunyanColors.cardBg,
                  border: Border(bottom: BorderSide(color: BunyanColors.border)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            req.workType,
                            style: const TextStyle(
                              fontSize: 13.8,
                              fontWeight: FontWeight.w700,
                              color: BunyanColors.inkPrimary,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Container(
                          key: const ValueKey<String>('request_scope_badge'),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: BunyanColors.primary50,
                            borderRadius: BorderRadius.circular(99),
                            border: Border.all(
                              color: BunyanColors.primary800
                                  .withValues(alpha: 0.25),
                            ),
                          ),
                          child: Text(
                            'النطاق #${req.scopeVersion}',
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: BunyanColors.primary800,
                              fontFeatures: BunyanTypography.tabularNums,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        BunyanStatusBadge(
                          label: req.statusLabel,
                          type: isReplied
                              ? BunyanBadgeType.verified
                              : BunyanBadgeType.warning,
                          icon: isReplied
                              ? Icons.mark_chat_read_outlined
                              : Icons.schedule_rounded,
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 10,
                      runSpacing: 4,
                      children: [
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.location_on_outlined,
                              size: 14.5,
                              color: BunyanColors.inkMuted,
                            ),
                            const SizedBox(width: 3),
                            Text(
                              req.locationLabel,
                              style: const TextStyle(
                                fontSize: 12.2,
                                color: BunyanColors.inkMuted,
                              ),
                            ),
                          ],
                        ),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              isDirect
                                  ? Icons.lock_outline_rounded
                                  : Icons.campaign_outlined,
                              size: 14.5,
                              color: BunyanColors.inkMuted,
                            ),
                            const SizedBox(width: 3),
                            Text(
                              isDirect
                                  ? 'طلب مباشر'
                                  : 'طلب منشور للمهنيين المناسبين',
                              style: const TextStyle(
                                fontSize: 12.2,
                                color: BunyanColors.inkMuted,
                              ),
                            ),
                          ],
                        ),
                        if (req.ownerPhone.isNotEmpty)
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.phone_outlined,
                                size: 14.5,
                                color: BunyanColors.inkMuted,
                              ),
                              const SizedBox(width: 4),
                              Directionality(
                                textDirection: TextDirection.ltr,
                                child: Text(
                                  req.ownerPhone,
                                  style: const TextStyle(
                                    fontSize: 12.2,
                                    color: BunyanColors.inkPrimary,
                                    fontWeight: FontWeight.w600,
                                    fontFeatures: BunyanTypography.tabularNums,
                                  ),
                                ),
                              ),
                            ],
                          ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    InkWell(
                      key: const ValueKey<String>('toggle_request_details_btn'),
                      borderRadius: BorderRadius.circular(4),
                      onTap: () {
                        setState(() => _detailsExpanded = !_detailsExpanded);
                      },
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 3),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              _detailsExpanded
                                  ? Icons.keyboard_arrow_up_rounded
                                  : Icons.keyboard_arrow_down_rounded,
                              size: 18,
                              color: BunyanColors.primary800,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              _detailsExpanded
                                  ? 'إخفاء التفاصيل والمواصفات'
                                  : 'عرض كامل التفاصيل والمواصفات',
                              style: const TextStyle(
                                fontSize: 12.2,
                                fontWeight: FontWeight.w700,
                                color: BunyanColors.primary800,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    AnimatedSize(
                      duration: BunyanMotion.fast,
                      curve: BunyanMotion.curve,
                      alignment: Alignment.topCenter,
                      child: !_detailsExpanded
                          ? const SizedBox.shrink()
                          : Padding(
                              padding: const EdgeInsets.only(top: 6),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(10),
                                    decoration: BoxDecoration(
                                      color: BunyanColors.scaffoldBg,
                                      borderRadius: BorderRadius.circular(6),
                                      border: Border.all(
                                        color: BunyanColors.border,
                                      ),
                                    ),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          req.description,
                                          style: const TextStyle(
                                            fontSize: 12.6,
                                            height: 1.48,
                                            color: BunyanColors.inkPrimary,
                                          ),
                                        ),
                                        if (req.neighborhoodNote.isNotEmpty) ...[
                                          const SizedBox(height: 5),
                                          Text(
                                            'تفصيل العنوان: ${req.neighborhoodNote}',
                                            style: const TextStyle(
                                              fontSize: 12,
                                              color: BunyanColors.inkMuted,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                        ],
                                      ],
                                    ),
                                  ),
                                  if (req.quickSpecs.isNotEmpty ||
                                      req.attachmentName != null) ...[
                                    const SizedBox(height: 8),
                                    Wrap(
                                      spacing: 6,
                                      runSpacing: 6,
                                      children: [
                                        for (final spec in req.quickSpecs)
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 8,
                                              vertical: 3,
                                            ),
                                            decoration: BoxDecoration(
                                              color: BunyanColors.scaffoldBg,
                                              borderRadius:
                                                  BorderRadius.circular(4),
                                              border: Border.all(
                                                color: BunyanColors.border,
                                              ),
                                            ),
                                            child: Text(
                                              spec,
                                              style: const TextStyle(
                                                fontSize: 11.4,
                                                fontWeight: FontWeight.w600,
                                                color: BunyanColors.inkPrimary,
                                              ),
                                            ),
                                          ),
                                        if (req.attachmentName != null)
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 8,
                                              vertical: 3,
                                            ),
                                            decoration: BoxDecoration(
                                              color: BunyanColors.infoBg,
                                              borderRadius:
                                                  BorderRadius.circular(4),
                                              border: Border.all(
                                                color: BunyanColors.infoBorder,
                                              ),
                                            ),
                                            child: Text(
                                              '📎 ${req.attachmentName}',
                                              style: const TextStyle(
                                                fontSize: 11.4,
                                                fontWeight: FontWeight.w600,
                                                color: BunyanColors.infoInk,
                                              ),
                                            ),
                                          ),
                                      ],
                                    ),
                                  ],
                                  if (req.scopeHistory.isNotEmpty) ...[
                                    const SizedBox(height: 8),
                                    Container(
                                      padding: const EdgeInsets.all(10),
                                      decoration: BoxDecoration(
                                        color: BunyanColors.warningBg,
                                        borderRadius: BorderRadius.circular(6),
                                        border: Border.all(
                                          color: BunyanColors.warningBorder,
                                        ),
                                      ),
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          const Text(
                                            'سجل تحديثات النطاق:',
                                            style: TextStyle(
                                              fontSize: 11.8,
                                              fontWeight: FontWeight.w700,
                                              color: BunyanColors.warningInk,
                                            ),
                                          ),
                                          const SizedBox(height: 4),
                                          for (var i = 0;
                                              i < req.scopeHistory.length;
                                              i++)
                                            Text(
                                              '• تحديث #${i + 2}: ${req.scopeHistory[i]}',
                                              style: const TextStyle(
                                                fontSize: 11.8,
                                                height: 1.4,
                                                color: BunyanColors.warningInk,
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
                    const SizedBox(height: 10),
                    if (asPro)
                      proOffer?.status == PriceOfferStatus.accepted
                          ? Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 9,
                              ),
                              decoration: BoxDecoration(
                                color: BunyanColors.verifiedBg,
                                borderRadius: BorderRadius.circular(6),
                                border: Border.all(
                                  color: BunyanColors.verifiedBorder,
                                ),
                              ),
                              child: Row(
                                children: [
                                  const Icon(
                                    Icons.check_circle_outline_rounded,
                                    size: 18,
                                    color: BunyanColors.verifiedInk,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      'تم قبول عرضك (${proOffer!.formattedTotal}) — جاهز للعقد.',
                                      style: const TextStyle(
                                        fontSize: 12.6,
                                        fontWeight: FontWeight.w700,
                                        color: BunyanColors.verifiedInk,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            )
                          : FilledButton.icon(
                              key: const ValueKey<String>(
                                'pro_prepare_offer_btn',
                              ),
                              style: FilledButton.styleFrom(
                                backgroundColor: BunyanColors.primary800,
                                minimumSize: const Size(double.infinity, 40),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(4),
                                ),
                              ),
                              onPressed: () =>
                                  _openEstimateComposer(req, proOffer),
                              icon: const Icon(
                                Icons.request_quote_outlined,
                                size: 18,
                              ),
                              label: Text(
                                proOffer == null
                                    ? 'قدّم عرض سعر'
                                    : (proOffer.isOutdatedForScope(
                                        req.scopeVersion,
                                      )
                                        ? 'تأكيد العرض للنطاق #${req.scopeVersion}'
                                        : 'تعديل أو تأكيد عرض السعر'),
                                style: const TextStyle(
                                  fontSize: 13.2,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            )
                    else
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          if (req.offers.isNotEmpty)
                            FilledButton.icon(
                              key: const ValueKey<String>(
                                'open_offers_comparison_header_btn',
                              ),
                              style: FilledButton.styleFrom(
                                backgroundColor: BunyanColors.primary800,
                                minimumSize: const Size(0, 38),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(4),
                                ),
                              ),
                              onPressed: () => _openOffersComparison(req),
                              icon: const Icon(
                                Icons.compare_arrows_rounded,
                                size: 17,
                              ),
                              label: Text(
                                'مقارنة العروض (${req.offers.length})',
                                style: const TextStyle(
                                  fontSize: 12.4,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          if (isDirect)
                            OutlinedButton.icon(
                              key:
                                  const ValueKey<String>('promote_request_btn'),
                              style: OutlinedButton.styleFrom(
                                minimumSize: const Size(0, 38),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(4),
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
                                      backgroundColor: BunyanColors.primary900,
                                      content: Text(
                                        'تم نشر الطلب للمهنيين المناسبين مع الحفاظ على السجل والمحادثة.',
                                        style: TextStyle(color: Colors.white),
                                      ),
                                    ),
                                  );
                              },
                              icon:
                                  const Icon(Icons.campaign_outlined, size: 17),
                              label: const Text(
                                'نشر الطلب للمهنيين المناسبين أيضاً',
                                style: TextStyle(fontSize: 12.2),
                              ),
                            ),
                          OutlinedButton.icon(
                            key: const ValueKey<String>(
                              'owner_update_scope_btn',
                            ),
                            style: OutlinedButton.styleFrom(
                              minimumSize: const Size(0, 38),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(4),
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

              // 2. سجل المحادثة المرتبط بهذا الطلب + بطاقات تحديث النطاق + بطاقات عروض الأسعار
              Expanded(
                child: ListView.builder(
                  controller: _scrollController,
                  padding: const EdgeInsets.all(16),
                  itemCount: req.messages.length,
                  itemBuilder: (context, idx) {
                    final msg = req.messages[idx];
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
                        ),
                      );
                    }

                    final isMine = asPro ? msg.isFromPro : !msg.isFromPro;
                    return BunyanEntranceItem(
                      index: idx,
                      child: Align(
                        alignment: isMine
                            ? AlignmentDirectional.centerStart
                            : AlignmentDirectional.centerEnd,
                        child: Container(
                          constraints: const BoxConstraints(maxWidth: 300),
                          margin: const EdgeInsets.only(bottom: 10),
                          padding: const EdgeInsets.fromLTRB(12, 9, 12, 8),
                          decoration: BoxDecoration(
                            color: isMine
                                ? BunyanColors.primary800
                                : BunyanColors.cardBg,
                            borderRadius: BorderRadius.circular(8),
                            border: isMine
                                ? null
                                : Border.all(color: BunyanColors.border),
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
                                      : BunyanColors.primary800,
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
                                      : BunyanColors.inkPrimary,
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
                                        ? Colors.white.withValues(alpha: 0.14)
                                        : BunyanColors.infoBg,
                                    borderRadius: BorderRadius.circular(5),
                                  ),
                                  child: Text(
                                    '📎 ${msg.attachmentName}',
                                    style: TextStyle(
                                      fontSize: 11.4,
                                      fontWeight: FontWeight.w600,
                                      color: isMine
                                          ? Colors.white
                                          : BunyanColors.infoInk,
                                    ),
                                  ),
                                ),
                              ],
                              const SizedBox(height: 4),
                              Text(
                                _formatTime(msg.createdAt),
                                style: TextStyle(
                                  fontSize: 10.6,
                                  color: isMine
                                      ? BunyanColors.primary100
                                      : BunyanColors.inkHint,
                                  fontFeatures: BunyanTypography.tabularNums,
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

              // 3. شرائح الردود السريعة للمهني + معاينة المرفق + شريط الكتابة والإرسال
              Container(
                decoration: const BoxDecoration(
                  color: BunyanColors.cardBg,
                  border: Border(top: BorderSide(color: BunyanColors.border)),
                ),
                child: SafeArea(
                  top: false,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (showQuickReplies)
                        Container(
                          padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
                          color: const Color(0xFFFAF8F4),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                '⚡ ردود سريعة قابلة للتعديل:',
                                style: TextStyle(
                                  fontSize: 11.4,
                                  fontWeight: FontWeight.w700,
                                  color: BunyanColors.primary800,
                                ),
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
                                      backgroundColor: BunyanColors.cardBg,
                                      side: const BorderSide(
                                        color: BunyanColors.border,
                                      ),
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 6,
                                      ),
                                      label: Text(
                                        template,
                                        style: const TextStyle(
                                          fontSize: 11.6,
                                          fontWeight: FontWeight.w600,
                                          color: BunyanColors.inkPrimary,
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
                              backgroundColor: BunyanColors.infoBg,
                              side: const BorderSide(
                                color: BunyanColors.infoBorder,
                              ),
                              avatar: const Icon(
                                Icons.attach_file_rounded,
                                size: 16,
                                color: BunyanColors.infoInk,
                              ),
                              label: Text(
                                _pendingAttachmentName!,
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: BunyanColors.infoInk,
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
                                color: BunyanColors.primary800,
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
                                      ? BunyanColors.accent700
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
                                  backgroundColor: BunyanColors.primary800,
                                  minimumSize: const Size(48, 46),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(4),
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
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: BunyanColors.warningBg,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: BunyanColors.warningBorder),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(top: 1),
            child: Icon(
              Icons.history_edu_outlined,
              size: 18,
              color: BunyanColors.warningInk,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  message.text,
                  style: const TextStyle(
                    fontSize: 12.6,
                    height: 1.45,
                    fontWeight: FontWeight.w700,
                    color: BunyanColors.warningInk,
                  ),
                ),
                if (message.attachmentName != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    '📎 مرفق محدّث: ${message.attachmentName}',
                    style: const TextStyle(
                      fontSize: 11.6,
                      fontWeight: FontWeight.w600,
                      color: BunyanColors.warningInk,
                    ),
                  ),
                ],
                const SizedBox(height: 3),
                Text(
                  'سجل النطاق • $timeLabel',
                  style: const TextStyle(
                    fontSize: 10.6,
                    color: BunyanColors.warningInk,
                    fontFeatures: BunyanTypography.tabularNums,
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
                    fontWeight: FontWeight.w700,
                    color: BunyanColors.inkPrimary,
                  ),
                ),
              ),
            ],
          ),
          const Divider(),
          const SizedBox(height: 6),
          for (final preset in _presets)
            ListTile(
              key: ValueKey<String>('preset_attach_${preset.name}'),
              contentPadding: EdgeInsets.zero,
              leading: Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: BunyanColors.primary50,
                  borderRadius: BorderRadius.circular(8),
                ),
                alignment: Alignment.center,
                child: Icon(
                  preset.icon,
                  size: 19,
                  color: BunyanColors.primary800,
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
                    fontWeight: FontWeight.w700,
                    color: BunyanColors.inkPrimary,
                  ),
                ),
              ),
            ],
          ),
          const Divider(),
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
              hintText: 'مثال: إجمالي المساحة 320 م² مع خزان أرضي سعة 20 ألف لتر',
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
              minimumSize: const Size(double.infinity, 46),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(4),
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
  });

  final PriceOffer offer;
  final int currentScopeVersion;
  final bool asPro;
  final String timeLabel;
  final VoidCallback onProEditOffer;
  final VoidCallback onOwnerOpenComparison;

  @override
  Widget build(BuildContext context) {
    final isAccepted = offer.status == PriceOfferStatus.accepted;
    final isDeclined = offer.status == PriceOfferStatus.declined;
    final isOutdated = offer.isOutdatedForScope(currentScopeVersion);

    final (statusText, badgeType) = isAccepted
        ? ('تم قبول العرض — جاهز للعقد', BunyanBadgeType.verified)
        : isDeclined
            ? ('مغلق', BunyanBadgeType.info)
            : isOutdated
                ? ('يحتاج تأكيد النطاق المحدّث', BunyanBadgeType.warning)
                : ('مطابق للنطاق #$currentScopeVersion', BunyanBadgeType.info);

    return Container(
      key: ValueKey<String>('thread_offer_card_${offer.id}'),
      margin: const EdgeInsets.symmetric(vertical: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: BunyanColors.cardBg,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: isAccepted
              ? BunyanColors.verifiedBorder
              : (isOutdated
                  ? BunyanColors.warningBorder
                  : BunyanColors.primary800.withValues(alpha: 0.3)),
          width: isAccepted ? 1.5 : 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.request_quote_outlined,
                    size: 16,
                    color: BunyanColors.primary800,
                  ),
                  const SizedBox(width: 5),
                  Text(
                    'عرض سعر • ${offer.code}',
                    style: const TextStyle(
                      fontSize: 12.2,
                      fontWeight: FontWeight.w700,
                      color: BunyanColors.primary800,
                      fontFeatures: BunyanTypography.tabularNums,
                    ),
                  ),
                ],
              ),
              BunyanStatusBadge(label: statusText, type: badgeType),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  offer.proName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13.4,
                    fontWeight: FontWeight.w700,
                    color: BunyanColors.inkPrimary,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                offer.formattedTotal,
                style: const TextStyle(
                  fontSize: 16.5,
                  fontWeight: FontWeight.w800,
                  color: BunyanColors.primary800,
                  fontFeatures: BunyanTypography.tabularNums,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            '${offer.coverageType.shortLabel} • ${offer.durationDays} يوم • ${offer.milestones.length} مراحل تسليم • $timeLabel',
            style: const TextStyle(
              fontSize: 11.6,
              color: BunyanColors.inkMuted,
              fontFeatures: BunyanTypography.tabularNums,
            ),
          ),
          if (!isAccepted && !isDeclined) ...[
            const SizedBox(height: 10),
            if (asPro)
              OutlinedButton.icon(
                key: ValueKey<String>('thread_offer_edit_${offer.id}'),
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
                  backgroundColor: BunyanColors.primary800,
                  minimumSize: const Size(double.infinity, 38),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(4),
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
    );
  }
}
