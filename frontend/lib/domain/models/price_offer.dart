/// العملات المعتمدة في سوق البناء اليمني لعروض الأسعار والعقود.
enum OfferCurrency {
  yer,
  sar,
  usd,
}

extension OfferCurrencyX on OfferCurrency {
  String get symbol => switch (this) {
        OfferCurrency.yer => 'ر.ي',
        OfferCurrency.sar => 'ر.س',
        OfferCurrency.usd => r'$',
      };

  String get label => switch (this) {
        OfferCurrency.yer => 'ريال يمني',
        OfferCurrency.sar => 'ريال سعودي',
        OfferCurrency.usd => 'دولار أمريكي',
      };
}

/// طبيعة تغطية السعر (مصنعية يد فقط vs شامل المواد vs تصميم وإشراف).
enum OfferCoverageType {
  laborOnly,
  laborAndMaterials,
  designAndSupervision,
}

extension OfferCoverageTypeX on OfferCoverageType {
  String get label => switch (this) {
        OfferCoverageType.laborOnly => 'مصنعية فقط (يد عاملة)',
        OfferCoverageType.laborAndMaterials => 'مصنعية ومواد (تسليم متكامل)',
        OfferCoverageType.designAndSupervision => 'تصميم وإشراف هندسي',
      };

  String get shortLabel => switch (this) {
        OfferCoverageType.laborOnly => 'مصنعية فقط',
        OfferCoverageType.laborAndMaterials => 'مصنعية ومواد',
        OfferCoverageType.designAndSupervision => 'تصميم وإشراف',
      };
}

/// أسلوب التسعير (مقطوعية إجمالية أو تفصيلي بالبنود والكميات بوحدات البناء اليمنية).
enum OfferPricingMode {
  lumpSum,
  itemizedUnits,
}

extension OfferPricingModeX on OfferPricingMode {
  String get label => switch (this) {
        OfferPricingMode.lumpSum => 'مقطوعية إجمالية',
        OfferPricingMode.itemizedUnits => 'تفصيلي بالبنود والكميات',
      };
}

/// دورة حياة عرض السعر بين المهني والمالك (شاملة المسودات وقفل النطاق).
enum PriceOfferStatus {
  draft,
  sent,
  needsReconfirmation,
  accepted,
  declined,
}

extension PriceOfferStatusX on PriceOfferStatus {
  String get label => switch (this) {
        PriceOfferStatus.draft => 'مسودة محفوظة',
        PriceOfferStatus.sent => 'مُرسل وبانتظار قرار المالك',
        PriceOfferStatus.needsReconfirmation => 'يحتاج تأكيد النطاق المحدّث',
        PriceOfferStatus.accepted => 'مقبول — جاهز للعقد',
        PriceOfferStatus.declined => 'مغلق',
      };
}

/// تنسيق رقمي موحّد للمبالغ بفواصل الآلاف دون تبعية لصفوف خارجية.
String formatBunyanAmount(double value) {
  final isNegative = value < 0;
  final absVal = value.abs();
  final fixed = absVal % 1 == 0 ? absVal.toStringAsFixed(0) : absVal.toStringAsFixed(2);
  final parts = fixed.split('.');
  final intPart = parts[0];
  final buf = StringBuffer();
  for (var i = 0; i < intPart.length; i++) {
    final posFromRight = intPart.length - i;
    if (i > 0 && posFromRight % 3 == 0) {
      buf.write(',');
    }
    buf.write(intPart[i]);
  }
  final formattedInt = buf.toString();
  final decPart = parts.length > 1 && parts[1] != '00' ? '.${parts[1]}' : '';
  return '${isNegative ? '-' : ''}$formattedInt$decPart';
}

/// بند تسعير تفصيلي بالكمية والوحدة وسعر الوحدة داخل عرض السعر.
class OfferLineItem {
  const OfferLineItem({
    required this.id,
    required this.title,
    required this.unit,
    required this.quantity,
    required this.unitPrice,
  });

  static const List<String> yemeniUnits = <String>[
    'م²',
    'م³',
    'م.ط',
    'لبنة',
    'نقطة',
    'طقم',
    'مقطوعية',
  ];

  final String id;
  final String title;
  final String unit;
  final double quantity;
  final double unitPrice;

