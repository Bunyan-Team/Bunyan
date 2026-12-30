import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../data/repositories/home_repository.dart';
import '../../../../data/repositories/yemen_locations_repository.dart';
import '../../../../data/repositories/yemeni_trades_taxonomy.dart';
import '../../../../domain/models/directory_pro_profile.dart';
import '../../../../domain/models/pro_profile_draft.dart';
import '../../../../domain/models/service_category.dart';
import '../../../../domain/models/yemen_location.dart';
import '../../../core/motion/bunyan_motion.dart';
import '../../../core/theme/bunyan_colors.dart';
import '../../../core/theme/bunyan_typography.dart';
import '../../auth/view_models/auth_session_controller.dart';

/// الشاشة (05): إعداد الملف المهني واعتماد الإدارة — مطابقة للإصدار 03 ولقطات Houzz (03، 04، 05)
/// وتفاصيل Houzz Pro الرسمية (Services Provided + Areas Served + Portfolio Albums):
/// - اسم النشاط أو الاسم المهني.
/// - الفئة المهنية عبر شاشة بحث مستقلة (لقطة 04) + الخدمات التفصيلية التابعة لها.
/// - رقم جوال العمل معزول الاتجاه (+967).
/// - نطاق الخدمة الجغرافي («أين تقدّم خدماتك؟»: المحافظة ← المديريات أو كامل المحافظة).
/// - المقر الرئيسي، سنوات الخبرة، النبذة المهنية، وألبومات المشاريع المنفّذة.
/// - إرفاق وثيقة الهوية/الترخيص وصيغة العقد الخاصة بالمهني، مع خيارَي «حفظ التقدم» أو «إرسال لاعتماد الإدارة».
class ProProfileSetupScreen extends StatefulWidget {
  const ProProfileSetupScreen({
    required this.session,
    this.onSavedOrSubmitted,
    super.key,
  });

  final AuthSessionController session;
  final VoidCallback? onSavedOrSubmitted;

  @override
  State<ProProfileSetupScreen> createState() => _ProProfileSetupScreenState();
}

class _ProProfileSetupScreenState extends State<ProProfileSetupScreen> {
  final HomeRepository _homeRepo = const HomeRepository();
  final YemenLocationsRepository _locationsRepo =
      const YemenLocationsRepository();

  late final TextEditingController _businessNameController;
  late final TextEditingController _phoneController;
  late final TextEditingController _headquartersController;
  late final TextEditingController _bioController;

  String? _categoryId;
  String? _categoryTitle;
  Set<String> _selectedServices = <String>{};
  Map<String, GovernorateCoverage> _coverages = <String, GovernorateCoverage>{};
  int _yearsExperience = 5;
  List<ProPortfolioAlbum> _albums = <ProPortfolioAlbum>[];
  String? _identityDocName;
  String? _contractTemplateName;

  String? _validationBanner;

  @override
  void initState() {
    super.initState();
    final draft = widget.session.proDraft;
    final defaultName = draft.businessName.isNotEmpty
        ? draft.businessName
        : (widget.session.userFullName ?? '');
    _businessNameController = TextEditingController(text: defaultName);
    _phoneController = TextEditingController(text: draft.businessPhone);
    _headquartersController = TextEditingController(
      text: draft.headquarters.isNotEmpty
          ? draft.headquarters
          : 'أمانة العاصمة',
    );
    _bioController = TextEditingController(text: draft.bio);
    _categoryId = draft.categoryId;
    _categoryTitle = draft.categoryTitle;
    _selectedServices = Set<String>.from(draft.selectedServices);
    _coverages = Map<String, GovernorateCoverage>.from(draft.coverages);
    _yearsExperience = draft.yearsExperience.clamp(1, 45);
    _albums = List<ProPortfolioAlbum>.from(draft.albums);
    _identityDocName = draft.identityDocumentName;
    _contractTemplateName = draft.contractTemplateName;
  }

  @override
  void dispose() {
    _businessNameController.dispose();
    _phoneController.dispose();
    _headquartersController.dispose();
    _bioController.dispose();
    super.dispose();
  }

  ProProfileDraft _buildCurrentDraft() {
    final hq = _headquartersController.text.trim();
    return ProProfileDraft(
      businessName: _businessNameController.text.trim(),
      categoryId: _categoryId,
      categoryTitle: _categoryTitle,
      selectedServices: Set<String>.from(_selectedServices),
      businessPhone: _phoneController.text.trim(),
      coverages: Map<String, GovernorateCoverage>.from(_coverages),
      headquarters: hq.isNotEmpty ? hq : 'أمانة العاصمة',
      yearsExperience: _yearsExperience,
      bio: _bioController.text.trim(),
      albums: List<ProPortfolioAlbum>.unmodifiable(_albums),
      identityDocumentName: _identityDocName,
      contractTemplateName: _contractTemplateName,
    );
  }

  Future<String?> _pickDocumentNameDialog({
    required String title,
    required String defaultName,
  }) async {
    final chosen = await showDialog<String>(
      context: context,
      builder: (dialogContext) => _DocumentNameInputDialog(
        title: title,
        defaultName: defaultName,
      ),
    );
    if (chosen == null || chosen.isEmpty) return null;
    return chosen;
  }

  Future<void> _openCategoryPicker() async {
    FocusScope.of(context).unfocus();
    final categories = _homeRepo.getCategories();
    final chosen = await Navigator.of(context).push<ServiceCategory>(
      BunyanPageRoute<ServiceCategory>(
        style: BunyanTransitionStyle.slideUpModal,
        fullscreenDialog: true,
        builder: (context) => _ProCategoryPickerScreen(
          categories: categories,
          selectedCategoryId: _categoryId,
          homeRepository: _homeRepo,
        ),
      ),
    );

    if (chosen != null) {
      final allowedServices =
          _homeRepo.getWorkTypes(categoryId: chosen.id).toSet();
      setState(() {
        _categoryId = chosen.id;
        _categoryTitle = chosen.title;
        // الاحتفاظ بالخدمات المتوافقة فقط عند تغيير الفئة
        _selectedServices = _selectedServices.intersection(allowedServices);
        _validationBanner = null;
      });
    }
  }

  Future<void> _openServiceAreasPicker() async {
    FocusScope.of(context).unfocus();
    final updated =
        await showModalBottomSheet<Map<String, GovernorateCoverage>>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (context) => _ServiceAreasPickerSheet(
        governorates: _locationsRepo.getGovernorates(),
        initialCoverages: _coverages,
      ),
    );

