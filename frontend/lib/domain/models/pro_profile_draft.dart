import 'yemen_location.dart';

/// بيانات ومسودة الملف المهني (الشاشة 05) التي تغذي الدليل والفرص والتوثيق.
class ProProfileDraft {
  const ProProfileDraft({
    this.businessName = '',
    this.categoryId,
    this.categoryTitle,
    this.selectedServices = const <String>{},
    this.businessPhone = '',
    this.coverages = const <String, GovernorateCoverage>{},
    this.identityDocumentName,
    this.contractTemplateName,
  });

  final String businessName;
  final String? categoryId;
  final String? categoryTitle;
  final Set<String> selectedServices;
  final String businessPhone;
  final Map<String, GovernorateCoverage> coverages;
  final String? identityDocumentName;
  final String? contractTemplateName;

  bool get hasAnyServiceArea =>
      coverages.values.any((coverage) => coverage.isNotEmpty);

  /// اكتمال البيانات الأساسية اللازمة لحفظ الملف الأولي
  bool get isBasicInfoComplete =>
      businessName.trim().length >= 2 &&
      categoryId != null &&
      selectedServices.isNotEmpty &&
      businessPhone.replaceAll(' ', '').length >= 7 &&
      hasAnyServiceArea;

  /// اكتمال البيانات مع وثائق التوثيق وصيغة العقد لإرسال الطلب للإدارة
  bool get isReadyForVerificationReview =>
      isBasicInfoComplete &&
      identityDocumentName != null &&
      contractTemplateName != null;

  static const int totalSteps = 7;

  int get completedSteps {
    var count = 0;
    if (businessName.trim().length >= 2) count++;
    if (categoryId != null) count++;
    if (selectedServices.isNotEmpty) count++;
    if (businessPhone.replaceAll(' ', '').length >= 7) count++;
    if (hasAnyServiceArea) count++;
    if (identityDocumentName != null) count++;
    if (contractTemplateName != null) count++;
    return count;
  }

  double get completionRatio => completedSteps / totalSteps;

  ProProfileDraft copyWith({
    String? businessName,
    String? categoryId,
    String? categoryTitle,
    Set<String>? selectedServices,
    String? businessPhone,
    Map<String, GovernorateCoverage>? coverages,
    String? identityDocumentName,
    bool clearIdentityDoc = false,
    String? contractTemplateName,
    bool clearContractDoc = false,
  }) {
    return ProProfileDraft(
      businessName: businessName ?? this.businessName,
      categoryId: categoryId ?? this.categoryId,
      categoryTitle: categoryTitle ?? this.categoryTitle,
      selectedServices: selectedServices ?? this.selectedServices,
      businessPhone: businessPhone ?? this.businessPhone,
      coverages: coverages ?? this.coverages,
      identityDocumentName: clearIdentityDoc
          ? null
          : (identityDocumentName ?? this.identityDocumentName),
      contractTemplateName: clearContractDoc
          ? null
          : (contractTemplateName ?? this.contractTemplateName),
    );
  }
}
