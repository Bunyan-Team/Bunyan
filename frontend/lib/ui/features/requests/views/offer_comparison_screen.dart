import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../data/repositories/pro_directory_repository.dart';
import '../../../../data/repositories/service_requests_repository.dart';
import '../../../../domain/models/directory_pro_profile.dart';
import '../../../../domain/models/price_offer.dart';
import '../../../../domain/models/project_contract.dart';
import '../../../../domain/models/service_request.dart';
import '../../../core/motion/bunyan_motion.dart';
import '../../../core/theme/bunyan_colors.dart';
import '../../../core/theme/bunyan_typography.dart';
import '../../../core/widgets/houzz_pro_widgets.dart';
import '../../pro_directory/views/public_pro_profile_screen.dart';
import 'contract_agreement_screen.dart';

enum _OfferSortMode {
  lowestPrice,
  fastestDuration,
  highestExperience,
}

/// شاشة مقارنة عروض الأسعار المستلمة على الطلب واتخاذ قرار القبول على طراز Houzz Pro (`G04`):
/// - بطاقات بيضاء هادئة بشريط لوني جانبي (`4px`)، صورة دائرية للمهني، وكبسولة نقطة واحدة للحالة.
/// - فحص توافق كل عرض مع آخر إصدار لنطاق الطلب (`scopeVersion`) وتعطيل قبول أي عرض مقفل تلقائياً.
class OfferComparisonScreen extends StatefulWidget {
  const OfferComparisonScreen({
    required this.requestId,
    required this.requestsRepository,
    this.isOwnerView = true,
    this.viewerEmail = '',
    this.viewerName = '',
    super.key,
  });

  final String requestId;
  final ServiceRequestsRepository requestsRepository;
  final bool isOwnerView;
  final String viewerEmail;
  final String viewerName;

  @override
  State<OfferComparisonScreen> createState() => _OfferComparisonScreenState();
}

class _OfferComparisonScreenState extends State<OfferComparisonScreen> {
  _OfferSortMode _sortMode = _OfferSortMode.lowestPrice;
  final Set<String> _expandedOfferIds = <String>{};