  double get lineTotal => quantity * unitPrice;

  OfferLineItem copyWith({
    String? title,
    String? unit,
    double? quantity,
    double? unitPrice,
  }) {
    return OfferLineItem(
      id: id,
      title: title ?? this.title,
      unit: unit ?? this.unit,
      quantity: quantity ?? this.quantity,
      unitPrice: unitPrice ?? this.unitPrice,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'unit': unit,
        'quantity': quantity,
        'unitPrice': unitPrice,
      };

  factory OfferLineItem.fromJson(Map<String, dynamic> json) {
    return OfferLineItem(
      id: json['id'] as String? ?? '',
      title: json['title'] as String? ?? '',
      unit: json['unit'] as String? ?? 'م²',
      quantity: (json['quantity'] as num?)?.toDouble() ?? 1,
      unitPrice: (json['unitPrice'] as num?)?.toDouble() ?? 0,
    );
  }
}

/// مرحلة تنفيذية مقترحة داخل عرض السعر (تتحول تلقائياً لمراحل متابعة عند توقيع العقد).
class OfferMilestone {
  const OfferMilestone({
    required this.id,
    required this.title,
    this.deliverableSummary = '',
    required this.percentage,
    required this.estimatedDays,
  });

  final String id;
  final String title;
  final String deliverableSummary;
  final int percentage;
  final int estimatedDays;

