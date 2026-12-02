import 'package:flutter/material.dart';

import '../../../../data/repositories/home_repository.dart';
import '../../../../data/repositories/pro_directory_repository.dart';
import '../../../../data/repositories/service_requests_repository.dart';
import '../../../../data/repositories/yemen_locations_repository.dart';
import '../../../../domain/models/directory_pro_profile.dart';
import '../../../../domain/models/service_category.dart';
import '../../../../domain/models/service_request.dart';
import '../../../../domain/models/yemen_location.dart';
import '../../../core/theme/bunyan_colors.dart';
import '../../../core/theme/bunyan_typography.dart';
import '../../auth/view_models/auth_session_controller.dart';

/// الشاشة (08): إنشاء طلب خدمة وتحديد من يراه — موحّدة الكيان بين المباشر والمنشور:
/// - إذا انطلقت من «راسل المهني» (directPro != null): صفحة واحدة مركّزة ترث المهني وخدمته والموقع.
/// - إذا انطلقت من «اطلب خدمة» (published): نموذج رشيق يحدد الفئة ونوع العمل والموقع والمؤهلين.
/// - تدعم حفظ المدخلات، خيارات سريعة حسب الفئة، وإظهار الوجهة الصريحة قبل الإرسال (الإصدار 03).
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

  @override
  State<ServiceRequestScreen> createState() => _ServiceRequestScreenState();
}

class _ServiceRequestScreenState extends State<ServiceRequestScreen> {
  final HomeRepository _homeRepo = const HomeRepository();
  final YemenLocationsRepository _locationsRepo =
      const YemenLocationsRepository();
  final ProDirectoryRepository _directoryRepo = const ProDirectoryRepository();

  late final TextEditingController _projectTitleController;
  late final TextEditingController _neighborhoodController;
  late final TextEditingController _descriptionController;

  late List<ServiceCategory> _categories;
  late List<Governorate> _governorates;

  late ServiceRequestVisibility _visibility;
  String? _categoryId;
  String? _workType;
  String? _governorateId;
  String? _directorateId;
  final Set<String> _selectedQuickSpecs = <String>{};
  String? _attachmentName;
  String? _errorBanner;
  bool _isCustomProjectTitle = false;

