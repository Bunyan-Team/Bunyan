import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../data/repositories/service_requests_repository.dart';
import '../../../../domain/models/directory_pro_profile.dart';
import '../../../../domain/models/price_offer.dart';
import '../../../../domain/models/service_request.dart';
import '../../../core/motion/bunyan_motion.dart';
import '../../../core/theme/bunyan_colors.dart';
import '../../../core/theme/bunyan_typography.dart';

class _EditableLineItem {
  _EditableLineItem({
    required this.id,
    String title = '',
    this.unit = 'م²',
    String qtyText = '1',
    String priceText = '',
  })  : titleController = TextEditingController(text: title),
        qtyController = TextEditingController(text: qtyText),
        priceController = TextEditingController(text: priceText);

  final String id;
  final TextEditingController titleController;
  String unit;
  final TextEditingController qtyController;
  final TextEditingController priceController;

  double get qty => _parseNumber(qtyController.text);
  double get unitPrice => _parseNumber(priceController.text);
  double get lineTotal => qty * unitPrice;

  void dispose() {
    titleController.dispose();
    qtyController.dispose();
    priceController.dispose();
  }
}

class _EditableMilestone {
  _EditableMilestone({
    required this.id,
    String title = '',
    String pctText = '100',
    String daysText = '14',
  })  : titleController = TextEditingController(text: title),
        pctController = TextEditingController(text: pctText),
        daysController = TextEditingController(text: daysText);

  final String id;
  final TextEditingController titleController;
  final TextEditingController pctController;
  final TextEditingController daysController;

  int get pct => _parseNumber(pctController.text).round();
  int get days => _parseNumber(daysController.text).round();

  void dispose() {
    titleController.dispose();
    pctController.dispose();
    daysController.dispose();
  }
}

double _parseNumber(String raw) {
  const arabicDigits = '٠١٢٣٤٥٦٧٨٩';
  final buf = StringBuffer();
  for (final rune in raw.trim().runes) {
    final ch = String.fromCharCode(rune);
    final idx = arabicDigits.indexOf(ch);
    if (idx != -1) {
      buf.write(idx);
    } else if (ch == '٫' || ch == '،') {
      buf.write('.');
    } else if (ch != ',') {
      buf.write(ch);
    }
  }
  return double.tryParse(buf.toString()) ?? 0;
}

/// شاشة إعداد ومعاينة وإرسال عرض السعر للمهني (مستوحاة من Houzz Pro M09, M10, M11):
/// - اختيار العملة اليمنية/الإقليمية (`ر.ي` / `ر.س` / `$`) وتغطية السعر (`مصنعية فقط` / `مصنعية ومواد` / `تصميم وإشراف`).
/// - التسعير بمقطوعية إجمالية أو تفصيلي بالبنود والكميات بوحدات البناء اليمنية.
/// - تحديد ما يشمله السعر وما لا يشمله، المدة، وجدول مراحل التسليم التنفيذية (`100%`).
/// - شريط سفلي ثابت لـ «معاينة» و«إرسال عرض السعر».
class EstimateComposerScreen extends StatefulWidget {
  const EstimateComposerScreen({
    required this.request,
    required this.proProfile,
    required this.requestsRepository,
    this.proContractTemplateName,
    this.proEmail = '',
    this.existingOffer,
    super.key,
  });

  final ServiceRequest request;
  final DirectoryProProfile proProfile;
  final ServiceRequestsRepository requestsRepository;
  final String? proContractTemplateName;
  final String proEmail;
  final PriceOffer? existingOffer;

  @override
  State<EstimateComposerScreen> createState() => _EstimateComposerScreenState();
}

class _EstimateComposerScreenState extends State<EstimateComposerScreen> {
  final ScrollController _scrollController = ScrollController();

  late OfferCurrency _currency;
  late OfferCoverageType _coverageType;
  late OfferPricingMode _pricingMode;

  late final TextEditingController _lumpSumController;
  late final TextEditingController _includedController;
  late final TextEditingController _excludedController;
  late final TextEditingController _durationController;

  late final List<_EditableLineItem> _items;
  late final List<_EditableMilestone> _milestones;

  int _seed = 1;
  String? _validationError;

