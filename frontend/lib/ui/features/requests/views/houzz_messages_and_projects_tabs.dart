import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../data/repositories/service_requests_repository.dart';
import '../../../../domain/models/directory_pro_profile.dart';
import '../../../../domain/models/project_contract.dart';
import '../../../../domain/models/service_request.dart';
import '../../../core/motion/bunyan_motion.dart';
import '../../../core/theme/bunyan_colors.dart';
import '../../../core/theme/bunyan_typography.dart';
import '../../../core/widgets/houzz_pro_widgets.dart';
import '../../auth/view_models/auth_session_controller.dart';

enum _OwnerProjectFilter {
  all,
  awaitingReply,
  withOffers,
  accepted,
}

/// تبويب «مشاريعي وطلباتي» للمالك على طراز Houzz Pro (`M07` / `G02`):
/// يعرض الحالة الفارغة النظيفة مع زر «اطلب خدمة» أو قائمة الطلبات مع البحث والفلترة وعدد عروض الأسعار المستلمة.
class HouzzOwnerProjectsTab extends StatefulWidget {
  const HouzzOwnerProjectsTab({
    required this.session,
    required this.requestsRepository,
    required this.onRequestServiceTap,
    required this.onOpenRequest,
    this.onOpenWorkspace,
    super.key,
  });

  final AuthSessionController session;
  final ServiceRequestsRepository requestsRepository;
  final VoidCallback onRequestServiceTap;
  final ValueChanged<ServiceRequest> onOpenRequest;
  final ValueChanged<ServiceRequest>? onOpenWorkspace;

  @override
  State<HouzzOwnerProjectsTab> createState() => _HouzzOwnerProjectsTabState();
}