    if (updated != null) {
      setState(() {
        _coverages = updated;
        _validationBanner = null;
      });
    }
  }

  Future<void> _openAddAlbumSheet(List<String> availableServices) async {
    FocusScope.of(context).unfocus();
    final workTypeChoices = _selectedServices.isNotEmpty
        ? _selectedServices.toList()
        : (availableServices.isNotEmpty
            ? availableServices
            : const <String>['أعمال هندسية وتنفيذية عامة']);

    final created = await showModalBottomSheet<ProPortfolioAlbum>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (context) => _AddPortfolioAlbumSheet(
        workTypeChoices: workTypeChoices,
        defaultLocation: _headquartersController.text.trim().isNotEmpty
            ? _headquartersController.text.trim()
            : 'أمانة العاصمة',
      ),
    );

    if (created != null && mounted) {
      setState(() {
        _albums = [created, ..._albums];
      });
    }
  }

  void _toggleService(String service) {
    setState(() {
      if (_selectedServices.contains(service)) {
        _selectedServices.remove(service);
      } else {
        _selectedServices.add(service);
      }
      _validationBanner = null;
    });
  }

  void _handleSaveDraftAndClose() {
    FocusScope.of(context).unfocus();
    widget.session.saveProDraft(_buildCurrentDraft());
    if (widget.onSavedOrSubmitted != null) {
      widget.onSavedOrSubmitted!();
    } else {
      Navigator.of(context).maybePop();
    }
  }

  void _handleSubmitForVerification() {
    FocusScope.of(context).unfocus();
    final draft = _buildCurrentDraft();

    if (draft.businessName.length < 2) {
      setState(() {
        _validationBanner = 'يرجى إدخال اسم النشاط أو اسمك المهني.';
      });
      return;
    }
    if (draft.categoryId == null) {
      setState(() {
        _validationBanner = 'يرجى اختيار الفئة المهنية لنشاطك.';
      });
      return;
    }
    if (draft.selectedServices.isEmpty) {
      setState(() {
        _validationBanner =
            'حدد خدمة واحدة على الأقل من الخدمات التي تقدّمها ليظهر ملفك في نتائج الدليل.';
      });
      return;
    }
    if (draft.businessPhone.replaceAll(' ', '').length < 7) {
      setState(() {
        _validationBanner = 'يرجى إدخال رقم جوال العمل الصحيح للتواصل.';
      });
      return;
    }
    if (!draft.hasAnyServiceArea) {
      setState(() {
        _validationBanner =
            'حدد المحافظة أو المديريات التي تقدّم خدماتك فيها («أين تقدّم خدماتك؟»).';
      });
      return;
    }
    if (draft.identityDocumentName == null ||
        draft.contractTemplateName == null) {
      setState(() {
        _validationBanner =
            'لإرسال طلب الاعتماد، أرفق وثيقة الهوية/الترخيص وصيغة العقد الخاصة بك (أو اختر «حفظ التقدم» لاستكمالها لاحقاً).';
      });
      return;
    }

    widget.session.submitProForReview(draft);
    if (widget.onSavedOrSubmitted != null) {
      widget.onSavedOrSubmitted!();
    } else {
      Navigator.of(context).maybePop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final availableServices = _categoryId != null
        ? _homeRepo.getWorkTypes(categoryId: _categoryId)
        : const <String>[];
    final coverageSummary = _locationsRepo.formatCoverageSummary(_coverages);
    final liveDraft = _buildCurrentDraft();

    return Scaffold(
      backgroundColor: BunyanColors.cardBg,
      resizeToAvoidBottomInset: true,
      appBar: AppBar(
        backgroundColor: BunyanColors.cardBg,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          tooltip: 'حفظ والرجوع',
          onPressed: _handleSaveDraftAndClose,
          icon: const Icon(
            Icons.close_rounded,
            size: 23,
            color: BunyanColors.inkPrimary,
          ),
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 500),
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // الترويسة المستوحاة من لقطتي Houzz (03 و 05)
                      const Text(
                        'إعداد ملفك المهني',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w700,
                          height: 1.25,
                          color: BunyanColors.inkPrimary,
                        ),
                      ),
                      const SizedBox(height: 5),
                      const Text(
                        'أكمل بيانات نشاطك وتغطيتك الجغرافية ليصل إليك أصحاب المشاريع المناسبة في الدليل والفرص.',
                        style: TextStyle(
                          fontSize: 13.5,
                          height: 1.48,
                          color: BunyanColors.inkMuted,
                        ),
                      ),
                      const SizedBox(height: 14),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: BunyanColors.scaffoldBg,
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(color: BunyanColors.border),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text(
                                  'اكتمال بيانات الملف والاعتماد',
                                  style: TextStyle(
                                    fontSize: 12.2,
                                    fontWeight: FontWeight.w600,
                                    color: BunyanColors.inkMuted,
                                  ),
                                ),
                                Text(
                                  '${liveDraft.completedSteps} من ${ProProfileDraft.totalSteps}',
                                  style: const TextStyle(
                                    fontSize: 12.2,
                                    fontWeight: FontWeight.w700,
                                    color: BunyanColors.primary800,
                                    fontFeatures: BunyanTypography.tabularNums,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 7),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(99),
                              child: TweenAnimationBuilder<double>(
                                tween: Tween<double>(
                                  end: liveDraft.completionRatio,
                                ),
                                duration: BunyanMotion.medium,
                                curve: BunyanMotion.curve,
                                builder: (context, animatedRatio, _) =>
                                    LinearProgressIndicator(
                                  value: animatedRatio,
                                  minHeight: 5,
                                  backgroundColor: const Color(0xFFE3DFD7),
                                  valueColor:
                                      const AlwaysStoppedAnimation<Color>(
                                    BunyanColors.primary800,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 18),

                      if (_validationBanner != null) ...[
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: BunyanColors.dangerBg,
                            borderRadius: BorderRadius.circular(6),
                            border:
                                Border.all(color: BunyanColors.dangerBorder),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Icon(
                                Icons.error_outline_rounded,
                                size: 18,
                                color: BunyanColors.dangerInk,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  _validationBanner!,
                                  style: const TextStyle(
                                    fontSize: 12.6,
                                    height: 1.45,
                                    color: BunyanColors.dangerInk,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                      ],

                      // 1. اسم النشاط أو الاسم المهني
                      const _RequiredLabel(text: 'اسم النشاط أو الاسم المهني'),
                      const SizedBox(height: 6),
                      TextField(
                        key: const ValueKey<String>('pro_business_name_input'),
                        controller: _businessNameController,
                        textInputAction: TextInputAction.next,
                        onChanged: (_) {
                          if (_validationBanner != null) {
                            setState(() => _validationBanner = null);
                          }
                        },
                        style: const TextStyle(
                          fontSize: 14.5,
                          color: BunyanColors.inkPrimary,
                        ),
                        decoration: _fieldDecoration(
                          hint: 'مثال: مكتب آزال للاستشارات الهندسية',
                        ),
                      ),

                      const SizedBox(height: 16),

                      // 2. الفئة المهنية (تفتح شاشة اختيار التخصص القابلة للبحث مثل لقطة Houzz 04)
                      const _RequiredLabel(text: 'الفئة المهنية'),
                      const SizedBox(height: 6),
                      _SelectorBox(
                        boxKey: const ValueKey<String>('pro_category_selector'),
                        valueText: _categoryTitle,
                        placeholder: 'اختر الفئة المهنية لنشاطك',
                        onTap: _openCategoryPicker,
                      ),

                      // 3. الخدمات التفصيلية المقدمة (Services Provided Checkboxes في Houzz Pro)
                      AnimatedSize(
                        duration: BunyanMotion.medium,
                        curve: BunyanMotion.curve,
                        alignment: Alignment.topCenter,
                        child: availableServices.isEmpty
                            ? const SizedBox.shrink()
                            : Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  const SizedBox(height: 16),
                                  Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const _RequiredLabel(text: 'الخدمات التي تقدّمها'),
                            InkWell(
                              borderRadius: BorderRadius.circular(4),
                              onTap: () {
                                setState(() {
                                  if (_selectedServices.length ==
                                      availableServices.length) {
                                    _selectedServices.clear();
                                  } else {
                                    _selectedServices =
                                        availableServices.toSet();
                                  }
                                });
                              },
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 4,
                                  vertical: 2,
                                ),
                                child: Text(
                                  _selectedServices.length ==
                                          availableServices.length
                                      ? 'إلغاء الكل'
                                      : 'تحديد الكل',
                                  style: const TextStyle(
                                    fontSize: 12.2,
                                    fontWeight: FontWeight.w600,
                                    color: BunyanColors.primary800,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Container(
                          decoration: BoxDecoration(
                            color: BunyanColors.cardBg,
                            borderRadius: BorderRadius.circular(4),
                            border: Border.all(color: const Color(0xFFD2CEC7)),
                          ),
                          child: Column(
                            children: List.generate(
                              availableServices.length,
                              (index) {
                                final srv = availableServices[index];
                                final checked = _selectedServices.contains(srv);
                                return Column(
                                  children: [
                                    if (index > 0)
                                      const Divider(height: 1, indent: 12),
                                    InkWell(
                                      onTap: () => _toggleService(srv),
                                      child: Padding(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 10,
                                          vertical: 9,
                                        ),
                                        child: Row(
                                          children: [
                                            Icon(
                                              checked
                                                  ? Icons.check_box_rounded
                                                  : Icons
                                                      .check_box_outline_blank_rounded,
                                              size: 20,
                                              color: checked
                                                  ? BunyanColors.primary800
                                                  : const Color(0xFF9BA3AC),
                                            ),
                                            const SizedBox(width: 9),
                                            Expanded(
                                              child: Text(
                                                srv,
                                                style: TextStyle(
                                                  fontSize: 13.5,
                                                  fontWeight: checked
                                                      ? FontWeight.w600
                                                      : FontWeight.w400,
                                                  color:
                                                      BunyanColors.inkPrimary,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ],
                                );
                              },
                            ),
                          ),
                        ),
                                ],
                              ),
                      ),

                      const SizedBox(height: 16),

                      // 4. رقم جوال العمل مع عزل الاتجاه LTR مثل لقطتي Houzz (03 و 05)
                      const _RequiredLabel(text: 'رقم جوال العمل'),
                      const SizedBox(height: 6),
                      Directionality(
                        textDirection: TextDirection.ltr,
                        child: IntrinsicHeight(
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              ConstrainedBox(
                                constraints:
                                    const BoxConstraints(minHeight: 48),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 11,
                                  ),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFF6F5F2),
                                    borderRadius: BorderRadius.circular(4),
                                    border: Border.all(
                                      color: const Color(0xFFD2CEC7),
                                    ),
                                  ),
                                  alignment: Alignment.center,
                                  child: const Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      _YemenFlagBadge(),
                                      SizedBox(width: 7),
                                      Text(
                                        '+967',
                                        style: TextStyle(
                                          fontSize: 13.8,
                                          fontWeight: FontWeight.w600,
                                          color: BunyanColors.inkPrimary,
                                          fontFeatures:
                                              BunyanTypography.tabularNums,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: ConstrainedBox(
                                  constraints:
                                      const BoxConstraints(minHeight: 48),
                                  child: TextField(
                                    key: const ValueKey<String>(
                                      'pro_phone_input',
                                    ),
                                    controller: _phoneController,
                                    keyboardType: TextInputType.phone,
                                    textAlignVertical:
                                        TextAlignVertical.center,
                                    inputFormatters: [
                                      FilteringTextInputFormatter.allow(
                                        RegExp(r'[0-9 ]'),
                                      ),
                                    ],
                                    onChanged: (_) {
                                      if (_validationBanner != null) {
                                        setState(
                                          () => _validationBanner = null,
                                        );
                                      }
                                    },
                                    style: const TextStyle(
                                      fontSize: 14.5,
                                      color: BunyanColors.inkPrimary,
                                      fontFeatures:
                                          BunyanTypography.tabularNums,
                                    ),
                                    decoration: _fieldDecoration(
                                      hint: '77X XXX XXX',
                                    ).copyWith(
                                      contentPadding:
                                          const EdgeInsets.symmetric(
                                        horizontal: 12,
                                        vertical: 12,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),

                      const SizedBox(height: 16),

                      // 5. نطاق الخدمة الجغرافي («أين تقدّم خدماتك؟»: المحافظة ← المديريات)
                      const _RequiredLabel(text: 'أين تقدّم خدماتك؟'),
                      const SizedBox(height: 6),
                      _SelectorBox(
                        boxKey: const ValueKey<String>('pro_areas_selector'),
                        valueText:
                            coverageSummary.isNotEmpty ? coverageSummary : null,
                        placeholder: 'حدد المحافظة والمديريات التي تغطيها',
                        leadingIcon: Icons.location_on_outlined,
                        onTap: _openServiceAreasPicker,
                      ),

                      const SizedBox(height: 24),
                      const Divider(),
                      const SizedBox(height: 18),

                      // 6. الملف التعريفي ومعرض الأعمال (المقر، الخبرة، النبذة، الألبومات)
                      const Text(
                        'الملف التعريفي ومعرض الأعمال',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: BunyanColors.inkPrimary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'يثري ملفك في الدليل العام ويرفع فرص ترشيحك لأصحاب المشاريع المناسبة (اختياري أثناء التأسيس).',
                        style: TextStyle(
                          fontSize: 12.6,
                          height: 1.45,
                          color: BunyanColors.inkMuted,
                        ),
                      ),
                      const SizedBox(height: 14),

                      const Text(
                        'المقر الرئيسي',
                        style: TextStyle(
                          fontSize: 13.2,
                          fontWeight: FontWeight.w600,
                          color: BunyanColors.inkPrimary,
                        ),
                      ),
                      const SizedBox(height: 6),
                      TextField(
                        key: const ValueKey<String>('pro_headquarters_input'),
                        controller: _headquartersController,
                        textInputAction: TextInputAction.next,
                        style: const TextStyle(
                          fontSize: 14.2,
                          color: BunyanColors.inkPrimary,
                        ),
                        decoration: _fieldDecoration(
                          hint: 'مثال: أمانة العاصمة — حدة',
                        ),
                      ),
                      const SizedBox(height: 14),

                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: BunyanColors.scaffoldBg,
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(color: BunyanColors.border),
                        ),
                        child: Row(
                          children: [
                            const Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'سنوات الخبرة في المهنة',
                                    style: TextStyle(
                                      fontSize: 13.2,
                                      fontWeight: FontWeight.w600,
                                      color: BunyanColors.inkPrimary,
                                    ),
                                  ),
                                  SizedBox(height: 2),
                                  Text(
                                    'تظهر في بطاقة المزايا بملفك العام',
                                    style: TextStyle(
                                      fontSize: 11.6,
                                      color: BunyanColors.inkMuted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              key: const ValueKey<String>(
                                'pro_experience_dec_btn',
                              ),
                              tooltip: 'تقليل سنوات الخبرة',
                              onPressed: _yearsExperience > 1
                                  ? () => setState(() => _yearsExperience--)
                                  : null,
                              icon: const Icon(Icons.remove_circle_outline),
                              color: BunyanColors.primary800,
                            ),
                            Padding(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 4),
                              child: Text(
                                '$_yearsExperience سنة',
                                style: const TextStyle(
                                  fontSize: 13.8,
                                  fontWeight: FontWeight.w700,
                                  color: BunyanColors.inkPrimary,
                                  fontFeatures: BunyanTypography.tabularNums,
                                ),
                              ),
                            ),
                            IconButton(
                              key: const ValueKey<String>(
                                'pro_experience_inc_btn',
                              ),
                              tooltip: 'زيادة سنوات الخبرة',
                              onPressed: _yearsExperience < 45
                                  ? () => setState(() => _yearsExperience++)
                                  : null,
                              icon: const Icon(Icons.add_circle_outline),
                              color: BunyanColors.primary800,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),

                      const Text(
                        'نبذة عن خبرتك وأعمالك',
                        style: TextStyle(
                          fontSize: 13.2,
                          fontWeight: FontWeight.w600,
                          color: BunyanColors.inkPrimary,
                        ),
                      ),
                      const SizedBox(height: 6),
                      TextField(
                        key: const ValueKey<String>('pro_bio_input'),
                        controller: _bioController,
                        maxLines: 3,
                        style: const TextStyle(
                          fontSize: 13.8,
                          height: 1.45,
                          color: BunyanColors.inkPrimary,
                        ),
                        decoration: _fieldDecoration(
                          hint:
                              'اكتب نبذة موجزة عن تخصصك الميداني وجودة التنفيذ والمشاريع التي تنجزها...',
                        ),
                      ),
                      const SizedBox(height: 16),

                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'ألبومات المشاريع المنفّذة (${_albums.length})',
                            style: const TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                              color: BunyanColors.inkPrimary,
                              fontFeatures: BunyanTypography.tabularNums,
                            ),
                          ),
                          TextButton.icon(
                            key: const ValueKey<String>(
                              'add_portfolio_album_btn',
                            ),
                            onPressed: () =>
                                _openAddAlbumSheet(availableServices),
                            icon: const Icon(
                              Icons.add_photo_alternate_outlined,
                              size: 18,
                            ),
                            label: const Text('إضافة ألبوم عمل منفّذ'),
                          ),
                        ],
                      ),
                      if (_albums.isEmpty)
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: BunyanColors.scaffoldBg,
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(color: BunyanColors.border),
                          ),
                          child: const Row(
                            children: [
                              Icon(
                                Icons.collections_outlined,
                                size: 22,
                                color: BunyanColors.inkMuted,
                              ),
                              SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  'أضف صوراً لمشاريعك السابقة لعرضها في ملفك العام بالدليل ورفع ترتيبك في الترشيحات.',
                                  style: TextStyle(
                                    fontSize: 12.2,
                                    height: 1.45,
                                    color: BunyanColors.inkMuted,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        )
                      else
                        Column(
                          children: [
                            for (var i = 0; i < _albums.length; i++) ...[
                              _PortfolioAlbumSetupTile(
                                album: _albums[i],
                                onDelete: () {
                                  setState(() {
                                    _albums.removeAt(i);
                                  });
                                },
                              ),
                              if (i < _albums.length - 1)
                                const SizedBox(height: 8),
                            ],
                          ],
                        ),

                      const SizedBox(height: 24),
                      const Divider(),
                      const SizedBox(height: 18),

                      // 7. وثائق الاعتماد وصيغة العقد الخاصة بالمهني
                      const Text(
                        'وثائق الاعتماد وصيغة العقد',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: BunyanColors.inkPrimary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'تراجع الإدارة هذه الوثائق لاعتماد نشاطك في بُنيان ومراجعة صيغة عقدك في المشاريع.',
                        style: TextStyle(
                          fontSize: 12.6,
                          height: 1.45,
                          color: BunyanColors.inkMuted,
                        ),
                      ),
                      const SizedBox(height: 12),

                      _DocumentUploadTile(
                        tileKey: const ValueKey<String>('upload_identity_doc'),
                        title: 'وثيقة الهوية أو الترخيص المهني',
                        subtitle: 'بطاقة شخصية سارية، سجل تجاري، أو مزاولة مهنة',
                        attachedFileName: _identityDocName,
                        onAttachTap: () async {
                          final chosen = await _pickDocumentNameDialog(
                            title: 'إرفاق وثيقة الهوية أو الترخيص',
                            defaultName:
                                _identityDocName ?? 'رخصة_مزاولة_المهنة.pdf',
                          );
                          if (chosen != null && mounted) {
                            setState(() {
                              _identityDocName = chosen;
                              _validationBanner = null;
                            });
                          }
                        },
                        onRemoveTap: () {
                          setState(() => _identityDocName = null);
                        },
                      ),
                      const SizedBox(height: 10),
                      _DocumentUploadTile(
                        tileKey: const ValueKey<String>('upload_contract_doc'),
                        title: 'صيغة العقد الخاصة بك (PDF)',
                        subtitle:
                            'الصيغة المعتمدة التي ستُربط بعروض أسعارك المقبولة قبل التوقيع',
                        attachedFileName: _contractTemplateName,
                        onAttachTap: () async {
                          final chosen = await _pickDocumentNameDialog(
                            title: 'إرفاق صيغة العقد (PDF)',
                            defaultName:
                                _contractTemplateName ?? 'صيغة_عقد_المهني.pdf',
                          );
                          if (chosen != null && mounted) {
                            setState(() {
                              _contractTemplateName = chosen;
                              _validationBanner = null;
                            });
                          }
                        },
                        onRemoveTap: () {
                          setState(() => _contractTemplateName = null);
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),

          // الشريط السفلي المثبت: حفظ التقدم أو إرسال لاعتماد الإدارة
          Container(
            decoration: const BoxDecoration(
              color: BunyanColors.cardBg,
              border: Border(top: BorderSide(color: BunyanColors.border)),
            ),
            child: SafeArea(
              top: false,
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 500),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 11, 20, 13),
                    child: Row(
                      children: [
                        OutlinedButton(
                          key: const ValueKey<String>('save_pro_draft_btn'),
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size(0, 46),
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(4),
                            ),
                          ),
                          onPressed: _handleSaveDraftAndClose,
                          child: const Text('حفظ التقدم'),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: FilledButton(
                            key: const ValueKey<String>('submit_pro_review_btn'),
                            style: FilledButton.styleFrom(
                              minimumSize: const Size(0, 46),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(4),
                              ),
                            ),
                            onPressed: _handleSubmitForVerification,
                            child: const Text(
                              'إرسال لاعتماد الإدارة',
                              style: TextStyle(
                                fontSize: 14,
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

  InputDecoration _fieldDecoration({required String hint}) {
    return InputDecoration(
      filled: true,
      fillColor: BunyanColors.cardBg,
      hintText: hint,
      hintStyle: const TextStyle(
        fontSize: 13.5,
        color: BunyanColors.inkHint,
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(4),
        borderSide: const BorderSide(color: Color(0xFFD2CEC7)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(4),
        borderSide: const BorderSide(color: Color(0xFFD2CEC7)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(4),
        borderSide: const BorderSide(color: BunyanColors.primary800, width: 1.5),
      ),
    );
  }
}

class _RequiredLabel extends StatelessWidget {
  const _RequiredLabel({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return RichText(
      text: TextSpan(
        style: TextStyle(
          fontFamily: Theme.of(context).textTheme.bodyMedium?.fontFamily,
          fontSize: 13.2,
          fontWeight: FontWeight.w600,
          color: BunyanColors.inkPrimary,
        ),
        children: [
          TextSpan(text: text),
          const TextSpan(
            text: ' *',
            style: TextStyle(color: BunyanColors.accent500),
          ),
        ],
      ),
    );
  }
}

/// شارة علم اليمن مرسومة متجهياً بدقة عالية لضمان ظهورها بنقاء كامل على كافة أنظمة أندرويد وويندوز.
class _YemenFlagBadge extends StatelessWidget {
  const _YemenFlagBadge();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 19,
      height: 13.5,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(2),
        border: Border.all(color: const Color(0xFFD0CCC4), width: 0.6),
      ),
      clipBehavior: Clip.antiAlias,
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(child: ColoredBox(color: Color(0xFFCE1126))),
          Expanded(child: ColoredBox(color: Colors.white)),
          Expanded(child: ColoredBox(color: Color(0xFF111111))),
        ],
      ),
    );
  }
}

class _SelectorBox extends StatelessWidget {
  const _SelectorBox({
    required this.boxKey,
    required this.placeholder,
    required this.onTap,
    this.valueText,
    this.leadingIcon,
  });

  final Key boxKey;
  final String? valueText;
  final String placeholder;
  final IconData? leadingIcon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final hasValue = valueText != null && valueText!.isNotEmpty;

    return Material(
      color: BunyanColors.cardBg,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(4),
        side: BorderSide(
          color: hasValue ? BunyanColors.primary700 : const Color(0xFFD2CEC7),
        ),
      ),
      child: InkWell(
        key: boxKey,
        borderRadius: BorderRadius.circular(4),
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 46),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Row(
              children: [
                if (leadingIcon != null) ...[
                  Icon(
                    leadingIcon,
                    size: 18,
                    color: hasValue
                        ? BunyanColors.primary800
                        : BunyanColors.inkMuted,
                  ),
                  const SizedBox(width: 8),
                ],
                Expanded(
                  child: Text(
                    hasValue ? valueText! : placeholder,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13.8,
                      fontWeight: hasValue ? FontWeight.w600 : FontWeight.w400,
                      color: hasValue
                          ? BunyanColors.inkPrimary
                          : BunyanColors.inkHint,
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                const Icon(
                  Icons.keyboard_arrow_down_rounded,
                  size: 20,
                  color: BunyanColors.inkMuted,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DocumentUploadTile extends StatelessWidget {
  const _DocumentUploadTile({
    required this.tileKey,
    required this.title,
    required this.subtitle,
    required this.onAttachTap,
    required this.onRemoveTap,
    this.attachedFileName,
  });

  final Key tileKey;
  final String title;
  final String subtitle;
  final String? attachedFileName;
  final VoidCallback onAttachTap;
  final VoidCallback onRemoveTap;

  @override
  Widget build(BuildContext context) {
    final isAttached = attachedFileName != null;

    return Container(
      decoration: BoxDecoration(
        color: isAttached ? const Color(0xFFF6FBF8) : BunyanColors.cardBg,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(
          color: isAttached
              ? BunyanColors.verifiedBorder
              : const Color(0xFFD6D2CA),
        ),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color:
                  isAttached ? BunyanColors.verifiedBg : BunyanColors.subtleBg,
              borderRadius: BorderRadius.circular(6),
            ),
            alignment: Alignment.center,
            child: Icon(
              isAttached
                  ? Icons.check_circle_rounded
                  : Icons.upload_file_outlined,
              size: 19,
              color: isAttached
                  ? BunyanColors.verifiedInk
                  : BunyanColors.primary800,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: BunyanColors.inkPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  isAttached ? attachedFileName! : subtitle,
                  style: TextStyle(
                    fontSize: 12,
                    color: isAttached
                        ? BunyanColors.verifiedInk
                        : BunyanColors.inkMuted,
                    fontWeight:
                        isAttached ? FontWeight.w600 : FontWeight.w400,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          if (isAttached)
            IconButton(
              tooltip: 'إزالة الملف',
              visualDensity: VisualDensity.compact,
              onPressed: onRemoveTap,
              icon: const Icon(
                Icons.delete_outline_rounded,
                size: 19,
                color: BunyanColors.inkMuted,
              ),
            )
          else
            OutlinedButton(
              key: tileKey,
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(0, 34),
                padding: const EdgeInsets.symmetric(horizontal: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              onPressed: onAttachTap,
              child: const Text(
                'إرفاق',
                style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
              ),
            ),
        ],
      ),
    );
  }
}

/// شاشة مستقلة قابلة للبحث لاختيار الفئة المهنية — مطابقة تماماً للقطة Houzz (04: Professional Category).
class _ProCategoryPickerScreen extends StatefulWidget {
  const _ProCategoryPickerScreen({
    required this.categories,
    required this.homeRepository,
    this.selectedCategoryId,
  });

  final List<ServiceCategory> categories;
  final HomeRepository homeRepository;
  final String? selectedCategoryId;

  @override
  State<_ProCategoryPickerScreen> createState() =>
      _ProCategoryPickerScreenState();
}

class _ProCategoryPickerScreenState extends State<_ProCategoryPickerScreen> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final filtered = YemeniTradesTaxonomy.filterCategories(
      _query,
      widget.categories,
    );

    return Scaffold(
      backgroundColor: BunyanColors.cardBg,
      appBar: AppBar(
        backgroundColor: BunyanColors.cardBg,
        centerTitle: false,
        titleSpacing: 2,
        leading: IconButton(
          tooltip: 'إغلاق',
          onPressed: () => Navigator.of(context).pop(),
          icon: const Icon(Icons.close_rounded, color: BunyanColors.inkPrimary),
        ),
        title: const Text(
          'الفئة المهنية',
          style: TextStyle(fontSize: 17.5, fontWeight: FontWeight.w700),
        ),
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(),
        ),
      ),
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 500),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
                  child: TextField(
                    onChanged: (v) => setState(() => _query = v),
                    decoration: InputDecoration(
                      filled: true,
                      fillColor: const Color(0xFFF3F2EE),
                      prefixIcon: const Icon(Icons.search_rounded, size: 19),
                      hintText:
                          'ابحث بمهنتك: مقاول، مهندس، سباك، موقّص، رنّاق، مورد...',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(4),
                        borderSide: BorderSide.none,
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(4),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                ),
                const Padding(
                  padding: EdgeInsets.fromLTRB(16, 4, 16, 8),
                  child: Text(
                    'فئات البناء المعتمدة',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: BunyanColors.inkMuted,
                    ),
                  ),
                ),
                Expanded(
                  child: ListView.separated(
                    itemCount: filtered.length,
                    separatorBuilder: (_, _) => const Divider(indent: 16),
                    itemBuilder: (context, index) {
                      final cat = filtered[index];
                      final selected = cat.id == widget.selectedCategoryId;
                      final sampleServices = widget.homeRepository
                          .getWorkTypes(categoryId: cat.id)
                          .take(2)
                          .join(' · ');

                      return ListTile(
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 4,
                        ),
                        title: Text(
                          cat.title,
                          style: TextStyle(
                            fontSize: 14.8,
                            fontWeight:
                                selected ? FontWeight.w700 : FontWeight.w500,
                            color: selected
                                ? BunyanColors.primary800
                                : BunyanColors.inkPrimary,
                          ),
                        ),
                        subtitle: Text(
                          cat.subtitle.isNotEmpty
                              ? cat.subtitle
                              : sampleServices,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12.2,
                            color: BunyanColors.inkMuted,
                          ),
                        ),
                        trailing: selected
                            ? const Icon(
                                Icons.check_circle_rounded,
                                color: BunyanColors.primary800,
                                size: 20,
                              )
                            : null,
                        onTap: () => Navigator.of(context).pop(cat),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// نافذة تحديد نطاق الخدمة الجغرافي («أين تقدّم خدماتك؟»):
/// تسمح بتحديد «تغطية كامل المحافظة» أو اختيار مديريات بعينها وفق الإصدار 03.
class _ServiceAreasPickerSheet extends StatefulWidget {
  const _ServiceAreasPickerSheet({
    required this.governorates,
    required this.initialCoverages,
  });

  final List<Governorate> governorates;
  final Map<String, GovernorateCoverage> initialCoverages;

  @override
  State<_ServiceAreasPickerSheet> createState() =>
      _ServiceAreasPickerSheetState();
}

class _ServiceAreasPickerSheetState extends State<_ServiceAreasPickerSheet> {
  late Map<String, GovernorateCoverage> _working;
  late String _expandedGovId;

  @override
  void initState() {
    super.initState();
    _working = Map<String, GovernorateCoverage>.from(widget.initialCoverages);
    _expandedGovId = widget.governorates.first.id;
  }

  void _toggleEntireGovernorate(Governorate gov) {
    final current = _working[gov.id] ??
        GovernorateCoverage(governorateId: gov.id, governorateName: gov.name);
    final nextEntire = !current.coversEntireGovernorate;

    setState(() {
      _working[gov.id] = current.copyWith(
        coversEntireGovernorate: nextEntire,
        directorateIds: nextEntire ? <String>{} : current.directorateIds,
      );
    });
  }

  void _toggleDirectorate(Governorate gov, Directorate dir) {
    final current = _working[gov.id] ??
        GovernorateCoverage(governorateId: gov.id, governorateName: gov.name);

    final nextSet = current.coversEntireGovernorate
        ? gov.directorates.map((d) => d.id).toSet()
        : Set<String>.from(current.directorateIds);

    if (nextSet.contains(dir.id)) {
      nextSet.remove(dir.id);
    } else {
      nextSet.add(dir.id);
    }

    final allSelected = nextSet.length == gov.directorates.length;
    setState(() {
      _working[gov.id] = GovernorateCoverage(
        governorateId: gov.id,
        governorateName: gov.name,
        coversEntireGovernorate: allSelected,
        directorateIds: allSelected ? <String>{} : nextSet,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.84,
      minChildSize: 0.55,
      maxChildSize: 0.94,
      builder: (context, scrollController) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 16, 8),
              child: Row(
                children: [
                  IconButton(
                    tooltip: 'إغلاق',
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded),
                  ),
                  const Expanded(
                    child: Text(
                      'أين تقدّم خدماتك؟',
                      style: TextStyle(
                        fontSize: 17.5,
                        fontWeight: FontWeight.w700,
                        color: BunyanColors.inkPrimary,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: () => setState(_working.clear),
                    child: const Text('إعادة ضبط'),
                  ),
                ],
              ),
            ),
            const Divider(),
            Expanded(
              child: ListView.separated(
                controller: scrollController,
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
                itemCount: widget.governorates.length,
                separatorBuilder: (_, _) => const SizedBox(height: 10),
                itemBuilder: (context, index) {
                  final gov = widget.governorates[index];
                  final cov = _working[gov.id];
                  final isExpanded = _expandedGovId == gov.id;
                  final hasSelection = cov != null && cov.isNotEmpty;

                  return Container(
                    decoration: BoxDecoration(
                      color: BunyanColors.cardBg,
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(
                        color: hasSelection
                            ? BunyanColors.primary700
                            : BunyanColors.border,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        InkWell(
                          borderRadius: BorderRadius.circular(6),
                          onTap: () {
                            setState(() {
                              _expandedGovId = isExpanded ? '' : gov.id;
                            });
                          },
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 12,
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    gov.name,
                                    style: const TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w700,
                                      color: BunyanColors.inkPrimary,
                                    ),
                                  ),
                                ),
                                if (hasSelection)
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: BunyanColors.primary50,
                                      borderRadius: BorderRadius.circular(99),
                                    ),
                                    child: Text(
                                      cov.coversEntireGovernorate
                                          ? 'كامل المحافظة'
                                          : '${cov.directorateIds.length} مديريات',
                                      style: const TextStyle(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w600,
                                        color: BunyanColors.primary800,
                                      ),
                                    ),
                                  ),
                                const SizedBox(width: 6),
                                Icon(
                                  isExpanded
                                      ? Icons.keyboard_arrow_up_rounded
                                      : Icons.keyboard_arrow_down_rounded,
                                  color: BunyanColors.inkMuted,
                                ),
                              ],
                            ),
                          ),
                        ),
                        if (isExpanded) ...[
                          const Divider(height: 1),
                          InkWell(
                            key: ValueKey<String>('entire_gov_${gov.id}'),
                            onTap: () => _toggleEntireGovernorate(gov),
                            child: Container(
                              color: const Color(0xFFFAF9F7),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 10,
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    (cov?.coversEntireGovernorate ?? false)
                                        ? Icons.check_box_rounded
                                        : Icons.check_box_outline_blank_rounded,
                                    size: 20,
                                    color:
                                        (cov?.coversEntireGovernorate ?? false)
                                            ? BunyanColors.primary800
                                            : const Color(0xFF9BA3AC),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      'أغطي كامل ${gov.name}',
                                      style: const TextStyle(
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.w600,
                                        color: BunyanColors.primary900,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.all(12),
                            child: Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: gov.directorates.map((dir) {
                                final selected = (cov
                                            ?.coversEntireGovernorate ??
                                        false) ||
                                    (cov?.directorateIds.contains(dir.id) ??
                                        false);
                                return FilterChip(
                                  selected: selected,
                                  showCheckmark: true,
                                  selectedColor: BunyanColors.primary800,
                                  backgroundColor: BunyanColors.cardBg,
                                  checkmarkColor: Colors.white,
                                  labelStyle: TextStyle(
                                    fontSize: 12.8,
                                    fontWeight: selected
                                        ? FontWeight.w600
                                        : FontWeight.w500,
                                    color: selected
                                        ? Colors.white
                                        : BunyanColors.inkPrimary,
                                  ),
                                  label: Text(dir.name),
                                  onSelected: (_) =>
                                      _toggleDirectorate(gov, dir),
                                );
                              }).toList(),
                            ),
                          ),
                        ],
                      ],
                    ),
                  );
                },
              ),
            ),
            Container(
              decoration: const BoxDecoration(
                color: BunyanColors.cardBg,
                border: Border(top: BorderSide(color: BunyanColors.border)),
              ),
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
              child: FilledButton(
                key: const ValueKey<String>('confirm_service_areas_btn'),
                style: FilledButton.styleFrom(
                  minimumSize: const Size(double.infinity, 46),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
                onPressed: () => Navigator.of(context).pop(_working),
                child: const Text(
                  'اعتماد مناطق الخدمة',
                  style: TextStyle(fontSize: 14.2, fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _PortfolioAlbumSetupTile extends StatelessWidget {
  const _PortfolioAlbumSetupTile({
    required this.album,
    required this.onDelete,
  });

  final ProPortfolioAlbum album;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final coverAsset = album.photos.isNotEmpty
        ? album.photos.first
        : 'assets/images/pro_cover_1.jpg';
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: BunyanColors.scaffoldBg,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: BunyanColors.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(5),
            child: BunyanAssetImage(
              coverAsset,
              logicalWidth: 62,
              width: 62,
              height: 62,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  album.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: BunyanColors.inkPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${album.locationLabel} • ${album.workType}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11.8,
                    color: BunyanColors.inkMuted,
                  ),
                ),
                if (album.summary.isNotEmpty) ...[
                  const SizedBox(height: 3),
                  Text(
                    album.summary,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 11.8,
                      color: BunyanColors.inkMuted,
                    ),
                  ),
                ],
              ],
            ),
          ),
          IconButton(
            key: ValueKey<String>('delete_album_${album.id}'),
            tooltip: 'حذف الألبوم',
            onPressed: onDelete,
            icon: const Icon(
              Icons.delete_outline_rounded,
              size: 19,
              color: BunyanColors.dangerInk,
            ),
          ),
        ],
      ),
    );
  }
}

class _AddPortfolioAlbumSheet extends StatefulWidget {
  const _AddPortfolioAlbumSheet({
    required this.workTypeChoices,
    required this.defaultLocation,
  });

  final List<String> workTypeChoices;
  final String defaultLocation;

  @override
  State<_AddPortfolioAlbumSheet> createState() =>
      _AddPortfolioAlbumSheetState();
}

class _AddPortfolioAlbumSheetState extends State<_AddPortfolioAlbumSheet> {
  static const List<({String asset, String label})> _bundledPhotos = [
    (asset: 'assets/images/pro_cover_1.jpg', label: 'واجهة حجرية'),
    (asset: 'assets/images/pro_cover_2.jpg', label: 'تشطيب حديث'),
    (asset: 'assets/images/cat_engineering.jpg', label: 'مخططات'),
    (asset: 'assets/images/cat_contracting.jpg', label: 'تنفيذ ميداني'),
    (asset: 'assets/images/cat_craftsmen.jpg', label: 'أعمال حِرفية'),
    (asset: 'assets/images/cat_supervision.jpg', label: 'إشراف موقع'),
  ];

  late final TextEditingController _titleController;
  late final TextEditingController _locationController;
  late final TextEditingController _summaryController;
  late String _selectedWorkType;
  final Set<String> _selectedPhotos = <String>{
    'assets/images/pro_cover_1.jpg',
  };
  String? _errorText;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController();
    _locationController = TextEditingController(text: widget.defaultLocation);
    _summaryController = TextEditingController();
    _selectedWorkType = widget.workTypeChoices.first;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _locationController.dispose();
    _summaryController.dispose();
    super.dispose();
  }

  void _save() {
    final title = _titleController.text.trim();
    if (title.length < 3) {
      setState(() {
        _errorText = 'يرجى كتابة عنوان واضح للمشروع (3 أحرف على الأقل).';
      });
      return;
    }
    final location = _locationController.text.trim();
    final photos = _selectedPhotos.isNotEmpty
        ? _selectedPhotos.toList()
        : const <String>['assets/images/pro_cover_1.jpg'];

    final album = ProPortfolioAlbum(
      id: 'alb_${DateTime.now().microsecondsSinceEpoch}',
      title: title,
      locationLabel: location.isNotEmpty ? location : widget.defaultLocation,
      workType: _selectedWorkType,
      photos: photos,
      declaredPhotoCount: photos.length,
      summary: _summaryController.text.trim().isNotEmpty
          ? _summaryController.text.trim()
          : 'مشروع منفّذ ضمن $_selectedWorkType.',
    );
    Navigator.of(context).pop(album);
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(16, 12, 16, 16 + bottomInset),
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
                    'إضافة ألبوم عمل منفّذ',
                    style: TextStyle(
                      fontSize: 16.5,
                      fontWeight: FontWeight.w700,
                      color: BunyanColors.inkPrimary,
                    ),
                  ),
                ),
              ],
            ),
            const Divider(),
            const SizedBox(height: 10),
            TextField(
              key: const ValueKey<String>('album_title_input'),
              controller: _titleController,
              onChanged: (_) {
                if (_errorText != null) setState(() => _errorText = null);
              },
              decoration: const InputDecoration(
                labelText: 'عنوان المشروع *',
                hintText: 'مثال: تصميم وإشراف فيلا سكنية في حدة',
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              key: const ValueKey<String>('album_location_input'),
              controller: _locationController,
              decoration: const InputDecoration(
                labelText: 'موقع المشروع',
                hintText: 'مثال: حدة، السبعين',
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              'نوع العمل المرتبط',
              style: TextStyle(
                fontSize: 12.8,
                fontWeight: FontWeight.w600,
                color: BunyanColors.inkPrimary,
              ),
            ),
            const SizedBox(height: 6),
            DropdownButtonFormField<String>(
              initialValue: _selectedWorkType,
              isExpanded: true,
              items: widget.workTypeChoices
                  .map(
                    (w) => DropdownMenuItem<String>(
                      value: w,
                      child: Text(
                        w,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 13.2),
                      ),
                    ),
                  )
                  .toList(),
              onChanged: (val) {
                if (val != null) {
                  setState(() => _selectedWorkType = val);
                }
              },
            ),
            const SizedBox(height: 10),
            TextField(
              key: const ValueKey<String>('album_summary_input'),
              controller: _summaryController,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: 'وصف موجز للإنجاز',
                hintText: 'تفاصيل التنفيذ، المواد، أو التحديات الميدانية...',
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              'اختر صور المعرض',
              style: TextStyle(
                fontSize: 12.8,
                fontWeight: FontWeight.w600,
                color: BunyanColors.inkPrimary,
              ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              height: 86,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: _bundledPhotos.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (context, idx) {
                  final item = _bundledPhotos[idx];
                  final selected = _selectedPhotos.contains(item.asset);
                  return InkWell(
                    borderRadius: BorderRadius.circular(8),
                    onTap: () {
                      setState(() {
                        if (selected && _selectedPhotos.length > 1) {
                          _selectedPhotos.remove(item.asset);
                        } else {
                          _selectedPhotos.add(item.asset);
                        }
                      });
                    },
                    child: AnimatedContainer(
                      duration: BunyanMotion.fast,
                      width: 86,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: selected
                              ? BunyanColors.primary800
                              : BunyanColors.border,
                          width: selected ? 2.2 : 1,
                        ),
                      ),
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(6),
                            child: BunyanAssetImage(
                              item.asset,
                              logicalWidth: 86,
                              width: 86,
                              height: 86,
                            ),
                          ),
                          PositionedDirectional(
                            top: 4,
                            end: 4,
                            child: Container(
                              width: 20,
                              height: 20,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: selected
                                    ? BunyanColors.primary800
                                    : Colors.black45,
                              ),
                              child: Icon(
                                selected ? Icons.check : Icons.add,
                                size: 13,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
            if (_errorText != null) ...[
              const SizedBox(height: 8),
              Text(
                _errorText!,
                style: const TextStyle(
                  fontSize: 12.2,
                  color: BunyanColors.dangerInk,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
            const SizedBox(height: 14),
            FilledButton(
              key: const ValueKey<String>('confirm_save_album_btn'),
              style: FilledButton.styleFrom(
                minimumSize: const Size(double.infinity, 46),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              onPressed: _save,
              child: const Text(
                'حفظ الألبوم',
                style: TextStyle(fontSize: 14.2, fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DocumentNameInputDialog extends StatefulWidget {
  const _DocumentNameInputDialog({
    required this.title,
    required this.defaultName,
  });

  final String title;
  final String defaultName;

  @override
  State<_DocumentNameInputDialog> createState() =>
      _DocumentNameInputDialogState();
}

class _DocumentNameInputDialogState extends State<_DocumentNameInputDialog> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.defaultName);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: BunyanColors.cardBg,
      surfaceTintColor: Colors.transparent,
      title: Text(
        widget.title,
        style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700),
      ),
      content: SingleChildScrollView(
        child: TextField(
          controller: _controller,
          decoration: const InputDecoration(
            labelText: 'اسم ملف الوثيقة (PDF)',
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('إلغاء'),
        ),
        FilledButton(
          key: const ValueKey<String>('confirm_attach_doc_dialog_btn'),
          onPressed: () => Navigator.of(context).pop(_controller.text.trim()),
          child: const Text('تأكيد الإرفاق'),
        ),
      ],
    );
  }
}
