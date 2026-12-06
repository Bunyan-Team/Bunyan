import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../data/repositories/service_requests_repository.dart';
import '../../../../domain/models/price_offer.dart';
import '../../../../domain/models/service_request.dart';
import '../../../core/motion/bunyan_motion.dart';
import '../../../core/theme/bunyan_colors.dart';
import '../../../core/theme/bunyan_typography.dart';
import '../../../core/widgets/houzz_pro_widgets.dart';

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
    super.key,
  });

  final String requestId;
  final ServiceRequestsRepository requestsRepository;
  final bool isOwnerView;

  @override
  State<OfferComparisonScreen> createState() => _OfferComparisonScreenState();
}

class _OfferComparisonScreenState extends State<OfferComparisonScreen> {
  _OfferSortMode _sortMode = _OfferSortMode.lowestPrice;
  final Set<String> _expandedOfferIds = <String>{};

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
      return switch (_sortMode) {
        _OfferSortMode.lowestPrice => a.totalAmount.compareTo(b.totalAmount),
        _OfferSortMode.fastestDuration =>
          a.durationDays.compareTo(b.durationDays),
        _OfferSortMode.highestExperience =>
          b.proYearsExperience.compareTo(a.proYearsExperience),
      };
    });
    return copy;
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
            'تم قبول عرض ${offer.proName} (${offer.formattedTotal}) — جاهز لمراجعة العقد والتوقيع في المرحلة التالية.',
            style: const TextStyle(color: Colors.white, fontSize: 12.8),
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

        final offers = _sortedOffers(req.offers);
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
  });

  final PriceOffer offer;
  final int currentScopeVersion;
  final bool isExpanded;
  final bool canOwnerAct;
  final VoidCallback onToggleExpand;
  final VoidCallback onAccept;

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
                    Text(
                      [
                        'خبرة ${offer.proYearsExperience} سنة',
                        offer.proCompletedProjects > 0
                            ? '${offer.proCompletedProjects} مشروع منجز'
                            : 'انضم حديثاً',
                        if (offer.proRating != null)
                          '★ ${offer.proRating!.toStringAsFixed(1)}',
                      ].join(' • '),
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
                '${offer.coverageType.shortLabel} • ${offer.durationDays} يوم • ${offer.milestones.length} مراحل',
                style: const TextStyle(
                  fontSize: 11.6,
                  color: BunyanColors.inkMuted,
                  fontWeight: FontWeight.w600,
                  fontFeatures: BunyanTypography.tabularNums,
                ),
              ),
            ],
          ),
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
                                        style: const TextStyle(fontSize: 11.8),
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
          if (canOwnerAct && !isDeclined) ...[
            const SizedBox(height: 12),
            FilledButton.icon(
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
          ],
        ],
      ),
    );
  }
}
