import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../data/repositories/service_requests_repository.dart';
import '../../../../data/repositories/yemen_locations_repository.dart';
import '../../../../data/repositories/yemeni_trades_taxonomy.dart';
import '../../../../domain/models/directory_pro_profile.dart';
import '../../../../domain/models/service_category.dart';
import '../../../../domain/models/service_request.dart';
import '../../../../domain/models/yemen_location.dart';
import '../../../core/motion/bunyan_motion.dart';
import '../../../core/theme/bunyan_colors.dart';
import '../../../core/theme/bunyan_typography.dart';
import '../../../core/widgets/houzz_pro_widgets.dart';
import '../../auth/view_models/auth_session_controller.dart';
import '../../pro_directory/views/public_pro_profile_screen.dart';

/// الشاشة (08 - مسار «اطلب خدمة» للتوصية):
/// معالج خطوات متسلسل رشيق مخصّص لـ بُنيان MVP (5 خطوات عند تحديد الخدمة مسبقاً، أو 6 خطوات بدءاً من اختيار الخدمة عند الدخول بفئة فقط)،
/// يجمع المعطيات الجوهرية، يشغّل خوارزمية التوصية، ويعرض أفضل المهنيين المناسبين مع حفظ الطلب في «مشاريعي».
class ServiceRequestScreen extends StatefulWidget {
  const ServiceRequestScreen({
    required this.session,
    required this.requestsRepository,
    this.directPro,
    this.initialCategoryId,
    this.initialWorkType,
    this.initialGovernorateId,
    this.initialDirectorateId,
    this.onRequestSubmitted,
    this.onContactRecommendedPro,
    super.key,
  });

  final AuthSessionController session;
  final ServiceRequestsRepository requestsRepository;
  final DirectoryProProfile? directPro;
  final String? initialCategoryId;
  final String? initialWorkType;
  final String? initialGovernorateId;
  final String? initialDirectorateId;
  final ValueChanged<ServiceRequest>? onRequestSubmitted;
  final void Function(DirectoryProProfile pro, ServiceRequest request)?
      onContactRecommendedPro;

  @override
  State<ServiceRequestScreen> createState() => _ServiceRequestScreenState();
}

class _ServiceRequestScreenState extends State<ServiceRequestScreen> {
  final YemenLocationsRepository _locationsRepo =
      const YemenLocationsRepository();

  late final TextEditingController _neighborhoodController;
  late final TextEditingController _descriptionController;
  late final TextEditingController _nameController;
  late final TextEditingController _emailController;
  late final TextEditingController _phoneController;

  late List<ServiceCategory> _categories;
  late List<Governorate> _governorates;
  late final bool _needsServiceStep;

  int get _totalSteps => _needsServiceStep ? 6 : 5;

  int _step = 1;
  bool _movingForward = true;
  late String _categoryId;
  late String _workType;
  String? _governorateId;
  String? _directorateId;

  String _executionStyle = '';
  String _plansStatus = '';
  String _propertyType = 'بيت مستقل أو فيلا';
  String _projectScale = 'متوسط (3 إلى 6 لبن أو دور واحد)';
  String _timeline = 'في أقرب وقت ممكن';
  String? _attachmentName;
  String _countryCode = '+967';
  String? _errorBanner;

  ServiceRequest? _createdRequest;
  List<({DirectoryProProfile pro, int score, String reason})>
      _recommendedPros = const [];
  String? _cachedMatchKey;
  int _cachedMatchCount = 0;

