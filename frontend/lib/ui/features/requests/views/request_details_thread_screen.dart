import 'package:flutter/material.dart';

import '../../../../data/repositories/service_requests_repository.dart';
import '../../../../domain/models/directory_pro_profile.dart';
import '../../../../domain/models/service_request.dart';
import '../../../core/motion/bunyan_motion.dart';
import '../../../core/theme/bunyan_colors.dart';
import '../../../core/theme/bunyan_typography.dart';
import '../../../core/widgets/bunyan_status_badge.dart';
import '../../auth/view_models/auth_session_controller.dart';

/// شاشة تفاصيل الطلب والمحادثة السياقية المرتبطة به (`1-to-1`):
/// - للمالك: يرى حالة طلبه، ويمكنه ترقية الطلب المباشر نفسه إلى منشور أو مواصلة المحادثة.
/// - للمهني الموثّق: يقرأ وصف الطلب والموقع والمرفق ويرد على المالك في نفس السياق.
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
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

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
    super.dispose();
  }

  void _sendReply() {
    final text = _messageController.text.trim();
    if (text.isEmpty) return;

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
    );

    _messageController.clear();
    FocusScope.of(context).unfocus();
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
        final isReplied = req.status == ServiceRequestStatus.replied;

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
              // 1. بطاقة ملخص سياق الطلب والحالة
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
                      children: [
                        Expanded(
                          child: Text(
                            req.workType,
                            style: const TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                              color: BunyanColors.inkPrimary,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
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
                                  ),
                                ),
                              ),
                            ],
                          ),
                      ],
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
                                borderRadius: BorderRadius.circular(4),
                                border: Border.all(color: BunyanColors.border),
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
                                borderRadius: BorderRadius.circular(4),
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
                    if (!asPro && isDirect) ...[
                      const SizedBox(height: 10),
                      OutlinedButton.icon(
                        key: const ValueKey<String>('promote_request_btn'),
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(double.infinity, 38),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                        onPressed: () {
                          widget.requestsRepository.promoteToPublished(req.id);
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
                        icon: const Icon(Icons.campaign_outlined, size: 17),
                        label: const Text(
                          'نشر الطلب للمهنيين المناسبين أيضاً',
                          style: TextStyle(fontSize: 12.6),
                        ),
                      ),
                    ],
                  ],
                ),
              ),

              // 2. سجل المحادثة المرتبط بهذا الطلب
              Expanded(
                child: ListView.builder(
                  controller: _scrollController,
                  padding: const EdgeInsets.all(16),
                  itemCount: req.messages.length,
                  itemBuilder: (context, idx) {
                    final msg = req.messages[idx];
                    final isMine =
                        asPro ? msg.isFromPro : !msg.isFromPro;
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

              // 3. شريط كتابة وإرسال الرسالة
              Container(
                decoration: const BoxDecoration(
                  color: BunyanColors.cardBg,
                  border: Border(top: BorderSide(color: BunyanColors.border)),
                ),
                child: SafeArea(
                  top: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
                    child: Row(
                      children: [
                        Expanded(
                          child: TextField(
                            key: const ValueKey<String>(
                              'thread_message_input',
                            ),
                            controller: _messageController,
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
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 14),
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
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