  @override
  void initState() {
    super.initState();
    final existing = widget.existingOffer;
    _currency = existing?.currency ?? OfferCurrency.sar;
    _coverageType = existing?.coverageType ??
        (widget.request.categoryId == 'engineering'
            ? OfferCoverageType.designAndSupervision
            : OfferCoverageType.laborOnly);
    _pricingMode = existing?.pricingMode ?? OfferPricingMode.lumpSum;

    _lumpSumController = TextEditingController(
      text: (existing != null && existing.lumpSumAmount > 0)
          ? existing.lumpSumAmount.toStringAsFixed(0)
          : '',
    )..addListener(_onValueChanged);

    _includedController = TextEditingController(
      text: existing?.includedScope ??
          'تنفيذ ${widget.request.workType} حسب المواصفات المتفق عليها.',
    );
    _excludedController = TextEditingController(
      text: existing?.excludedScope ?? '',
    );
    _durationController = TextEditingController(
      text: '${existing?.durationDays ?? 14}',
    )..addListener(_onValueChanged);

    if (existing != null && existing.lineItems.isNotEmpty) {
      _items = existing.lineItems
          .map(
            (e) => _EditableLineItem(
              id: e.id,
              title: e.title,
              unit: e.unit,
              qtyText: e.quantity % 1 == 0
                  ? e.quantity.toStringAsFixed(0)
                  : e.quantity.toString(),
              priceText: e.unitPrice % 1 == 0
                  ? e.unitPrice.toStringAsFixed(0)
                  : e.unitPrice.toString(),
            ),
          )
          .toList();
    } else {
      _items = <_EditableLineItem>[
        _EditableLineItem(
          id: 'item_${_seed++}',
          title: widget.request.workType,
          unit: 'م²',
          qtyText: '1',
          priceText: '',
        ),
      ];
    }

    if (existing != null && existing.milestones.isNotEmpty) {
      _milestones = existing.milestones
          .map(
            (m) => _EditableMilestone(
              id: m.id,
              title: m.title,
              pctText: '${m.percentage}',
              daysText: '${m.estimatedDays}',
            ),
          )
          .toList();
    } else {
      _milestones = <_EditableMilestone>[
        _EditableMilestone(
          id: 'ms_${_seed++}',
          title: 'تسليم كامل الأعمال المتفق عليها',
          pctText: '100',
          daysText: '${existing?.durationDays ?? 14}',
        ),
      ];
    }
  }

  void _onValueChanged() {
    if (mounted) {
      setState(() {
        _validationError = null;
      });
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _lumpSumController
      ..removeListener(_onValueChanged)
      ..dispose();
    _includedController.dispose();
    _excludedController.dispose();
    _durationController
      ..removeListener(_onValueChanged)
      ..dispose();
    for (final item in _items) {
      item.dispose();
    }
    for (final m in _milestones) {
      m.dispose();
    }
    super.dispose();
  }

  double get _computedTotal {
    if (_pricingMode == OfferPricingMode.lumpSum) {
      return _parseNumber(_lumpSumController.text);
    }
    return _items.fold<double>(0, (sum, item) => sum + item.lineTotal);
  }

  int get _milestonesPercentageSum =>
      _milestones.fold<int>(0, (sum, m) => sum + m.pct);

  void _addLineItem() {
    HapticFeedback.selectionClick();
    setState(() {
      _items.add(
        _EditableLineItem(
          id: 'item_${_seed++}',
          title: '',
          unit: 'م²',
          qtyText: '1',
          priceText: '',
        ),
      );
      _validationError = null;
    });
  }

  void _removeLineItem(int index) {
    if (_items.length <= 1) return;
    setState(() {
      final removed = _items.removeAt(index);
      removed.dispose();
      _validationError = null;
    });
  }

  void _addMilestone() {
    HapticFeedback.selectionClick();
    setState(() {
      final nextIndex = _milestones.length + 1;
      _milestones.add(
        _EditableMilestone(
          id: 'ms_${_seed++}',
          title: 'المرحلة $nextIndex',
          pctText: '0',
          daysText: '7',
        ),
      );
      _validationError = null;
    });
  }

  void _removeMilestone(int index) {
    if (_milestones.length <= 1) return;
    setState(() {
      final removed = _milestones.removeAt(index);
      removed.dispose();
      _validationError = null;
    });
  }

  void _equalizeMilestones() {
    if (_milestones.isEmpty) return;
    HapticFeedback.selectionClick();
    final count = _milestones.length;
    final base = 100 ~/ count;
    final remainder = 100 % count;
    setState(() {
      for (var i = 0; i < count; i++) {
        final pct = i == count - 1 ? base + remainder : base;
        _milestones[i].pctController.text = '$pct';
      }
      _validationError = null;
    });
  }

  String? _validate() {
    if (_computedTotal <= 0) {
      return _pricingMode == OfferPricingMode.lumpSum
          ? 'يرجى إدخال قيمة إجمالية صحيحة أكبر من صفر.'
          : 'يرجى إدخال كمية وسعر صحيحين لبند واحد على الأقل.';
    }
    if (_pricingMode == OfferPricingMode.itemizedUnits) {
      for (var i = 0; i < _items.length; i++) {
        final item = _items[i];
        if (item.titleController.text.trim().isEmpty ||
            item.qty <= 0 ||
            item.unitPrice <= 0) {
          return 'تحقق من اكتمال اسم البند والكمية وسعر الوحدة في البند رقم ${i + 1}.';
        }
      }
    }
    if (_includedController.text.trim().length < 4) {
      return 'يرجى توضيح ما يشمله العرض (4 أحرف على الأقل).';
    }
    final duration = _parseNumber(_durationController.text).round();
    if (duration < 1) {
      return 'يرجى تحديد المدة المتوقعة بالأيام (يوم واحد فأكثر).';
    }
    for (var i = 0; i < _milestones.length; i++) {
      if (_milestones[i].titleController.text.trim().isEmpty) {
        return 'يرجى كتابة عنوان المرحلة رقم ${i + 1}.';
      }
      if (_milestones[i].pct <= 0) {
        return 'نسبة المرحلة رقم ${i + 1} يجب أن تكون أكبر من 0%.';
      }
    }
    if (_milestonesPercentageSum != 100) {
      return 'مجموع نسب المراحل التنفيذية يجب أن يساوي 100% بالضبط (الحالي $_milestonesPercentageSum%).';
    }
    return null;
  }

  PriceOffer _buildDraftPreviewOffer() {
    final now = DateTime.now();
    final duration = _parseNumber(_durationController.text).round().clamp(1, 3650);
    return PriceOffer(
      id: widget.existingOffer?.id ?? 'off_preview',
      requestId: widget.request.id,
      projectTitle: widget.request.projectTitle,
      workType: widget.request.workType,
      locationLabel: widget.request.locationLabel,
      ownerEmail: widget.request.ownerEmail,
      ownerName: widget.request.ownerName,
      proId: widget.proProfile.id,
      proName: widget.proProfile.name,
      proCategoryTitle: widget.proProfile.categoryTitle,
      proYearsExperience: widget.proProfile.yearsExperience,
      proCompletedProjects: widget.proProfile.completedProjectsCount,
      proRating: widget.proProfile.rating,
      proContractTemplateName: widget.proContractTemplateName,
      scopeVersionAtSubmit: widget.request.scopeVersion,
      currency: _currency,
      coverageType: _coverageType,
      pricingMode: _pricingMode,
      lumpSumAmount: _pricingMode == OfferPricingMode.lumpSum
          ? _parseNumber(_lumpSumController.text)
          : 0,
      lineItems: _pricingMode == OfferPricingMode.itemizedUnits
          ? _items
              .map(
                (e) => OfferLineItem(
                  id: e.id,
                  title: e.titleController.text.trim(),
                  unit: e.unit,
                  quantity: e.qty,
                  unitPrice: e.unitPrice,
                ),
              )
              .toList()
          : const <OfferLineItem>[],
      includedScope: _includedController.text.trim(),
      excludedScope: _excludedController.text.trim(),
      durationDays: duration,
      milestones: _milestones
          .map(
            (m) => OfferMilestone(
              id: m.id,
              title: m.titleController.text.trim(),
              percentage: m.pct,
              estimatedDays: m.days > 0 ? m.days : 1,
            ),
          )
          .toList(),
      status: PriceOfferStatus.sent,
      createdAt: widget.existingOffer?.createdAt ?? now,
      updatedAt: now,
    );
  }

  Future<void> _openPreview() async {
    FocusScope.of(context).unfocus();
    final error = _validate();
    if (error != null) {
      setState(() => _validationError = error);
      return;
    }
    final preview = _buildDraftPreviewOffer();
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (sheetCtx) => _EstimatePreviewSheet(
        offer: preview,
        onSendFromPreview: () {
          Navigator.of(sheetCtx).pop();
          _submit();
        },
      ),
    );
  }