  @override
  void initState() {
    super.initState();
    if (widget.isOwnerView) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          widget.requestsRepository.markOffersViewedByOwner(widget.requestId);
        }
      });
    }
  }

  List<PriceOffer> _sortedOffers(List<PriceOffer> raw) {
    final copy = List<PriceOffer>.from(raw);
    copy.sort((a, b) {
      if (a.status == PriceOfferStatus.accepted &&
          b.status != PriceOfferStatus.accepted) {
        return -1;
      }
      if (b.status == PriceOfferStatus.accepted &&
          a.status != PriceOfferStatus.accepted) {
        return 1;
      }
      if (a.status == PriceOfferStatus.declined &&
          b.status != PriceOfferStatus.declined) {
        return 1;
      }
      if (b.status == PriceOfferStatus.declined &&
          a.status != PriceOfferStatus.declined) {
        return -1;
      }
      return switch (_sortMode) {
        _OfferSortMode.lowestPrice => a.currency != b.currency
            ? a.currency.index.compareTo(b.currency.index)
            : a.totalAmount.compareTo(b.totalAmount),
        _OfferSortMode.fastestDuration =>
          a.durationDays.compareTo(b.durationDays),
        _OfferSortMode.highestExperience =>
          b.proYearsExperience.compareTo(a.proYearsExperience),
      };
    });
    return copy;
  }

  Future<void> _declineOffer(ServiceRequest req, PriceOffer offer) async {
    final reason = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (sheetCtx) => _DeclineOfferReasonSheet(proName: offer.proName),
    );
    if (reason == null || !mounted) return;

    final ok = widget.requestsRepository.declineOffer(
      requestId: req.id,
      offerId: offer.id,
      reason: reason,
    );
    if (!ok || !mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: BunyanColors.proCharcoal,
          content: Text(
            'تم إبلاغ ${offer.proName} برفض العرض.',
            style: const TextStyle(color: Colors.white, fontSize: 12.8),
          ),
        ),
      );
  }

  void _openContract(ServiceRequest req) {
    ScaffoldMessenger.maybeOf(context)?.hideCurrentSnackBar();
    Navigator.of(context).push(
      BunyanPageRoute<void>(
        style: BunyanTransitionStyle.slideDirectional,
        builder: (ctx) => ContractAgreementScreen(
          requestId: req.id,
          requestsRepository: widget.requestsRepository,
          asPro: !widget.isOwnerView,
          viewerName: widget.viewerName.trim().isNotEmpty
              ? widget.viewerName.trim()
              : (widget.isOwnerView
                  ? req.ownerName
                  : (req.acceptedOffer?.proName ?? '')),
          viewerEmail: widget.viewerEmail,
        ),
      ),
    );
  }

  DirectoryProProfile? _resolveProProfile(String proId) {
    for (final p in const ProDirectoryRepository().getAllProfiles()) {
      if (p.id == proId) {
        return widget.requestsRepository.enrichProProfileWithContractStats(p);
      }
    }
    return null;
  }

  void _openProProfile(DirectoryProProfile profile) {
    ScaffoldMessenger.maybeOf(context)?.hideCurrentSnackBar();
    Navigator.of(context).push(
      BunyanPageRoute<void>(
        style: BunyanTransitionStyle.slideDirectional,
        builder: (ctx) => PublicProProfileScreen(
          profile: profile,
          onContactPro: () => Navigator.of(ctx).pop(),
        ),
      ),
    );
  }

  void _acceptOffer(ServiceRequest req, PriceOffer offer) {
    HapticFeedback.mediumImpact();
    final ok = widget.requestsRepository.acceptOffer(
      requestId: req.id,
      offerId: offer.id,
    );
    if (!ok || !mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: BunyanColors.proCharcoal,
          content: Text(
            'تم قبول عرض ${offer.proName} (${offer.formattedTotal}) — جاهز لمراجعة العقد والتوقيع.',
            style: const TextStyle(color: Colors.white, fontSize: 12.8),
          ),
          action: SnackBarAction(
            label: 'فتح العقد',
            textColor: const Color(0xFF93C5FD),
            onPressed: () {
              final refreshed = widget.requestsRepository.findById(req.id);
              if (refreshed != null) _openContract(refreshed);
            },
          ),
        ),
      );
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
            appBar: AppBar(title: const Text('مقارنة العروض')),
            body: const Center(child: Text('لم يُعثر على الطلب.')),
          );
        }

        final visibleRaw =
            widget.isOwnerView ? req.visibleOffersForOwner : req.offers;
        final offers = _sortedOffers(visibleRaw);
        final distinctCurrencies = offers.map((o) => o.currency).toSet();
        final hasMixedCurrencies = distinctCurrencies.length > 1;
        final hasAccepted = req.status == ServiceRequestStatus.offerAccepted;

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
              key: const ValueKey<String>('comparison_back_btn'),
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
                  'مقارنة عروض الأسعار (${offers.length})',
                  style: const TextStyle(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w800,
                    color: BunyanColors.proCharcoal,
                    fontFeatures: BunyanTypography.tabularNums,
                  ),
                ),
                Text(
                  '${req.workType} • النطاق #${req.scopeVersion}',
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
          body: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 680),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
                children: [
                  if (offers.length > 1) ...[
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          _SortPill(
                            pillKey: const ValueKey<String>('sort_offers_price'),
                            label: 'الأقل سعراً',
                            selected: _sortMode == _OfferSortMode.lowestPrice,
                            onTap: () => setState(
                              () => _sortMode = _OfferSortMode.lowestPrice,
                            ),
                          ),
                          const SizedBox(width: 6),
                          _SortPill(
                            pillKey:
                                const ValueKey<String>('sort_offers_duration'),
                            label: 'الأسرع مدة',
                            selected:
                                _sortMode == _OfferSortMode.fastestDuration,
                            onTap: () => setState(
                              () => _sortMode = _OfferSortMode.fastestDuration,
                            ),
                          ),
                          const SizedBox(width: 6),
                          _SortPill(
                            pillKey: const ValueKey<String>(
                              'sort_offers_experience',
                            ),
                            label: 'الأعلى خبرة',
                            selected:
                                _sortMode == _OfferSortMode.highestExperience,
                            onTap: () => setState(
                              () =>
                                  _sortMode = _OfferSortMode.highestExperience,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                  if (hasMixedCurrencies) ...[
                    HouzzStripeTile(
                      key: const ValueKey<String>(
                        'mixed_currency_warning_tile',
                      ),
                      stripeColor: BunyanColors.proAmber,
                      backgroundColor: const Color(0xFFFEF8EC),
                      child: Text(
                        'توجد عروض بعملات مختلفة (${distinctCurrencies.map((c) => c.label).join(' و ')}) — تُعرض مجمّعة حسب العملة دون تحويل صرف تلقائي.',
                        style: const TextStyle(
                          fontSize: 12.2,
                          fontWeight: FontWeight.w600,
                          color: BunyanColors.proCharcoal,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                  if (offers.isEmpty)
                    const HouzzSectionCard(
                      padding: EdgeInsets.all(20),
                      child: Text(
                        'لم تصل عروض أسعار على هذا الطلب حتى الآن.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: BunyanColors.inkMuted),
                      ),
                    )
                  else
                    for (var i = 0; i < offers.length; i++) ...[
                      BunyanEntranceItem(
                        index: i,
                        child: _OfferComparisonCard(
                          offer: offers[i],
                          currentScopeVersion: req.scopeVersion,
                          isExpanded: _expandedOfferIds.contains(offers[i].id),
                          canOwnerAct: widget.isOwnerView && !hasAccepted,
                          contractStatus: offers[i].status ==
                                  PriceOfferStatus.accepted
                              ? req.contract?.status
                              : null,
                          onToggleExpand: () {
                            setState(() {
                              if (_expandedOfferIds.contains(offers[i].id)) {
                                _expandedOfferIds.remove(offers[i].id);
                              } else {
                                _expandedOfferIds.add(offers[i].id);
                              }
                            });
                          },
                          onAccept: () => _acceptOffer(req, offers[i]),
                          onDecline: () => _declineOffer(req, offers[i]),
                          onOpenContract: () => _openContract(req),
                          onViewProProfile: () {
                            final resolved = _resolveProProfile(offers[i].proId);
                            if (resolved != null) {
                              _openProProfile(resolved);
                            }
                          },
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _SortPill extends StatelessWidget {
  const _SortPill({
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
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: selected ? Colors.white : BunyanColors.proCharcoal,
            ),
          ),
        ),
      ),
    );
  }
}

class _OfferComparisonCard extends StatelessWidget {
  const _OfferComparisonCard({
    required this.offer,
    required this.currentScopeVersion,
    required this.isExpanded,
    required this.canOwnerAct,
    required this.onToggleExpand,
    required this.onAccept,
    required this.onDecline,
    required this.onOpenContract,
    this.onViewProProfile,
    this.contractStatus,
  });

  final PriceOffer offer;
  final int currentScopeVersion;
  final bool isExpanded;
  final bool canOwnerAct;
  final VoidCallback onToggleExpand;
  final VoidCallback onAccept;
  final VoidCallback onDecline;
  final VoidCallback onOpenContract;
  final VoidCallback? onViewProProfile;
  final ContractStatus? contractStatus;

  @override
  Widget build(BuildContext context) {
    final isAccepted = offer.status == PriceOfferStatus.accepted;
    final isDeclined = offer.status == PriceOfferStatus.declined;
    final isOutdated = offer.isOutdatedForScope(currentScopeVersion);

    final (statusLabel, dotColor, stripeColor) = isAccepted
        ? (
            'مقبول — جاهز للعقد',
            BunyanColors.proEmerald,
            BunyanColors.proEmerald,
          )
        : isDeclined
            ? ('مغلق', BunyanColors.inkHint, BunyanColors.inkHint)
            : isOutdated
                ? (
                    'مقفل — بانتظار تأكيد المهني للنطاق #$currentScopeVersion',
                    BunyanColors.proAmber,
                    BunyanColors.proAmber,
                  )
                : (
                    'مطابق للنطاق #$currentScopeVersion',
                    BunyanColors.proBlue,
                    BunyanColors.proBlue,
                  );

    return HouzzStripeTile(
      stripeColor: stripeColor,
      backgroundColor: Colors.white,
      borderColor:
          isAccepted ? BunyanColors.proEmerald : BunyanColors.proBorder,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: InkWell(
                  key: ValueKey<String>(
                    'comparison_view_pro_profile_btn_${offer.id}',
                  ),
                  borderRadius: BorderRadius.circular(8),
                  onTap: onViewProProfile,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 2),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        HouzzClientAvatar(name: offer.proName, size: 38),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                offer.proName,
                                style: const TextStyle(
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w800,
                                  color: BunyanColors.proCharcoal,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Wrap(
                                crossAxisAlignment: WrapCrossAlignment.center,
                                spacing: 5,
                                runSpacing: 2,
                                children: [
                                  Text(
                                    'خبرة ${offer.proYearsExperience} سنة • ${offer.proCompletedProjects > 0 ? '${offer.proCompletedProjects} مشروع منجز' : 'انضم حديثاً'}',
                                    style: const TextStyle(
                                      fontSize: 11.4,
                                      color: BunyanColors.inkMuted,
                                      fontFeatures: BunyanTypography.tabularNums,
                                    ),
                                  ),
                                  if (offer.proRating != null)
                                    Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        const Icon(
                                          Icons.star_rounded,
                                          size: 13.5,
                                          color: BunyanColors.starGold,
                                        ),
                                        const SizedBox(width: 2),
                                        Text(
                                          offer.proRating!.toStringAsFixed(1),
                                          style: const TextStyle(
                                            fontSize: 11.4,
                                            fontWeight: FontWeight.w700,
                                            color: BunyanColors.proCharcoal,
                                            fontFeatures:
                                                BunyanTypography.tabularNums,
                                          ),
                                        ),
                                      ],
                                    ),
                                ],
                              ),
                              if (onViewProProfile != null) ...[
                                const SizedBox(height: 3),
                                const Text(
                                  'عرض ملف المهني والأعمال',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    color: BunyanColors.proBlue,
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
              ),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    offer.formattedTotal,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: BunyanColors.proCharcoal,
                      fontFeatures: BunyanTypography.tabularNums,
                    ),
                  ),
                  Text(
                    offer.code,
                    style: const TextStyle(
                      fontSize: 11,
                      color: BunyanColors.inkHint,
                      fontFeatures: BunyanTypography.tabularNums,
                    ),
                  ),
                  if (offer.discountAmount > 0)
                    Text(
                      'بعد خصم ${formatBunyanAmount(offer.discountAmount)}',
                      style: const TextStyle(
                        fontSize: 10.6,
                        fontWeight: FontWeight.w700,
                        color: BunyanColors.proEmerald,
                        fontFeatures: BunyanTypography.tabularNums,
                      ),
                    ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              HouzzDotPill(label: statusLabel, dotColor: dotColor),
              Text(
                '${offer.coverageType.shortLabel} • ${offer.durationDays} يوم • ${offer.milestones.length} مراحل • صالح ${offer.validityDays} يوم',
                style: const TextStyle(
                  fontSize: 11.6,
                  color: BunyanColors.inkMuted,
                  fontWeight: FontWeight.w600,
                  fontFeatures: BunyanTypography.tabularNums,
                ),
              ),
            ],
          ),
          if (isDeclined && (offer.declineReason?.isNotEmpty ?? false)) ...[
            const SizedBox(height: 8),
            HouzzStripeTile(
              stripeColor: BunyanColors.dangerInk,
              backgroundColor: BunyanColors.dangerBg,
              child: Text(
                'سبب الرفض: ${offer.declineReason}',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: BunyanColors.dangerInk,
                ),
              ),
            ),
          ],
          const SizedBox(height: 8),
          InkWell(
            onTap: onToggleExpand,
            borderRadius: BorderRadius.circular(6),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    isExpanded
                        ? Icons.keyboard_arrow_up_rounded
                        : Icons.keyboard_arrow_down_rounded,
                    size: 18,
                    color: BunyanColors.proBlue,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    isExpanded
                        ? 'إخفاء تفاصيل البنود والمراحل'
                        : 'عرض تفاصيل البنود والمراحل',
                    style: const TextStyle(
                      fontSize: 12.2,
                      fontWeight: FontWeight.w700,
                      color: BunyanColors.proBlue,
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
            child: !isExpanded
                ? const SizedBox.shrink()
                : Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: BunyanColors.proTileBg,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: BunyanColors.proBorder),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'ما يشمله العرض: ${offer.includedScope}',
                            style: const TextStyle(
                              fontSize: 12.2,
                              height: 1.45,
                              color: BunyanColors.proCharcoal,
                            ),
                          ),
                          if (offer.excludedScope.isNotEmpty) ...[
                            const SizedBox(height: 4),
                            Text(
                              'ما لا يشمله: ${offer.excludedScope}',
                              style: const TextStyle(
                                fontSize: 12,
                                color: BunyanColors.inkMuted,
                              ),
                            ),
                          ],
                          if (offer.lineItems.isNotEmpty) ...[
                            const Divider(
                              color: BunyanColors.proBorder,
                              height: 16,
                            ),
                            const Text(
                              'تفاصيل البنود والكميات',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: BunyanColors.proCharcoal,
                              ),
                            ),
                            const SizedBox(height: 4),
                            if (!offer.showUnitBreakdownToOwner)
                              const Text(
                                'تم الاكتفاء بالإجمالي ونطاق العمل دون تفصيل أسعار الوحدات الفردية.',
                                style: TextStyle(
                                  fontSize: 11.8,
                                  color: BunyanColors.inkMuted,
                                ),
                              )
                            else
                              for (final item in offer.lineItems)
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 3),
                                  child: Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Expanded(
                                        child: Text(
                                          '• ${item.title} (${item.quantity % 1 == 0 ? item.quantity.toStringAsFixed(0) : item.quantity} ${item.unit})',
                                          style:
                                              const TextStyle(fontSize: 11.8),
                                        ),
                                      ),
                                      Text(
                                        '${formatBunyanAmount(item.lineTotal)} ${offer.currency.symbol}',
                                        style: const TextStyle(
                                          fontSize: 11.8,
                                          fontWeight: FontWeight.w700,
                                          fontFeatures:
                                              BunyanTypography.tabularNums,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                          ],
                          const Divider(
                            color: BunyanColors.proBorder,
                            height: 16,
                          ),
                          const Text(
                            'مراحل التسليم والدفعات',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: BunyanColors.proCharcoal,
                            ),
                          ),
                          const SizedBox(height: 4),
                          for (var i = 0; i < offer.milestones.length; i++)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 3),
                              child: Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Expanded(
                                    child: Text(
                                      '• ${offer.milestones[i].title} (${offer.milestones[i].estimatedDays} يوم)',
                                      style: const TextStyle(fontSize: 11.8),
                                    ),
                                  ),
                                  Text(
                                    '${formatBunyanAmount(offer.totalAmount * (offer.milestones[i].percentage / 100.0))} ${offer.currency.symbol} (${offer.milestones[i].percentage}%)',
                                    style: const TextStyle(
                                      fontSize: 11.8,
                                      fontWeight: FontWeight.w700,
                                      fontFeatures:
                                          BunyanTypography.tabularNums,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
          ),
          if (isAccepted) ...[
            const SizedBox(height: 12),
            FilledButton.icon(
              key: ValueKey<String>(
                'open_contract_from_comparison_btn_${offer.id}',
              ),
              style: FilledButton.styleFrom(
                backgroundColor: contractStatus == ContractStatus.active
                    ? BunyanColors.proEmerald
                    : BunyanColors.proCharcoal,
                foregroundColor: Colors.white,
                minimumSize: const Size(double.infinity, 42),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              onPressed: onOpenContract,
              icon: const Icon(Icons.description_outlined, size: 18),
              label: Text(
                contractStatus == ContractStatus.active
                    ? 'عرض العقد المعتمد'
                    : 'مراجعة وتوقيع العقد',
                style: const TextStyle(
                  fontSize: 13.4,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ] else if (canOwnerAct && !isDeclined) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                OutlinedButton(
                  key: ValueKey<String>('comparison_decline_btn_${offer.id}'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: BunyanColors.dangerInk,
                    side: const BorderSide(color: BunyanColors.proBorder),
                    minimumSize: const Size(0, 42),
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  onPressed: onDecline,
                  child: const Text(
                    'رفض',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: FilledButton.icon(
                    key: ValueKey<String>('comparison_accept_btn_${offer.id}'),
                    style: FilledButton.styleFrom(
                      backgroundColor: BunyanColors.proCharcoal,
                      foregroundColor: Colors.white,
                      minimumSize: const Size(double.infinity, 42),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    onPressed: isOutdated ? null : onAccept,
                    icon: Icon(
                      isOutdated
                          ? Icons.lock_outline_rounded
                          : Icons.check_circle_outline_rounded,
                      size: 18,
                    ),
                    label: Text(
                      isOutdated
                          ? 'بانتظار تأكيد المهني للنطاق #$currentScopeVersion'
                          : 'قبول العرض',
                      style: const TextStyle(
                        fontSize: 13.5,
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
}

class _DeclineOfferReasonSheet extends StatefulWidget {
  const _DeclineOfferReasonSheet({required this.proName});

  final String proName;

  @override
  State<_DeclineOfferReasonSheet> createState() =>
      _DeclineOfferReasonSheetState();
}

class _DeclineOfferReasonSheetState extends State<_DeclineOfferReasonSheet> {
  static const List<String> _presets = <String>[
    'السعر أعلى من الميزانية المرصودة',
    'المدة الزمنية طويلة',
    'تم اختيار عرض آخر أنسب',
    'تم تعديل متطلبات المشروع',
  ];

  final TextEditingController _reasonController = TextEditingController();
  String _selectedPreset = '';

  @override
  void dispose() {
    _reasonController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        18,
        14,
        18,
        18 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'رفض عرض ${widget.proName}',
                    style: const TextStyle(
                      fontSize: 16,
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
              'اختر سبب الرفض أو اكتب توضيحاً مختصراً لمقدم الخدمة:',
              style: TextStyle(
                fontSize: 12.2,
                color: BunyanColors.inkMuted,
              ),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final preset in _presets)
                  ChoiceChip(
                    label: Text(preset),
                    selected: _selectedPreset == preset,
                    showCheckmark: false,
                    selectedColor: BunyanColors.proCharcoal,
                    labelStyle: TextStyle(
                      fontSize: 11.8,
                      fontWeight: FontWeight.w600,
                      color: _selectedPreset == preset
                          ? Colors.white
                          : BunyanColors.proCharcoal,
                    ),
                    onSelected: (_) {
                      setState(() {
                        _selectedPreset = preset;
                        _reasonController.text = preset;
                      });
                    },
                  ),
              ],
            ),
            const SizedBox(height: 12),
            TextField(
              key: const ValueKey<String>('decline_reason_input'),
              controller: _reasonController,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: 'سبب الرفض',
                hintText: 'مثال: الميزانية المتاحة أقل من إجمالي العرض',
              ),
            ),
            const SizedBox(height: 14),
            FilledButton(
              key: const ValueKey<String>('confirm_decline_offer_btn'),
              style: FilledButton.styleFrom(
                backgroundColor: BunyanColors.dangerInk,
                foregroundColor: Colors.white,
                minimumSize: const Size(double.infinity, 44),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              onPressed: () {
                final text = _reasonController.text.trim();
                Navigator.of(context).pop(
                  text.isEmpty ? 'تم اختيار عرض آخر' : text,
                );
              },
              child: const Text(
                'تأكيد رفض العرض',
                style: TextStyle(
                  fontSize: 13.8,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
