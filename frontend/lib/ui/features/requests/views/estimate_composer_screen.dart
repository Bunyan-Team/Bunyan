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

/// شاشة إعداد ومعاينة وإرسال عرض السعر للمهني على طراز مستند Houzz Pro (`M09` و`M10` و`M11`):
/// - ورقة مستند بيضاء نقية بدون بطاقات مرقّمة أو ضوضاء بصرية.
/// - زر إضافة بند دائري داكن (`M09`) + شريط إضافة بند، وصندوق إجمالي رمادي هادئ (`M10`).
/// - حساب حي لمبلغ كل دفعة وموعدها (`5,000 ر.س • 50%`) في بطاقات مراحل التسليم (`M10`).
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
  late final TextEditingController _discountController;
  late final TextEditingController _includedController;
  late final TextEditingController _excludedController;
  late final TextEditingController _durationController;

  late int _validityDays;
  late bool _showUnitBreakdownToOwner;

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
    _validityDays = existing?.validityDays ?? 15;
    _showUnitBreakdownToOwner = existing?.showUnitBreakdownToOwner ?? true;

    _lumpSumController = TextEditingController(
      text: (existing != null && existing.lumpSumAmount > 0)
          ? existing.lumpSumAmount.toStringAsFixed(0)
          : '',
    )..addListener(_onValueChanged);

    _discountController = TextEditingController(
      text: (existing != null && existing.discountAmount > 0)
          ? existing.discountAmount.toStringAsFixed(0)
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
    _discountController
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

  double get _computedSubtotal {
    if (_pricingMode == OfferPricingMode.lumpSum) {
      return _parseNumber(_lumpSumController.text);
    }
    return _items.fold<double>(0, (sum, item) => sum + item.lineTotal);
  }

  double get _discountAmount {
    final raw = _parseNumber(_discountController.text);
    if (raw <= 0) return 0;
    return raw;
  }

  double get _computedTotal {
    return (_computedSubtotal - _discountAmount)
        .clamp(0, double.infinity)
        .toDouble();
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
          title: 'الدفعة $nextIndex',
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
    if (_computedSubtotal <= 0) {
      return _pricingMode == OfferPricingMode.lumpSum
          ? 'يرجى إدخال قيمة إجمالية صحيحة أكبر من صفر.'
          : 'يرجى إدخال كمية وسعر صحيحين لبند واحد على الأقل.';
    }
    if (_discountAmount >= _computedSubtotal) {
      return 'قيمة الخصم يجب أن تكون أقل من المجموع الفرعي.';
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
      discountAmount: _discountAmount,
      validityDays: _validityDays,
      showUnitBreakdownToOwner: _showUnitBreakdownToOwner,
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
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (sheetCtx) => _EstimatePreviewSheet(
        offer: preview,
        onSendFromPreview: () {
          Navigator.of(sheetCtx).pop();
          _submit();
        },
      ),
    );
  }

  void _applyTemplate(EstimateTemplate template) {
    HapticFeedback.selectionClick();
    setState(() {
      _coverageType = template.coverageType;
      _pricingMode = template.pricingMode;
      _durationController.text = '${template.defaultDurationDays}';
      _includedController.text = template.includedScope;
      _excludedController.text = template.excludedScope;

      for (final oldItem in _items) {
        oldItem.dispose();
      }
      _items.clear();
      if (template.lineItems.isNotEmpty) {
        for (final item in template.lineItems) {
          _items.add(
            _EditableLineItem(
              id: 'item_${_seed++}',
              title: item.title,
              unit: item.unit,
              qtyText: item.quantity % 1 == 0
                  ? item.quantity.toStringAsFixed(0)
                  : item.quantity.toString(),
              priceText: item.unitPrice % 1 == 0
                  ? item.unitPrice.toStringAsFixed(0)
                  : item.unitPrice.toString(),
            ),
          );
        }
      } else {
        _items.add(
          _EditableLineItem(
            id: 'item_${_seed++}',
            title: widget.request.workType,
            unit: 'م²',
            qtyText: '1',
            priceText: '',
          ),
        );
      }

      if (template.milestones.isNotEmpty) {
        for (final oldMs in _milestones) {
          oldMs.dispose();
        }
        _milestones.clear();
        for (final m in template.milestones) {
          _milestones.add(
            _EditableMilestone(
              id: 'ms_${_seed++}',
              title: m.title,
              pctText: '${m.percentage}',
              daysText: '${m.estimatedDays}',
            ),
          );
        }
      }

      _validationError = null;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('تم تطبيق نموذج: ${template.title}')),
    );
  }

  Future<void> _openTemplatePickerSheet() async {
    final templates = widget.requestsRepository.templatesForCategory(
      widget.request.categoryId,
    );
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
                        'نماذج التسعير الجاهزة',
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
                const Text(
                  'اختر نموذجاً لتعبئة البنود ومراحل التسليم ونطاق العمل بنقرة واحدة:',
                  style: TextStyle(fontSize: 12.2, color: BunyanColors.inkMuted),
                ),
                const SizedBox(height: 12),
                for (final t in templates)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: InkWell(
                      key: ValueKey<String>('estimate_template_item_${t.id}'),
                      borderRadius: BorderRadius.circular(10),
                      onTap: () {
                        Navigator.of(sheetCtx).pop();
                        _applyTemplate(t);
                      },
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: BunyanColors.proTileBg,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: BunyanColors.proBorder),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    t.title,
                                    style: const TextStyle(
                                      fontSize: 13.8,
                                      fontWeight: FontWeight.w800,
                                      color: BunyanColors.proCharcoal,
                                    ),
                                  ),
                                ),
                                HouzzDotPill(
                                  label: t.pricingMode.label,
                                  dotColor: BunyanColors.proBlue,
                                ),
                              ],
                            ),
                            const SizedBox(height: 5),
                            Text(
                              '${t.lineItems.length} بنود • ${formatBunyanStagesCount(t.milestones.length)} • ${formatBunyanDays(t.defaultDurationDays)}',
                              style: const TextStyle(
                                fontSize: 12,
                                color: BunyanColors.inkMuted,
                                fontFeatures: BunyanTypography.tabularNums,
                              ),
                            ),
                          ],
                        ),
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

  Future<void> _openSaveTemplateDialog() async {
    final savedTitle = await showDialog<String>(
      context: context,
      builder: (dlgCtx) => _SaveTemplateDialog(
        initialTitle: 'نموذج ${widget.request.workType}',
      ),
    );
    if (savedTitle == null || savedTitle.isEmpty || !mounted) return;

    final preview = _buildDraftPreviewOffer();
    widget.requestsRepository.saveCustomTemplate(
      title: savedTitle,
      categoryId: widget.request.categoryId,
      coverageType: preview.coverageType,
      pricingMode: preview.pricingMode,
      durationDays: preview.durationDays,
      lineItems: preview.lineItems,
      milestones: preview.milestones,
      includedScope: preview.includedScope,
      excludedScope: preview.excludedScope,
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('تم حفظ "$savedTitle" في نماذجك الجاهزة.')),
    );
  }

  Future<void> _openActionsSheet() async {
    final action = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (sheetCtx) {
        var localShowUnit = _showUnitBreakdownToOwner;
        final existing = widget.existingOffer;
        final String receiptLabel;
        final Color receiptColor;
        if (existing == null || existing.status == PriceOfferStatus.draft) {
          receiptLabel = 'لم يُرسل للمالك بعد (مسودة)';
          receiptColor = BunyanColors.inkHint;
        } else if (existing.viewedByOwnerAt != null) {
          receiptLabel = 'اطّلع المالك على العرض';
          receiptColor = BunyanColors.proEmerald;
        } else {
          receiptLabel = 'تم الإرسال — بانتظار اطلاع المالك';
          receiptColor = BunyanColors.proBlue;
        }

        return StatefulBuilder(
          builder: (ctx, setSheetState) {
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
                            'إجراءات عرض السعر',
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
                    HouzzStripeTile(
                      stripeColor: receiptColor,
                      child: Row(
                        children: [
                          const Text(
                            'حالة التتبع:',
                            style: TextStyle(
                              fontSize: 12.2,
                              fontWeight: FontWeight.w700,
                              color: BunyanColors.inkMuted,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              receiptLabel,
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w800,
                                color: receiptColor,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                    SwitchListTile.adaptive(
                      key: const ValueKey<String>('toggle_unit_breakdown_switch'),
                      contentPadding: EdgeInsets.zero,
                      title: const Text(
                        'إظهار تفصيل سعر الوحدة والكمية للمالك',
                        style: TextStyle(
                          fontSize: 13.2,
                          fontWeight: FontWeight.w700,
                          color: BunyanColors.proCharcoal,
                        ),
                      ),
                      subtitle: const Text(
                        'عند الإيقاف يرى المالك الإجمالي ونطاق العمل دون أسعار الوحدات الفردية.',
                        style: TextStyle(fontSize: 11.6, color: BunyanColors.inkMuted),
                      ),
                      value: localShowUnit,
                      onChanged: (val) {
                        setSheetState(() => localShowUnit = val);
                        setState(() => _showUnitBreakdownToOwner = val);
                      },
                    ),
                    const Divider(color: BunyanColors.proBorder),
                    ListTile(
                      key: const ValueKey<String>('action_load_template_btn'),
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(
                        Icons.auto_awesome_mosaic_outlined,
                        color: BunyanColors.proBlue,
                      ),
                      title: const Text(
                        'تطبيق نموذج تسعير جاهز',
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      onTap: () => Navigator.of(sheetCtx).pop('template'),
                    ),
                    ListTile(
                      key: const ValueKey<String>('estimate_save_draft_btn'),
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(
                        Icons.save_outlined,
                        color: BunyanColors.proCharcoal,
                      ),
                      title: const Text(
                        'حفظ كمسودة (دون إشعار المالك)',
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      onTap: () => Navigator.of(sheetCtx).pop('draft'),
                    ),
                    ListTile(
                      key: const ValueKey<String>('estimate_save_template_btn'),
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(
                        Icons.bookmark_add_outlined,
                        color: BunyanColors.proEmerald,
                      ),
                      title: const Text(
                        'حفظ هذا العرض كنموذج جاهز',
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      onTap: () => Navigator.of(sheetCtx).pop('save_template'),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
    if (!mounted || action == null) return;
    switch (action) {
      case 'template':
        await _openTemplatePickerSheet();
      case 'draft':
        _saveDraft();
      case 'save_template':
        await _openSaveTemplateDialog();
    }
  }

  void _saveDraft() {
    FocusScope.of(context).unfocus();
    final preview = _buildDraftPreviewOffer();
    final saved = widget.requestsRepository.submitOrUpdateOffer(
      requestId: widget.request.id,
      pro: widget.proProfile,
      proContractTemplateName: widget.proContractTemplateName,
      currency: preview.currency,
      coverageType: preview.coverageType,
      pricingMode: preview.pricingMode,
      lumpSumAmount: preview.lumpSumAmount,
      discountAmount: _discountAmount,
      validityDays: _validityDays,
      showUnitBreakdownToOwner: _showUnitBreakdownToOwner,
      lineItems: preview.lineItems,
      includedScope: preview.includedScope,
      excludedScope: preview.excludedScope,
      durationDays: preview.durationDays,
      milestones: preview.milestones,
      senderEmail: widget.proEmail,
      asDraft: true,
    );
    if (!mounted) return;
    Navigator.of(context).pop(saved);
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
      discountAmount: _discountAmount,
      validityDays: _validityDays,
      showUnitBreakdownToOwner: _showUnitBreakdownToOwner,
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
    final liveTotal = _computedTotal;

    return Scaffold(
      backgroundColor: Colors.white,
      resizeToAvoidBottomInset: true,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0.5,
        shape: const Border(
          bottom: BorderSide(color: BunyanColors.proBorder),
        ),
        leading: IconButton(
          key: const ValueKey<String>('estimate_close_btn'),
          tooltip: 'إغلاق',
          onPressed: () => Navigator.of(context).pop(),
          icon: const Icon(
            Icons.close_rounded,
            color: BunyanColors.proCharcoal,
          ),
        ),
        title: Text(
          isUpdating ? 'تحديث وتأكيد عرض السعر' : 'إعداد عرض السعر',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontSize: 14.4,
            fontWeight: FontWeight.w800,
            color: BunyanColors.proCharcoal,
          ),
        ),
        centerTitle: false,
        titleSpacing: 0,
        actions: [
          Padding(
            padding: const EdgeInsetsDirectional.only(end: 4),
            child: Center(
              child: HouzzDotPill(
                label: 'النطاق #${widget.request.scopeVersion}',
                dotColor: BunyanColors.proBlue,
              ),
            ),
          ),
          TextButton.icon(
            key: const ValueKey<String>('estimate_actions_menu_btn'),
            style: TextButton.styleFrom(
              foregroundColor: BunyanColors.proCharcoal,
              padding: const EdgeInsets.symmetric(horizontal: 8),
              minimumSize: const Size(0, 36),
            ),
            onPressed: _openActionsSheet,
            icon: const Icon(Icons.more_horiz_rounded, size: 18),
            label: const Text(
              'إجراءات',
              style: TextStyle(fontSize: 12.2, fontWeight: FontWeight.w700),
            ),
          ),
          const SizedBox(width: 4),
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
                  padding: const EdgeInsets.fromLTRB(18, 16, 18, 28),
                  children: [
                    if (isScopeOutdated) ...[
                      HouzzStripeTile(
                        stripeColor: BunyanColors.proAmber,
                        backgroundColor: const Color(0xFFFEF8EC),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'حدّث المالك النطاق إلى الإصدار #${widget.request.scopeVersion}',
                              style: const TextStyle(
                                fontSize: 12.8,
                                fontWeight: FontWeight.w800,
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
                      const SizedBox(height: 14),
                    ],

                    if (_validationError != null) ...[
                      HouzzStripeTile(
                        stripeColor: BunyanColors.dangerInk,
                        backgroundColor: BunyanColors.dangerBg,
                        child: Text(
                          _validationError!,
                          style: const TextStyle(
                            fontSize: 12.4,
                            fontWeight: FontWeight.w700,
                            color: BunyanColors.dangerInk,
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                    ],

                    // ترويسة المستند على طراز Houzz Pro (`M09`)
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        HouzzDotPill(
                          label: widget.existingOffer?.status ==
                                  PriceOfferStatus.draft
                              ? 'مسودة محفوظة'
                              : (isUpdating ? 'قيد التحديث' : 'مسودة'),
                          dotColor: isUpdating &&
                                  widget.existingOffer?.status !=
                                      PriceOfferStatus.draft
                              ? BunyanColors.proAmber
                              : BunyanColors.inkHint,
                        ),
                        Text(
                          widget.existingOffer?.code ?? 'عرض سعر جديد',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: BunyanColors.inkMuted,
                            fontFeatures: BunyanTypography.tabularNums,
                          ),
                        ),
                        TextButton.icon(
                          key: const ValueKey<String>(
                            'open_estimate_templates_btn',
                          ),
                          style: TextButton.styleFrom(
                            foregroundColor: BunyanColors.proBlue,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            minimumSize: Size.zero,
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                          onPressed: _openTemplatePickerSheet,
                          icon: const Icon(
                            Icons.auto_awesome_mosaic_outlined,
                            size: 15,
                          ),
                          label: const Text(
                            'نماذج جاهزة',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      widget.request.workType,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: BunyanColors.proCharcoal,
                        letterSpacing: -0.3,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'للمالك: ${widget.request.ownerName} • ${widget.request.locationLabel}',
                      style: const TextStyle(
                        fontSize: 12.6,
                        color: BunyanColors.inkMuted,
                      ),
                    ),
                    const SizedBox(height: 14),

                    // شريط العملة والتغطية بخط نظيف بدون عناوين مرقمة
                    Row(
                      children: [
                        for (final curr in OfferCurrency.values) ...[
                          Expanded(
                            child: _CompactChoicePill(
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
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        for (final cov in OfferCoverageType.values)
                          _CompactChoicePill(
                            pillKey: ValueKey<String>(
                              'offer_coverage_${cov.name}',
                            ),
                            label: cov.label,
                            selected: _coverageType == cov,
                            onTap: () {
                              HapticFeedback.selectionClick();
                              setState(() => _coverageType = cov);
                            },
                          ),
                      ],
                    ),

                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 18),
                      child: Divider(color: BunyanColors.proBorder, height: 1),
                    ),

                    // قسم البنود والتسعير (`M09` + `M10`)
                    Row(
                      children: [
                        const Text(
                          'البنود والتسعير',
                          style: TextStyle(
                            fontSize: 16.5,
                            fontWeight: FontWeight.w800,
                            color: BunyanColors.proCharcoal,
                          ),
                        ),
                        const Spacer(),
                        if (_pricingMode == OfferPricingMode.itemizedUnits)
                          InkWell(
                            borderRadius: BorderRadius.circular(99),
                            onTap: _addLineItem,
                            child: Container(
                              width: 28,
                              height: 28,
                              decoration: const BoxDecoration(
                                color: BunyanColors.proCharcoal,
                                shape: BoxShape.circle,
                              ),
                              alignment: Alignment.center,
                              child: const Icon(
                                Icons.add_rounded,
                                size: 18,
                                color: Colors.white,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.all(3.5),
                      decoration: BoxDecoration(
                        color: BunyanColors.proSquircleBg,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: _ModeTabButton(
                              btnKey: const ValueKey<String>(
                                'pricing_mode_lumpSum',
                              ),
                              label: OfferPricingMode.lumpSum.label,
                              selected: _pricingMode == OfferPricingMode.lumpSum,
                              onTap: () {
                                HapticFeedback.selectionClick();
                                setState(() {
                                  _pricingMode = OfferPricingMode.lumpSum;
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
                              label: OfferPricingMode.itemizedUnits.label,
                              selected:
                                  _pricingMode == OfferPricingMode.itemizedUnits,
                              onTap: () {
                                HapticFeedback.selectionClick();
                                setState(() {
                                  _pricingMode = OfferPricingMode.itemizedUnits;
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
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Text(
                                  'القيمة الإجمالية (${_currency.symbol}) *',
                                  style: const TextStyle(
                                    fontSize: 12.4,
                                    fontWeight: FontWeight.w700,
                                    color: BunyanColors.proCharcoal,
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
                                    keyboardType:
                                        const TextInputType.numberWithOptions(
                                      decimal: true,
                                    ),
                                    style: const TextStyle(
                                      fontSize: 17,
                                      fontWeight: FontWeight.w800,
                                      fontFeatures:
                                          BunyanTypography.tabularNums,
                                    ),
                                    decoration: InputDecoration(
                                      hintText: '15000',
                                      suffixText: _currency.symbol,
                                      filled: true,
                                      fillColor: BunyanColors.proTileBg,
                                    ),
                                  ),
                                ),
                              ],
                            )
                          : Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                for (var i = 0; i < _items.length; i++) ...[
                                  _LineItemRow(
                                    index: i,
                                    item: _items[i],
                                    currencySymbol: _currency.symbol,
                                    canDelete: _items.length > 1,
                                    onChanged: () => setState(() {}),
                                    onUnitChanged: (val) => setState(() {
                                      _items[i].unit = val;
                                    }),
                                    onDelete: () => _removeLineItem(i),
                                  ),
                                  const Divider(
                                    color: BunyanColors.proBorder,
                                    height: 20,
                                  ),
                                ],
                                OutlinedButton.icon(
                                  key: const ValueKey<String>(
                                    'add_estimate_item_btn',
                                  ),
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: BunyanColors.proCharcoal,
                                    backgroundColor: BunyanColors.proTileBg,
                                    minimumSize: const Size(double.infinity, 42),
                                    side: const BorderSide(
                                      color: BunyanColors.proBorder,
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                  ),
                                  onPressed: _addLineItem,
                                  icon: const Icon(Icons.add_rounded, size: 18),
                                  label: const Text(
                                    'إضافة بند تسعير',
                                    style: TextStyle(fontWeight: FontWeight.w700),
                                  ),
                                ),
                              ],
                            ),
                    ),

                    const SizedBox(height: 16),

                    // كتلة الإجمالي الهادئة على طراز Houzz Pro (`M10 Totals Box`)
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: BunyanColors.proCanvas,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: BunyanColors.proBorder),
                      ),
                      child: Column(
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text(
                                'طبيعة التغطية',
                                style: TextStyle(
                                  fontSize: 12.6,
                                  color: BunyanColors.inkMuted,
                                ),
                              ),
                              Text(
                                _coverageType.shortLabel,
                                style: const TextStyle(
                                  fontSize: 12.6,
                                  fontWeight: FontWeight.w700,
                                  color: BunyanColors.proCharcoal,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text(
                                'المدة المتوقعة (أيام) *',
                                style: TextStyle(
                                  fontSize: 12.6,
                                  color: BunyanColors.inkMuted,
                                ),
                              ),
                              SizedBox(
                                width: 88,
                                child: Directionality(
                                  textDirection: TextDirection.ltr,
                                  child: TextField(
                                    key: const ValueKey<String>(
                                      'estimate_duration_input',
                                    ),
                                    controller: _durationController,
                                    keyboardType: TextInputType.number,
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w800,
                                      fontFeatures:
                                          BunyanTypography.tabularNums,
                                    ),
                                    decoration: const InputDecoration(
                                      suffixText: 'يوم',
                                      isDense: true,
                                      filled: true,
                                      fillColor: Colors.white,
                                      contentPadding: EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 8,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Expanded(
                                child: Text(
                                  'خصم إضافي (اختياري)',
                                  style: TextStyle(
                                    fontSize: 12.6,
                                    color: BunyanColors.inkMuted,
                                  ),
                                ),
                              ),
                              SizedBox(
                                width: 112,
                                child: Directionality(
                                  textDirection: TextDirection.ltr,
                                  child: TextField(
                                    key: const ValueKey<String>(
                                      'estimate_discount_input',
                                    ),
                                    controller: _discountController,
                                    keyboardType:
                                        const TextInputType.numberWithOptions(
                                      decimal: true,
                                    ),
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      fontSize: 13.2,
                                      fontWeight: FontWeight.w700,
                                      fontFeatures:
                                          BunyanTypography.tabularNums,
                                    ),
                                    decoration: InputDecoration(
                                      hintText: '0',
                                      suffixText: _currency.symbol,
                                      isDense: true,
                                      filled: true,
                                      fillColor: Colors.white,
                                      contentPadding:
                                          const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 8,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              const Text(
                                'صلاحية العرض',
                                style: TextStyle(
                                  fontSize: 12.6,
                                  color: BunyanColors.inkMuted,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Wrap(
                                  alignment: WrapAlignment.end,
                                  spacing: 6,
                                  runSpacing: 6,
                                  children: [
                                    for (final days in const <int>[7, 15, 30])
                                      ChoiceChip(
                                        key: ValueKey<String>(
                                          'validity_days_$days',
                                        ),
                                        label: Text(formatBunyanDays(days)),
                                        selected: _validityDays == days,
                                        showCheckmark: false,
                                        labelStyle: TextStyle(
                                          fontSize: 11.4,
                                          fontWeight: FontWeight.w700,
                                          color: _validityDays == days
                                              ? Colors.white
                                              : BunyanColors.proCharcoal,
                                        ),
                                        selectedColor: BunyanColors.proCharcoal,
                                        backgroundColor: Colors.white,
                                        visualDensity: VisualDensity.compact,
                                        onSelected: (_) => setState(
                                          () => _validityDays = days,
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          if (_discountAmount > 0) ...[
                            const SizedBox(height: 10),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text(
                                  'المجموع الفرعي',
                                  style: TextStyle(
                                    fontSize: 12.4,
                                    color: BunyanColors.inkMuted,
                                  ),
                                ),
                                Text(
                                  '${formatBunyanAmount(_computedSubtotal)} ${_currency.symbol}',
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: BunyanColors.inkMuted,
                                    fontFeatures: BunyanTypography.tabularNums,
                                  ),
                                ),
                              ],
                            ),
                          ],
                          const Divider(
                            color: BunyanColors.proBorder,
                            height: 22,
                          ),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text(
                                'الإجمالي',
                                style: TextStyle(
                                  fontSize: 15.5,
                                  fontWeight: FontWeight.w800,
                                  color: BunyanColors.proCharcoal,
                                ),
                              ),
                              Text(
                                '${formatBunyanAmount(liveTotal)} ${_currency.symbol}',
                                key: const ValueKey<String>(
                                  'estimate_live_total_text',
                                ),
                                style: const TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.w800,
                                  color: BunyanColors.proCharcoal,
                                  fontFeatures: BunyanTypography.tabularNums,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),

                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 18),
                      child: Divider(color: BunyanColors.proBorder, height: 1),
                    ),

                    // نطاق العرض والمستثنيات
                    const Text(
                      'نطاق العرض والمواصفات',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: BunyanColors.proCharcoal,
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      key: const ValueKey<String>('estimate_included_input'),
                      controller: _includedController,
                      maxLines: 3,
                      decoration: InputDecoration(
                        labelText: 'ما يشمله العرض *',
                        hintText:
                            'مثال: التأسيس، الاختبار، والنظافة بعد التسليم',
                        filled: true,
                        fillColor: BunyanColors.proTileBg,
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      key: const ValueKey<String>('estimate_excluded_input'),
                      controller: _excludedController,
                      maxLines: 2,
                      decoration: InputDecoration(
                        labelText: 'ما لا يشمله العرض (اختياري)',
                        hintText:
                            'مثال: لا يشمل قيمة المواد أو رسوم التراخيص الرسمية',
                        filled: true,
                        fillColor: BunyanColors.proTileBg,
                      ),
                    ),

                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 18),
                      child: Divider(color: BunyanColors.proBorder, height: 1),
                    ),

                    // جدول الدفعات ومراحل التسليم (`M10 Payments & Schedule`)
                    const Text(
                      'مراحل التسليم والدفعات',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: BunyanColors.proCharcoal,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'يحسب التطبيق قيمة كل دفعة تلقائياً من الإجمالي وتُعتمد لمتابعة التنفيذ عند التعاقد.',
                      style: TextStyle(
                        fontSize: 11.8,
                        color: BunyanColors.inkMuted,
                      ),
                    ),
                    const SizedBox(height: 12),
                    for (var i = 0; i < _milestones.length; i++) ...[
                      _MilestonePaymentCard(
                        index: i,
                        milestone: _milestones[i],
                        computedTotal: liveTotal,
                        currencySymbol: _currency.symbol,
                        canDelete: _milestones.length > 1,
                        onChanged: () => setState(() {}),
                        onDelete: () => _removeMilestone(i),
                      ),
                      const SizedBox(height: 10),
                    ],
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        HouzzDotPill(
                          label: 'المجموع: $pctSum%',
                          dotColor: pctSum == 100
                              ? BunyanColors.proEmerald
                              : BunyanColors.proAmber,
                        ),
                        OutlinedButton.icon(
                          key: const ValueKey<String>(
                            'add_estimate_milestone_btn',
                          ),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: BunyanColors.proCharcoal,
                            side: const BorderSide(
                              color: BunyanColors.proBorder,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                          onPressed: _addMilestone,
                          icon: const Icon(Icons.add_task_rounded, size: 17),
                          label: const Text('إضافة مرحلة تسليم'),
                        ),
                        if (_milestones.length > 1)
                          TextButton.icon(
                            key: const ValueKey<String>(
                              'equalize_milestones_btn',
                            ),
                            style: TextButton.styleFrom(
                              foregroundColor: BunyanColors.proBlue,
                            ),
                            onPressed: _equalizeMilestones,
                            icon: const Icon(Icons.balance_rounded, size: 17),
                            label: const Text('توزيع النسب بالتساوي'),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),

          // الشريط السفلي الثابت على طراز Houzz Pro (`M09` / `M11`)
          Container(
            decoration: const BoxDecoration(
              color: Colors.white,
              border: Border(top: BorderSide(color: BunyanColors.proBorder)),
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
                            foregroundColor: BunyanColors.proCharcoal,
                            minimumSize: const Size(0, 46),
                            padding: const EdgeInsets.symmetric(horizontal: 14),
                            side: const BorderSide(
                              color: BunyanColors.proBorder,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                          onPressed: _openPreview,
                          icon: const Icon(Icons.visibility_outlined, size: 18),
                          label: const Text(
                            'معاينة',
                            style: TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: FilledButton(
                            key: const ValueKey<String>('estimate_send_btn'),
                            style: FilledButton.styleFrom(
                              backgroundColor: BunyanColors.proCharcoal,
                              foregroundColor: Colors.white,
                              minimumSize: const Size(0, 46),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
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

class _CompactChoicePill extends StatelessWidget {
  const _CompactChoicePill({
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
      color: selected ? BunyanColors.proCharcoal : BunyanColors.proTileBg,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: BorderSide(
          color: selected ? BunyanColors.proCharcoal : BunyanColors.proBorder,
        ),
      ),
      child: InkWell(
        key: pillKey,
        borderRadius: BorderRadius.circular(8),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          child: Text(
            label,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 11.6,
              fontWeight: FontWeight.w700,
              color: selected ? Colors.white : BunyanColors.proCharcoal,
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
        borderRadius: BorderRadius.circular(8),
        onTap: onTap,
        child: AnimatedContainer(
          duration: BunyanMotion.fast,
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
          decoration: BoxDecoration(
            color: selected ? Colors.white : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
            border: selected
                ? Border.all(color: BunyanColors.proBorder.withValues(alpha: 0.7))
                : null,
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 12,
              fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
              color: selected ? BunyanColors.proCharcoal : BunyanColors.inkMuted,
            ),
          ),
        ),
      ),
    );
  }
}

class _LineItemRow extends StatelessWidget {
  const _LineItemRow({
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            HouzzDotPill(
              label: 'بند ${index + 1}',
              dotColor: BunyanColors.proTerracotta,
            ),
            const Spacer(),
            Text(
              '${formatBunyanAmount(item.lineTotal)} $currencySymbol',
              style: const TextStyle(
                fontSize: 13.4,
                fontWeight: FontWeight.w800,
                color: BunyanColors.proCharcoal,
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
        const SizedBox(height: 8),
        TextField(
          key: ValueKey<String>('item_title_$index'),
          controller: item.titleController,
          onChanged: (_) => onChanged(),
          decoration: InputDecoration(
            labelText: 'وصف البند *',
            hintText: 'مثال: تأسيس نقاط كهرباء الغرف',
            isDense: true,
            filled: true,
            fillColor: BunyanColors.proTileBg,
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
                decoration: InputDecoration(
                  labelText: 'الوحدة',
                  isDense: true,
                  filled: true,
                  fillColor: BunyanColors.proTileBg,
                  contentPadding: const EdgeInsets.symmetric(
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
                    fontWeight: FontWeight.w700,
                    fontFeatures: BunyanTypography.tabularNums,
                  ),
                  decoration: InputDecoration(
                    labelText: 'الكمية',
                    isDense: true,
                    filled: true,
                    fillColor: BunyanColors.proTileBg,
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
                    fontWeight: FontWeight.w700,
                    fontFeatures: BunyanTypography.tabularNums,
                  ),
                  decoration: InputDecoration(
                    labelText: 'سعر الوحدة',
                    isDense: true,
                    filled: true,
                    fillColor: BunyanColors.proTileBg,
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _MilestonePaymentCard extends StatelessWidget {
  const _MilestonePaymentCard({
    required this.index,
    required this.milestone,
    required this.computedTotal,
    required this.currencySymbol,
    required this.canDelete,
    required this.onChanged,
    required this.onDelete,
  });

  final int index;
  final _EditableMilestone milestone;
  final double computedTotal;
  final String currencySymbol;
  final bool canDelete;
  final VoidCallback onChanged;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final milestoneAmount = computedTotal * (milestone.pct / 100.0);

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: BunyanColors.proBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              HouzzDotPill(
                label: 'دفعة ${index + 1}',
                dotColor: BunyanColors.proBlue,
              ),
              const Spacer(),
              Text(
                '${formatBunyanAmount(milestoneAmount)} $currencySymbol (${milestone.pct}%)',
                style: const TextStyle(
                  fontSize: 12.6,
                  fontWeight: FontWeight.w800,
                  color: BunyanColors.proCharcoal,
                  fontFeatures: BunyanTypography.tabularNums,
                ),
              ),
              if (canDelete) ...[
                const SizedBox(width: 4),
                IconButton(
                  constraints:
                      const BoxConstraints(minWidth: 28, minHeight: 28),
                  padding: EdgeInsets.zero,
                  tooltip: 'حذف الدفعة',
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
          const SizedBox(height: 8),
          TextField(
            key: ValueKey<String>('milestone_title_$index'),
            controller: milestone.titleController,
            onChanged: (_) => onChanged(),
            decoration: InputDecoration(
              labelText: 'عنوان المرحلة التنفيذية *',
              isDense: true,
              filled: true,
              fillColor: BunyanColors.proTileBg,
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
                      fontWeight: FontWeight.w700,
                      fontFeatures: BunyanTypography.tabularNums,
                    ),
                    decoration: InputDecoration(
                      labelText: 'النسبة %',
                      suffixText: '%',
                      isDense: true,
                      filled: true,
                      fillColor: BunyanColors.proTileBg,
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
                      fontWeight: FontWeight.w700,
                      fontFeatures: BunyanTypography.tabularNums,
                    ),
                    decoration: InputDecoration(
                      labelText: 'المدة (يوم)',
                      isDense: true,
                      filled: true,
                      fillColor: BunyanColors.proTileBg,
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
                      fontWeight: FontWeight.w800,
                      color: BunyanColors.proCharcoal,
                    ),
                  ),
                ),
              ],
            ),
            const Divider(color: BunyanColors.proBorder),
            const SizedBox(height: 8),
            HouzzStripeTile(
              stripeColor: BunyanColors.proBlue,
              backgroundColor: BunyanColors.proCanvas,
              padding: const EdgeInsets.all(14),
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
                            fontWeight: FontWeight.w800,
                            color: BunyanColors.proCharcoal,
                          ),
                        ),
                      ),
                      HouzzDotPill(
                        label: 'النطاق #${offer.scopeVersionAtSubmit}',
                        dotColor: BunyanColors.proBlue,
                        backgroundColor: Colors.white,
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
                  const Divider(color: BunyanColors.proBorder, height: 18),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        offer.coverageType.label,
                        style: const TextStyle(
                          fontSize: 12.4,
                          fontWeight: FontWeight.w600,
                          color: BunyanColors.proCharcoal,
                        ),
                      ),
                      Text(
                        offer.formattedTotal,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: BunyanColors.proCharcoal,
                          fontFeatures: BunyanTypography.tabularNums,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'المدة المتوقعة: ${offer.durationDays} يوماً • ${offer.milestones.length} مراحل تسليم',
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
                backgroundColor: BunyanColors.proCharcoal,
                foregroundColor: Colors.white,
                minimumSize: const Size(double.infinity, 46),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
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

class _SaveTemplateDialog extends StatefulWidget {
  const _SaveTemplateDialog({required this.initialTitle});

  final String initialTitle;

  @override
  State<_SaveTemplateDialog> createState() => _SaveTemplateDialogState();
}

class _SaveTemplateDialogState extends State<_SaveTemplateDialog> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialTitle);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text(
        'حفظ كنموذج تسعير جاهز',
        style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
      ),
      content: TextField(
        key: const ValueKey<String>('save_template_title_input'),
        controller: _controller,
        decoration: const InputDecoration(
          labelText: 'اسم النموذج',
          hintText: 'مثال: تسعير لياسة واجهات',
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('إلغاء'),
        ),
        FilledButton(
          key: const ValueKey<String>('confirm_save_template_btn'),
          style: FilledButton.styleFrom(
            backgroundColor: BunyanColors.proCharcoal,
          ),
          onPressed: () => Navigator.of(context).pop(_controller.text.trim()),
          child: const Text('حفظ النموذج'),
        ),
      ],
    );
  }
}
