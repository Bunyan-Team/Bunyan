import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../data/repositories/service_requests_repository.dart';
import '../../../../domain/models/directory_pro_profile.dart';
import '../../../../domain/models/price_offer.dart';
import '../../../../domain/models/service_request.dart';
import '../../../core/motion/bunyan_motion.dart';
import '../../../core/theme/bunyan_colors.dart';
import '../../../core/theme/bunyan_typography.dart';
import '../../../core/widgets/houzz_pro_widgets.dart';
import '../../auth/view_models/auth_session_controller.dart';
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

  Future<void> _openEstimateComposer(
    ServiceRequest req,
    PriceOffer? existingOffer,
  ) async {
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
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            behavior: SnackBarBehavior.floating,
            backgroundColor: BunyanColors.proCharcoal,
            content: Text(
              'تم إرسال عرض السعر (${savedOffer.code}) بقيمة ${savedOffer.formattedTotal}.',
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
        final isAccepted = req.status == ServiceRequestStatus.offerAccepted;
        final isDirect = req.visibility == ServiceRequestVisibility.direct;
        final hasProReplied =
            req.messages.any((m) => m.isFromPro && !m.isSystemScopeNotice);

        final (stageLabel, stageDot) = isAccepted
            ? ('عرض مقبول', BunyanColors.proEmerald)
            : proOffer != null
                ? (
                    proOffer.isOutdatedForScope(req.scopeVersion)
                        ? 'يحتاج تأكيد السعر'
                        : 'تم إرسال عرض سعر',
                    BunyanColors.proAmber,
                  )
                : hasProReplied
                    ? ('جاري التفاوض', BunyanColors.proBlue)
                    : ('فرصة جديدة', BunyanColors.proTerracotta);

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
                  child: HouzzDotPill(
                    label: stageLabel,
                    dotColor: stageDot,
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
                                      label: proOffer.status ==
                                              PriceOfferStatus.accepted
                                          ? 'مقبول'
                                          : proOffer.isOutdatedForScope(
                                              req.scopeVersion,
                                            )
                                              ? 'يحتاج تأكيد'
                                              : 'مُرسل',
                                      dotColor: proOffer.status ==
                                              PriceOfferStatus.accepted
                                          ? BunyanColors.proEmerald
                                          : proOffer.isOutdatedForScope(
                                              req.scopeVersion,
                                            )
                                              ? BunyanColors.proAmber
                                              : BunyanColors.proBlue,
                                    ),
                                  ],
                                ),
                              ),
                              if (proOffer.status != PriceOfferStatus.accepted) ...[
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

                  // 4. تفاصيل الطلب وسجل النطاق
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
                                  label: '📎 ${req.attachmentName}',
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

