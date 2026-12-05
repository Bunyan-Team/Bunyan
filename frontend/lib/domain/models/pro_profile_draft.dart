import 'directory_pro_profile.dart';
import 'yemen_location.dart';

/// بيانات ومسودة الملف المهني (الشاشة 05) التي تغذي الدليل والفرص واعتماد الإدارة.
class ProProfileDraft {
  const ProProfileDraft({
    this.businessName = '',
    this.categoryId,
    this.categoryTitle,
    this.selectedServices = const <String>{},
    this.businessPhone = '',
    this.coverages = const <String, GovernorateCoverage>{},
    this.headquarters = 'أمانة العاصمة',
    this.yearsExperience = 5,
    this.bio = '',
    this.albums = const <ProPortfolioAlbum>[],
    this.identityDocumentName,
    this.contractTemplateName,
  });

  final String businessName;
  final String? categoryId;
  final String? categoryTitle;
  final Set<String> selectedServices;
  final String businessPhone;
  final Map<String, GovernorateCoverage> coverages;
  final String headquarters;
  final int yearsExperience;
  final String bio;
  final List<ProPortfolioAlbum> albums;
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
    String? headquarters,
    int? yearsExperience,
    String? bio,
    List<ProPortfolioAlbum>? albums,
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
      headquarters: headquarters ?? this.headquarters,
      yearsExperience: yearsExperience ?? this.yearsExperience,
      bio: bio ?? this.bio,
      albums: albums ?? this.albums,
      identityDocumentName: clearIdentityDoc
          ? null
          : (identityDocumentName ?? this.identityDocumentName),
      contractTemplateName: clearContractDoc
          ? null
          : (contractTemplateName ?? this.contractTemplateName),
    );
  }
}
