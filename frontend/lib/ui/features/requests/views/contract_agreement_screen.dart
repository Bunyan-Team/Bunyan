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
import 'active_project_workspace_screen.dart';

/// شاشة العقد الإلكتروني المدمج والتوقيع المزدوج (الشاشة `11`) على طراز Houzz Pro (`08`, `20`, `21`, `22`, `23`):
/// - ورقة مستند بيضاء نظيفة على خلفية حجرية هادئة، بدون تدرجات أو بهرجة.
/// - تضم: أطراف التعاقد، نطاق العمل والبنود، القيمة والمدة وجدول المراحل،
///   مرفق صيغة عقد المهني (`PDF`)، لوحة التوقيع المزدوج (رسم باللمس / كتابة)، وسجل أحداث العقد (`Activity Stream`).
class ContractAgreementScreen extends StatefulWidget {
  const ContractAgreementScreen({
    required this.requestId,
    required this.requestsRepository,
    required this.asPro,
    required this.viewerName,
    this.viewerEmail = '',
    super.key,
  });

  final String requestId;
  final ServiceRequestsRepository requestsRepository;
  final bool asPro;
  final String viewerName;
  final String viewerEmail;

  @override
  State<ContractAgreementScreen> createState() =>
      _ContractAgreementScreenState();
}