  OfferMilestone copyWith({
    String? title,
    String? deliverableSummary,
    int? percentage,
    int? estimatedDays,
  }) {
    return OfferMilestone(
      id: id,
      title: title ?? this.title,
      deliverableSummary: deliverableSummary ?? this.deliverableSummary,
      percentage: percentage ?? this.percentage,
      estimatedDays: estimatedDays ?? this.estimatedDays,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'deliverableSummary': deliverableSummary,
        'percentage': percentage,
        'estimatedDays': estimatedDays,
      };

  factory OfferMilestone.fromJson(Map<String, dynamic> json) {
    return OfferMilestone(
      id: json['id'] as String? ?? '',
      title: json['title'] as String? ?? '',
      deliverableSummary: json['deliverableSummary'] as String? ?? '',
      percentage: (json['percentage'] as num?)?.toInt() ?? 100,
      estimatedDays: (json['estimatedDays'] as num?)?.toInt() ?? 1,
    );
  }
}

/// عرض السعر المنظّم والمرتبط مباشرة بإصدار نطاق الطلب (مستوحى من Houzz Pro Estimates).
class PriceOffer {
  const PriceOffer({
    required this.id,
    required this.requestId,
    required this.projectTitle,
    required this.workType,
    required this.locationLabel,
    required this.ownerEmail,
    required this.ownerName,
    required this.proId,
    required this.proName,
    required this.proCategoryTitle,
    required this.proYearsExperience,
    required this.proCompletedProjects,
    this.proRating,
    this.proContractTemplateName,
    required this.scopeVersionAtSubmit,
    required this.currency,
    required this.coverageType,
    required this.pricingMode,
    this.lumpSumAmount = 0,
    this.lineItems = const <OfferLineItem>[],
    required this.includedScope,
    this.excludedScope = '',
    required this.durationDays,
    required this.milestones,
    this.status = PriceOfferStatus.sent,
    this.discountAmount = 0,
    this.validityDays = 15,
    this.showUnitBreakdownToOwner = true,
    this.declineReason,
    this.viewedByOwnerAt,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String requestId;
  final String projectTitle;
  final String workType;
  final String locationLabel;
  final String ownerEmail;
  final String ownerName;
  final String proId;
  final String proName;
  final String proCategoryTitle;
  final int proYearsExperience;
  final int proCompletedProjects;
  final double? proRating;
  final String? proContractTemplateName;
  final int scopeVersionAtSubmit;
  final OfferCurrency currency;
  final OfferCoverageType coverageType;
  final OfferPricingMode pricingMode;
  final double lumpSumAmount;
  final List<OfferLineItem> lineItems;
  final String includedScope;
  final String excludedScope;
  final int durationDays;
  final List<OfferMilestone> milestones;
  final PriceOfferStatus status;
  final double discountAmount;
  final int validityDays;
  final bool showUnitBreakdownToOwner;
  final String? declineReason;
  final DateTime? viewedByOwnerAt;
  final DateTime createdAt;
  final DateTime updatedAt;

  String get code => 'ES-${id.replaceAll('off_', '')}';

  double get subtotalAmount {
    if (pricingMode == OfferPricingMode.lumpSum) {
      return lumpSumAmount;
    }
    return lineItems.fold<double>(0, (sum, item) => sum + item.lineTotal);
  }

  double get totalAmount =>
      (subtotalAmount - discountAmount).clamp(0, double.infinity).toDouble();

  String get formattedTotal =>
      '${formatBunyanAmount(totalAmount)} ${currency.symbol}';

  bool isOutdatedForScope(int currentScopeVersion) =>
      status == PriceOfferStatus.needsReconfirmation ||
      scopeVersionAtSubmit < currentScopeVersion;

  PriceOffer copyWith({
    int? scopeVersionAtSubmit,
    OfferCurrency? currency,
    OfferCoverageType? coverageType,
    OfferPricingMode? pricingMode,
    double? lumpSumAmount,
    List<OfferLineItem>? lineItems,
    String? includedScope,
    String? excludedScope,
    int? durationDays,
    List<OfferMilestone>? milestones,
    PriceOfferStatus? status,
    double? discountAmount,
    int? validityDays,
    bool? showUnitBreakdownToOwner,
    String? declineReason,
    DateTime? viewedByOwnerAt,
    DateTime? updatedAt,
  }) {
    return PriceOffer(
      id: id,
      requestId: requestId,
      projectTitle: projectTitle,
      workType: workType,
      locationLabel: locationLabel,
      ownerEmail: ownerEmail,
      ownerName: ownerName,
      proId: proId,
      proName: proName,
      proCategoryTitle: proCategoryTitle,
      proYearsExperience: proYearsExperience,
      proCompletedProjects: proCompletedProjects,
      proRating: proRating,
      proContractTemplateName: proContractTemplateName,
      scopeVersionAtSubmit: scopeVersionAtSubmit ?? this.scopeVersionAtSubmit,
      currency: currency ?? this.currency,
      coverageType: coverageType ?? this.coverageType,
      pricingMode: pricingMode ?? this.pricingMode,
      lumpSumAmount: lumpSumAmount ?? this.lumpSumAmount,
      lineItems: lineItems ?? this.lineItems,
      includedScope: includedScope ?? this.includedScope,
      excludedScope: excludedScope ?? this.excludedScope,
      durationDays: durationDays ?? this.durationDays,
      milestones: milestones ?? this.milestones,
      status: status ?? this.status,
      discountAmount: discountAmount ?? this.discountAmount,
      validityDays: validityDays ?? this.validityDays,
      showUnitBreakdownToOwner:
          showUnitBreakdownToOwner ?? this.showUnitBreakdownToOwner,
      declineReason: declineReason ?? this.declineReason,
      viewedByOwnerAt: viewedByOwnerAt ?? this.viewedByOwnerAt,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'requestId': requestId,
        'projectTitle': projectTitle,
        'workType': workType,
        'locationLabel': locationLabel,
        'ownerEmail': ownerEmail,
        'ownerName': ownerName,
        'proId': proId,
        'proName': proName,
        'proCategoryTitle': proCategoryTitle,
        'proYearsExperience': proYearsExperience,
        'proCompletedProjects': proCompletedProjects,
        'proRating': proRating,
        'proContractTemplateName': proContractTemplateName,
        'scopeVersionAtSubmit': scopeVersionAtSubmit,
        'currency': currency.name,
        'coverageType': coverageType.name,
        'pricingMode': pricingMode.name,
        'lumpSumAmount': lumpSumAmount,
        'lineItems': lineItems.map((e) => e.toJson()).toList(),
        'includedScope': includedScope,
        'excludedScope': excludedScope,
        'durationDays': durationDays,
        'milestones': milestones.map((e) => e.toJson()).toList(),
        'status': status.name,
        'discountAmount': discountAmount,
        'validityDays': validityDays,
        'showUnitBreakdownToOwner': showUnitBreakdownToOwner,
        'declineReason': declineReason,
        'viewedByOwnerAt': viewedByOwnerAt?.toIso8601String(),
        'createdAt': createdAt.toIso8601String(),
        'updatedAt': updatedAt.toIso8601String(),
      };

  factory PriceOffer.fromJson(Map<String, dynamic> json) {
    final currencyName = json['currency'] as String? ?? 'yer';
    final coverageName = json['coverageType'] as String? ?? 'laborOnly';
    final pricingName = json['pricingMode'] as String? ?? 'lumpSum';
    final statusName = json['status'] as String? ?? 'sent';
    final rawItems = json['lineItems'] as List<dynamic>? ?? const [];
    final rawMilestones = json['milestones'] as List<dynamic>? ?? const [];

    return PriceOffer(
      id: json['id'] as String? ?? '',
      requestId: json['requestId'] as String? ?? '',
      projectTitle: json['projectTitle'] as String? ?? '',
      workType: json['workType'] as String? ?? '',
      locationLabel: json['locationLabel'] as String? ?? '',
      ownerEmail: json['ownerEmail'] as String? ?? '',
      ownerName: json['ownerName'] as String? ?? '',
      proId: json['proId'] as String? ?? '',
      proName: json['proName'] as String? ?? '',
      proCategoryTitle: json['proCategoryTitle'] as String? ?? '',
      proYearsExperience: (json['proYearsExperience'] as num?)?.toInt() ?? 1,
      proCompletedProjects:
          (json['proCompletedProjects'] as num?)?.toInt() ?? 0,
      proRating: (json['proRating'] as num?)?.toDouble(),
      proContractTemplateName: json['proContractTemplateName'] as String?,
      scopeVersionAtSubmit:
          (json['scopeVersionAtSubmit'] as num?)?.toInt() ?? 1,
      currency: OfferCurrency.values.firstWhere(
        (c) => c.name == currencyName,
        orElse: () => OfferCurrency.yer,
      ),
      coverageType: OfferCoverageType.values.firstWhere(
        (c) => c.name == coverageName,
        orElse: () => OfferCoverageType.laborOnly,
      ),
      pricingMode: OfferPricingMode.values.firstWhere(
        (m) => m.name == pricingName,
        orElse: () => OfferPricingMode.lumpSum,
      ),
      lumpSumAmount: (json['lumpSumAmount'] as num?)?.toDouble() ?? 0,
      lineItems: rawItems
          .whereType<Map<String, dynamic>>()
          .map(OfferLineItem.fromJson)
          .toList(),
      includedScope: json['includedScope'] as String? ?? '',
      excludedScope: json['excludedScope'] as String? ?? '',
      durationDays: (json['durationDays'] as num?)?.toInt() ?? 14,
      milestones: rawMilestones
          .whereType<Map<String, dynamic>>()
          .map(OfferMilestone.fromJson)
          .toList(),
      status: PriceOfferStatus.values.firstWhere(
        (s) => s.name == statusName,
        orElse: () => PriceOfferStatus.sent,
      ),
      discountAmount: (json['discountAmount'] as num?)?.toDouble() ?? 0,
      validityDays: (json['validityDays'] as num?)?.toInt() ?? 15,
      showUnitBreakdownToOwner:
          json['showUnitBreakdownToOwner'] as bool? ?? true,
      declineReason: json['declineReason'] as String?,
      viewedByOwnerAt: json['viewedByOwnerAt'] != null
          ? DateTime.tryParse(json['viewedByOwnerAt'] as String)
          : null,
      createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ??
          DateTime.now(),
      updatedAt: DateTime.tryParse(json['updatedAt'] as String? ?? '') ??
          DateTime.now(),
    );
  }
}

/// قالب تسعير جاهز أو محفوظ من المهني (مستوحى من Houzz Pro M01 Create from Template).
class EstimateTemplate {
  const EstimateTemplate({
    required this.id,
    required this.title,
    required this.categoryId,
    required this.coverageType,
    required this.pricingMode,
    required this.defaultDurationDays,
    required this.lineItems,
    required this.milestones,
    required this.includedScope,
    this.excludedScope = '',
    this.isCustom = false,
  });

  final String id;
  final String title;
  final String categoryId;
  final OfferCoverageType coverageType;
  final OfferPricingMode pricingMode;
  final int defaultDurationDays;
  final List<OfferLineItem> lineItems;
  final List<OfferMilestone> milestones;
  final String includedScope;
  final String excludedScope;
  final bool isCustom;
}

