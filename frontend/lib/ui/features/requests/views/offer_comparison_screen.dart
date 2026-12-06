import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../data/repositories/service_requests_repository.dart';
import '../../../../domain/models/price_offer.dart';
import '../../../../domain/models/service_request.dart';
import '../../../core/motion/bunyan_motion.dart';
import '../../../core/theme/bunyan_colors.dart';
import '../../../core/theme/bunyan_typography.dart';
import '../../../core/widgets/bunyan_status_badge.dart';

enum _OfferSortMode {
  lowestPrice,
  fastestDuration,
  highestExperience,
}

/// شاشة مقارنة عروض الأسعار المستلمة على الطلب واتخاذ قرار القبول (المرحلة 2 — المالك):
/// - فرز العروض حسب السعر، المدة، أو الخبرة.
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
      // المقبول دائماً أولاً إن وجد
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
          backgroundColor: BunyanColors.primary900,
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
            appBar: AppBar(title: const Text('مقارنة العروض')),
            body: const Center(child: Text('لم يُعثر على الطلب.')),
          );
        }

        final offers = _sortedOffers(req.offers);
        final hasAccepted = req.status == ServiceRequestStatus.offerAccepted;

        return Scaffold(
          backgroundColor: BunyanColors.scaffoldBg,
          appBar: AppBar(
            backgroundColor: BunyanColors.cardBg,
            elevation: 0,
            scrolledUnderElevation: 0.5,
            leading: IconButton(
              key: const ValueKey<String>('comparison_back_btn'),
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
                  'مقارنة عروض الأسعار (${offers.length})',
                  style: const TextStyle(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w700,
                    color: BunyanColors.inkPrimary,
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
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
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
                    const Card(
                      child: Padding(
                        padding: EdgeInsets.all(20),
                        child: Text(
                          'لم تصل عروض أسعار على هذا الطلب حتى الآن.',
                          textAlign: TextAlign.center,
                        ),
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

    final (badgeLabel, badgeType, badgeIcon) = isAccepted
        ? ('مقبول — جاهز للعقد', BunyanBadgeType.verified, Icons.check_circle_outline_rounded)
        : isDeclined
            ? ('مغلق', BunyanBadgeType.info, Icons.block_outlined)
            : isOutdated
                ? (
                    'مقفل — بانتظار تأكيد المهني للنطاق #$currentScopeVersion',
                    BunyanBadgeType.warning,
                    Icons.lock_clock_outlined,
                  )
                : (
                    'مطابق للنطاق #$currentScopeVersion',
                    BunyanBadgeType.verified,
                    Icons.verified_outlined,
                  );

    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: BorderSide(
          color: isAccepted
              ? BunyanColors.verifiedBorder
              : (isOutdated ? BunyanColors.warningBorder : BunyanColors.border),
          width: isAccepted ? 1.5 : 1,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        offer.proName,
                        style: const TextStyle(
                          fontSize: 14.8,
                          fontWeight: FontWeight.w700,
                          color: BunyanColors.inkPrimary,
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
                          fontSize: 11.8,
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
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: BunyanColors.primary800,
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
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                BunyanStatusBadge(
                  label: badgeLabel,
                  type: badgeType,
                  icon: badgeIcon,
                ),
                _MetaTag(
                  icon: Icons.layers_outlined,
                  label: offer.coverageType.shortLabel,
                ),
                _MetaTag(
                  icon: Icons.schedule_rounded,
                  label: '${offer.durationDays} يوم',
                ),
                _MetaTag(
                  icon: Icons.flag_outlined,
                  label: '${offer.milestones.length} مراحل',
                ),
              ],
            ),
            const SizedBox(height: 8),
            InkWell(
              onTap: onToggleExpand,
              borderRadius: BorderRadius.circular(4),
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
                      color: BunyanColors.primary800,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      isExpanded
                          ? 'إخفاء تفاصيل البنود والمراحل'
                          : 'عرض تفاصيل البنود والمراحل',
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
              child: !isExpanded
                  ? const SizedBox.shrink()
                  : Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: BunyanColors.scaffoldBg,
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(color: BunyanColors.border),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'ما يشمله العرض: ${offer.includedScope}',
                              style: const TextStyle(
                                fontSize: 12.2,
                                height: 1.45,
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
                              const Divider(height: 14),
                              const Text(
                                'تفاصيل البنود والكميات:',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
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
                            const Divider(height: 14),
                            const Text(
                              'مراحل التسليم:',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 4),
                            for (var i = 0; i < offer.milestones.length; i++)
                              Text(
                                '${i + 1}. ${offer.milestones[i].title} (${offer.milestones[i].percentage}% • ${offer.milestones[i].estimatedDays} يوم)',
                                style: const TextStyle(
                                  fontSize: 11.8,
                                  height: 1.4,
                                  fontFeatures: BunyanTypography.tabularNums,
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
                  backgroundColor: BunyanColors.primary800,
                  minimumSize: const Size(double.infinity, 42),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(4),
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
      ),
    );
  }
}

class _MetaTag extends StatelessWidget {
  const _MetaTag({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: BunyanColors.scaffoldBg,
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: BunyanColors.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: BunyanColors.inkMuted),
          const SizedBox(width: 4),
          Text(
            label,
            style: const TextStyle(
              fontSize: 11.2,
              fontWeight: FontWeight.w600,
              color: BunyanColors.inkPrimary,
              fontFeatures: BunyanTypography.tabularNums,
            ),
          ),
        ],
      ),
    );
  }
}