class _HouzzOwnerProjectsTabState extends State<HouzzOwnerProjectsTab> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  _OwnerProjectFilter _filter = _OwnerProjectFilter.all;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final myRequests =
        widget.requestsRepository.requestsForOwner(widget.session.userEmail);
    final query = _searchQuery.trim().toLowerCase();

    final filtered = myRequests.where((r) {
      final matchesFilter = switch (_filter) {
        _OwnerProjectFilter.all => true,
        _OwnerProjectFilter.awaitingReply =>
          r.status == ServiceRequestStatus.awaitingProReply,
        _OwnerProjectFilter.withOffers => r.visibleOffersForOwner.isNotEmpty,
        _OwnerProjectFilter.accepted =>
          r.status == ServiceRequestStatus.offerAccepted,
      };
      if (!matchesFilter) return false;
      if (query.isEmpty) return true;
      return r.workType.toLowerCase().contains(query) ||
          r.projectTitle.toLowerCase().contains(query) ||
          r.locationLabel.toLowerCase().contains(query) ||
          (r.targetProName?.toLowerCase().contains(query) ?? false);
    }).toList();

    return ColoredBox(
      color: BunyanColors.proCanvas,
      child: Column(
        children: [
          Container(
            color: Colors.white,
            child: SafeArea(
              bottom: false,
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 680),
                  child: Container(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                    decoration: const BoxDecoration(
                      border: Border(
                        bottom: BorderSide(color: BunyanColors.proBorder),
                      ),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'مشاريعي وطلباتي',
                                style: TextStyle(
                                  fontSize: 19,
                                  fontWeight: FontWeight.w800,
                                  color: BunyanColors.proCharcoal,
                                  letterSpacing: -0.3,
                                ),
                              ),
                              Text(
                                myRequests.isEmpty
                                    ? 'إدارة طلبات الخدمات والعروض المستلمة'
                                    : '${myRequests.length} طلبات نشطة ومتابعة العروض',
                                style: const TextStyle(
                                  fontSize: 11.8,
                                  color: BunyanColors.inkMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (myRequests.isNotEmpty)
                          FilledButton.icon(
                            style: FilledButton.styleFrom(
                              backgroundColor: BunyanColors.proCharcoal,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 8,
                              ),
                              minimumSize: const Size(0, 36),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                            onPressed: widget.onRequestServiceTap,
                            icon: const Icon(Icons.add_rounded, size: 17),
                            label: const Text(
                              'اطلب خدمة',
                              style: TextStyle(
                                fontSize: 12.2,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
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
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
                  children: [
                    if (myRequests.isEmpty)
                      BunyanEntranceItem(
                        child: HouzzSectionCard(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            children: [
                              Container(
                                width: 54,
                                height: 54,
                                decoration: BoxDecoration(
                                  color: BunyanColors.proSquircleBg,
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                alignment: Alignment.center,
                                child: const Icon(
                                  Icons.assignment_outlined,
                                  size: 26,
                                  color: BunyanColors.proCharcoal,
                                ),
                              ),
                              const SizedBox(height: 12),
                              const Text(
                                'ستجد هنا طلباتك بعد إرسالها',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 15.5,
                                  fontWeight: FontWeight.w800,
                                  color: BunyanColors.proCharcoal,
                                ),
                              ),
                              const SizedBox(height: 6),
                              const Text(
                                'ابدأ بإرسال طلب مباشر لمهني اخترته أو أرسل طلباً لتصلك عروض المهنيين المناسبين.',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 12.8,
                                  height: 1.5,
                                  color: BunyanColors.inkMuted,
                                ),
                              ),
                              const SizedBox(height: 16),
                              FilledButton.icon(
                                key: const ValueKey<String>(
                                  'empty_projects_request_btn',
                                ),
                                style: FilledButton.styleFrom(
                                  backgroundColor: BunyanColors.proCharcoal,
                                  foregroundColor: Colors.white,
                                  minimumSize: const Size(180, 44),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                ),
                                onPressed: widget.onRequestServiceTap,
                                icon: const Icon(
                                  Icons.add_task_rounded,
                                  size: 18,
                                ),
                                label: const Text(
                                  'اطلب خدمة',
                                  style: TextStyle(fontWeight: FontWeight.w700),
                                ),
                              ),
                            ],
                          ),
                        ),
                      )
                    else ...[
                      Container(
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: BunyanColors.proBorder),
                        ),
                        child: TextField(
                          key: const ValueKey<String>(
                            'owner_projects_search_input',
                          ),
                          controller: _searchController,
                          onChanged: (v) => setState(() => _searchQuery = v),
                          decoration: InputDecoration(
                            hintText: 'ابحث في مشاريعك أو طلباتك...',
                            hintStyle: const TextStyle(
                              fontSize: 12.6,
                              color: BunyanColors.inkHint,
                            ),
                            prefixIcon: const Icon(
                              Icons.search_rounded,
                              size: 20,
                              color: BunyanColors.inkMuted,
                            ),
                            suffixIcon: _searchQuery.isNotEmpty
                                ? IconButton(
                                    icon: const Icon(
                                      Icons.close_rounded,
                                      size: 18,
                                    ),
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
                              horizontal: 12,
                              vertical: 11,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            _CompactTabPill(
                              label: 'الكل (${myRequests.length})',
                              selected: _filter == _OwnerProjectFilter.all,
                              onTap: () => setState(
                                () => _filter = _OwnerProjectFilter.all,
                              ),
                            ),
                            const SizedBox(width: 6),
                            _CompactTabPill(
                              label: 'بانتظار رد',
                              selected:
                                  _filter == _OwnerProjectFilter.awaitingReply,
                              onTap: () => setState(
                                () =>
                                    _filter = _OwnerProjectFilter.awaitingReply,
                              ),
                            ),
                            const SizedBox(width: 6),
                            _CompactTabPill(
                              label: 'عروض مستلمة',
                              selected:
                                  _filter == _OwnerProjectFilter.withOffers,
                              onTap: () => setState(
                                () => _filter = _OwnerProjectFilter.withOffers,
                              ),
                            ),
                            const SizedBox(width: 6),
                            _CompactTabPill(
                              label: 'مقبول',
                              selected: _filter == _OwnerProjectFilter.accepted,
                              onTap: () => setState(
                                () => _filter = _OwnerProjectFilter.accepted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      if (filtered.isEmpty)
                        HouzzSectionCard(
                          padding: const EdgeInsets.all(18),
                          child: Column(
                            children: [
                              const Text(
                                'لا توجد طلبات مطابقة للبحث الحالي',
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: BunyanColors.proCharcoal,
                                ),
                              ),
                              const SizedBox(height: 6),
                              TextButton(
                                onPressed: () {
                                  _searchController.clear();
                                  setState(() {
                                    _searchQuery = '';
                                    _filter = _OwnerProjectFilter.all;
                                  });
                                },
                                child: const Text('عرض كل الطلبات'),
                              ),
                            ],
                          ),
                        )
                      else
                        for (var i = 0; i < filtered.length; i++) ...[
                          BunyanEntranceItem(
                            index: i,
                            child: _HouzzOwnerRequestCard(
                              request: filtered[i],
                              onTap: () => widget.onOpenRequest(filtered[i]),
                              onOpenWorkspace: widget.onOpenWorkspace != null
                                  ? () => widget.onOpenWorkspace!(filtered[i])
                                  : null,
                            ),
                          ),
                          const SizedBox(height: 10),
                        ],
                    ],
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _HouzzOwnerRequestCard extends StatelessWidget {
  const _HouzzOwnerRequestCard({
    required this.request,
    required this.onTap,
    this.onOpenWorkspace,
  });

  final ServiceRequest request;
  final VoidCallback onTap;
  final VoidCallback? onOpenWorkspace;

  @override
  Widget build(BuildContext context) {
    final isReplied = request.status != ServiceRequestStatus.awaitingProReply;
    final isAccepted = request.status == ServiceRequestStatus.offerAccepted;
    final visibleOffers = request.visibleOffersForOwner;
    final proThreads = request.activeProThreads();
    final hasUnreadReply =
        request.messages.any((m) => m.isFromPro && !m.isReadByOwner);

    final stripeColor = isAccepted
        ? BunyanColors.proEmerald
        : (visibleOffers.isNotEmpty
            ? BunyanColors.proBlue
            : (isReplied ? BunyanColors.proBlue : BunyanColors.proAmber));
    final dotColor = isAccepted
        ? BunyanColors.proEmerald
        : (isReplied ? BunyanColors.proEmerald : BunyanColors.proAmber);

    return HouzzStripeTile(
      tileKey: ValueKey<String>('owner_request_card_${request.id}'),
      stripeColor: stripeColor,
      backgroundColor: Colors.white,
      padding: const EdgeInsets.all(14),
      onTap: onTap,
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
                    fontWeight: FontWeight.w800,
                    color: BunyanColors.proCharcoal,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              HouzzDotPill(
                label: request.statusLabel,
                dotColor: dotColor,
              ),
            ],
          ),
          const SizedBox(height: 5),
          Text(
            request.targetProName != null
                ? 'إلى: ${request.targetProName}'
                : (proThreads.length > 1
                    ? 'طلب منشور (${proThreads.length} محادثات خاصة مع مهنيين)'
                    : 'طلب منشور للمهنيين المناسبين'),
            style: const TextStyle(
              fontSize: 12.6,
              fontWeight: FontWeight.w700,
              color: BunyanColors.proBlue,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            '${request.projectTitle} • ${request.locationLabel}',
            style: const TextStyle(
              fontSize: 12,
              color: BunyanColors.inkMuted,
            ),
          ),
          if (visibleOffers.isNotEmpty || request.contract != null) ...[
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                if (visibleOffers.isNotEmpty)
                  HouzzDotPill(
                    label: visibleOffers.length == 1
                        ? 'عرض سعر واحد مستلم'
                        : '${visibleOffers.length} عروض أسعار مستلمة',
                    dotColor: BunyanColors.proBlue,
                    backgroundColor: BunyanColors.proTileBg,
                  ),
                if (request.contract != null)
                  HouzzDotPill(
                    label: switch (request.contract!.status) {
                      ContractStatus.active =>
                        'عقد نشط • إنجاز ${request.contract!.overallProgressPercent}%',
                      ContractStatus.completed => 'مكتمل ومغلق',
                      ContractStatus.disputed => 'خلاف مرفوع',
                      ContractStatus.mutuallyTerminated => 'مُنهى بالتراضي',
                      _ => request.contract!.statusLabelForViewer(asPro: false),
                    },
                    dotColor: switch (request.contract!.status) {
                      ContractStatus.active ||
                      ContractStatus.completed =>
                        BunyanColors.proEmerald,
                      ContractStatus.disputed => BunyanColors.dangerInk,
                      ContractStatus.mutuallyTerminated => BunyanColors.inkHint,
                      _ => BunyanColors.proAmber,
                    },
                    backgroundColor: BunyanColors.proTileBg,
                  ),
              ],
            ),
          ],
          if ((request.contract?.status.isPostActivation ?? false) &&
              onOpenWorkspace != null) ...[
            const SizedBox(height: 10),
            FilledButton.icon(
              key: ValueKey<String>('owner_open_workspace_btn_${request.id}'),
              style: FilledButton.styleFrom(
                backgroundColor: BunyanColors.proEmerald,
                foregroundColor: Colors.white,
                minimumSize: const Size(double.infinity, 38),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              onPressed: onOpenWorkspace,
              icon: const Icon(Icons.view_timeline_outlined, size: 17),
              label: Text(
                'فتح مساحة المشروع (${request.contract!.overallProgressPercent}%)',
                style: const TextStyle(
                  fontSize: 12.2,
                  fontWeight: FontWeight.w700,
                  fontFeatures: BunyanTypography.tabularNums,
                ),
              ),
            ),
          ],
          const SizedBox(height: 10),
          const Divider(color: BunyanColors.proBorder, height: 1),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                hasUnreadReply
                    ? 'رسالة جديدة من المهني'
                    : '${request.messages.length} رسالة في المحادثة',
                style: TextStyle(
                  fontSize: 11.8,
                  fontWeight:
                      hasUnreadReply ? FontWeight.w700 : FontWeight.w500,
                  color: hasUnreadReply
                      ? BunyanColors.proTerracotta
                      : BunyanColors.inkMuted,
                  fontFeatures: BunyanTypography.tabularNums,
                ),
              ),
              const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'فتح الطلب والمحادثة',
                    style: TextStyle(
                      fontSize: 12.2,
                      fontWeight: FontWeight.w700,
                      color: BunyanColors.proCharcoal,
                    ),
                  ),
                  SizedBox(width: 4),
                  Icon(
                    Icons.chevron_right_rounded,
                    size: 16,
                    color: BunyanColors.proCharcoal,
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}

enum _InboxFilter {
  all,
  unread,
}

class _ExpandedThreadEntry {
  const _ExpandedThreadEntry({
    required this.tileKey,
    required this.request,
    required this.actingAsPro,
    required this.proThreadId,
    required this.counterpartyName,
    required this.lastMessageText,
    required this.lastActivityAt,
    required this.unreadCount,
  });

  final String tileKey;
  final ServiceRequest request;
  final bool actingAsPro;
  final String? proThreadId;
  final String counterpartyName;
  final String? lastMessageText;
  final DateTime lastActivityAt;
  final int unreadCount;
}

/// تبويب «الرسائل» الشامل على طراز Houzz Pro (`M07 Global Messages` + `M16 New Message`):
/// - شريط بحث + فلترة (الكل / غير المقروءة).
/// - عرض سلاسل `1-to-1` معزولة لكل (طلب، مهني) حتى في الطلبات المنشورة المفتوحة.
/// - زر عائم «+ رسالة جديدة» للقفز إلى محادثة أو بدء طلب جديد.
class HouzzGlobalMessagesTab extends StatefulWidget {
  const HouzzGlobalMessagesTab({
    required this.session,
    required this.requestsRepository,
    required this.activeProProfile,
    required this.onOpenThread,
    required this.onNewRequestTap,
    super.key,
  });

  final AuthSessionController session;
  final ServiceRequestsRepository requestsRepository;
  final DirectoryProProfile? activeProProfile;
  final void Function(ServiceRequest request, {String? initialProThreadId})
      onOpenThread;
  final VoidCallback onNewRequestTap;

  @override
  State<HouzzGlobalMessagesTab> createState() => _HouzzGlobalMessagesTabState();
}

class _HouzzGlobalMessagesTabState extends State<HouzzGlobalMessagesTab> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  _InboxFilter _filter = _InboxFilter.all;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<_ExpandedThreadEntry> _buildEntries() {
    final ownerReqs =
        widget.requestsRepository.requestsForOwner(widget.session.userEmail);
    final proReqs = widget.requestsRepository
        .incomingRequestsForPro(widget.activeProProfile);

    final seenIds = <String>{};
    final combined = <ServiceRequest>[];
    for (final r in [...proReqs, ...ownerReqs]) {
      if (seenIds.add(r.id)) {
        combined.add(r);
      }
    }

    final normEmail = widget.session.userEmail?.trim().toLowerCase();
    final entries = <_ExpandedThreadEntry>[];

    for (final req in combined) {
      final actingAsPro =
          req.ownerEmail != normEmail && widget.activeProProfile != null;
      if (actingAsPro) {
        final proId = widget.activeProProfile!.id;
        if (req.stageForPro(proId) == ProLeadStage.archived) {
          continue;
        }
        final msgs = req.messagesForProThread(proId);
        final lastMsg = msgs.isNotEmpty ? msgs.last : null;
        final unread =
            msgs.where((m) => !m.isFromPro && !m.isReadByPro).length;
        entries.add(
          _ExpandedThreadEntry(
            tileKey: 'message_thread_tile_${req.id}',
            request: req,
            actingAsPro: true,
            proThreadId: proId,
            counterpartyName: req.ownerName,
            lastMessageText: lastMsg?.text,
            lastActivityAt: lastMsg?.createdAt ?? req.createdAt,
            unreadCount: unread,
          ),
        );
      } else {
        final threads = req.activeProThreads();
        if (threads.isEmpty) {
          final msgs = req.messagesForProThread(null);
          final lastMsg = msgs.isNotEmpty ? msgs.last : null;
          final unread =
              msgs.where((m) => m.isFromPro && !m.isReadByOwner).length;
          entries.add(
            _ExpandedThreadEntry(
              tileKey: 'message_thread_tile_${req.id}',
              request: req,
              actingAsPro: false,
              proThreadId: null,
              counterpartyName: req.targetProName ?? req.workType,
              lastMessageText: lastMsg?.text,
              lastActivityAt: lastMsg?.createdAt ?? req.createdAt,
              unreadCount: unread,
            ),
          );
        } else {
          for (var i = 0; i < threads.length; i++) {
            final t = threads[i];
            final msgs = req.messagesForProThread(t.proId);
            final lastMsg = msgs.isNotEmpty ? msgs.last : null;
            final unread =
                msgs.where((m) => m.isFromPro && !m.isReadByOwner).length;
            entries.add(
              _ExpandedThreadEntry(
                tileKey: i == 0
                    ? 'message_thread_tile_${req.id}'
                    : 'message_thread_tile_${req.id}_${t.proId}',
                request: req,
                actingAsPro: false,
                proThreadId: t.proId,
                counterpartyName: t.proName,
                lastMessageText: lastMsg?.text,
                lastActivityAt: lastMsg?.createdAt ?? req.createdAt,
                unreadCount: unread,
              ),
            );
          }
        }
      }
    }
    return entries;
  }

  Future<void> _openNewMessageSheet(List<_ExpandedThreadEntry> allEntries) async {
    HapticFeedback.selectionClick();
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
                        'بدء أو متابعة محادثة',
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
                FilledButton.icon(
                  key: const ValueKey<String>(
                    'messages_start_new_request_btn',
                  ),
                  style: FilledButton.styleFrom(
                    backgroundColor: BunyanColors.proCharcoal,
                    foregroundColor: Colors.white,
                    minimumSize: const Size(double.infinity, 44),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  onPressed: () {
                    Navigator.of(sheetCtx).pop();
                    widget.onNewRequestTap();
                  },
                  icon: const Icon(Icons.add_comment_outlined, size: 18),
                  label: const Text(
                    'بدء طلب خدمة ومحادثة جديدة',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
                if (allEntries.isNotEmpty) ...[
                  const SizedBox(height: 14),
                  const Text(
                    'الانتقال السريع إلى محادثة نشطة:',
                    style: TextStyle(
                      fontSize: 12.2,
                      fontWeight: FontWeight.w700,
                      color: BunyanColors.inkMuted,
                    ),
                  ),
                  const SizedBox(height: 8),
                  for (final entry in allEntries.take(6))
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: HouzzClientAvatar(
                        name: entry.counterpartyName,
                        size: 36,
                      ),
                      title: Text(
                        entry.counterpartyName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 13.4,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      subtitle: Text(
                        entry.request.workType,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11.8,
                          color: BunyanColors.inkMuted,
                        ),
                      ),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () {
                        Navigator.of(sheetCtx).pop();
                        widget.onOpenThread(
                          entry.request,
                          initialProThreadId: entry.proThreadId,
                        );
                      },
                    ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final allEntries = _buildEntries();
    final unreadThreadCount =
        allEntries.where((e) => e.unreadCount > 0).length;
    final query = _searchQuery.trim().toLowerCase();

    final filtered = allEntries.where((e) {
      if (_filter == _InboxFilter.unread && e.unreadCount == 0) {
        return false;
      }
      if (query.isEmpty) return true;
      return e.counterpartyName.toLowerCase().contains(query) ||
          e.request.workType.toLowerCase().contains(query) ||
          e.request.locationLabel.toLowerCase().contains(query) ||
          (e.lastMessageText?.toLowerCase().contains(query) ?? false);
    }).toList();

    return ColoredBox(
      color: BunyanColors.proCanvas,
      child: Stack(
        children: [
          Column(
            children: [
              Container(
                color: Colors.white,
                child: SafeArea(
                  bottom: false,
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 680),
                      child: Container(
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                        decoration: const BoxDecoration(
                          border: Border(
                            bottom: BorderSide(color: BunyanColors.proBorder),
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(
                              children: [
                                const Expanded(
                                  child: Text(
                                    'الرسائل',
                                    style: TextStyle(
                                      fontSize: 19,
                                      fontWeight: FontWeight.w800,
                                      color: BunyanColors.proCharcoal,
                                      letterSpacing: -0.3,
                                    ),
                                  ),
                                ),
                                if (unreadThreadCount > 0)
                                  HouzzDotPill(
                                    label: '$unreadThreadCount غير مقروءة',
                                    dotColor: BunyanColors.proTerracotta,
                                  ),
                              ],
                            ),
                            if (allEntries.isNotEmpty) ...[
                              const SizedBox(height: 10),
                              Container(
                                decoration: BoxDecoration(
                                  color: BunyanColors.proTileBg,
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                    color: BunyanColors.proBorder,
                                  ),
                                ),
                                child: TextField(
                                  key: const ValueKey<String>(
                                    'messages_search_input',
                                  ),
                                  controller: _searchController,
                                  onChanged: (v) =>
                                      setState(() => _searchQuery = v),
                                  decoration: InputDecoration(
                                    hintText:
                                        'ابحث باسم الطرف أو نوع العمل أو النص...',
                                    hintStyle: const TextStyle(
                                      fontSize: 12.4,
                                      color: BunyanColors.inkHint,
                                    ),
                                    prefixIcon: const Icon(
                                      Icons.search_rounded,
                                      size: 19,
                                      color: BunyanColors.inkMuted,
                                    ),
                                    suffixIcon: _searchQuery.isNotEmpty
                                        ? IconButton(
                                            icon: const Icon(
                                              Icons.close_rounded,
                                              size: 18,
                                            ),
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
                                      horizontal: 12,
                                      vertical: 10,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 8),
                              Row(
                                children: [
                                  _CompactTabPill(
                                    pillKey: const ValueKey<String>(
                                      'messages_filter_all',
                                    ),
                                    label: 'الكل (${allEntries.length})',
                                    selected: _filter == _InboxFilter.all,
                                    onTap: () => setState(
                                      () => _filter = _InboxFilter.all,
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  _CompactTabPill(
                                    pillKey: const ValueKey<String>(
                                      'messages_filter_unread',
                                    ),
                                    label: 'غير المقروءة ($unreadThreadCount)',
                                    selected: _filter == _InboxFilter.unread,
                                    onTap: () => setState(
                                      () => _filter = _InboxFilter.unread,
                                    ),
                                  ),
                                ],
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
                      padding: const EdgeInsets.fromLTRB(16, 14, 16, 86),
                      children: [
                        if (allEntries.isEmpty)
                          BunyanEntranceItem(
                            child: HouzzSectionCard(
                              padding: const EdgeInsets.all(24),
                              child: Column(
                                children: [
                                  Container(
                                    width: 54,
                                    height: 54,
                                    decoration: BoxDecoration(
                                      color: BunyanColors.proSquircleBg,
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                    alignment: Alignment.center,
                                    child: const Icon(
                                      Icons.chat_bubble_outline_rounded,
                                      size: 26,
                                      color: BunyanColors.proCharcoal,
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  const Text(
                                    'لا توجد رسائل بعد',
                                    style: TextStyle(
                                      fontSize: 15.5,
                                      fontWeight: FontWeight.w800,
                                      color: BunyanColors.proCharcoal,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  const Text(
                                    'عند مراسلة مهني أو استقبال رد على طلبك، ستفتح المحادثة المرتبطة بالطلب هنا.',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontSize: 12.8,
                                      height: 1.5,
                                      color: BunyanColors.inkMuted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          )
                        else if (filtered.isEmpty)
                          HouzzSectionCard(
                            padding: const EdgeInsets.all(18),
                            child: Column(
                              children: [
                                const Text(
                                  'لا توجد محادثات مطابقة للفلتر أو البحث',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w700,
                                    color: BunyanColors.proCharcoal,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                TextButton(
                                  onPressed: () {
                                    _searchController.clear();
                                    setState(() {
                                      _searchQuery = '';
                                      _filter = _InboxFilter.all;
                                    });
                                  },
                                  child: const Text('عرض كل المحادثات'),
                                ),
                              ],
                            ),
                          )
                        else
                          for (var i = 0; i < filtered.length; i++) ...[
                            BunyanEntranceItem(
                              index: i,
                              child: _GlobalThreadTile(
                                entry: filtered[i],
                                onTap: () => widget.onOpenThread(
                                  filtered[i].request,
                                  initialProThreadId: filtered[i].proThreadId,
                                ),
                              ),
                            ),
                            const SizedBox(height: 8),
                          ],
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
          PositionedDirectional(
            bottom: 16,
            end: 16,
            child: SafeArea(
              top: false,
              child: FilledButton.icon(
                key: const ValueKey<String>('messages_new_fab_btn'),
                style: FilledButton.styleFrom(
                  backgroundColor: BunyanColors.proCharcoal,
                  foregroundColor: Colors.white,
                  elevation: 3,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
                onPressed: () => _openNewMessageSheet(allEntries),
                icon: const Icon(Icons.edit_square, size: 17),
                label: const Text(
                  'رسالة جديدة',
                  style: TextStyle(fontSize: 12.6, fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _GlobalThreadTile extends StatelessWidget {
  const _GlobalThreadTile({
    required this.entry,
    required this.onTap,
  });

  final _ExpandedThreadEntry entry;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final unread = entry.unreadCount;
    return HouzzStripeTile(
      tileKey: ValueKey<String>(entry.tileKey),
      stripeColor:
          unread > 0 ? BunyanColors.proTerracotta : BunyanColors.proBlue,
      backgroundColor: Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 11),
      onTap: onTap,
      child: Row(
        children: [
          HouzzClientAvatar(name: entry.counterpartyName, size: 40),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        entry.counterpartyName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 13.8,
                          fontWeight: FontWeight.w800,
                          color: BunyanColors.proCharcoal,
                        ),
                      ),
                    ),
                    if (unread > 0) ...[
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: BunyanColors.proTerracotta,
                          borderRadius: BorderRadius.circular(99),
                        ),
                        child: Text(
                          '$unread',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 10.8,
                            fontWeight: FontWeight.w700,
                            fontFeatures: BunyanTypography.tabularNums,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  '${entry.request.workType} • ${entry.request.locationLabel}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11.6,
                    color: BunyanColors.proBlue,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (entry.lastMessageText != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    entry.lastMessageText!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12.2,
                      color: BunyanColors.inkMuted,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 6),
          const Icon(
            Icons.chevron_right_rounded,
            size: 18,
            color: BunyanColors.inkHint,
          ),
        ],
      ),
    );
  }
}

class _CompactTabPill extends StatelessWidget {
  const _CompactTabPill({
    required this.label,
    required this.selected,
    required this.onTap,
    this.pillKey,
  });

  final Key? pillKey;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? BunyanColors.proCharcoal : Colors.white,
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
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 11.6,
              fontWeight: FontWeight.w600,
              color: selected ? Colors.white : BunyanColors.proCharcoal,
              fontFeatures: BunyanTypography.tabularNums,
            ),
          ),
        ),
      ),
    );
  }
}