  void _submit() {
    FocusScope.of(context).unfocus();
    final error = _validate();
    if (error != null) {
      setState(() => _validationError = error);
      return;
    }

    final preview = _buildDraftPreviewOffer();
    final saved = widget.requestsRepository.submitOrUpdateOffer(
      requestId: widget.request.id,
      pro: widget.proProfile,
      proContractTemplateName: widget.proContractTemplateName,
      currency: preview.currency,
      coverageType: preview.coverageType,
      pricingMode: preview.pricingMode,
      lumpSumAmount: preview.lumpSumAmount,
      lineItems: preview.lineItems,
      includedScope: preview.includedScope,
      excludedScope: preview.excludedScope,
      durationDays: preview.durationDays,
      milestones: preview.milestones,
      senderEmail: widget.proEmail,
    );

    if (!mounted) return;
    Navigator.of(context).pop(saved);
  }

  @override
  Widget build(BuildContext context) {
    final isUpdating = widget.existingOffer != null;
    final isScopeOutdated = isUpdating &&
        widget.existingOffer!.isOutdatedForScope(widget.request.scopeVersion);
    final pctSum = _milestonesPercentageSum;

    return Scaffold(
      backgroundColor: BunyanColors.scaffoldBg,
      resizeToAvoidBottomInset: true,
      appBar: AppBar(
        backgroundColor: BunyanColors.cardBg,
        elevation: 0,
        scrolledUnderElevation: 0.5,
        leading: IconButton(
          key: const ValueKey<String>('estimate_close_btn'),
          tooltip: 'إغلاق',
          onPressed: () => Navigator.of(context).pop(),
          icon: const Icon(
            Icons.close_rounded,
            color: BunyanColors.inkPrimary,
          ),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              isUpdating ? 'تحديث وتأكيد عرض السعر' : 'إعداد عرض السعر',
              style: const TextStyle(
                fontSize: 15.5,
                fontWeight: FontWeight.w700,
                color: BunyanColors.inkPrimary,
              ),
            ),
            Text(
              '${widget.request.workType} • ${widget.request.ownerName}',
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
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(
                  color: BunyanColors.primary50,
                  borderRadius: BorderRadius.circular(99),
                  border: Border.all(
                    color: BunyanColors.primary800.withValues(alpha: 0.25),
                  ),
                ),
                child: Text(
                  'النطاق #${widget.request.scopeVersion}',
                  style: const TextStyle(
                    fontSize: 11.2,
                    fontWeight: FontWeight.w700,
                    color: BunyanColors.primary800,
                    fontFeatures: BunyanTypography.tabularNums,
                  ),
                ),
              ),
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
                constraints: const BoxConstraints(maxWidth: 640),
                child: ListView(
                  controller: _scrollController,
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                  children: [
                    if (isScopeOutdated) ...[
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: BunyanColors.warningBg,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: BunyanColors.warningBorder),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(
                              Icons.lock_clock_outlined,
                              size: 20,
                              color: BunyanColors.warningInk,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'حدّث المالك النطاق إلى الإصدار #${widget.request.scopeVersion}',
                                    style: const TextStyle(
                                      fontSize: 12.8,
                                      fontWeight: FontWeight.w700,
                                      color: BunyanColors.warningInk,
                                    ),
                                  ),
                                  if (widget.request.scopeHistory.isNotEmpty) ...[
                                    const SizedBox(height: 3),
                                    Text(
                                      'التحديث: ${widget.request.scopeHistory.last}',
                                      style: const TextStyle(
                                        fontSize: 12.2,
                                        height: 1.4,
                                        color: BunyanColors.warningInk,
                                      ),
                                    ),
                                  ],
                                  const SizedBox(height: 3),
                                  const Text(
                                    'راجع السعر والمدة ثم أعد إرسال العرض لتفعيله عند المالك.',
                                    style: TextStyle(
                                      fontSize: 11.6,
                                      color: BunyanColors.warningInk,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],

                    if (_validationError != null) ...[
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: BunyanColors.dangerBg,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: BunyanColors.dangerBorder),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.error_outline_rounded,
                              size: 18,
                              color: BunyanColors.dangerInk,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                _validationError!,
                                style: const TextStyle(
                                  fontSize: 12.4,
                                  fontWeight: FontWeight.w600,
                                  color: BunyanColors.dangerInk,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],

                    // 1. العملة وطبيعة التغطية
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const Text(
                              '1. العملة وطبيعة السعر',
                              style: TextStyle(
                                fontSize: 14.5,
                                fontWeight: FontWeight.w700,
                                color: BunyanColors.inkPrimary,
                              ),
                            ),
                            const SizedBox(height: 10),
                            const Text(
                              'العملة المعتمدة للعرض',
                              style: TextStyle(
                                fontSize: 12.4,
                                fontWeight: FontWeight.w600,
                                color: BunyanColors.inkMuted,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Row(
                              children: [
                                for (final curr in OfferCurrency.values) ...[
                                  Expanded(
                                    child: _SelectableOptionPill(
                                      pillKey: ValueKey<String>(
                                        'offer_currency_${curr.name}',
                                      ),
                                      label: '${curr.symbol} ${curr.label}',
                                      selected: _currency == curr,
                                      onTap: () {
                                        HapticFeedback.selectionClick();
                                        setState(() => _currency = curr);
                                      },
                                    ),
                                  ),
                                  if (curr != OfferCurrency.usd)
                                    const SizedBox(width: 6),
                                ],
                              ],
                            ),
                            const SizedBox(height: 14),
                            const Text(
                              'ما نوع التغطية؟',
                              style: TextStyle(
                                fontSize: 12.4,
                                fontWeight: FontWeight.w600,
                                color: BunyanColors.inkMuted,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              children: [
                                for (final cov in OfferCoverageType.values)
                                  ChoiceChip(
                                    key: ValueKey<String>(
                                      'offer_coverage_${cov.name}',
                                    ),
                                    label: Text(
                                      cov.label,
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                        color: _coverageType == cov
                                            ? Colors.white
                                            : BunyanColors.inkPrimary,
                                      ),
                                    ),
                                    selected: _coverageType == cov,
                                    selectedColor: BunyanColors.primary800,
                                    backgroundColor: BunyanColors.scaffoldBg,
                                    checkmarkColor: Colors.white,
                                    onSelected: (_) {
                                      HapticFeedback.selectionClick();
                                      setState(() => _coverageType = cov);
                                    },
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),

                    // 2. أسلوب التسعير والبنود + بطاقة الإجمالي الحي (M09 + M10)
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const Text(
                              '2. التسعير والبنود',
                              style: TextStyle(
                                fontSize: 14.5,
                                fontWeight: FontWeight.w700,
                                color: BunyanColors.inkPrimary,
                              ),
                            ),
                            const SizedBox(height: 10),
                            Container(
                              padding: const EdgeInsets.all(4),
                              decoration: BoxDecoration(
                                color: BunyanColors.subtleBg,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: _ModeTabButton(
                                      btnKey: const ValueKey<String>(
                                        'pricing_mode_lumpSum',
                                      ),
                                      label: OfferPricingMode.lumpSum.label,
                                      selected: _pricingMode ==
                                          OfferPricingMode.lumpSum,
                                      onTap: () {
                                        HapticFeedback.selectionClick();
                                        setState(() {
                                          _pricingMode =
                                              OfferPricingMode.lumpSum;
                                          _validationError = null;
                                        });
                                      },
                                    ),
                                  ),
                                  Expanded(
                                    child: _ModeTabButton(
                                      btnKey: const ValueKey<String>(
                                        'pricing_mode_itemized',
                                      ),
                                      label:
                                          OfferPricingMode.itemizedUnits.label,
                                      selected: _pricingMode ==
                                          OfferPricingMode.itemizedUnits,
                                      onTap: () {
                                        HapticFeedback.selectionClick();
                                        setState(() {
                                          _pricingMode =
                                              OfferPricingMode.itemizedUnits;
                                          _validationError = null;
                                        });
                                      },
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 12),
                            AnimatedSize(
                              duration: BunyanMotion.fast,
                              curve: BunyanMotion.curve,
                              alignment: Alignment.topCenter,
                              child: _pricingMode == OfferPricingMode.lumpSum
                                  ? Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.stretch,
                                      children: [
                                        Text(
                                          'المبلغ الإجمالي (${_currency.symbol}) *',
                                          style: const TextStyle(
                                            fontSize: 12.6,
                                            fontWeight: FontWeight.w600,
                                            color: BunyanColors.inkPrimary,
                                          ),
                                        ),
                                        const SizedBox(height: 6),
                                        Directionality(
                                          textDirection: TextDirection.ltr,
                                          child: TextField(
                                            key: const ValueKey<String>(
                                              'estimate_lump_sum_input',
                                            ),
                                            controller: _lumpSumController,
                                            keyboardType: const TextInputType
                                                .numberWithOptions(
                                              decimal: true,
                                            ),
                                            style: const TextStyle(
                                              fontSize: 16,
                                              fontWeight: FontWeight.w700,
                                              fontFeatures:
                                                  BunyanTypography.tabularNums,
                                            ),
                                            decoration: InputDecoration(
                                              hintText: 'مثال: 15000',
                                              suffixText: _currency.symbol,
                                            ),
                                          ),
                                        ),
                                      ],
                                    )
                                  : Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.stretch,
                                      children: [
                                        for (var i = 0;
                                            i < _items.length;
                                            i++) ...[
                                          _LineItemEditorCard(
                                            index: i,
                                            item: _items[i],
                                            currencySymbol: _currency.symbol,
                                            canDelete: _items.length > 1,
                                            onChanged: () => setState(() {}),
                                            onUnitChanged: (val) =>
                                                setState(() {
                                              _items[i].unit = val;
                                            }),
                                            onDelete: () => _removeLineItem(i),
                                          ),
                                          const SizedBox(height: 8),
                                        ],
                                        OutlinedButton.icon(
                                          key: const ValueKey<String>(
                                            'add_estimate_item_btn',
                                          ),
                                          onPressed: _addLineItem,
                                          icon: const Icon(
                                            Icons.add_rounded,
                                            size: 18,
                                          ),
                                          label: const Text('إضافة بند تسعير'),
                                        ),
                                      ],
                                    ),
                            ),
                            const SizedBox(height: 14),
                            // بطاقة الإجمالي الحي (M10)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 12,
                              ),
                              decoration: BoxDecoration(
                                color: BunyanColors.primary50,
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: BunyanColors.primary800
                                      .withValues(alpha: 0.25),
                                ),
                              ),
                              child: Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      const Text(
                                        'إجمالي العرض',
                                        style: TextStyle(
                                          fontSize: 13.5,
                                          fontWeight: FontWeight.w700,
                                          color: BunyanColors.primary900,
                                        ),
                                      ),
                                      Text(
                                        _coverageType.shortLabel,
                                        style: const TextStyle(
                                          fontSize: 11.4,
                                          color: BunyanColors.inkMuted,
                                        ),
                                      ),
                                    ],
                                  ),
                                  Text(
                                    '${formatBunyanAmount(_computedTotal)} ${_currency.symbol}',
                                    key: const ValueKey<String>(
                                      'estimate_live_total_text',
                                    ),
                                    style: const TextStyle(
                                      fontSize: 18.5,
                                      fontWeight: FontWeight.w800,
                                      color: BunyanColors.primary800,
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
                    const SizedBox(height: 12),

                    // 3. المشمول، المستثنى، والمدة المتوقعة
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const Text(
                              '3. النطاق والمدة المتوقعة',
                              style: TextStyle(
                                fontSize: 14.5,
                                fontWeight: FontWeight.w700,
                                color: BunyanColors.inkPrimary,
                              ),
                            ),
                            const SizedBox(height: 10),
                            TextField(
                              key: const ValueKey<String>(
                                'estimate_included_input',
                              ),
                              controller: _includedController,
                              maxLines: 3,
                              decoration: const InputDecoration(
                                labelText: 'ما يشمله العرض *',
                                hintText:
                                    'مثال: التأسيس، الاختبار، والنظافة بعد التسليم',
                              ),
                            ),
                            const SizedBox(height: 10),
                            TextField(
                              key: const ValueKey<String>(
                                'estimate_excluded_input',
                              ),
                              controller: _excludedController,
                              maxLines: 2,
                              decoration: const InputDecoration(
                                labelText: 'ما لا يشمله العرض (اختياري)',
                                hintText:
                                    'مثال: لا يشمل قيمة المواد أو رسوم التراخيص الرسمية',
                              ),
                            ),
                            const SizedBox(height: 10),
                            Directionality(
                              textDirection: TextDirection.ltr,
                              child: TextField(
                                key: const ValueKey<String>(
                                  'estimate_duration_input',
                                ),
                                controller: _durationController,
                                keyboardType: TextInputType.number,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontFeatures: BunyanTypography.tabularNums,
                                ),
                                decoration: const InputDecoration(
                                  labelText: 'المدة المتوقعة بالأيام *',
                                  suffixText: 'يوم',
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),

                    // 4. مراحل التسليم التنفيذية (Milestones = 100%)
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text(
                                  '4. مراحل التسليم التنفيذية',
                                  style: TextStyle(
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.w700,
                                    color: BunyanColors.inkPrimary,
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: pctSum == 100
                                        ? BunyanColors.verifiedBg
                                        : BunyanColors.dangerBg,
                                    borderRadius: BorderRadius.circular(99),
                                  ),
                                  child: Text(
                                    'المجموع: $pctSum%',
                                    style: TextStyle(
                                      fontSize: 11.4,
                                      fontWeight: FontWeight.w700,
                                      color: pctSum == 100
                                          ? BunyanColors.verifiedInk
                                          : BunyanColors.dangerInk,
                                      fontFeatures:
                                          BunyanTypography.tabularNums,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            const Text(
                              'تُنشأ هذه المراحل تلقائياً لمتابعة الإنجاز (0%–100%) والاستلام عند توقيع العقد.',
                              style: TextStyle(
                                fontSize: 11.8,
                                color: BunyanColors.inkMuted,
                              ),
                            ),
                            const SizedBox(height: 10),
                            for (var i = 0; i < _milestones.length; i++) ...[
                              _MilestoneEditorCard(
                                index: i,
                                milestone: _milestones[i],
                                canDelete: _milestones.length > 1,
                                onChanged: () => setState(() {}),
                                onDelete: () => _removeMilestone(i),
                              ),
                              const SizedBox(height: 8),
                            ],
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                OutlinedButton.icon(
                                  key: const ValueKey<String>(
                                    'add_estimate_milestone_btn',
                                  ),
                                  onPressed: _addMilestone,
                                  icon: const Icon(
                                    Icons.add_task_rounded,
                                    size: 17,
                                  ),
                                  label: const Text('إضافة مرحلة تنفيذية'),
                                ),
                                if (_milestones.length > 1)
                                  TextButton.icon(
                                    key: const ValueKey<String>(
                                      'equalize_milestones_btn',
                                    ),
                                    onPressed: _equalizeMilestones,
                                    icon: const Icon(
                                      Icons.balance_rounded,
                                      size: 17,
                                    ),
                                    label: const Text('توزيع النسب بالتساوي'),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // الشريط السفلي الثابت على طراز Houzz Pro M11: معاينة + إرسال عرض السعر
          Container(
            decoration: const BoxDecoration(
              color: BunyanColors.cardBg,
              border: Border(top: BorderSide(color: BunyanColors.border)),
            ),
            child: SafeArea(
              top: false,
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 640),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
                    child: Row(
                      children: [
                        OutlinedButton.icon(
                          key: const ValueKey<String>('estimate_preview_btn'),
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size(0, 46),
                            padding: const EdgeInsets.symmetric(horizontal: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(4),
                            ),
                          ),
                          onPressed: _openPreview,
                          icon: const Icon(Icons.visibility_outlined, size: 18),
                          label: const Text('معاينة'),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: FilledButton(
                            key: const ValueKey<String>('estimate_send_btn'),
                            style: FilledButton.styleFrom(
                              backgroundColor: BunyanColors.primary800,
                              minimumSize: const Size(0, 46),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(4),
                              ),
                            ),
                            onPressed: _submit,
                            child: Text(
                              isUpdating
                                  ? 'تحديث وإرسال العرض'
                                  : 'إرسال عرض السعر',
                              style: const TextStyle(
                                fontSize: 14.2,
                                fontWeight: FontWeight.w700,
                              ),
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
        ],
      ),
    );
  }
}

class _SelectableOptionPill extends StatelessWidget {
  const _SelectableOptionPill({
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
      color: selected ? BunyanColors.primary800 : BunyanColors.scaffoldBg,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(6),
        side: BorderSide(
          color: selected ? BunyanColors.primary800 : BunyanColors.border,
        ),
      ),
      child: InkWell(
        key: pillKey,
        borderRadius: BorderRadius.circular(6),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 9),
          child: Text(
            label,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 11.4,
              fontWeight: FontWeight.w700,
              color: selected ? Colors.white : BunyanColors.inkPrimary,
            ),
          ),
        ),
      ),
    );
  }
}

class _ModeTabButton extends StatelessWidget {
  const _ModeTabButton({
    required this.btnKey,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final Key btnKey;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        key: btnKey,
        borderRadius: BorderRadius.circular(6),
        onTap: onTap,
        child: AnimatedContainer(
          duration: BunyanMotion.fast,
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
          decoration: BoxDecoration(
            color: selected ? BunyanColors.cardBg : Colors.transparent,
            borderRadius: BorderRadius.circular(6),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 12,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
              color:
                  selected ? BunyanColors.primary900 : BunyanColors.inkMuted,
            ),
          ),
        ),
      ),
    );
  }
}

class _LineItemEditorCard extends StatelessWidget {
  const _LineItemEditorCard({
    required this.index,
    required this.item,
    required this.currencySymbol,
    required this.canDelete,
    required this.onChanged,
    required this.onUnitChanged,
    required this.onDelete,
  });

  final int index;
  final _EditableLineItem item;
  final String currencySymbol;
  final bool canDelete;
  final VoidCallback onChanged;
  final ValueChanged<String> onUnitChanged;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: BunyanColors.scaffoldBg,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: BunyanColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Text(
                'بند #${index + 1}',
                style: const TextStyle(
                  fontSize: 12.2,
                  fontWeight: FontWeight.w700,
                  color: BunyanColors.primary800,
                  fontFeatures: BunyanTypography.tabularNums,
                ),
              ),
              const Spacer(),
              Text(
                '${formatBunyanAmount(item.lineTotal)} $currencySymbol',
                style: const TextStyle(
                  fontSize: 12.6,
                  fontWeight: FontWeight.w700,
                  color: BunyanColors.inkPrimary,
                  fontFeatures: BunyanTypography.tabularNums,
                ),
              ),
              if (canDelete) ...[
                const SizedBox(width: 4),
                IconButton(
                  constraints: const BoxConstraints(minWidth: 30, minHeight: 30),
                  padding: EdgeInsets.zero,
                  tooltip: 'حذف البند',
                  onPressed: onDelete,
                  icon: const Icon(
                    Icons.delete_outline_rounded,
                    size: 18,
                    color: BunyanColors.dangerInk,
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 6),
          TextField(
            key: ValueKey<String>('item_title_$index'),
            controller: item.titleController,
            onChanged: (_) => onChanged(),
            decoration: const InputDecoration(
              labelText: 'وصف البند *',
              hintText: 'مثال: تأسيس نقاط كهرباء الغرف',
              isDense: true,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              SizedBox(
                width: 108,
                child: DropdownButtonFormField<String>(
                  initialValue: item.unit,
                  isExpanded: true,
                  isDense: true,
                  decoration: const InputDecoration(
                    labelText: 'الوحدة',
                    isDense: true,
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 10,
                    ),
                  ),
                  items: OfferLineItem.yemeniUnits
                      .map(
                        (u) => DropdownMenuItem<String>(
                          value: u,
                          child: Text(
                            u,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 12.2),
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: (val) {
                    if (val != null) onUnitChanged(val);
                  },
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Directionality(
                  textDirection: TextDirection.ltr,
                  child: TextField(
                    key: ValueKey<String>('item_qty_$index'),
                    controller: item.qtyController,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    onChanged: (_) => onChanged(),
                    style: const TextStyle(
                      fontFeatures: BunyanTypography.tabularNums,
                    ),
                    decoration: const InputDecoration(
                      labelText: 'الكمية',
                      isDense: true,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Directionality(
                  textDirection: TextDirection.ltr,
                  child: TextField(
                    key: ValueKey<String>('item_price_$index'),
                    controller: item.priceController,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    onChanged: (_) => onChanged(),
                    style: const TextStyle(
                      fontFeatures: BunyanTypography.tabularNums,
                    ),
                    decoration: const InputDecoration(
                      labelText: 'سعر الوحدة',
                      isDense: true,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MilestoneEditorCard extends StatelessWidget {
  const _MilestoneEditorCard({
    required this.index,
    required this.milestone,
    required this.canDelete,
    required this.onChanged,
    required this.onDelete,
  });

  final int index;
  final _EditableMilestone milestone;
  final bool canDelete;
  final VoidCallback onChanged;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: BunyanColors.scaffoldBg,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: BunyanColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Text(
                'المرحلة ${index + 1}',
                style: const TextStyle(
                  fontSize: 12.2,
                  fontWeight: FontWeight.w700,
                  color: BunyanColors.primary800,
                  fontFeatures: BunyanTypography.tabularNums,
                ),
              ),
              const Spacer(),
              if (canDelete)
                IconButton(
                  constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
                  padding: EdgeInsets.zero,
                  tooltip: 'حذف المرحلة',
                  onPressed: onDelete,
                  icon: const Icon(
                    Icons.delete_outline_rounded,
                    size: 18,
                    color: BunyanColors.dangerInk,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 6),
          TextField(
            key: ValueKey<String>('milestone_title_$index'),
            controller: milestone.titleController,
            onChanged: (_) => onChanged(),
            decoration: const InputDecoration(
              labelText: 'عنوان المرحلة التنفيذية *',
              isDense: true,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: Directionality(
                  textDirection: TextDirection.ltr,
                  child: TextField(
                    key: ValueKey<String>('milestone_pct_$index'),
                    controller: milestone.pctController,
                    keyboardType: TextInputType.number,
                    onChanged: (_) => onChanged(),
                    style: const TextStyle(
                      fontFeatures: BunyanTypography.tabularNums,
                    ),
                    decoration: const InputDecoration(
                      labelText: 'النسبة %',
                      suffixText: '%',
                      isDense: true,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Directionality(
                  textDirection: TextDirection.ltr,
                  child: TextField(
                    key: ValueKey<String>('milestone_days_$index'),
                    controller: milestone.daysController,
                    keyboardType: TextInputType.number,
                    onChanged: (_) => onChanged(),
                    style: const TextStyle(
                      fontFeatures: BunyanTypography.tabularNums,
                    ),
                    decoration: const InputDecoration(
                      labelText: 'المدة (يوم)',
                      isDense: true,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _EstimatePreviewSheet extends StatelessWidget {
  const _EstimatePreviewSheet({
    required this.offer,
    required this.onSendFromPreview,
  });

  final PriceOffer offer;
  final VoidCallback onSendFromPreview;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 20),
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
                    'معاينة عرض السعر قبل الإرسال',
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
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: BunyanColors.scaffoldBg,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: BunyanColors.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          offer.proName,
                          style: const TextStyle(
                            fontSize: 14.2,
                            fontWeight: FontWeight.w700,
                            color: BunyanColors.inkPrimary,
                          ),
                        ),
                      ),
                      Text(
                        'النطاق #${offer.scopeVersionAtSubmit}',
                        style: const TextStyle(
                          fontSize: 11.4,
                          fontWeight: FontWeight.w700,
                          color: BunyanColors.primary800,
                          fontFeatures: BunyanTypography.tabularNums,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '${offer.workType} • ${offer.locationLabel}',
                    style: const TextStyle(
                      fontSize: 12.2,
                      color: BunyanColors.inkMuted,
                    ),
                  ),
                  const Divider(height: 18),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        offer.coverageType.label,
                        style: const TextStyle(
                          fontSize: 12.4,
                          fontWeight: FontWeight.w600,
                          color: BunyanColors.inkPrimary,
                        ),
                      ),
                      Text(
                        offer.formattedTotal,
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          color: BunyanColors.primary800,
                          fontFeatures: BunyanTypography.tabularNums,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'المدة المتوقعة: ${offer.durationDays} يوماً • ${offer.milestones.length} مرحلة تسليم',
                    style: const TextStyle(
                      fontSize: 12,
                      color: BunyanColors.inkMuted,
                      fontFeatures: BunyanTypography.tabularNums,
                    ),
                  ),
                  if (offer.lineItems.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    const Text(
                      'البنود التفصيلية:',
                      style: TextStyle(
                        fontSize: 12.2,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    for (final item in offer.lineItems)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 3),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                '• ${item.title} (${item.quantity % 1 == 0 ? item.quantity.toStringAsFixed(0) : item.quantity} ${item.unit})',
                                style: const TextStyle(fontSize: 12),
                              ),
                            ),
                            Text(
                              '${formatBunyanAmount(item.lineTotal)} ${offer.currency.symbol}',
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                fontFeatures: BunyanTypography.tabularNums,
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                  const SizedBox(height: 8),
                  Text(
                    'يشمل العرض: ${offer.includedScope}',
                    style: const TextStyle(fontSize: 12.2, height: 1.4),
                  ),
                  if (offer.excludedScope.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      'لا يشمل: ${offer.excludedScope}',
                      style: const TextStyle(
                        fontSize: 12,
                        color: BunyanColors.inkMuted,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 14),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: BunyanColors.primary800,
                minimumSize: const Size(double.infinity, 46),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              onPressed: onSendFromPreview,
              child: const Text(
                'إرسال عرض السعر الآن',
                style: TextStyle(fontSize: 14.2, fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