  bool get _isDirectMode =>
      widget.directPro != null && _visibility == ServiceRequestVisibility.direct;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        ScaffoldMessenger.maybeOf(context)?.hideCurrentSnackBar();
      }
    });
    _categories = _homeRepo.getCategories();
    _governorates = _locationsRepo.getGovernorates();

    final pro = widget.directPro;
    _visibility = pro != null
        ? ServiceRequestVisibility.direct
        : ServiceRequestVisibility.published;

    if (pro != null) {
      _categoryId = pro.categoryId;
      if (widget.initialWorkType != null &&
          pro.servicesProvided.contains(widget.initialWorkType)) {
        _workType = widget.initialWorkType;
      } else if (pro.servicesProvided.isNotEmpty) {
        _workType = pro.servicesProvided.first;
      }
    } else {
      _categoryId = _resolveCategoryId(
        initialCategoryId: widget.initialCategoryId,
        workType: widget.initialWorkType,
      );
      final allowed = _homeRepo.getWorkTypes(categoryId: _categoryId);
      if (widget.initialWorkType != null &&
          allowed.contains(widget.initialWorkType)) {
        _workType = widget.initialWorkType;
      } else if (allowed.isNotEmpty) {
        _workType = allowed.first;
      }
    }

    _governorateId = widget.initialGovernorateId;
    _directorateId = widget.initialDirectorateId;
    if (_governorateId == null && pro != null && pro.coverages.isNotEmpty) {
      final firstCov = pro.coverages.values.first;
      _governorateId = firstCov.governorateId;
      if (!firstCov.coversEntireGovernorate &&
          firstCov.directorateIds.isNotEmpty) {
        _directorateId = firstCov.directorateIds.first;
      }
    }
    _governorateId ??= _governorates.first.id;

    _projectTitleController = TextEditingController(
      text: _suggestedProjectTitle(),
    );
    _neighborhoodController = TextEditingController();
    _descriptionController = TextEditingController();
  }

  @override
  void dispose() {
    _projectTitleController.dispose();
    _neighborhoodController.dispose();
    _descriptionController.dispose();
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
      for (final cat in _categories) {
        final types = _homeRepo.getWorkTypes(categoryId: cat.id);
        if (types.contains(workType)) {
          return cat.id;
        }
      }
    }
    return _categories.first.id;
  }

  Governorate? get _selectedGovernorate {
    if (_governorateId == null) return null;
    for (final g in _governorates) {
      if (g.id == _governorateId) return g;
    }
    return null;
  }

  Directorate? get _selectedDirectorate {
    final gov = _selectedGovernorate;
    if (gov == null || _directorateId == null) return null;
    for (final d in gov.directorates) {
      if (d.id == _directorateId) return d;
    }
    return null;
  }

  ServiceCategory get _selectedCategory {
    return _categories.firstWhere(
      (c) => c.id == _categoryId,
      orElse: () => _categories.first,
    );
  }

  List<String> get _availableWorkTypes {
    if (widget.directPro != null &&
        _visibility == ServiceRequestVisibility.direct) {
      return widget.directPro!.servicesProvided;
    }
    return _homeRepo.getWorkTypes(categoryId: _categoryId);
  }

  List<String> get _quickSpecChoices => switch (_categoryId) {
        'engineering' => const [
            'أرض فضاء جديدة',
            'مبنى قائم',
            'تتوفر بصيرة / رفع مساحي',
            'يتطلب زيارة ميدانية',
          ],
        'contracting' => const [
            'شامل المواد (تسليم مفتاح)',
            'مصنعية فقط (عمل يد)',
            'يوجد مخطط جاهز',
            'يتطلب معاينة ميدانية',
          ],
        'craftsmen' => const [
            'تأسيس جديد',
            'صيانة وإصلاح',
            'المواد على المالك',
            'معاينة مطلوبة',
          ],
        'materials' => const [
            'توصيل للموقع',
            'استلام من المستودع',
            'دفعة واحدة',
            'توريد على دفعات',
          ],
        _ => const ['يتطلب معاينة ميدانية'],
      };

  String _suggestedProjectTitle() {
    final shortWork = (_workType ?? 'مشروع بناء').split(' ').take(3).join(' ');
    final dirName = _selectedDirectorate?.name ?? _selectedGovernorate?.name;
    if (dirName != null && dirName.isNotEmpty) {
      return '$shortWork — $dirName';
    }
    return shortWork;
  }

  void _refreshSuggestedTitle() {
    if (!_isCustomProjectTitle) {
      _projectTitleController.text = _suggestedProjectTitle();
    }
  }

  Future<void> _pickAttachmentDialog() async {
    final controller = TextEditingController(
      text: _attachmentName ?? 'مخطط_المشروع_والصور.pdf',
    );
    final chosen = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: BunyanColors.cardBg,
        surfaceTintColor: Colors.transparent,
        title: const Text(
          'إرفاق مخطط أو صورة للموقع',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(
            labelText: 'اسم الملف المرفق (اختياري)',
            hintText: 'مثال: مخطط_السطح.pdf',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            onPressed: () =>
                Navigator.of(dialogContext).pop(controller.text.trim()),
            child: const Text('إرفاق الملف'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (chosen != null && chosen.isNotEmpty && mounted) {
      setState(() => _attachmentName = chosen);
    }
  }

  void _submitRequest() {
    FocusScope.of(context).unfocus();
    final desc = _descriptionController.text.trim();
    if (desc.length < 6) {
      setState(() {
        _errorBanner = 'يرجى كتابة وصف مختصر لما تحتاجه حتى يتمكن المهني من فهم نطاق العمل والرد عليك.';
      });
      return;
    }

    final gov = _selectedGovernorate ?? _governorates.first;
    final dir = _selectedDirectorate;
    final ownerEmail = widget.session.userEmail ?? 'owner@bunyan.ye';
    final ownerName = (widget.session.userFullName?.trim().isNotEmpty ?? false)
        ? widget.session.userFullName!.trim()
        : 'صاحب مشروع';

    final ownerPhone = widget.session.userPhone.isNotEmpty
        ? '${widget.session.userCountryCode} ${widget.session.userPhone}'
        : '';

    final created = widget.requestsRepository.createRequest(
      ownerEmail: ownerEmail,
      ownerName: ownerName,
      ownerPhone: ownerPhone,
      projectTitle: _projectTitleController.text.trim().isNotEmpty
          ? _projectTitleController.text.trim()
          : _suggestedProjectTitle(),
      categoryId: _selectedCategory.id,
      categoryTitle: _selectedCategory.title,
      workType: _workType ?? _availableWorkTypes.first,
      governorateId: gov.id,
      governorateName: gov.name,
      directorateId: dir?.id,
      directorateName: dir?.name,
      neighborhoodNote: _neighborhoodController.text.trim(),
      quickSpecs: _selectedQuickSpecs.toList(),
      description: desc,
      attachmentName: _attachmentName,
      visibility: _visibility,
      targetProId: _isDirectMode ? widget.directPro!.id : null,
      targetProName: _isDirectMode ? widget.directPro!.name : null,
    );

    if (widget.onRequestSubmitted != null) {
      widget.onRequestSubmitted!(created);
    } else if (mounted) {
      Navigator.of(context).pop(created);
    }
  }

  @override
  Widget build(BuildContext context) {
    final directPro = widget.directPro;
    final gov = _selectedGovernorate;
    final dir = _selectedDirectorate;
    final proCoversLocation = directPro == null ||
        directPro.matchesLocation(
          governorateId: gov?.id,
          directorateId: dir?.id,
        );

    final qualifiedProsCount = _directoryRepo.getAllProfiles().where((pro) {
      return pro.isVerified &&
          pro.categoryId == _selectedCategory.id &&
          (_workType == null || pro.servicesProvided.contains(_workType)) &&
          pro.matchesLocation(
            governorateId: gov?.id,
            directorateId: dir?.id,
          );
    }).length;

    return Scaffold(
      backgroundColor: BunyanColors.scaffoldBg,
      resizeToAvoidBottomInset: true,
      appBar: AppBar(
        backgroundColor: BunyanColors.cardBg,
        elevation: 0,
        scrolledUnderElevation: 0.5,
        title: Text(
          _isDirectMode ? 'مراسلة وطلب خدمة' : 'طلب خدمة جديد',
          style: const TextStyle(
            fontSize: 16.5,
            fontWeight: FontWeight.w700,
            color: BunyanColors.inkPrimary,
          ),
        ),
        leading: IconButton(
          key: const ValueKey<String>('request_screen_close_btn'),
          tooltip: 'إغلاق',
          onPressed: () => Navigator.of(context).pop(),
          icon: const Icon(
            Icons.close_rounded,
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
                constraints: const BoxConstraints(maxWidth: 680),
                child: SingleChildScrollView(
                  key: const ValueKey<String>('service_request_scroll'),
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // 1. بطاقة الوجهة الصريحة (توضّح بدقة لمن سيصل الطلب قبل الإرسال — الإصدار 03)
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: _isDirectMode
                              ? BunyanColors.primary50
                              : BunyanColors.verifiedBg,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: _isDirectMode
                                ? BunyanColors.primary100
                                : BunyanColors.verifiedBorder,
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Icon(
                                  _isDirectMode
                                      ? Icons.lock_outline_rounded
                                      : Icons.campaign_outlined,
                                  size: 19,
                                  color: _isDirectMode
                                      ? BunyanColors.primary900
                                      : BunyanColors.verifiedInk,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        _isDirectMode
                                            ? 'الوجهة: يُرسل إلى «${directPro!.name}» وحده'
                                            : 'الوجهة: المهنيون الموثّقون المناسبون',
                                        style: TextStyle(
                                          fontSize: 13.6,
                                          fontWeight: FontWeight.w700,
                                          color: _isDirectMode
                                              ? BunyanColors.primary900
                                              : BunyanColors.verifiedInk,
                                        ),
                                      ),
                                      const SizedBox(height: 3),
                                      Text(
                                        _isDirectMode
                                            ? 'لن يطّلع أي مهني آخر على هذا الطلب، ويمكنك نشره للمؤهلين لاحقاً بضغطة واحدة.'
                                            : 'يطابق طلبك حالياً $qualifiedProsCount ${qualifiedProsCount == 1 ? 'مهنياً موثّقاً' : 'مهنيين موثّقين'} في تخصصك وموقع مشروعك.',
                                        style: const TextStyle(
                                          fontSize: 12.2,
                                          height: 1.42,
                                          color: BunyanColors.inkMuted,
                                          fontFeatures:
                                              BunyanTypography.tabularNums,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            if (directPro != null) ...[
                              const SizedBox(height: 10),
                              Row(
                                children: [
                                  Expanded(
                                    child: _VisibilitySegmentBtn(
                                      label: 'لهذا المهني وحده',
                                      selected: _isDirectMode,
                                      onTap: () => setState(() {
                                        _visibility =
                                            ServiceRequestVisibility.direct;
                                      }),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: _VisibilitySegmentBtn(
                                      label: 'نشر للمهنيين الموثّقين',
                                      selected: !_isDirectMode,
                                      onTap: () => setState(() {
                                        _visibility =
                                            ServiceRequestVisibility.published;
                                      }),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ],
                        ),
                      ),

                      if (_errorBanner != null) ...[
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: BunyanColors.dangerBg,
                            borderRadius: BorderRadius.circular(6),
                            border:
                                Border.all(color: BunyanColors.dangerBorder),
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
                                  _errorBanner!,
                                  style: const TextStyle(
                                    fontSize: 12.6,
                                    color: BunyanColors.dangerInk,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],

                      const SizedBox(height: 14),

                      // 2. الخدمة المطلوبة (الفئة + نوع العمل)
                      _SectionCard(
                        title: 'نوع العمل المطلوب',
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            if (!_isDirectMode) ...[
                              DropdownButtonFormField<String>(
                                key: const ValueKey<String>(
                                  'request_category_dropdown',
                                ),
                                initialValue: _categoryId,
                                decoration: const InputDecoration(
                                  labelText: 'فئة المهني',
                                ),
                                items: _categories
                                    .map(
                                      (c) => DropdownMenuItem<String>(
                                        value: c.id,
                                        child: Text(c.title),
                                      ),
                                    )
                                    .toList(),
                                onChanged: (val) {
                                  if (val == null) return;
                                  setState(() {
                                    _categoryId = val;
                                    final types =
                                        _homeRepo.getWorkTypes(categoryId: val);
                                    _workType =
                                        types.isNotEmpty ? types.first : null;
                                    _selectedQuickSpecs.clear();
                                    _refreshSuggestedTitle();
                                  });
                                },
                              ),
                              const SizedBox(height: 10),
                            ],
                            Wrap(
                              spacing: 7,
                              runSpacing: 7,
                              children: _availableWorkTypes.map((srv) {
                                final isSelected = _workType == srv;
                                return ChoiceChip(
                                  label: Text(srv),
                                  selected: isSelected,
                                  onSelected: (_) {
                                    setState(() {
                                      _workType = srv;
                                      _refreshSuggestedTitle();
                                    });
                                  },
                                );
                              }).toList(),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 12),

                      // 3. موقع المشروع وعنوان المشروع (مناسب للمغترب والمقيم)
                      _SectionCard(
                        title: 'أين يقع المشروع؟',
                        subtitle:
                            'حدد موقع العقار الذي سيُنفّذ فيه العمل (مناسب أيضاً إذا كنت تتابع مشروعك من خارج اليمن).',
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            DropdownButtonFormField<String>(
                              key: const ValueKey<String>(
                                'request_gov_dropdown',
                              ),
                              initialValue: _governorateId,
                              decoration: const InputDecoration(
                                labelText: 'المحافظة المتاحة حاليًا',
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
                                setState(() {
                                  _governorateId = val;
                                  _directorateId = null;
                                  _refreshSuggestedTitle();
                                });
                              },
                            ),
                            if (gov != null) ...[
                              const SizedBox(height: 10),
                              DropdownButtonFormField<String?>(
                                key: ValueKey<String>(
                                  'request_dir_dropdown_${gov.id}',
                                ),
                                initialValue: _directorateId,
                                decoration: const InputDecoration(
                                  labelText: 'المديرية',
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
                                onChanged: (val) {
                                  setState(() {
                                    _directorateId = val;
                                    _refreshSuggestedTitle();
                                  });
                                },
                              ),
                            ],
                            if (_isDirectMode && !proCoversLocation) ...[
                              const SizedBox(height: 10),
                              Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: BunyanColors.warningBg,
                                  borderRadius: BorderRadius.circular(6),
                                  border: Border.all(
                                    color: BunyanColors.warningBorder,
                                  ),
                                ),
                                child: const Text(
                                  'تنبيه: المنطقة المختارة خارج نطاق الخدمة المعلن لهذا المهني؛ يمكنك الإرسال له أو التبديل إلى «نشر للمهنيين الموثّقين».',
                                  style: TextStyle(
                                    fontSize: 12.0,
                                    height: 1.4,
                                    color: BunyanColors.warningInk,
                                  ),
                                ),
                              ),
                            ],
                            const SizedBox(height: 10),
                            TextField(
                              key: const ValueKey<String>(
                                'request_neighborhood_input',
                              ),
                              controller: _neighborhoodController,
                              decoration: const InputDecoration(
                                labelText: 'الحي أو أقرب معلَم (اختياري)',
                                hintText: 'مثال: حدة — قرب جولة المصباحي',
                              ),
                            ),
                            const SizedBox(height: 10),
                            TextField(
                              key: const ValueKey<String>(
                                'request_project_title_input',
                              ),
                              controller: _projectTitleController,
                              onChanged: (_) => _isCustomProjectTitle = true,
                              decoration: const InputDecoration(
                                labelText: 'اسم المشروع في «مشاريعي»',
                                hintText: 'مثال: إشراف بناء فيلا شعوب',
                              ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 12),

                      // 4. مواصفات سريعة + وصف المطلوب + مرفق اختياري
                      _SectionCard(
                        title: 'تفاصيل الطلب والمرفقات',
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const Text(
                              'اختيارات سريعة (اختياري):',
                              style: TextStyle(
                                fontSize: 12.2,
                                fontWeight: FontWeight.w600,
                                color: BunyanColors.inkMuted,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 7,
                              runSpacing: 7,
                              children: _quickSpecChoices.map((spec) {
                                final active =
                                    _selectedQuickSpecs.contains(spec);
                                return FilterChip(
                                  label: Text(spec),
                                  selected: active,
                                  onSelected: (checked) {
                                    setState(() {
                                      if (checked) {
                                        _selectedQuickSpecs.add(spec);
                                      } else {
                                        _selectedQuickSpecs.remove(spec);
                                      }
                                    });
                                  },
                                );
                              }).toList(),
                            ),
                            const SizedBox(height: 12),
                            TextField(
                              key: const ValueKey<String>(
                                'request_description_input',
                              ),
                              controller: _descriptionController,
                              maxLines: 4,
                              onChanged: (_) {
                                if (_errorBanner != null) {
                                  setState(() => _errorBanner = null);
                                }
                              },
                              decoration: const InputDecoration(
                                labelText: 'صف ما تحتاجه',
                                alignLabelWithHint: true,
                                hintText:
                                    'اكتب تفاصيل العمل، المساحة التقريبية، والوقت المتوقع للبدء...',
                              ),
                            ),
                            const SizedBox(height: 10),
                            OutlinedButton.icon(
                              key: const ValueKey<String>(
                                'request_attach_file_btn',
                              ),
                              onPressed: _pickAttachmentDialog,
                              icon: Icon(
                                _attachmentName == null
                                    ? Icons.attach_file_rounded
                                    : Icons.description_outlined,
                                size: 18,
                              ),
                              label: Text(
                                _attachmentName ?? 'إرفاق مخطط أو صور (اختياري)',
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),

          // شريط الإرسال الثابت في الأسفل
          Container(
            decoration: const BoxDecoration(
              color: BunyanColors.cardBg,
              border: Border(top: BorderSide(color: BunyanColors.border)),
            ),
            child: SafeArea(
              top: false,
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 680),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
                    child: SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        key: const ValueKey<String>('submit_service_request_btn'),
                        style: FilledButton.styleFrom(
                          backgroundColor: BunyanColors.primary800,
                          foregroundColor: Colors.white,
                          minimumSize: const Size(double.infinity, 48),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                        onPressed: _submitRequest,
                        icon: Icon(
                          _isDirectMode
                              ? Icons.send_rounded
                              : Icons.campaign_rounded,
                          size: 18,
                        ),
                        label: Text(
                          _isDirectMode
                              ? 'أرسل الطلب إلى المهني'
                              : 'انشر الطلب للمؤهلين',
                          style: const TextStyle(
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
          ),
        ],
      ),
    );
  }
}

class _VisibilitySegmentBtn extends StatelessWidget {
  const _VisibilitySegmentBtn({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? BunyanColors.primary900 : BunyanColors.cardBg,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(4),
        side: BorderSide(
          color: selected ? BunyanColors.primary900 : BunyanColors.border,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(4),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
          child: Text(
            label,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 11.8,
              fontWeight: FontWeight.w700,
              color: selected ? Colors.white : BunyanColors.inkPrimary,
            ),
          ),
        ),
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({
    required this.title,
    required this.child,
    this.subtitle,
  });

  final String title;
  final String? subtitle;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              title,
              style: const TextStyle(
                fontSize: 14.8,
                fontWeight: FontWeight.w700,
                color: BunyanColors.inkPrimary,
              ),
            ),
            if (subtitle != null) ...[
              const SizedBox(height: 3),
              Text(
                subtitle!,
                style: const TextStyle(
                  fontSize: 12.0,
                  height: 1.4,
                  color: BunyanColors.inkMuted,
                ),
              ),
            ],
            const SizedBox(height: 10),
            child,
          ],
        ),
      ),
    );
  }
}