  int _computeMatchCount(Governorate gov, Directorate? dir) {
    final key = '$_categoryId|$_workType|${gov.id}|${dir?.id}';
    if (_cachedMatchKey == key) return _cachedMatchCount;
    _cachedMatchKey = key;
    _cachedMatchCount = widget.requestsRepository
        .rankRecommendedPros(
          categoryId: _categoryId,
          workType: _workType,
          governorateId: gov.id,
          directorateId: dir?.id,
          directorateName: dir?.name,
          governorateName: gov.name,
        )
        .length;
    return _cachedMatchCount;
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        ScaffoldMessenger.maybeOf(context)?.hideCurrentSnackBar();
      }
    });

    _categories = YemeniTradesTaxonomy.getCategories();
    _governorates = _locationsRepo.getGovernorates();

    final initialWork = widget.initialWorkType?.trim() ?? '';
    _needsServiceStep = initialWork.isEmpty;

    _categoryId = _resolveCategoryId(
      initialCategoryId: widget.initialCategoryId,
      workType: widget.initialWorkType,
    );
    final workTypes = YemeniTradesTaxonomy.getWorkTypes(categoryId: _categoryId);
    if (initialWork.isNotEmpty) {
      _workType = initialWork;
    } else {
      _workType = workTypes.first;
    }

    _governorateId = widget.initialGovernorateId ?? _governorates.first.id;
    _directorateId = widget.initialDirectorateId;

    final execChoices = _executionChoices;
    _executionStyle = execChoices.first;
    _plansStatus = _planChoices.first;

    _neighborhoodController = TextEditingController();
    _descriptionController = TextEditingController();
    _nameController = TextEditingController(
      text: widget.session.userFullName ?? '',
    );
    _emailController = TextEditingController(
      text: widget.session.userEmail ?? '',
    );
    _countryCode = widget.session.userCountryCode;
    _phoneController = TextEditingController(
      text: widget.session.userPhone,
    );
  }

  @override
  void dispose() {
    _neighborhoodController.dispose();
    _descriptionController.dispose();
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  String _resolveCategoryId({
    String? initialCategoryId,
    String? workType,
  }) {
    if (initialCategoryId != null &&
        _categories.any((c) => c.id == initialCategoryId)) {
      return initialCategoryId;
    }
    if (workType != null && workType.isNotEmpty) {
      final entry = YemeniTradesTaxonomy.findEntryByTitle(workType);
      if (entry != null) return entry.categoryId;
    }
    return _categories.first.id;
  }

  ServiceCategory get _selectedCategory {
    return _categories.firstWhere(
      (c) => c.id == _categoryId,
      orElse: () => _categories.first,
    );
  }

  Governorate get _selectedGovernorate {
    return _governorates.firstWhere(
      (g) => g.id == _governorateId,
      orElse: () => _governorates.first,
    );
  }

  Directorate? get _selectedDirectorate {
    if (_directorateId == null) return null;
    for (final d in _selectedGovernorate.directorates) {
      if (d.id == _directorateId) return d;
    }
    return null;
  }

  List<String> get _executionChoices => switch (_categoryId) {
        'engineering' => const [
            'تصميم ومخططات جديدة',
            'إشراف ميداني وتقارير دورية',
            'تمساح / حصر كميات / فحص مبنى',
          ],
        'contracting' => const [
            'تسليم مفتاح (شامل المواد والمصنعية)',
            'مصنعية فقط (عمل يد)',
            'أريد مقارنة العرضين (بالمواد وبدونها)',
          ],
        'craftsmen' => const [
            'تأسيس وتشطيب عمل جديد',
            'صيانة وإصلاح مشكلة قائمة',
            'تجديد وتعديل جزئي',
          ],
        'materials' => const [
            'توريد دفعة واحدة إلى الموقع',
            'توريد على دفعات حسب مراحل البناء',
            'تسليم من المستودع أو القلاب',
          ],
        _ => const ['تنفيذ كامل', 'معاينة أولًا'],
      };

  List<String> get _planChoices => switch (_categoryId) {
        'materials' => const [
            'تتوفر قائمة الكميات المطلوبة',
            'أحتاج مساعدة في تقدير الكمية',
          ],
        _ => const [
            'يوجد مخطط هندسي جاهز',
            'توجد فكرة أو كروكي مبدئي',
            'لا يوجد مخطط — يحتاج معاينة في الموقع',
          ],
      };

  void _nextStep() {
    FocusScope.of(context).unfocus();
    setState(() => _errorBanner = null);
    if (_step < _totalSteps) {
      HapticFeedback.selectionClick();
      setState(() {
        _movingForward = true;
        _step++;
      });
    }
  }

  void _prevStep() {
    FocusScope.of(context).unfocus();
    setState(() => _errorBanner = null);
    if (_step > 1) {
      HapticFeedback.selectionClick();
      setState(() {
        _movingForward = false;
        _step--;
      });
    } else {
      Navigator.of(context).pop();
    }
  }

  Future<void> _pickAttachmentDialog() async {
    final chosen = await showDialog<String>(
      context: context,
      builder: (dialogContext) => _AttachmentNameInputDialog(
        initialName: _attachmentName ?? 'مخطط_المشروع_والصور.pdf',
      ),
    );
    if (chosen != null && chosen.isNotEmpty && mounted) {
      setState(() => _attachmentName = chosen);
    }
  }

  void _submitWizard() {
    FocusScope.of(context).unfocus();
    final email = _emailController.text.trim();
    final phone = _phoneController.text.trim();
    final phoneDigits = phone.replaceAll(RegExp(r'\D'), '').length;

    if (!email.contains('@') || !email.contains('.')) {
      setState(() => _errorBanner = 'يرجى إدخال بريد إلكتروني صحيح.');
      return;
    }
    if (phoneDigits < 7) {
      setState(
        () => _errorBanner = 'يرجى إدخال رقم جوال صحيح لتواصل المهنيين معك.',
      );
      return;
    }

    final name = _nameController.text.trim().isNotEmpty
        ? _nameController.text.trim()
        : (widget.session.userFullName?.trim().isNotEmpty ?? false)
            ? widget.session.userFullName!.trim()
            : email.split('@').first;

    if (!widget.session.isAuthenticated) {
      widget.session.completeSignIn(
        email: email,
        fullName: name,
        countryCode: _countryCode,
        phoneNumber: phone,
        proState: ProProfileState.none,
      );
    } else {
      widget.session.updateUserContact(
        fullName: name,
        countryCode: _countryCode,
        phoneNumber: phone,
      );
    }

    final gov = _selectedGovernorate;
    final dir = _selectedDirectorate;
    final areaTag = dir?.name ?? gov.name;
    final shortWork = _workType.split(' ').take(3).join(' ');
    final projectTitle = '$shortWork — $areaTag';

    final quickSpecs = <String>[
      _executionStyle,
      _plansStatus,
      _propertyType,
      _projectScale,
      _timeline,
    ];

    final customNotes = _descriptionController.text.trim();
    final summaryDesc = customNotes.isNotEmpty
        ? customNotes
        : '$_workType • $_executionStyle • $_propertyType ($projectTitle) • البدء: $_timeline.';

    final created = widget.requestsRepository.createRequest(
      ownerEmail: email.toLowerCase(),
      ownerName: name,
      ownerPhone: '$_countryCode $phone',
      projectTitle: projectTitle,
      categoryId: _categoryId,
      categoryTitle: _selectedCategory.title,
      workType: _workType,
      governorateId: gov.id,
      governorateName: gov.name,
      directorateId: dir?.id,
      directorateName: dir?.name,
      neighborhoodNote: _neighborhoodController.text.trim(),
      quickSpecs: quickSpecs,
      description: summaryDesc,
      attachmentName: _attachmentName,
      visibility: ServiceRequestVisibility.published,
    );

    final ranked = widget.requestsRepository.rankRecommendedPros(
      categoryId: _categoryId,
      workType: _workType,
      governorateId: gov.id,
      directorateId: dir?.id,
      directorateName: dir?.name,
      governorateName: gov.name,
    );

    setState(() {
      _errorBanner = null;
      _createdRequest = created;
      _recommendedPros = ranked;
    });
  }

  @override
  Widget build(BuildContext context) {
    final Widget activeView;
    if (_createdRequest != null) {
      activeView = KeyedSubtree(
        key: const ValueKey<String>('recommendations_view'),
        child: _RecommendationResultsView(
          request: _createdRequest!,
          recommendedPros: _recommendedPros,
          requestsRepository: widget.requestsRepository,
          onContactPro: (pro) {
            if (widget.onContactRecommendedPro != null) {
              widget.onContactRecommendedPro!(pro, _createdRequest!);
            }
          },
          onGoToMyProjects: () {
            if (widget.onRequestSubmitted != null) {
              widget.onRequestSubmitted!(_createdRequest!);
            } else {
              Navigator.of(context).pop(_createdRequest);
            }
          },
        ),
      );
    } else {
      activeView = KeyedSubtree(
        key: const ValueKey<String>('wizard_view'),
        child: _buildWizardScaffold(context),
      );
    }

    return AnimatedSwitcher(
      duration: BunyanMotion.medium,
      switchInCurve: BunyanMotion.curve,
      switchOutCurve: BunyanMotion.reverseCurve,
      child: activeView,
    );
  }

  Widget _buildWizardScaffold(BuildContext context) {
    final gov = _selectedGovernorate;
    final dir = _selectedDirectorate;
    final matchCount = _computeMatchCount(gov, dir);
    final logicalStep = _needsServiceStep ? _step - 1 : _step;
    final appBarTitle =
        (_needsServiceStep && _step == 1) ? _selectedCategory.title : _workType;

    return Scaffold(
      backgroundColor: Colors.white,
      resizeToAvoidBottomInset: true,
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          key: const ValueKey<String>('request_screen_close_btn'),
          tooltip: 'إغلاق',
          onPressed: () => Navigator.of(context).pop(),
          icon: const Icon(
            Icons.close_rounded,
            size: 24,
            color: BunyanColors.inkPrimary,
          ),
        ),
        title: AnimatedSwitcher(
          duration: BunyanMotion.fast,
          child: Align(
            key: ValueKey<String>(appBarTitle),
            alignment: AlignmentDirectional.centerStart,
            child: Text(
              appBarTitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 14.5,
                fontWeight: FontWeight.w600,
                color: BunyanColors.inkPrimary,
              ),
            ),
          ),
        ),
        actions: [
          Padding(
            padding: const EdgeInsetsDirectional.only(end: 16),
            child: Center(
              child: Text(
                '$_step من $_totalSteps',
                style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  color: BunyanColors.primary800,
                  fontFeatures: BunyanTypography.tabularNums,
                ),
              ),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          TweenAnimationBuilder<double>(
            tween: Tween<double>(end: _step / _totalSteps),
            duration: BunyanMotion.medium,
            curve: BunyanMotion.curve,
            builder: (context, animatedValue, _) => LinearProgressIndicator(
              value: animatedValue,
              minHeight: 3,
              backgroundColor: const Color(0xFFEAE6DF),
              valueColor: const AlwaysStoppedAnimation<Color>(
                BunyanColors.primary800,
              ),
            ),
          ),
          Expanded(
            child: Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 620),
                child: SingleChildScrollView(
                  key: const ValueKey<String>('service_request_scroll'),
                  padding: const EdgeInsets.fromLTRB(20, 22, 20, 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (_errorBanner != null) ...[
                        Container(
                          margin: const EdgeInsets.only(bottom: 14),
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: BunyanColors.dangerBg,
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(
                              color: BunyanColors.dangerBorder,
                            ),
                          ),
                          child: Text(
                            _errorBanner!,
                            style: const TextStyle(
                              fontSize: 12.6,
                              fontWeight: FontWeight.w600,
                              color: BunyanColors.dangerInk,
                            ),
                          ),
                        ),
                      ],
                      PageTransitionSwitcher(
                        duration: const Duration(milliseconds: 270),
                        reverse: !_movingForward,
                        layoutBuilder: (entries) => Stack(
                          alignment: Alignment.topCenter,
                          children: entries,
                        ),
                        transitionBuilder: (
                          child,
                          primaryAnimation,
                          secondaryAnimation,
                        ) {
                          return SharedAxisTransition(
                            animation: primaryAnimation,
                            secondaryAnimation: secondaryAnimation,
                            transitionType: SharedAxisTransitionType.horizontal,
                            fillColor: Colors.white,
                            child: child,
                          );
                        },
                        child: KeyedSubtree(
                          key: ValueKey<int>(logicalStep),
                          child: switch (logicalStep) {
                            0 => _buildStep0ServiceChoice(),
                            1 => _buildStep1Location(gov),
                            2 => _buildStep2Execution(),
                            3 => _buildStep3PropertyAndSize(),
                            4 => _buildStep4TimelineAndDetails(),
                            _ => _buildStep5ContactAndReview(matchCount),
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),

          // شريط التنقل السفلي بين الخطوات (السابق | التالي / إرسال الطلب)
          Container(
            decoration: const BoxDecoration(
              color: Colors.white,
              border: Border(top: BorderSide(color: BunyanColors.border)),
            ),
            child: SafeArea(
              top: false,
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 620),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
                    child: Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            key: const ValueKey<String>('wizard_prev_btn'),
                            style: OutlinedButton.styleFrom(
                              minimumSize: const Size(0, 46),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(4),
                              ),
                            ),
                            onPressed: _prevStep,
                            child: Text(
                              _step == 1 ? 'إلغاء' : 'السابق',
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: FilledButton(
                            key: _step == _totalSteps
                                ? const ValueKey<String>(
                                    'submit_service_request_btn',
                                  )
                                : const ValueKey<String>('wizard_next_btn'),
                            style: FilledButton.styleFrom(
                              backgroundColor: BunyanColors.primary800,
                              foregroundColor: Colors.white,
                              minimumSize: const Size(0, 46),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(4),
                              ),
                            ),
                            onPressed: _step == _totalSteps
                                ? _submitWizard
                                : _nextStep,
                            child: Text(
                              _step == _totalSteps ? 'إرسال الطلب' : 'التالي',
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

  Widget _buildStep0ServiceChoice() {
    final services = YemeniTradesTaxonomy.filterWorkTypeEntries(
      '',
      categoryId: _categoryId,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'ما الخدمة أو العمل المطلوب؟',
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w700,
            color: BunyanColors.inkPrimary,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          'اختر العمل المطلوب ضمن «${_selectedCategory.title}» لنرشّح لك أنسب المختصين.',
          style: const TextStyle(
            fontSize: 13.4,
            height: 1.45,
            color: BunyanColors.inkMuted,
          ),
        ),
        const SizedBox(height: 18),
        for (final srv in services) ...[
          _WizardRadioCard(
            cardKey: ValueKey<String>('wizard_service_opt_${srv.title}'),
            label: srv.title,
            subtitle: srv.colloquialHint,
            selected: _workType == srv.title,
            onTap: () => setState(() => _workType = srv.title),
          ),
          const SizedBox(height: 8),
        ],
      ],
    );
  }

  Widget _buildStep1Location(Governorate gov) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'أين يقع مشروعك؟',
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w700,
            color: BunyanColors.inkPrimary,
          ),
        ),
        const SizedBox(height: 6),
        const Text(
          'نستخدم موقع العقار لترشيح المختصين الذين يخدمون هذه المنطقة فعلياً.',
          style: TextStyle(
            fontSize: 13.4,
            height: 1.45,
            color: BunyanColors.inkMuted,
          ),
        ),
        const SizedBox(height: 20),
        DropdownButtonFormField<String>(
          key: const ValueKey<String>('request_gov_dropdown'),
          initialValue: _governorateId,
          decoration: const InputDecoration(
            labelText: 'المحافظة (المناطق المتاحة حاليًا)',
          ),
          items: _governorates
              .map(
                (g) => DropdownMenuItem<String>(
                  value: g.id,
                  child: Text(g.name),
                ),
              )
              .toList(),
          onChanged: (val) {
            if (val == null) return;
            setState(() {
              _governorateId = val;
              _directorateId = null;
            });
          },
        ),
        const SizedBox(height: 12),
        DropdownButtonFormField<String?>(
          key: ValueKey<String>('request_dir_dropdown_${gov.id}'),
          initialValue: _directorateId,
          decoration: const InputDecoration(
            labelText: 'المديرية (مهم لخوارزمية التوصية)',
          ),
          items: [
            DropdownMenuItem<String?>(
              value: null,
              child: Text('كامل ${gov.name}'),
            ),
            ...gov.directorates.map(
              (d) => DropdownMenuItem<String?>(
                value: d.id,
                child: Text(d.name),
              ),
            ),
          ],
          onChanged: (val) => setState(() => _directorateId = val),
        ),
        const SizedBox(height: 12),
        TextField(
          key: const ValueKey<String>('request_neighborhood_input'),
          controller: _neighborhoodController,
          decoration: const InputDecoration(
            labelText: 'الحي أو أقرب معلَم (اختياري)',
            hintText: 'مثال: حدة — قرب جولة المصباحي',
          ),
        ),
      ],
    );
  }

  Widget _buildStep2Execution() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'طبيعة العمل المطلوب',
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w700,
            color: BunyanColors.inkPrimary,
          ),
        ),
        const SizedBox(height: 6),
        const Text(
          'اختر الأسلوب الأقرب لمشروعك حتى تتطابق عروض الأسعار مع توقعاتك.',
          style: TextStyle(
            fontSize: 13.4,
            height: 1.45,
            color: BunyanColors.inkMuted,
          ),
        ),
        const SizedBox(height: 18),
        for (final opt in _executionChoices) ...[
          _WizardRadioCard(
            label: opt,
            selected: _executionStyle == opt,
            onTap: () => setState(() => _executionStyle = opt),
          ),
          const SizedBox(height: 8),
        ],
        const SizedBox(height: 16),
        Text(
          _categoryId == 'materials' ? 'توفر الكميات:' : 'توفر المخططات:',
          style: const TextStyle(
            fontSize: 14.5,
            fontWeight: FontWeight.w700,
            color: BunyanColors.inkPrimary,
          ),
        ),
        const SizedBox(height: 8),
        for (final planOpt in _planChoices) ...[
          _WizardRadioCard(
            label: planOpt,
            selected: _plansStatus == planOpt,
            onTap: () => setState(() => _plansStatus = planOpt),
          ),
          const SizedBox(height: 8),
        ],
      ],
    );
  }

  Widget _buildStep3PropertyAndSize() {
    const propertyOptions = [
      'بيت مستقل أو فيلا',
      'شقة سكنية',
      'عمارة سكنية أو تجارية',
      'أرض فضاء جديدة',
    ];
    const scaleOptions = [
      'صغير (أقل من 3 لبن أو غرفة/حمام)',
      'متوسط (3 إلى 6 لبن أو دور واحد)',
      'كبير (عدة أدوار أو أكثر من 6 لبن)',
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'نوع العقار وحجم العمل',
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w700,
            color: BunyanColors.inkPrimary,
          ),
        ),
        const SizedBox(height: 6),
        const Text(
          'تساعد هذه المعطيات خوارزمية التوصية على اختيار من لديه خبرة بحجم مشروعك.',
          style: TextStyle(
            fontSize: 13.4,
            height: 1.45,
            color: BunyanColors.inkMuted,
          ),
        ),
        const SizedBox(height: 18),
        for (final propOpt in propertyOptions) ...[
          _WizardRadioCard(
            label: propOpt,
            selected: _propertyType == propOpt,
            onTap: () => setState(() => _propertyType = propOpt),
          ),
          const SizedBox(height: 8),
        ],
        const SizedBox(height: 14),
        const Text(
          'المساحة أو الحجم التقريبي:',
          style: TextStyle(
            fontSize: 14.5,
            fontWeight: FontWeight.w700,
            color: BunyanColors.inkPrimary,
          ),
        ),
        const SizedBox(height: 8),
        for (final scaleOpt in scaleOptions) ...[
          _WizardRadioCard(
            label: scaleOpt,
            selected: _projectScale == scaleOpt,
            onTap: () => setState(() => _projectScale = scaleOpt),
          ),
          const SizedBox(height: 8),
        ],
      ],
    );
  }

  Widget _buildStep4TimelineAndDetails() {
    const timelineOptions = [
      'في أقرب وقت ممكن',
      'خلال شهر من الآن',
      'للتخطيط ومعرفة التكلفة أولًا',
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'متى تخطط للبدء؟',
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w700,
            color: BunyanColors.inkPrimary,
          ),
        ),
        const SizedBox(height: 14),
        for (final tOpt in timelineOptions) ...[
          _WizardRadioCard(
            label: tOpt,
            selected: _timeline == tOpt,
            onTap: () => setState(() => _timeline = tOpt),
          ),
          const SizedBox(height: 8),
        ],
        const SizedBox(height: 14),
        TextField(
          key: const ValueKey<String>('request_description_input'),
          controller: _descriptionController,
          maxLines: 3,
          decoration: const InputDecoration(
            labelText: 'تفاصيل إضافية للمهنيين (اختياري)',
            alignLabelWithHint: true,
            hintText: 'اكتب أي ملاحظات خاصة أو اتركه لنلخّص اختياراتك تلقائياً...',
          ),
        ),
        const SizedBox(height: 10),
        OutlinedButton.icon(
          key: const ValueKey<String>('request_attach_file_btn'),
          onPressed: _pickAttachmentDialog,
          icon: Icon(
            _attachmentName == null
                ? Icons.attach_file_rounded
                : Icons.description_outlined,
            size: 18,
          ),
          label: Text(
            _attachmentName ?? 'إرفاق مخطط أو صور للموقع (اختياري)',
          ),
        ),
      ],
    );
  }

  Widget _buildStep5ContactAndReview(int matchCount) {
    final area = _selectedDirectorate?.name ?? _selectedGovernorate.name;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'أين نرسل عروض المهنيين؟',
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w700,
            color: BunyanColors.inkPrimary,
          ),
        ),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: BunyanColors.primary50,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: BunyanColors.primary100),
          ),
          child: Row(
            children: [
              const Icon(
                Icons.verified_user_outlined,
                size: 18,
                color: BunyanColors.primary800,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  matchCount > 0
                      ? 'وجد محرك التوصية $matchCount من المختصين المناسبين في «$area» لاستلام طلبك وتقديم عروضهم.'
                      : 'سيُتاح طلبك للمختصين في تخصصك ضمن نطاق «$area».',
                  style: const TextStyle(
                    fontSize: 12.6,
                    height: 1.4,
                    fontWeight: FontWeight.w600,
                    color: BunyanColors.primary900,
                    fontFeatures: BunyanTypography.tabularNums,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        TextField(
          key: const ValueKey<String>('wizard_name_input'),
          controller: _nameController,
          decoration: const InputDecoration(
            labelText: 'الاسم الكامل',
            hintText: 'مثال: سالم محمد',
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          key: const ValueKey<String>('wizard_email_input'),
          controller: _emailController,
          keyboardType: TextInputType.emailAddress,
          textDirection: TextDirection.ltr,
          textAlign: TextAlign.right,
          decoration: const InputDecoration(
            labelText: 'بريدك الإلكتروني',
            hintText: 'name@example.com',
          ),
        ),
        const SizedBox(height: 12),
        Directionality(
          textDirection: TextDirection.ltr,
          child: Row(
            children: [
              Container(
                height: 48,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(
                  color: BunyanColors.subtleBg,
                  borderRadius: BorderRadius.circular(4),
                  border: Border.all(color: const Color(0xFFD2CEC7)),
                ),
                alignment: Alignment.center,
                child: Text(
                  _countryCode,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    fontFeatures: BunyanTypography.tabularNums,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TextField(
                  key: const ValueKey<String>('wizard_phone_input'),
                  controller: _phoneController,
                  keyboardType: TextInputType.phone,
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp(r'[0-9 ]')),
                  ],
                  decoration: const InputDecoration(
                    labelText: 'رقم الهاتف المحمول',
                    hintText: '771 234 567',
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _WizardRadioCard extends StatelessWidget {
  const _WizardRadioCard({
    this.cardKey,
    required this.label,
    this.subtitle,
    required this.selected,
    required this.onTap,
  });

  final Key? cardKey;
  final String label;
  final String? subtitle;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: BunyanMotion.fast,
      curve: BunyanMotion.curve,
      decoration: BoxDecoration(
        color: selected ? BunyanColors.primary50 : Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: selected ? BunyanColors.primary800 : BunyanColors.border,
          width: selected ? 1.5 : 1.0,
        ),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          key: cardKey,
          borderRadius: BorderRadius.circular(8),
          onTap: () {
            HapticFeedback.selectionClick();
            onTap();
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
            child: Row(
              children: [
                Icon(
                  selected
                      ? Icons.radio_button_checked_rounded
                      : Icons.radio_button_off_rounded,
                  size: 20,
                  color: selected
                      ? BunyanColors.primary800
                      : const Color(0xFFA0A8B0),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        label,
                        style: TextStyle(
                          fontSize: 14.0,
                          fontWeight:
                              selected ? FontWeight.w700 : FontWeight.w500,
                          color: selected
                              ? BunyanColors.primary900
                              : BunyanColors.inkPrimary,
                        ),
                      ),
                      if (subtitle != null && subtitle!.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          subtitle!,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 11.8,
                            height: 1.35,
                            color: BunyanColors.inkMuted,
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
    );
  }
}

/// شاشة نتائج التوصية الفورية بعد إرسال الطلب: تعرض أفضل المهنيين المرشّحين على طراز Houzz Pro مع معاينة الملف العام.
class _RecommendationResultsView extends StatelessWidget {
  const _RecommendationResultsView({
    required this.request,
    required this.recommendedPros,
    required this.requestsRepository,
    required this.onContactPro,
    required this.onGoToMyProjects,
  });

  final ServiceRequest request;
  final List<({DirectoryProProfile pro, int score, String reason})>
      recommendedPros;
  final ServiceRequestsRepository requestsRepository;
  final ValueChanged<DirectoryProProfile> onContactPro;
  final VoidCallback onGoToMyProjects;

  void _openProProfile(BuildContext context, DirectoryProProfile pro) {
    final enriched = requestsRepository.enrichProProfileWithContractStats(pro);
    Navigator.of(context).push(
      BunyanPageRoute<void>(
        style: BunyanTransitionStyle.slideDirectional,
        builder: (profileCtx) => PublicProProfileScreen(
          profile: enriched,
          highlightedWorkType: request.workType,
          highlightedGovernorateId: request.governorateId,
          highlightedDirectorateId: request.directorateId,
          onContactPro: () => onContactPro(enriched),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: BunyanColors.proCanvas,
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: const Border(
          bottom: BorderSide(color: BunyanColors.proBorder),
        ),
        leading: IconButton(
          key: const ValueKey<String>('recommendations_close_btn'),
          tooltip: 'إغلاق والانتقال إلى مشاريعي',
          onPressed: onGoToMyProjects,
          icon: const Icon(
            Icons.close_rounded,
            size: 24,
            color: BunyanColors.proCharcoal,
          ),
        ),
        title: const Text(
          'ترشيحات بُنيان لطلبك',
          style: TextStyle(
            fontSize: 16.5,
            fontWeight: FontWeight.w800,
            color: BunyanColors.proCharcoal,
          ),
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(14),
              children: [
                HouzzStripeTile(
                  stripeColor: BunyanColors.proEmerald,
                  backgroundColor: BunyanColors.verifiedBg,
                  borderColor: BunyanColors.verifiedBorder,
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          Icon(
                            Icons.check_circle_outline_rounded,
                            color: BunyanColors.verifiedInk,
                            size: 20,
                          ),
                          SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'تم استلام طلبك وإرساله للمهنيين المناسبين',
                              style: TextStyle(
                                fontSize: 14.0,
                                fontWeight: FontWeight.w800,
                                color: BunyanColors.verifiedInk,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 5),
                      Text(
                        '${request.workType} • ${request.locationLabel}',
                        style: const TextStyle(
                          fontSize: 12.4,
                          color: BunyanColors.proCharcoal,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  recommendedPros.isNotEmpty
                      ? 'المهنيون المرشّحون حسب الملاءمة (${recommendedPros.length})'
                      : 'تم حفظ طلبك في مشاريعي وسيظهر للمهنيين المناسبين فور توفرهم.',
                  style: const TextStyle(
                    fontSize: 14.0,
                    fontWeight: FontWeight.w800,
                    color: BunyanColors.proCharcoal,
                  ),
                ),
                const SizedBox(height: 10),
                for (var i = 0; i < recommendedPros.length; i++) ...[
                  BunyanEntranceItem(
                    index: i,
                    child: HouzzStripeTile(
                      tileKey: ValueKey<String>(
                        'rec_view_pro_profile_${recommendedPros[i].pro.id}',
                      ),
                      stripeColor: i == 0
                          ? BunyanColors.proEmerald
                          : BunyanColors.proBlue,
                      backgroundColor: Colors.white,
                      padding: const EdgeInsets.all(12),
                      onTap: () =>
                          _openProProfile(context, recommendedPros[i].pro),
                      child: Row(
                        children: [
                          ClipOval(
                            child: Container(
                              width: 48,
                              height: 48,
                              color: BunyanColors.proTileBg,
                              child: recommendedPros[i]
                                      .pro
                                      .portfolioAssets
                                      .isNotEmpty
                                  ? BunyanAssetImage(
                                      recommendedPros[i]
                                          .pro
                                          .portfolioAssets
                                          .first,
                                      logicalWidth: 52,
                                      width: 48,
                                      height: 48,
                                    )
                                  : const Icon(
                                      Icons.engineering_outlined,
                                      color: BunyanColors.proCharcoal,
                                    ),
                            ),
                          ),
                          const SizedBox(width: 11),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  recommendedPros[i].pro.name,
                                  style: const TextStyle(
                                    fontSize: 13.8,
                                    fontWeight: FontWeight.w800,
                                    color: BunyanColors.proCharcoal,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  recommendedPros[i].reason,
                                  style: const TextStyle(
                                    fontSize: 11.8,
                                    color: BunyanColors.proBlue,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                if (recommendedPros[i].pro.rating != null) ...[
                                  const SizedBox(height: 3),
                                  Row(
                                    children: [
                                      const Icon(
                                        Icons.star_rounded,
                                        size: 14,
                                        color: BunyanColors.starGold,
                                      ),
                                      const SizedBox(width: 3),
                                      Expanded(
                                        child: Text(
                                          '${recommendedPros[i].pro.rating!.toStringAsFixed(1)} (${recommendedPros[i].pro.reviewCount} تقييم) • ${recommendedPros[i].pro.completedProjectsCount} مشروعاً',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontSize: 11.4,
                                            color: BunyanColors.inkMuted,
                                            fontFeatures:
                                                BunyanTypography.tabularNums,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                                const SizedBox(height: 2),
                                const Text(
                                  'اضغط لعرض الملف والأعمال',
                                  style: TextStyle(
                                    fontSize: 10.8,
                                    color: BunyanColors.inkHint,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          OutlinedButton(
                            key: ValueKey<String>(
                              'rec_contact_pro_${recommendedPros[i].pro.id}',
                            ),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: BunyanColors.proCharcoal,
                              side: const BorderSide(
                                color: BunyanColors.proBorder,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                              ),
                              minimumSize: const Size(0, 36),
                            ),
                            onPressed: () =>
                                onContactPro(recommendedPros[i].pro),
                            child: const Text(
                              'راسل',
                              style: TextStyle(
                                fontSize: 12.2,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                ],
              ],
            ),
          ),
          Container(
            decoration: const BoxDecoration(
              color: Colors.white,
              border: Border(
                top: BorderSide(color: BunyanColors.proBorder),
              ),
            ),
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
            child: SafeArea(
              top: false,
              child: FilledButton(
                key: const ValueKey<String>('go_to_my_projects_btn'),
                style: FilledButton.styleFrom(
                  minimumSize: const Size(double.infinity, 46),
                  backgroundColor: BunyanColors.proCharcoal,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                onPressed: onGoToMyProjects,
                child: const Text(
                  'متابعة الطلب في مشاريعي',
                  style: TextStyle(fontSize: 14.2, fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AttachmentNameInputDialog extends StatefulWidget {
  const _AttachmentNameInputDialog({required this.initialName});

  final String initialName;

  @override
  State<_AttachmentNameInputDialog> createState() =>
      _AttachmentNameInputDialogState();
}

class _AttachmentNameInputDialogState
    extends State<_AttachmentNameInputDialog> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialName);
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
      title: const Text(
        'إرفاق مخطط أو صورة للموقع',
        style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
      ),
      content: SingleChildScrollView(
        child: TextField(
          controller: _controller,
          decoration: const InputDecoration(
            labelText: 'اسم الملف المرفق (اختياري)',
            hintText: 'مثال: مخطط_الدور_الأول.pdf',
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('إلغاء'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(_controller.text.trim()),
          child: const Text('إرفاق'),
        ),
      ],
    );
  }
}