class _ContractAgreementScreenState extends State<ContractAgreementScreen> {
  bool _activityExpanded = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ScaffoldMessenger.maybeOf(context)?.hideCurrentSnackBar();
      widget.requestsRepository.ensureContractForAcceptedRequest(
        widget.requestId,
      );
      widget.requestsRepository.recordContractViewed(
        requestId: widget.requestId,
        viewerName: widget.viewerName,
        asPro: widget.asPro,
      );
    });
  }

  String _formatDate(DateTime? dt) {
    if (dt == null) return '—';
    final y = dt.year.toString().padLeft(4, '0');
    final m = dt.month.toString().padLeft(2, '0');
    final d = dt.day.toString().padLeft(2, '0');
    return '$y/$m/$d';
  }

  String _formatTime(DateTime dt) {
    final h = dt.hour.toString().padLeft(2, '0');
    final m = dt.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }

  Future<void> _openSignatureSheet(
    ServiceRequest req,
    ProjectContract contract,
    PriceOffer offer,
  ) async {
    HapticFeedback.selectionClick();
    final result = await showModalBottomSheet<_SignatureSheetResult>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (sheetCtx) => _ContractSignatureSheet(
        asPro: widget.asPro,
        defaultSignerName: widget.viewerName.trim().isNotEmpty
            ? widget.viewerName.trim()
            : (widget.asPro ? offer.proName : req.ownerName),
        defaultIdentityNumber: contract.ownerIdentityNumber ?? '',
      ),
    );
    if (result == null || !mounted) return;

    final updated = widget.requestsRepository.signContract(
      requestId: req.id,
      asPro: widget.asPro,
      signerName: result.signerName,
      ownerIdentityNumber: result.ownerIdentityNumber,
      mode: result.mode,
      strokes: result.strokes,
      typedText: result.typedText,
    );
    if (updated == null || !mounted) return;

    if (updated.status == ContractStatus.active) {
      await _showContractActivatedDialog(updated, offer);
    } else {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            behavior: SnackBarBehavior.floating,
            backgroundColor: BunyanColors.proCharcoal,
            content: Text(
              'تم تسجيل توقيعك بنجاح — بانتظار توقيع الطرف الثاني لتفعيل العقد.',
              style: TextStyle(color: Colors.white, fontSize: 12.6),
            ),
          ),
        );
    }
  }

  Future<void> _showContractActivatedDialog(
    ProjectContract contract,
    PriceOffer offer,
  ) async {
    final openPdf = await showDialog<bool>(
      context: context,
      builder: (dlgCtx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        title: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: BunyanColors.verifiedBg,
                borderRadius: BorderRadius.circular(8),
              ),
              alignment: Alignment.center,
              child: const Icon(
                Icons.check_circle_outline_rounded,
                color: BunyanColors.proEmerald,
                size: 20,
              ),
            ),
            const SizedBox(width: 10),
            const Expanded(
              child: Text(
                'تم توقيع وتفعيل العقد بنجاح!',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: BunyanColors.proCharcoal,
                ),
              ),
            ),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'أصبح العقد رقم ${contract.contractNumber} بقيمة ${offer.formattedTotal} نشطاً ومعتمداً بتوقيع الطرفين.',
                style: const TextStyle(
                  fontSize: 13,
                  height: 1.5,
                  color: BunyanColors.proCharcoal,
                ),
              ),
              const SizedBox(height: 10),
              HouzzStripeTile(
                stripeColor: BunyanColors.proEmerald,
                backgroundColor: const Color(0xFFEEF9F4),
                padding: const EdgeInsets.all(10),
                child: Text(
                  'تم توليد ${formatBunyanStagesCount(contract.stages.length)} تلقائياً وتجهيز نسخة PDF النهائية ببصمة رقمية.',
                  style: const TextStyle(
                    fontSize: 12.2,
                    fontWeight: FontWeight.w700,
                    color: BunyanColors.verifiedInk,
                  ),
                ),
              ),
            ],
          ),
        ),
        actions: [
          OutlinedButton(
            style: OutlinedButton.styleFrom(
              foregroundColor: BunyanColors.proCharcoal,
              side: const BorderSide(color: BunyanColors.proBorder),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            onPressed: () => Navigator.of(dlgCtx).pop(true),
            child: const Text('معاينة نسخة PDF'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: BunyanColors.proCharcoal,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            onPressed: () => Navigator.of(dlgCtx).pop(false),
            child: const Text('حسناً'),
          ),
        ],
      ),
    );
    if (openPdf == true && mounted) {
      final req = widget.requestsRepository.findById(widget.requestId);
      if (req != null) {
        await _openMergedPdfSheet(req, contract, offer);
      }
    }
  }

  Future<void> _openProPdfPreview(ProjectContract contract) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (sheetCtx) => _ProPdfViewerSheet(
        fileName: contract.proTemplateFileName,
      ),
    );
  }

  Future<void> _openMergedPdfSheet(
    ServiceRequest req,
    ProjectContract contract,
    PriceOffer offer,
  ) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (sheetCtx) => _MergedContractPdfSheet(
        request: req,
        contract: contract,
        offer: offer,
      ),
    );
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
                key: const ValueKey<String>('contract_back_btn'),
                onPressed: () => Navigator.of(context).pop(),
                icon: const Icon(Icons.arrow_back_rounded),
              ),
              title: const Text('وثيقة العقد'),
            ),
            body: const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'لا يوجد عرض سعر مقبول لهذا الطلب لإنشاء وثيقة عقد.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: BunyanColors.inkMuted),
                ),
              ),
            ),
          );
        }

        final isOwnerSigned = contract.isSignedByOwner;
        final isProSigned = contract.isSignedByProvider;
        final viewerHasSigned = widget.asPro ? isProSigned : isOwnerSigned;
        final isActive = contract.status == ContractStatus.active;
        final isPostActivation = contract.status.isPostActivation;
        final isLocked = isOwnerSigned || isProSigned;

        final (statusLabel, statusDot) = switch (contract.status) {
          ContractStatus.active => ('موقّع ونشط', BunyanColors.proEmerald),
          ContractStatus.completed => ('مكتمل ومغلق', BunyanColors.proEmerald),
          ContractStatus.awaitingCounterpartySignature => (
              viewerHasSigned ? 'بانتظار الطرف الثاني' : 'بانتظار توقيعك',
              BunyanColors.proBlue,
            ),
          ContractStatus.disputed => ('خلاف مرفوع', BunyanColors.dangerInk),
          ContractStatus.mutuallyTerminated => (
              'مُنهى بالتراضي',
              BunyanColors.inkHint,
            ),
          ContractStatus.pendingBothSignatures => (
              'بانتظار التوقيع',
              BunyanColors.proAmber,
            ),
        };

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
              key: const ValueKey<String>('contract_back_btn'),
              tooltip: 'رجوع',
              onPressed: () => Navigator.of(context).pop(),
              icon: const Icon(
                Icons.arrow_back_rounded,
                color: BunyanColors.proCharcoal,
              ),
            ),
            titleSpacing: 0,
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'عقد تنفيذ أعمال',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 14.8,
                    fontWeight: FontWeight.w800,
                    color: BunyanColors.proCharcoal,
                  ),
                ),
                Text(
                  '${req.projectTitle} • ${contract.contractNumber}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11.2,
                    color: BunyanColors.inkMuted,
                    fontFeatures: BunyanTypography.tabularNums,
                  ),
                ),
              ],
            ),
            actions: [
              Center(
                child: HouzzDotPill(
                  pillKey: const ValueKey<String>('contract_status_pill'),
                  label: statusLabel,
                  dotColor: statusDot,
                  fontSize: 10.8,
                ),
              ),
              IconButton(
                key: const ValueKey<String>('contract_pdf_export_btn'),
                tooltip: 'نسخة PDF والبصمة الرقمية',
                onPressed: () => _openMergedPdfSheet(req, contract, offer),
                icon: const Icon(
                  Icons.download_rounded,
                  size: 20,
                  color: BunyanColors.proCharcoal,
                ),
              ),
            ],
          ),
          body: Column(
            children: [
              Expanded(
                child: Align(
                  alignment: Alignment.topCenter,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 680),
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(14, 14, 14, 24),
                      children: [
                        if (isActive) ...[
                          HouzzStripeTile(
                            stripeColor: BunyanColors.proEmerald,
                            backgroundColor: const Color(0xFFEEF9F4),
                            padding: const EdgeInsets.all(12),
                            onTap: () =>
                                _openMergedPdfSheet(req, contract, offer),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    const Icon(
                                      Icons.picture_as_pdf_outlined,
                                      size: 18,
                                      color: BunyanColors.proEmerald,
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        contract.mergedPdfFileName ??
                                            'Signed_${contract.contractNumber}.pdf',
                                        style: const TextStyle(
                                          fontSize: 12.8,
                                          fontWeight: FontWeight.w800,
                                          color: BunyanColors.verifiedInk,
                                          decoration: TextDecoration.underline,
                                        ),
                                      ),
                                    ),
                                    const Text(
                                      'معتمد',
                                      style: TextStyle(
                                        fontSize: 11.4,
                                        fontWeight: FontWeight.w800,
                                        color: BunyanColors.proEmerald,
                                      ),
                                    ),
                                  ],
                                ),
                                if (contract.documentSha256 != null) ...[
                                  const SizedBox(height: 6),
                                  Directionality(
                                    textDirection: TextDirection.ltr,
                                    child: Text(
                                      'SHA-256: ${contract.documentSha256}',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 10.6,
                                        color: BunyanColors.inkMuted,
                                        fontFamily: 'monospace',
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                          const SizedBox(height: 12),
                        ] else if (isLocked) ...[
                          const HouzzStripeTile(
                            stripeColor: BunyanColors.proBlue,
                            backgroundColor: Color(0xFFEFF6FF),
                            padding: EdgeInsets.all(12),
                            child: Text(
                              'بنود العقد مقفلة ولا تقبل التعديل بعد تسجيل أول توقيع. أي تغيير لاحق يتم عبر ملحق اتفاق تغيير منفصل بموافقة الطرفين.',
                              style: TextStyle(
                                fontSize: 12.2,
                                height: 1.45,
                                fontWeight: FontWeight.w600,
                                color: BunyanColors.proCharcoal,
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                        ],

                        // ورقة المستند البيضاء الرسمية على طراز Houzz Pro (`08`, `22`)
                        Container(
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(color: BunyanColors.proBorder),
                          ),
                          padding: const EdgeInsets.fromLTRB(18, 22, 18, 22),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              // ترويسة الوثيقة
                              const Text(
                                'وثيقة عقد اتفاق تنفيذ أعمال',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 19,
                                  fontWeight: FontWeight.w800,
                                  color: BunyanColors.proCharcoal,
                                  letterSpacing: -0.3,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Wrap(
                                alignment: WrapAlignment.center,
                                spacing: 10,
                                runSpacing: 4,
                                children: [
                                  Text(
                                    'رقم العقد: ${contract.contractNumber}',
                                    style: const TextStyle(
                                      fontSize: 11.8,
                                      fontWeight: FontWeight.w600,
                                      color: BunyanColors.inkMuted,
                                      fontFeatures:
                                          BunyanTypography.tabularNums,
                                    ),
                                  ),
                                  Text(
                                    'مرجع العرض: ${offer.code} (النطاق #${offer.scopeVersionAtSubmit})',
                                    style: const TextStyle(
                                      fontSize: 11.8,
                                      fontWeight: FontWeight.w600,
                                      color: BunyanColors.inkMuted,
                                      fontFeatures:
                                          BunyanTypography.tabularNums,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 16),
                              const Divider(
                                color: BunyanColors.proCharcoal,
                                thickness: 1.2,
                                height: 1,
                              ),
                              const SizedBox(height: 18),

                              // 1. أطراف التعاقد
                              const _ContractSectionHeading(
                                number: '1',
                                title: 'أطراف التعاقد',
                              ),
                              const SizedBox(height: 10),
                              _PartySummaryRow(
                                roleLabel: 'الطرف الأول (صاحب المشروع)',
                                name: req.ownerName,
                                detail: req.locationLabel,
                                extra:
                                    'رقم الهوية: ${contract.ownerIdentityNumber?.isNotEmpty == true ? contract.ownerIdentityNumber : "يُستكمل عند التوقيع"}',
                              ),
                              const SizedBox(height: 8),
                              _PartySummaryRow(
                                roleLabel: 'الطرف الثاني (مقدّم الخدمة)',
                                name: offer.proName,
                                detail:
                                    '${offer.proCategoryTitle} • خبرة ${offer.proYearsExperience} سنة',
                                extra: 'مرجع التعاقد: ${offer.code}',
                              ),

                              const Padding(
                                padding: EdgeInsets.symmetric(vertical: 16),
                                child: Divider(
                                  color: BunyanColors.proBorder,
                                  height: 1,
                                ),
                              ),

                              // 2. نطاق العمل والمواصفات
                              const _ContractSectionHeading(
                                number: '2',
                                title: 'نطاق العمل والمواصفات المتفق عليها',
                              ),
                              const SizedBox(height: 8),
                              Align(
                                alignment: AlignmentDirectional.centerStart,
                                child: HouzzDotPill(
                                  label: offer.coverageType.label,
                                  dotColor: BunyanColors.proBlue,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'ما يشمله العقد: ${offer.includedScope}',
                                style: const TextStyle(
                                  fontSize: 13,
                                  height: 1.55,
                                  color: BunyanColors.proCharcoal,
                                ),
                              ),
                              if (offer.excludedScope.isNotEmpty) ...[
                                const SizedBox(height: 6),
                                Text(
                                  'المستثنيات: ${offer.excludedScope}',
                                  style: const TextStyle(
                                    fontSize: 12.4,
                                    height: 1.5,
                                    color: BunyanColors.inkMuted,
                                  ),
                                ),
                              ],
                              if (offer.lineItems.isNotEmpty &&
                                  offer.showUnitBreakdownToOwner) ...[
                                const SizedBox(height: 12),
                                _LineItemsContractTable(offer: offer),
                              ],

                              const Padding(
                                padding: EdgeInsets.symmetric(vertical: 16),
                                child: Divider(
                                  color: BunyanColors.proBorder,
                                  height: 1,
                                ),
                              ),

                              // 3. القيمة الإجمالية وجدول المراحل
                              const _ContractSectionHeading(
                                number: '3',
                                title: 'القيمة الإجمالية وجدول المراحل والدفعات',
                              ),
                              const SizedBox(height: 10),
                              Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: BunyanColors.proTileBg,
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(
                                    color: BunyanColors.proBorder,
                                  ),
                                ),
                                child: Column(
                                  children: [
                                    if (offer.discountAmount > 0) ...[
                                      _FinancialLine(
                                        label: 'المجموع الفرعي',
                                        value:
                                            '${formatBunyanAmount(offer.subtotalAmount)} ${offer.currency.symbol}',
                                      ),
                                      const SizedBox(height: 5),
                                      _FinancialLine(
                                        label: 'الخصم المعتمد',
                                        value:
                                            '- ${formatBunyanAmount(offer.discountAmount)} ${offer.currency.symbol}',
                                        valueColor: BunyanColors.proEmerald,
                                      ),
                                      const Divider(
                                        color: BunyanColors.proBorder,
                                        height: 14,
                                      ),
                                    ],
                                    _FinancialLine(
                                      label: 'إجمالي قيمة العقد',
                                      value: offer.formattedTotal,
                                      bold: true,
                                    ),
                                    const SizedBox(height: 6),
                                    _FinancialLine(
                                      label: 'المدة التنفيذية الإجمالية',
                                      value: formatBunyanDays(offer.durationDays),
                                    ),
                                    if (contract.startDate != null &&
                                        contract.endDate != null) ...[
                                      const SizedBox(height: 6),
                                      _FinancialLine(
                                        label: 'فترة التنفيذ الرسمية',
                                        value:
                                            '${_formatDate(contract.startDate)} ← ${_formatDate(contract.endDate)}',
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                              const SizedBox(height: 8),
                              const Text(
                                'ملاحظة: تُسوّى الدفعات مباشرة بين الطرفين وفق استلام كل مرحلة؛ لا يشمل الإصدار الأول الدفع الإلكتروني داخل التطبيق.',
                                style: TextStyle(
                                  fontSize: 11.4,
                                  height: 1.45,
                                  color: BunyanColors.inkMuted,
                                ),
                              ),
                              const SizedBox(height: 12),
                              _MilestonesScheduleTable(
                                offer: offer,
                                stages: contract.stages,
                              ),

                              const Padding(
                                padding: EdgeInsets.symmetric(vertical: 16),
                                child: Divider(
                                  color: BunyanColors.proBorder,
                                  height: 1,
                                ),
                              ),

                              // 4. الشروط العامة ومرفق صيغة عقد المهني (PDF)
                              const _ContractSectionHeading(
                                number: '4',
                                title:
                                    'الشروط التعاقدية وصيغة عقد المهني الملحقة (PDF)',
                              ),
                              const SizedBox(height: 8),
                              const _ContractClauseText(
                                text:
                                    'أ. لا يُعدَّل نطاق العمل أو السعر أو المدة بعد التوقيع إلا بموجب ملحق اتفاق تغيير معتمد من الطرفين.',
                              ),
                              const _ContractClauseText(
                                text:
                                    'ب. عند بلوغ إنجاز المرحلة 100% تنتقل لحالة انتظار استلام المالك، وله حق الاعتماد أو طلب التصحيح المعلَّل.',
                              ),
                              const _ContractClauseText(
                                text:
                                    'ج. تُحفظ المخططات والوثائق الخاصة بالطرفين بسرية تامة ولا تُتاح لأي حساب غير مخوّل.',
                              ),
                              const _ContractClauseText(
                                text:
                                    'د. في حال نشوب خلاف تعاقدي يُعتمد هذا العقد وسجل أحداثه كمرجع أساسي للمراجعة الإدارية.',
                              ),
                              const SizedBox(height: 12),
                              Container(
                                key: const ValueKey<String>(
                                  'contract_pro_pdf_tile',
                                ),
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: BunyanColors.proTileBg,
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(
                                    color: BunyanColors.proBorder,
                                  ),
                                ),
                                child: Wrap(
                                  spacing: 10,
                                  runSpacing: 8,
                                  alignment: WrapAlignment.spaceBetween,
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  children: [
                                    Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        const Icon(
                                          Icons.picture_as_pdf_outlined,
                                          size: 20,
                                          color: BunyanColors.proTerracotta,
                                        ),
                                        const SizedBox(width: 8),
                                        Flexible(
                                          child: Text(
                                            contract.proTemplateFileName,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              fontSize: 12.6,
                                              fontWeight: FontWeight.w700,
                                              color: BunyanColors.proCharcoal,
                                              decoration:
                                                  TextDecoration.underline,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    OutlinedButton.icon(
                                      key: const ValueKey<String>(
                                        'preview_pro_pdf_btn',
                                      ),
                                      style: OutlinedButton.styleFrom(
                                        foregroundColor:
                                            BunyanColors.proCharcoal,
                                        minimumSize: const Size(0, 34),
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 10,
                                        ),
                                        side: const BorderSide(
                                          color: BunyanColors.proBorder,
                                        ),
                                        shape: RoundedRectangleBorder(
                                          borderRadius:
                                              BorderRadius.circular(8),
                                        ),
                                      ),
                                      onPressed: () =>
                                          _openProPdfPreview(contract),
                                      icon: const Icon(
                                        Icons.visibility_outlined,
                                        size: 16,
                                      ),
                                      label: const Text(
                                        'معاينة المرفق',
                                        style: TextStyle(
                                          fontSize: 11.8,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),

                              const Padding(
                                padding: EdgeInsets.symmetric(vertical: 16),
                                child: Divider(
                                  color: BunyanColors.proBorder,
                                  height: 1,
                                ),
                              ),

                              // 5. التوقيع الإلكتروني المزدوج
                              const _ContractSectionHeading(
                                number: '5',
                                title: 'التوقيع الإلكتروني المزدوج',
                              ),
                              const SizedBox(height: 12),
                              LayoutBuilder(
                                builder: (ctx, constraints) {
                                  final ownerBlock = _SignatureDisplayBlock(
                                    boxKey: const ValueKey<String>(
                                      'owner_click_to_sign_box',
                                    ),
                                    roleHeading:
                                        'توقيع الطرف الأول (صاحب المشروع)',
                                    signature: contract.ownerSignature,
                                    expectedSignerName: req.ownerName,
                                    canCurrentUserSign:
                                        !widget.asPro && !isOwnerSigned,
                                    waitingText: 'بانتظار توقيع صاحب المشروع',
                                    dateLabel: contract.ownerSignature != null
                                        ? '${_formatDate(contract.ownerSignature!.signedAt)} • ${_formatTime(contract.ownerSignature!.signedAt)}'
                                        : null,
                                    onTapSign: () => _openSignatureSheet(
                                      req,
                                      contract,
                                      offer,
                                    ),
                                  );
                                  final proBlock = _SignatureDisplayBlock(
                                    boxKey: const ValueKey<String>(
                                      'pro_click_to_sign_box',
                                    ),
                                    roleHeading:
                                        'توقيع الطرف الثاني (مقدّم الخدمة)',
                                    signature: contract.providerSignature,
                                    expectedSignerName: offer.proName,
                                    canCurrentUserSign:
                                        widget.asPro && !isProSigned,
                                    waitingText: 'بانتظار توقيع مقدّم الخدمة',
                                    dateLabel: contract.providerSignature !=
                                            null
                                        ? '${_formatDate(contract.providerSignature!.signedAt)} • ${_formatTime(contract.providerSignature!.signedAt)}'
                                        : null,
                                    onTapSign: () => _openSignatureSheet(
                                      req,
                                      contract,
                                      offer,
                                    ),
                                  );

                                  if (constraints.maxWidth >= 520) {
                                    return Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Expanded(child: ownerBlock),
                                        const SizedBox(width: 14),
                                        Expanded(child: proBlock),
                                      ],
                                    );
                                  }
                                  return Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      ownerBlock,
                                      const SizedBox(height: 16),
                                      proBlock,
                                    ],
                                  );
                                },
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),

                        // سجل أحداث العقد (`Activity Stream` — مطابق للقطة Houzz Pro 21)
                        Container(
                          key: const ValueKey<String>(
                            'contract_activity_stream_card',
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: BunyanColors.proBorder),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              InkWell(
                                borderRadius: BorderRadius.circular(10),
                                onTap: () => setState(
                                  () => _activityExpanded = !_activityExpanded,
                                ),
                                child: Padding(
                                  padding: const EdgeInsets.fromLTRB(
                                    16,
                                    13,
                                    12,
                                    13,
                                  ),
                                  child: Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          'سجل أحداث العقد (${contract.events.length})',
                                          style: const TextStyle(
                                            fontSize: 14.6,
                                            fontWeight: FontWeight.w800,
                                            color: BunyanColors.proCharcoal,
                                            fontFeatures:
                                                BunyanTypography.tabularNums,
                                          ),
                                        ),
                                      ),
                                      Icon(
                                        _activityExpanded
                                            ? Icons.keyboard_arrow_up_rounded
                                            : Icons.keyboard_arrow_down_rounded,
                                        color: BunyanColors.inkMuted,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              if (_activityExpanded) ...[
                                const Divider(
                                  color: BunyanColors.proBorder,
                                  height: 1,
                                ),
                                Padding(
                                  padding: const EdgeInsets.fromLTRB(
                                    16,
                                    14,
                                    16,
                                    10,
                                  ),
                                  child: Column(
                                    children: [
                                      for (var i = 0;
                                          i < contract.events.length;
                                          i++)
                                        _ActivityTimelineItem(
                                          event: contract.events[i],
                                          isLast:
                                              i == contract.events.length - 1,
                                          timestamp:
                                              '${_formatDate(contract.events[i].createdAt)} ${_formatTime(contract.events[i].createdAt)}',
                                        ),
                                    ],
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

              // الشريط السفلي الثابت
              Container(
                decoration: const BoxDecoration(
                  color: Colors.white,
                  border: Border(
                    top: BorderSide(color: BunyanColors.proBorder),
                  ),
                ),
                child: SafeArea(
                  top: false,
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 680),
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
                        child: isPostActivation
                            ? Row(
                                children: [
                                  OutlinedButton.icon(
                                    style: OutlinedButton.styleFrom(
                                      foregroundColor: BunyanColors.proCharcoal,
                                      minimumSize: const Size(0, 44),
                                      side: const BorderSide(
                                        color: BunyanColors.proBorder,
                                      ),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                    ),
                                    onPressed: () => _openMergedPdfSheet(
                                      req,
                                      contract,
                                      offer,
                                    ),
                                    icon: const Icon(
                                      Icons.picture_as_pdf_outlined,
                                      size: 18,
                                    ),
                                    label: const Text(
                                      'نسخة PDF',
                                      style: TextStyle(
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: FilledButton.icon(
                                      key: const ValueKey<String>(
                                        'contract_active_stages_btn',
                                      ),
                                      style: FilledButton.styleFrom(
                                        backgroundColor: isActive ||
                                                contract.status ==
                                                    ContractStatus.completed
                                            ? BunyanColors.proEmerald
                                            : (contract.status ==
                                                    ContractStatus.disputed
                                                ? BunyanColors.dangerInk
                                                : BunyanColors.proCharcoal),
                                        foregroundColor: Colors.white,
                                        minimumSize: const Size(0, 44),
                                        shape: RoundedRectangleBorder(
                                          borderRadius:
                                              BorderRadius.circular(8),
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
                                              asPro: widget.asPro,
                                              viewerName: widget.viewerName,
                                              viewerEmail: widget.viewerEmail,
                                            ),
                                          ),
                                        );
                                      },
                                      icon: const Icon(
                                        Icons.view_timeline_outlined,
                                        size: 18,
                                      ),
                                      label: Text(
                                        'مساحة المشروع (${contract.overallProgressPercent}%)',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontSize: 13.0,
                                          fontWeight: FontWeight.w700,
                                          fontFeatures:
                                              BunyanTypography.tabularNums,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              )
                            : viewerHasSigned
                                ? const HouzzStripeTile(
                                    stripeColor: BunyanColors.proBlue,
                                    backgroundColor: Color(0xFFEFF6FF),
                                    padding: EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 11,
                                    ),
                                    child: Text(
                                      'تم تسجيل توقيعك — بانتظار توقيع الطرف الثاني لتفعيل العقد وتوليد المراحل.',
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        fontSize: 12.6,
                                        fontWeight: FontWeight.w700,
                                        color: BunyanColors.proCharcoal,
                                      ),
                                    ),
                                  )
                                : FilledButton.icon(
                                    key: const ValueKey<String>(
                                      'contract_bottom_sign_btn',
                                    ),
                                    style: FilledButton.styleFrom(
                                      backgroundColor: BunyanColors.proCharcoal,
                                      foregroundColor: Colors.white,
                                      minimumSize:
                                          const Size(double.infinity, 46),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                    ),
                                    onPressed: () => _openSignatureSheet(
                                      req,
                                      contract,
                                      offer,
                                    ),
                                    icon: const Icon(
                                      Icons.draw_outlined,
                                      size: 19,
                                    ),
                                    label: const Text(
                                      'التوقيع على العقد الآن',
                                      style: TextStyle(
                                        fontSize: 14.2,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                      ),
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

class _ContractSectionHeading extends StatelessWidget {
  const _ContractSectionHeading({
    required this.number,
    required this.title,
  });

  final String number;
  final String title;

  @override
  Widget build(BuildContext context) {
    return Text(
      '$number. $title',
      style: const TextStyle(
        fontSize: 14.4,
        fontWeight: FontWeight.w800,
        color: BunyanColors.proCharcoal,
      ),
    );
  }
}

class _PartySummaryRow extends StatelessWidget {
  const _PartySummaryRow({
    required this.roleLabel,
    required this.name,
    required this.detail,
    required this.extra,
  });

  final String roleLabel;
  final String name;
  final String detail;
  final String extra;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: BunyanColors.proTileBg,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: BunyanColors.proBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            roleLabel,
            style: const TextStyle(
              fontSize: 11.2,
              fontWeight: FontWeight.w700,
              color: BunyanColors.inkMuted,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            name,
            style: const TextStyle(
              fontSize: 13.8,
              fontWeight: FontWeight.w800,
              color: BunyanColors.proCharcoal,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            detail,
            style: const TextStyle(
              fontSize: 12,
              color: BunyanColors.inkMuted,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            extra,
            style: const TextStyle(
              fontSize: 11.6,
              fontWeight: FontWeight.w600,
              color: BunyanColors.proCharcoal,
              fontFeatures: BunyanTypography.tabularNums,
            ),
          ),
        ],
      ),
    );
  }
}

class _LineItemsContractTable extends StatelessWidget {
  const _LineItemsContractTable({required this.offer});

  final PriceOffer offer;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: BunyanColors.proBorder),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
            color: BunyanColors.proTileBg,
            child: const Row(
              children: [
                Expanded(
                  flex: 5,
                  child: Text(
                    'البند',
                    style: TextStyle(
                      fontSize: 11.4,
                      fontWeight: FontWeight.w800,
                      color: BunyanColors.proCharcoal,
                    ),
                  ),
                ),
                Expanded(
                  flex: 3,
                  child: Text(
                    'الكمية',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 11.4,
                      fontWeight: FontWeight.w800,
                      color: BunyanColors.proCharcoal,
                    ),
                  ),
                ),
                Expanded(
                  flex: 3,
                  child: Text(
                    'الإجمالي',
                    textAlign: TextAlign.end,
                    style: TextStyle(
                      fontSize: 11.4,
                      fontWeight: FontWeight.w800,
                      color: BunyanColors.proCharcoal,
                    ),
                  ),
                ),
              ],
            ),
          ),
          for (final item in offer.lineItems) ...[
            const Divider(color: BunyanColors.proBorder, height: 1),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              child: Row(
                children: [
                  Expanded(
                    flex: 5,
                    child: Text(
                      item.title,
                      style: const TextStyle(
                        fontSize: 12,
                        color: BunyanColors.proCharcoal,
                      ),
                    ),
                  ),
                  Expanded(
                    flex: 3,
                    child: Text(
                      '${item.quantity % 1 == 0 ? item.quantity.toStringAsFixed(0) : item.quantity} ${item.unit}',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 11.6,
                        color: BunyanColors.inkMuted,
                        fontFeatures: BunyanTypography.tabularNums,
                      ),
                    ),
                  ),
                  Expanded(
                    flex: 3,
                    child: Text(
                      '${formatBunyanAmount(item.lineTotal)} ${offer.currency.symbol}',
                      textAlign: TextAlign.end,
                      style: const TextStyle(
                        fontSize: 11.8,
                        fontWeight: FontWeight.w700,
                        color: BunyanColors.proCharcoal,
                        fontFeatures: BunyanTypography.tabularNums,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _FinancialLine extends StatelessWidget {
  const _FinancialLine({
    required this.label,
    required this.value,
    this.bold = false,
    this.valueColor,
  });

  final String label;
  final String value;
  final bool bold;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Flexible(
          child: Text(
            label,
            style: TextStyle(
              fontSize: bold ? 13.8 : 12.2,
              fontWeight: bold ? FontWeight.w800 : FontWeight.w500,
              color: bold ? BunyanColors.proCharcoal : BunyanColors.inkMuted,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          value,
          style: TextStyle(
            fontSize: bold ? 16.5 : 12.8,
            fontWeight: bold ? FontWeight.w800 : FontWeight.w700,
            color: valueColor ?? BunyanColors.proCharcoal,
            fontFeatures: BunyanTypography.tabularNums,
          ),
        ),
      ],
    );
  }
}

class _MilestonesScheduleTable extends StatelessWidget {
  const _MilestonesScheduleTable({
    required this.offer,
    required this.stages,
  });

  final PriceOffer offer;
  final List<ProjectStageRecord> stages;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (var i = 0; i < offer.milestones.length; i++) ...[
          Builder(
            builder: (_) {
              final ms = offer.milestones[i];
              final amount = offer.totalAmount * (ms.percentage / 100.0);
              final stage = i < stages.length ? stages[i] : null;
              return Container(
                margin: const EdgeInsets.only(bottom: 7),
                padding: const EdgeInsets.symmetric(
                  horizontal: 11,
                  vertical: 9,
                ),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: BunyanColors.proBorder),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 22,
                      height: 22,
                      decoration: BoxDecoration(
                        color: BunyanColors.proSquircleBg,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        '${i + 1}',
                        style: const TextStyle(
                          fontSize: 11.4,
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
                            ms.title,
                            style: const TextStyle(
                              fontSize: 12.6,
                              fontWeight: FontWeight.w700,
                              color: BunyanColors.proCharcoal,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'المدة: ${formatBunyanDays(ms.estimatedDays)} • ${ms.percentage}%',
                            style: const TextStyle(
                              fontSize: 11.4,
                              color: BunyanColors.inkMuted,
                              fontFeatures: BunyanTypography.tabularNums,
                            ),
                          ),
                          if (stage != null) ...[
                            const SizedBox(height: 5),
                            HouzzDotPill(
                              label: stage.status.label,
                              dotColor:
                                  stage.status == ProjectStageStatus.inProgress
                                      ? BunyanColors.proBlue
                                      : (stage.status ==
                                              ProjectStageStatus.accepted
                                          ? BunyanColors.proEmerald
                                          : BunyanColors.inkHint),
                              fontSize: 10.4,
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '${formatBunyanAmount(amount)} ${offer.currency.symbol}',
                      style: const TextStyle(
                        fontSize: 12.4,
                        fontWeight: FontWeight.w800,
                        color: BunyanColors.proCharcoal,
                        fontFeatures: BunyanTypography.tabularNums,
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ],
    );
  }
}

class _ContractClauseText extends StatelessWidget {
  const _ContractClauseText({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 12.4,
          height: 1.5,
          color: BunyanColors.proCharcoal,
        ),
      ),
    );
  }
}

class _SignatureDisplayBlock extends StatelessWidget {
  const _SignatureDisplayBlock({
    required this.boxKey,
    required this.roleHeading,
    required this.signature,
    required this.expectedSignerName,
    required this.canCurrentUserSign,
    required this.waitingText,
    required this.onTapSign,
    this.dateLabel,
  });

  final Key boxKey;
  final String roleHeading;
  final ContractSignatureData? signature;
  final String expectedSignerName;
  final bool canCurrentUserSign;
  final String waitingText;
  final VoidCallback onTapSign;
  final String? dateLabel;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          roleHeading,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w800,
            color: BunyanColors.proCharcoal,
          ),
        ),
        const SizedBox(height: 8),
        if (signature != null) ...[
          Container(
            height: 82,
            decoration: const BoxDecoration(
              border: Border(
                bottom: BorderSide(color: BunyanColors.proCharcoal, width: 1.2),
              ),
            ),
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            child: signature!.mode == ContractSignatureMode.drawn &&
                    signature!.strokes.isNotEmpty
                ? CustomPaint(
                    size: const Size(double.infinity, 68),
                    painter: _SignaturePadPainter(
                      strokes: signature!.strokes,
                      strokeColor: BunyanColors.proCharcoal,
                      strokeWidth: 2.2,
                    ),
                  )
                : Text(
                    signature!.typedText.isNotEmpty
                        ? signature!.typedText
                        : signature!.signerName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                      fontStyle: FontStyle.italic,
                      color: BunyanColors.proCharcoal,
                    ),
                  ),
          ),
          const SizedBox(height: 6),
          Text(
            signature!.signerName,
            style: const TextStyle(
              fontSize: 12.2,
              fontWeight: FontWeight.w700,
              color: BunyanColors.proCharcoal,
            ),
          ),
          if (signature!.identityNumber?.isNotEmpty == true)
            Text(
              'رقم الهوية: ${signature!.identityNumber}',
              style: const TextStyle(
                fontSize: 11.2,
                color: BunyanColors.inkMuted,
                fontFeatures: BunyanTypography.tabularNums,
              ),
            ),
          if (dateLabel != null)
            Text(
              dateLabel!,
              style: const TextStyle(
                fontSize: 11,
                color: BunyanColors.inkHint,
                fontFeatures: BunyanTypography.tabularNums,
              ),
            ),
        ] else if (canCurrentUserSign) ...[
          Material(
            color: BunyanColors.proTileBg,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
              side: const BorderSide(
                color: BunyanColors.proCharcoal,
                width: 1,
              ),
            ),
            child: InkWell(
              key: boxKey,
              borderRadius: BorderRadius.circular(8),
              onTap: onTapSign,
              child: const SizedBox(
                height: 78,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.draw_outlined,
                      size: 20,
                      color: BunyanColors.proCharcoal,
                    ),
                    SizedBox(height: 4),
                    Text(
                      'اضغط هنا للتوقيع',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: BunyanColors.proCharcoal,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 5),
          Text(
            expectedSignerName,
            style: const TextStyle(
              fontSize: 11.6,
              color: BunyanColors.inkMuted,
            ),
          ),
        ] else ...[
          Container(
            height: 78,
            decoration: const BoxDecoration(
              border: Border(
                bottom: BorderSide(color: BunyanColors.proBorder, width: 1.2),
              ),
            ),
            alignment: Alignment.center,
            child: Text(
              waitingText,
              style: const TextStyle(
                fontSize: 12,
                color: BunyanColors.inkHint,
              ),
            ),
          ),
          const SizedBox(height: 5),
          Text(
            expectedSignerName,
            style: const TextStyle(
              fontSize: 11.6,
              color: BunyanColors.inkMuted,
            ),
          ),
        ],
      ],
    );
  }
}

class _ActivityTimelineItem extends StatelessWidget {
  const _ActivityTimelineItem({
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
            width: 18,
            child: Column(
              children: [
                const SizedBox(height: 4),
                Container(
                  width: 8,
                  height: 8,
                  decoration: const BoxDecoration(
                    color: BunyanColors.proBorder,
                    shape: BoxShape.circle,
                  ),
                ),
                if (!isLast)
                  Expanded(
                    child: Container(
                      width: 1.2,
                      color: BunyanColors.proBorder,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    event.title,
                    style: const TextStyle(
                      fontSize: 12.6,
                      fontWeight: FontWeight.w700,
                      color: BunyanColors.proCharcoal,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Wrap(
                    spacing: 8,
                    runSpacing: 2,
                    children: [
                      Text(
                        event.actorName,
                        style: const TextStyle(
                          fontSize: 11.4,
                          color: BunyanColors.inkMuted,
                        ),
                      ),
                      Text(
                        timestamp,
                        style: const TextStyle(
                          fontSize: 11.2,
                          color: BunyanColors.inkHint,
                          fontFeatures: BunyanTypography.tabularNums,
                        ),
                      ),
                    ],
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

class _SignatureSheetResult {
  const _SignatureSheetResult({
    required this.signerName,
    required this.ownerIdentityNumber,
    required this.mode,
    required this.strokes,
    required this.typedText,
  });

  final String signerName;
  final String? ownerIdentityNumber;
  final ContractSignatureMode mode;
  final List<List<SignaturePoint>> strokes;
  final String typedText;
}

/// نافذة التوقيع الإلكتروني باللمس أو الكتابة على طراز Houzz Pro (`23`).
class _ContractSignatureSheet extends StatefulWidget {
  const _ContractSignatureSheet({
    required this.asPro,
    required this.defaultSignerName,
    required this.defaultIdentityNumber,
  });

  final bool asPro;
  final String defaultSignerName;
  final String defaultIdentityNumber;

  @override
  State<_ContractSignatureSheet> createState() =>
      _ContractSignatureSheetState();
}

class _ContractSignatureSheetState extends State<_ContractSignatureSheet> {
  late final TextEditingController _nameController;
  late final TextEditingController _idController;
  late final TextEditingController _typedSigController;

  ContractSignatureMode _mode = ContractSignatureMode.drawn;
  final List<List<SignaturePoint>> _strokes = <List<SignaturePoint>>[];
  bool _agreed = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.defaultSignerName);
    _idController = TextEditingController(text: widget.defaultIdentityNumber);
    _typedSigController = TextEditingController(text: widget.defaultSignerName);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _idController.dispose();
    _typedSigController.dispose();
    super.dispose();
  }

  SignaturePoint _normalize(Offset localPos, Size size) {
    final w = size.width <= 0 ? 1.0 : size.width;
    final h = size.height <= 0 ? 1.0 : size.height;
    return (
      dx: (localPos.dx / w).clamp(0.0, 1.0),
      dy: (localPos.dy / h).clamp(0.0, 1.0),
    );
  }

  void _clearSignature() {
    setState(() {
      _strokes.clear();
      _typedSigController.clear();
      _error = null;
    });
  }

  void _confirm() {
    FocusScope.of(context).unfocus();
    final signerName = _nameController.text.trim();
    if (signerName.length < 2) {
      setState(() => _error = 'يرجى إدخال اسم الموقّع الكامل.');
      return;
    }
    if (!widget.asPro && _idController.text.trim().length < 6) {
      setState(
        () => _error = 'يرجى إدخال رقم الهوية الوطنية أو الجواز (6 خانات فأكثر).',
      );
      return;
    }
    final hasDrawing = _strokes.any((s) => s.isNotEmpty);
    final typed = _typedSigController.text.trim();
    if (_mode == ContractSignatureMode.drawn && !hasDrawing) {
      setState(() => _error = 'يرجى رسم توقيعك داخل المربع أو اختيار الكتابة النصية.');
      return;
    }
    if (_mode == ContractSignatureMode.typed && typed.isEmpty) {
      setState(() => _error = 'يرجى كتابة اسم التوقيع داخل الحقل.');
      return;
    }
    if (!_agreed) {
      setState(
        () => _error = 'يرجى تفعيل إقرار قراءة والموافقة على بنود العقد.',
      );
      return;
    }

    Navigator.of(context).pop(
      _SignatureSheetResult(
        signerName: signerName,
        ownerIdentityNumber: widget.asPro ? null : _idController.text.trim(),
        mode: _mode,
        strokes: _mode == ContractSignatureMode.drawn
            ? _strokes
            : const <List<SignaturePoint>>[],
        typedText: _mode == ContractSignatureMode.typed ? typed : '',
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(18, 14, 18, 18 + bottomInset),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'التوقيع الإلكتروني على العقد',
                    style: TextStyle(
                      fontSize: 16.5,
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
            TextField(
              key: const ValueKey<String>('contract_signer_name_input'),
              controller: _nameController,
              decoration: const InputDecoration(
                isDense: true,
                labelText: 'الاسم الكامل للموقّع *',
              ),
            ),
            if (!widget.asPro) ...[
              const SizedBox(height: 10),
              Directionality(
                textDirection: TextDirection.ltr,
                child: TextField(
                  key: const ValueKey<String>('contract_owner_id_input'),
                  controller: _idController,
                  textAlign: TextAlign.start,
                  keyboardType: TextInputType.text,
                  decoration: const InputDecoration(
                    isDense: true,
                    labelText: 'رقم الهوية الوطنية أو الجواز *',
                    hintText: '01010099887',
                  ),
                ),
              ),
            ],
            const SizedBox(height: 12),
            Row(
              children: [
                ChoiceChip(
                  key: const ValueKey<String>('sig_mode_drawn_btn'),
                  label: const Text('رسم باللمس'),
                  selected: _mode == ContractSignatureMode.drawn,
                  showCheckmark: false,
                  selectedColor: BunyanColors.proCharcoal,
                  backgroundColor: BunyanColors.proTileBg,
                  labelStyle: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: _mode == ContractSignatureMode.drawn
                        ? Colors.white
                        : BunyanColors.proCharcoal,
                  ),
                  onSelected: (_) => setState(() {
                    _mode = ContractSignatureMode.drawn;
                    _error = null;
                  }),
                ),
                const SizedBox(width: 8),
                ChoiceChip(
                  key: const ValueKey<String>('sig_mode_typed_btn'),
                  label: const Text('كتابة نصية'),
                  selected: _mode == ContractSignatureMode.typed,
                  showCheckmark: false,
                  selectedColor: BunyanColors.proCharcoal,
                  backgroundColor: BunyanColors.proTileBg,
                  labelStyle: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: _mode == ContractSignatureMode.typed
                        ? Colors.white
                        : BunyanColors.proCharcoal,
                  ),
                  onSelected: (_) => setState(() {
                    _mode = ContractSignatureMode.typed;
                    _error = null;
                  }),
                ),
                const Spacer(),
                TextButton(
                  key: const ValueKey<String>('sig_clear_btn'),
                  onPressed: _clearSignature,
                  child: const Text(
                    'مسح',
                    style: TextStyle(
                      fontSize: 12.2,
                      fontWeight: FontWeight.w700,
                      color: BunyanColors.inkMuted,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            if (_mode == ContractSignatureMode.drawn)
              Container(
                key: const ValueKey<String>('signature_draw_pad'),
                height: 150,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: BunyanColors.proBorder, width: 1.2),
                ),
                clipBehavior: Clip.antiAlias,
                child: LayoutBuilder(
                  builder: (ctx, box) {
                    final padSize = Size(box.maxWidth, box.maxHeight);
                    return GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTapDown: (d) {
                        setState(() {
                          final pt = _normalize(d.localPosition, padSize);
                          _strokes.add(<SignaturePoint>[pt, pt]);
                          _error = null;
                        });
                      },
                      onPanStart: (d) {
                        setState(() {
                          _strokes.add(<SignaturePoint>[
                            _normalize(d.localPosition, padSize),
                          ]);
                          _error = null;
                        });
                      },
                      onPanUpdate: (d) {
                        if (_strokes.isEmpty) return;
                        setState(() {
                          _strokes.last.add(
                            _normalize(d.localPosition, padSize),
                          );
                        });
                      },
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          if (_strokes.isEmpty)
                            const Center(
                              child: Text(
                                'ارسم توقيعك هنا بإصبعك',
                                style: TextStyle(
                                  fontSize: 12.6,
                                  color: BunyanColors.inkHint,
                                ),
                              ),
                            ),
                          CustomPaint(
                            painter: _SignaturePadPainter(
                              strokes: _strokes,
                              strokeColor: BunyanColors.proCharcoal,
                              strokeWidth: 2.6,
                            ),
                          ),
                          const Positioned(
                            left: 16,
                            right: 16,
                            bottom: 24,
                            child: Divider(
                              color: BunyanColors.proBorder,
                              thickness: 1,
                              height: 1,
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              )
            else
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: BunyanColors.proTileBg,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: BunyanColors.proBorder),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    TextField(
                      key: const ValueKey<String>('sig_typed_input'),
                      controller: _typedSigController,
                      onChanged: (_) => setState(() => _error = null),
                      decoration: const InputDecoration(
                        isDense: true,
                        filled: true,
                        fillColor: Colors.white,
                        labelText: 'اكتب توقيعك النصي',
                      ),
                    ),
                    const SizedBox(height: 14),
                    Container(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      decoration: const BoxDecoration(
                        border: Border(
                          bottom: BorderSide(
                            color: BunyanColors.proCharcoal,
                            width: 1.2,
                          ),
                        ),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        _typedSigController.text.trim().isEmpty
                            ? 'معاينة التوقيع'
                            : _typedSigController.text.trim(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w700,
                          fontStyle: FontStyle.italic,
                          color: _typedSigController.text.trim().isEmpty
                              ? BunyanColors.inkHint
                              : BunyanColors.proCharcoal,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 12),
            InkWell(
              borderRadius: BorderRadius.circular(8),
              onTap: () => setState(() {
                _agreed = !_agreed;
                _error = null;
              }),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Checkbox(
                      key: const ValueKey<String>(
                        'contract_agree_terms_checkbox',
                      ),
                      value: _agreed,
                      activeColor: BunyanColors.proCharcoal,
                      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      visualDensity: VisualDensity.compact,
                      onChanged: (v) => setState(() {
                        _agreed = v ?? false;
                        _error = null;
                      }),
                    ),
                    const SizedBox(width: 6),
                    const Expanded(
                      child: Padding(
                        padding: EdgeInsets.only(top: 4),
                        child: Text(
                          'أقرّ بأنني قرأت ووافقت على جميع بنود وشروط هذا العقد والمرفقات الملحقة به.',
                          style: TextStyle(
                            fontSize: 12.2,
                            height: 1.45,
                            fontWeight: FontWeight.w600,
                            color: BunyanColors.proCharcoal,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: 8),
              HouzzStripeTile(
                stripeColor: BunyanColors.dangerInk,
                backgroundColor: BunyanColors.dangerBg,
                padding: const EdgeInsets.all(10),
                child: Text(
                  _error!,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: BunyanColors.dangerInk,
                  ),
                ),
              ),
            ],
            const SizedBox(height: 14),
            Row(
              children: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text(
                    'إلغاء',
                    style: TextStyle(color: BunyanColors.inkMuted),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: FilledButton(
                    key: const ValueKey<String>('contract_confirm_sign_btn'),
                    style: FilledButton.styleFrom(
                      backgroundColor: BunyanColors.proCharcoal,
                      foregroundColor: Colors.white,
                      minimumSize: const Size(0, 46),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    onPressed: _confirm,
                    child: const Text(
                      'اعتماد التوقيع',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _SignaturePadPainter extends CustomPainter {
  const _SignaturePadPainter({
    required this.strokes,
    required this.strokeColor,
    required this.strokeWidth,
  });

  final List<List<SignaturePoint>> strokes;
  final Color strokeColor;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = strokeColor
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;

    for (final stroke in strokes) {
      if (stroke.isEmpty) continue;
      if (stroke.length == 1) {
        canvas.drawCircle(
          Offset(stroke.first.dx * size.width, stroke.first.dy * size.height),
          strokeWidth * 0.6,
          paint..style = PaintingStyle.fill,
        );
        paint.style = PaintingStyle.stroke;
        continue;
      }
      final path = Path()
        ..moveTo(stroke.first.dx * size.width, stroke.first.dy * size.height);
      for (var i = 1; i < stroke.length; i++) {
        path.lineTo(stroke[i].dx * size.width, stroke[i].dy * size.height);
      }
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _SignaturePadPainter oldDelegate) => true;
}

class _ProPdfViewerSheet extends StatefulWidget {
  const _ProPdfViewerSheet({required this.fileName});

  final String fileName;

  @override
  State<_ProPdfViewerSheet> createState() => _ProPdfViewerSheetState();
}

class _ProPdfViewerSheetState extends State<_ProPdfViewerSheet> {
  bool _simulatedError = false;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 14, 18, 22),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.picture_as_pdf_outlined,
                  color: BunyanColors.proTerracotta,
                  size: 20,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    widget.fileName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 15,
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
            const Divider(color: BunyanColors.proBorder),
            const SizedBox(height: 8),
            if (_simulatedError)
              HouzzStripeTile(
                stripeColor: BunyanColors.dangerInk,
                backgroundColor: BunyanColors.dangerBg,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'تعذّر تحميل ملف PDF مؤقتاً بسبب ضعف الاتصال.',
                      style: TextStyle(
                        fontSize: 12.8,
                        fontWeight: FontWeight.w700,
                        color: BunyanColors.dangerInk,
                      ),
                    ),
                    const SizedBox(height: 8),
                    OutlinedButton(
                      onPressed: () => setState(() => _simulatedError = false),
                      child: const Text('أعد المحاولة'),
                    ),
                  ],
                ),
              )
            else
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: BunyanColors.proTileBg,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: BunyanColors.proBorder),
                ),
                child: const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'صيغة الشروط الفنية والضمانات المرفقة من مقدّم الخدمة',
                      style: TextStyle(
                        fontSize: 13.8,
                        fontWeight: FontWeight.w800,
                        color: BunyanColors.proCharcoal,
                      ),
                    ),
                    SizedBox(height: 10),
                    Text(
                      '• البند الأول: يلتزم مقدّم الخدمة بتنفيذ الأعمال وفق المواصفات الفنية وأصول الصنعة المعتمدة.\n'
                      '• البند الثاني: تُسلّم الأعمال على المراحل المحددة في جدول العرض المقبول ولا تُعدّ مستلمة إلا بعد موافقة المالك.\n'
                      '• البند الثالث: فترة الضمان المبدئي وملاحظات التصحيح تُسجّل كتابياً ضمن مساحة المشروع المشتركة.\n'
                      '• البند الرابع: يخضع هذا المرفق لملف العقد الإلكتروني المدمج عند اكتمال التوقيع المزدوج.',
                      style: TextStyle(
                        fontSize: 12.6,
                        height: 1.65,
                        color: BunyanColors.proCharcoal,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _MergedContractPdfSheet extends StatelessWidget {
  const _MergedContractPdfSheet({
    required this.request,
    required this.contract,
    required this.offer,
  });

  final ServiceRequest request;
  final ProjectContract contract;
  final PriceOffer offer;

  @override
  Widget build(BuildContext context) {
    final isActive = contract.status == ContractStatus.active;
    final fileName =
        contract.mergedPdfFileName ?? 'Draft_${contract.contractNumber}.pdf';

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
                    'الحزمة العقدية الموحّدة (PDF)',
                    style: TextStyle(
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
            const SizedBox(height: 8),
            HouzzStripeTile(
              stripeColor: isActive
                  ? BunyanColors.proEmerald
                  : BunyanColors.proAmber,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    fileName,
                    style: const TextStyle(
                      fontSize: 13.4,
                      fontWeight: FontWeight.w800,
                      color: BunyanColors.proCharcoal,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    isActive
                        ? 'نسخة نهائية مدمجة تتضمن: ملخص العرض (${offer.code}) + صيغة عقد المهني + توقيع الطرفين + سجل الأحداث.'
                        : 'مسودة معاينة — ستُصدر النسخة النهائية المختومة بالبصمة الرقمية فور اكتمال التوقيع المزدوج.',
                    style: const TextStyle(
                      fontSize: 12.2,
                      height: 1.5,
                      color: BunyanColors.inkMuted,
                    ),
                  ),
                  if (contract.documentSha256 != null) ...[
                    const SizedBox(height: 8),
                    Directionality(
                      textDirection: TextDirection.ltr,
                      child: SelectableText(
                        'SHA-256:\n${contract.documentSha256}',
                        style: const TextStyle(
                          fontSize: 10.8,
                          fontFamily: 'monospace',
                          color: BunyanColors.proCharcoal,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 12),
            FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: BunyanColors.proCharcoal,
                foregroundColor: Colors.white,
                minimumSize: const Size(double.infinity, 44),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              onPressed: () {
                Clipboard.setData(
                  ClipboardData(
                    text: contract.documentSha256 != null
                        ? '$fileName | SHA-256: ${contract.documentSha256}'
                        : '$fileName | ${request.projectTitle}',
                  ),
                );
                Navigator.of(context).pop();
                ScaffoldMessenger.of(context)
                  ..hideCurrentSnackBar()
                  ..showSnackBar(
                    const SnackBar(
                      behavior: SnackBarBehavior.floating,
                      backgroundColor: BunyanColors.proCharcoal,
                      content: Text(
                        'تم نسخ مرجع نسخة العقد والبصمة الرقمية.',
                        style: TextStyle(color: Colors.white, fontSize: 12.6),
                      ),
                    ),
                  );
              },
              icon: const Icon(Icons.copy_rounded, size: 17),
              label: const Text(
                'نسخ مرجع الوثيقة والبصمة',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

