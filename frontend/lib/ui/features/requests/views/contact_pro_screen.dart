import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../data/repositories/home_repository.dart';
import '../../../../data/repositories/service_requests_repository.dart';
import '../../../../data/repositories/yemen_locations_repository.dart';
import '../../../../domain/models/directory_pro_profile.dart';
import '../../../../domain/models/service_request.dart';
import '../../../../domain/models/yemen_location.dart';
import '../../../core/motion/bunyan_motion.dart';
import '../../../core/theme/bunyan_colors.dart';
import '../../../core/theme/bunyan_typography.dart';
import '../../auth/view_models/auth_session_controller.dart';

/// الشاشة (08 - مسار مراسلة المهني المباشرة): مطابقة لتصميم Contact Pro في مرجع Houzz
/// تفتح مباشرة عند الضغط على «راسل المهني»، وتُظهر البريد ورقم الهاتف تلقائياً للمستخدم المسجّل.
class ContactProScreen extends StatefulWidget {
  const ContactProScreen({
    required this.pro,
    required this.session,
    required this.requestsRepository,
    this.initialWorkType,
    this.initialGovernorateId,
    this.initialDirectorateId,
    this.initialMessage,
    this.onMessageSent,
    super.key,
  });

  final DirectoryProProfile pro;
  final AuthSessionController session;
  final ServiceRequestsRepository requestsRepository;
  final String? initialWorkType;
  final String? initialGovernorateId;
  final String? initialDirectorateId;
  final String? initialMessage;
  final ValueChanged<ServiceRequest>? onMessageSent;

  @override
  State<ContactProScreen> createState() => _ContactProScreenState();
}

class _ContactProScreenState extends State<ContactProScreen> {
  static const List<({String code, String country})> _countryCodes = [
    (code: '+967', country: 'اليمن'),
    (code: '+966', country: 'السعودية'),
    (code: '+971', country: 'الإمارات'),
    (code: '+974', country: 'قطر'),
    (code: '+965', country: 'الكويت'),
    (code: '+1', country: 'الولايات المتحدة'),
  ];

  final YemenLocationsRepository _locationsRepo =
      const YemenLocationsRepository();
  final HomeRepository _homeRepo = const HomeRepository();

  late final TextEditingController _emailController;
  late final TextEditingController _phoneController;
  late final TextEditingController _messageController;
  late final TapGestureRecognizer _termsRecognizer;
  late final TapGestureRecognizer _privacyRecognizer;

  late List<Governorate> _governorates;
  late String _countryCode;
  String? _governorateId;
  String? _directorateId;
  String? _errorText;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        ScaffoldMessenger.maybeOf(context)?.hideCurrentSnackBar();
      }
    });

    _governorates = _locationsRepo.getGovernorates();
    _emailController = TextEditingController(
      text: widget.session.userEmail ?? '',
    );
    _countryCode = widget.session.userCountryCode;
    _phoneController = TextEditingController(
      text: widget.session.userPhone,
    );
    _messageController = TextEditingController(
      text: widget.initialMessage ?? '',
    );

    _governorateId = widget.initialGovernorateId;
    _directorateId = widget.initialDirectorateId;
    if (_governorateId == null && widget.pro.coverages.isNotEmpty) {
      final firstCov = widget.pro.coverages.values.first;
      _governorateId = firstCov.governorateId;
      if (!firstCov.coversEntireGovernorate &&
          firstCov.directorateIds.isNotEmpty) {
        _directorateId = firstCov.directorateIds.first;
      }
    }
    _governorateId ??= _governorates.first.id;

    _termsRecognizer = TapGestureRecognizer()
      ..onTap = () => _openLegalSheet(
            title: 'شروط الاستخدام',
            body:
                'تنظم شروط بُنيان التواصل وطلب الخدمات بين أصحاب المنازل والمهنيين، وتحفظ سجل المراسلات والعروض والعقود داخل المنصة.',
          );
    _privacyRecognizer = TapGestureRecognizer()
      ..onTap = () => _openLegalSheet(
            title: 'سياسة الخصوصية',
            body:
                'تُشارك بيانات التواصل الخاصة بك (البريد الإلكتروني ورقم الهاتف) مع المهني المختار فقط للرد على استفسارك وتنسيق عمل مشروعك.',
          );
  }

  @override
  void dispose() {
    _emailController.dispose();
    _phoneController.dispose();
    _messageController.dispose();
    _termsRecognizer.dispose();
    _privacyRecognizer.dispose();
    super.dispose();
  }

  Governorate get _selectedGovernorate {
    for (final g in _governorates) {
      if (g.id == _governorateId) return g;
    }
    return _governorates.first;
  }

  Directorate? get _selectedDirectorate {
    if (_directorateId == null) return null;
    for (final d in _selectedGovernorate.directorates) {
      if (d.id == _directorateId) return d;
    }
    return null;
  }

  String get _locationDisplayText {
    final gov = _selectedGovernorate;
    final dir = _selectedDirectorate;
    if (dir != null) {
      return '${gov.name} — ${dir.name}';
    }
    return gov.name;
  }

  void _openLegalSheet({required String title, required String body}) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: BunyanColors.cardBg,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (sheetCtx) => SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 16.5,
                  fontWeight: FontWeight.w700,
                  color: BunyanColors.inkPrimary,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                body,
                style: const TextStyle(
                  fontSize: 13.8,
                  height: 1.55,
                  color: BunyanColors.inkMuted,
                ),
              ),
              const SizedBox(height: 18),
              FilledButton(
                onPressed: () => Navigator.of(sheetCtx).pop(),
                child: const Text('حسناً'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _pickCountryCode() async {
    final chosen = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: BunyanColors.cardBg,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (sheetCtx) => SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 16, 20, 8),
              child: Align(
                alignment: Alignment.centerRight,
                child: Text(
                  'رمز الدولة',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                ),
              ),
            ),
            const Divider(height: 1),
            for (final item in _countryCodes)
              ListTile(
                leading: _CountryFlagIcon(code: item.code),
                title: Text(item.country),
                trailing: Text(
                  item.code,
                  textDirection: TextDirection.ltr,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontFeatures: BunyanTypography.tabularNums,
                  ),
                ),
                selected: item.code == _countryCode,
                onTap: () => Navigator.of(sheetCtx).pop(item.code),
              ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
    if (chosen != null && mounted) {
      setState(() => _countryCode = chosen);
    }
  }

  Future<void> _pickLocation() async {
    var tempGovId = _governorateId ?? _governorates.first.id;
    var tempDirId = _directorateId;

    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: BunyanColors.cardBg,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (sheetCtx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          final currentGov = _governorates.firstWhere(
            (g) => g.id == tempGovId,
            orElse: () => _governorates.first,
          );
          return Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'موقع مشروعك',
                  style: TextStyle(
                    fontSize: 16.5,
                    fontWeight: FontWeight.w700,
                    color: BunyanColors.inkPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'المناطق المتاحة حاليًا',
                  style: TextStyle(fontSize: 12.2, color: BunyanColors.inkMuted),
                ),
                const SizedBox(height: 14),
                DropdownButtonFormField<String>(
                  initialValue: tempGovId,
                  decoration: const InputDecoration(labelText: 'المحافظة'),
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
                    setSheetState(() {
                      tempGovId = val;
                      tempDirId = null;
                    });
                  },
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String?>(
                  key: ValueKey<String>('contact_dir_${currentGov.id}'),
                  initialValue: tempDirId,
                  decoration: const InputDecoration(labelText: 'المديرية'),
                  items: [
                    DropdownMenuItem<String?>(
                      value: null,
                      child: Text('كامل ${currentGov.name}'),
                    ),
                    ...currentGov.directorates.map(
                      (d) => DropdownMenuItem<String?>(
                        value: d.id,
                        child: Text(d.name),
                      ),
                    ),
                  ],
                  onChanged: (val) {
                    setSheetState(() => tempDirId = val);
                  },
                ),
                const SizedBox(height: 18),
                FilledButton(
                  onPressed: () {
                    setState(() {
                      _governorateId = tempGovId;
                      _directorateId = tempDirId;
                    });
                    Navigator.of(sheetCtx).pop();
                  },
                  child: const Text('اعتماد الموقع'),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  String _resolveCategoryTitle(String categoryId) {
    for (final cat in _homeRepo.getCategories()) {
      if (cat.id == categoryId) return cat.title;
    }
    return widget.pro.categoryTitle;
  }

  void _handleSend() {
    FocusScope.of(context).unfocus();
    final email = _emailController.text.trim();
    final phone = _phoneController.text.trim();
    final phoneDigits = phone.replaceAll(RegExp(r'\D'), '').length;
    final message = _messageController.text.trim();

    if (!email.contains('@') || !email.contains('.')) {
      setState(() => _errorText = 'يرجى إدخال بريد إلكتروني صحيح.');
      return;
    }
    if (phoneDigits < 7) {
      setState(
        () => _errorText = 'يرجى إدخال رقم هاتف محمول صحيح للتواصل.',
      );
      return;
    }
    if (message.length < 2) {
      setState(() => _errorText = 'يرجى كتابة رسالتك للمهني قبل الإرسال.');
      return;
    }

    if (!widget.session.isAuthenticated) {
      widget.session.completeSignIn(
        email: email,
        fullName: email.split('@').first,
        countryCode: _countryCode,
        phoneNumber: phone,
        proState: ProProfileState.none,
      );
    } else {
      widget.session.updateUserContact(
        countryCode: _countryCode,
        phoneNumber: phone,
      );
    }

    final gov = _selectedGovernorate;
    final dir = _selectedDirectorate;
    final workType = widget.initialWorkType ??
        (widget.pro.servicesProvided.isNotEmpty
            ? widget.pro.servicesProvided.first
            : widget.pro.categoryTitle);
    final shortWork = workType.split(' ').take(3).join(' ');
    final locationTag = dir?.name ?? gov.name;
    final projectTitle = '$shortWork — $locationTag';

    final ownerName = (widget.session.userFullName?.trim().isNotEmpty ?? false)
        ? widget.session.userFullName!.trim()
        : email.split('@').first;

    final created = widget.requestsRepository.createRequest(
      ownerEmail: email.toLowerCase(),
      ownerName: ownerName,
      ownerPhone: '$_countryCode $phone',
      projectTitle: projectTitle,
      categoryId: widget.pro.categoryId,
      categoryTitle: _resolveCategoryTitle(widget.pro.categoryId),
      workType: workType,
      governorateId: gov.id,
      governorateName: gov.name,
      directorateId: dir?.id,
      directorateName: dir?.name,
      description: message,
      visibility: ServiceRequestVisibility.direct,
      targetProId: widget.pro.id,
      targetProName: widget.pro.name,
    );

    if (widget.onMessageSent != null) {
      widget.onMessageSent!(created);
    } else if (mounted) {
      Navigator.of(context).pop(created);
    }
  }

  static const UnderlineInputBorder _underlineBorder = UnderlineInputBorder(
    borderSide: BorderSide(color: Color(0xFFBDB9B1), width: 1.0),
  );

  static const UnderlineInputBorder _focusedUnderlineBorder =
      UnderlineInputBorder(
    borderSide: BorderSide(color: BunyanColors.primary900, width: 1.6),
  );

  @override
  Widget build(BuildContext context) {
    final pro = widget.pro;
    final isGuest = !widget.session.isAuthenticated;

    return Scaffold(
      backgroundColor: Colors.white,
      resizeToAvoidBottomInset: true,
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          key: const ValueKey<String>('contact_pro_close_btn'),
          tooltip: 'إغلاق',
          onPressed: () => Navigator.of(context).pop(),
          icon: const Icon(
            Icons.close_rounded,
            size: 24,
            color: BunyanColors.inkPrimary,
          ),
        ),
        title: const Text(
          'راسل المهني',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: BunyanColors.inkPrimary,
          ),
        ),
        actions: [
          Padding(
            padding: const EdgeInsetsDirectional.only(end: 8),
            child: TextButton(
              key: const ValueKey<String>('contact_pro_send_btn'),
              onPressed: _handleSend,
              child: const Text(
                'إرسال',
                style: TextStyle(
                  fontSize: 15.5,
                  fontWeight: FontWeight.w700,
                  color: BunyanColors.inkPrimary,
                ),
              ),
            ),
          ),
        ],
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(height: 1, color: Color(0xFFEAE6DF)),
        ),
      ),
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: SingleChildScrollView(
            key: const ValueKey<String>('contact_pro_scroll'),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // 1. شريط تعريف المهني أعلى النموذج تماماً مثل Contact Pro في Houzz
                Container(
                  color: const Color(0xFFF6F5F2),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 16,
                  ),
                  child: Row(
                    children: [
                      _ProCircularAvatar(pro: pro),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              pro.name,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 15.5,
                                fontWeight: FontWeight.w600,
                                height: 1.3,
                                color: BunyanColors.inkPrimary,
                              ),
                            ),
                            const SizedBox(height: 5),
                            if (pro.hasReviews)
                              Row(
                                children: [
                                  for (int i = 0; i < 5; i++)
                                    const Icon(
                                      Icons.star_rounded,
                                      size: 16.5,
                                      color: BunyanColors.starGold,
                                    ),
                                  const SizedBox(width: 6),
                                  Flexible(
                                    child: Text(
                                      '${pro.reviewCount} تقييم ومراجعة',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 12.8,
                                        color: BunyanColors.inkPrimary,
                                        fontFeatures:
                                            BunyanTypography.tabularNums,
                                      ),
                                    ),
                                  ),
                                ],
                              )
                            else
                              Text(
                                'انضم حديثاً • ${pro.categoryTitle}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 12.6,
                                  fontWeight: FontWeight.w500,
                                  color: BunyanColors.inkMuted,
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                // 2. حقول النموذج بالخط السفلي البسيط والنظيف (بدون بطاقات أو زحام)
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 22, 20, 32),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (_errorText != null) ...[
                        Container(
                          margin: const EdgeInsets.only(bottom: 16),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: BunyanColors.dangerBg,
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(
                              color: BunyanColors.dangerBorder,
                            ),
                          ),
                          child: Text(
                            _errorText!,
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: BunyanColors.dangerInk,
                            ),
                          ),
                        ),
                      ],

                      // البريد الإلكتروني (يظهر تلقائياً عند تسجيل المالك)
                      const Text(
                        'بريدك الإلكتروني',
                        style: TextStyle(
                          fontSize: 12.2,
                          color: BunyanColors.inkMuted,
                        ),
                      ),
                      TextField(
                        key: const ValueKey<String>('contact_pro_email_input'),
                        controller: _emailController,
                        keyboardType: TextInputType.emailAddress,
                        textDirection: TextDirection.ltr,
                        textAlign: TextAlign.right,
                        onChanged: (_) {
                          if (_errorText != null) {
                            setState(() => _errorText = null);
                          }
                        },
                        style: const TextStyle(
                          fontSize: 15.2,
                          color: BunyanColors.inkPrimary,
                        ),
                        decoration: const InputDecoration(
                          filled: false,
                          hintText: 'name@example.com',
                          hintStyle: TextStyle(
                            color: BunyanColors.inkHint,
                            fontSize: 14,
                          ),
                          contentPadding: EdgeInsets.symmetric(vertical: 10),
                          border: _underlineBorder,
                          enabledBorder: _underlineBorder,
                          focusedBorder: _focusedUnderlineBorder,
                        ),
                      ),

                      const SizedBox(height: 22),

                      // رمز الدولة * + رقم هاتفك المحمول جنباً إلى جنب
                      Directionality(
                        textDirection: TextDirection.ltr,
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            SizedBox(
                              width: 116,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'رمز الدولة *',
                                    textDirection: TextDirection.rtl,
                                    style: TextStyle(
                                      fontSize: 12.2,
                                      color: BunyanColors.inkMuted,
                                    ),
                                  ),
                                  InkWell(
                                    key: const ValueKey<String>(
                                      'contact_pro_country_code_btn',
                                    ),
                                    onTap: _pickCountryCode,
                                    child: Container(
                                      height: 44,
                                      decoration: const BoxDecoration(
                                        border: Border(
                                          bottom: BorderSide(
                                            color: Color(0xFFBDB9B1),
                                            width: 1.0,
                                          ),
                                        ),
                                      ),
                                      child: Row(
                                        children: [
                                          _CountryFlagIcon(code: _countryCode),
                                          const SizedBox(width: 7),
                                          Expanded(
                                            child: Text(
                                              _countryCode,
                                              style: const TextStyle(
                                                fontSize: 15.0,
                                                color: BunyanColors.inkPrimary,
                                                fontFeatures: BunyanTypography
                                                    .tabularNums,
                                              ),
                                            ),
                                          ),
                                          const Icon(
                                            Icons.keyboard_arrow_down_rounded,
                                            size: 20,
                                            color: BunyanColors.inkMuted,
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  const Align(
                                    alignment: Alignment.centerRight,
                                    child: Text(
                                      'رقم هاتفك المحمول',
                                      textDirection: TextDirection.rtl,
                                      style: TextStyle(
                                        fontSize: 12.2,
                                        color: BunyanColors.inkMuted,
                                      ),
                                    ),
                                  ),
                                  TextField(
                                    key: const ValueKey<String>(
                                      'contact_pro_phone_input',
                                    ),
                                    controller: _phoneController,
                                    keyboardType: TextInputType.phone,
                                    textDirection: TextDirection.ltr,
                                    textAlign: TextAlign.right,
                                    inputFormatters: [
                                      FilteringTextInputFormatter.allow(
                                        RegExp(r'[0-9 ]'),
                                      ),
                                    ],
                                    onChanged: (_) {
                                      if (_errorText != null) {
                                        setState(() => _errorText = null);
                                      }
                                    },
                                    style: const TextStyle(
                                      fontSize: 15.2,
                                      color: BunyanColors.inkPrimary,
                                      fontFeatures:
                                          BunyanTypography.tabularNums,
                                    ),
                                    decoration: const InputDecoration(
                                      filled: false,
                                      hintText: '771 234 567',
                                      hintStyle: TextStyle(
                                        color: BunyanColors.inkHint,
                                        fontSize: 14,
                                      ),
                                      contentPadding: EdgeInsets.symmetric(
                                        vertical: 11,
                                      ),
                                      border: _underlineBorder,
                                      enabledBorder: _underlineBorder,
                                      focusedBorder: _focusedUnderlineBorder,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 22),

                      // موقع مشروعك (المحافظة / المديرية في حقل واحد أنيق)
                      const Text(
                        'موقع مشروعك',
                        style: TextStyle(
                          fontSize: 12.2,
                          color: BunyanColors.inkMuted,
                        ),
                      ),
                      InkWell(
                        key: const ValueKey<String>(
                          'contact_pro_location_picker',
                        ),
                        onTap: _pickLocation,
                        child: Container(
                          height: 44,
                          decoration: const BoxDecoration(
                            border: Border(
                              bottom: BorderSide(
                                color: Color(0xFFBDB9B1),
                                width: 1.0,
                              ),
                            ),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  _locationDisplayText,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 15.2,
                                    color: BunyanColors.inkPrimary,
                                  ),
                                ),
                              ),
                              const Icon(
                                Icons.keyboard_arrow_down_rounded,
                                size: 20,
                                color: BunyanColors.inkMuted,
                              ),
                            ],
                          ),
                        ),
                      ),

                      const SizedBox(height: 36),

                      // رسالتك
                      TextField(
                        key: const ValueKey<String>(
                          'contact_pro_message_input',
                        ),
                        controller: _messageController,
                        minLines: 1,
                        maxLines: 5,
                        onChanged: (_) {
                          if (_errorText != null) {
                            setState(() => _errorText = null);
                          }
                        },
                        style: const TextStyle(
                          fontSize: 15.2,
                          color: BunyanColors.inkPrimary,
                        ),
                        decoration: const InputDecoration(
                          filled: false,
                          labelText: 'رسالتك',
                          labelStyle: TextStyle(
                            fontSize: 15,
                            color: BunyanColors.inkMuted,
                          ),
                          hintText: 'اكتب تفاصيل مشروعك أو استفسارك للمهني...',
                          hintStyle: TextStyle(
                            fontSize: 13.5,
                            color: BunyanColors.inkHint,
                          ),
                          contentPadding: EdgeInsets.symmetric(vertical: 10),
                          border: _underlineBorder,
                          enabledBorder: _underlineBorder,
                          focusedBorder: _focusedUnderlineBorder,
                        ),
                      ),

                      const SizedBox(height: 16),

                      // النص القانوني أسفل الرسالة تماماً مثل مرجع Houzz
                      RichText(
                        text: TextSpan(
                          style: const TextStyle(
                            fontFamily: BunyanTypography.fontFamily,
                            fontSize: 12.3,
                            height: 1.6,
                            color: BunyanColors.inkMuted,
                          ),
                          children: [
                            TextSpan(
                              text: isGuest
                                  ? 'بالنقر على «إرسال»، فإنك تنشئ حساباً في بُنيان وتوافق على '
                                  : 'بالنقر على «إرسال»، فإنك توافق على ',
                            ),
                            TextSpan(
                              text: 'شروط الاستخدام',
                              style: const TextStyle(
                                color: BunyanColors.inkPrimary,
                                decoration: TextDecoration.underline,
                                fontWeight: FontWeight.w600,
                              ),
                              recognizer: _termsRecognizer,
                            ),
                            const TextSpan(text: ' و'),
                            TextSpan(
                              text: 'سياسة الخصوصية',
                              style: const TextStyle(
                                color: BunyanColors.inkPrimary,
                                decoration: TextDecoration.underline,
                                fontWeight: FontWeight.w600,
                              ),
                              recognizer: _privacyRecognizer,
                            ),
                            const TextSpan(
                              text:
                                  '، كما توافق على استلام الردود والمكالمات أو الرسائل من بُنيان والمهني المختار بشأن طلبك.',
                            ),
                          ],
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
    );
  }
}

class _ProCircularAvatar extends StatelessWidget {
  const _ProCircularAvatar({required this.pro});

  final DirectoryProProfile pro;

  @override
  Widget build(BuildContext context) {
    if (pro.portfolioAssets.isNotEmpty) {
      return ClipOval(
        child: BunyanAssetImage(
          pro.portfolioAssets.first,
          logicalWidth: 58,
          width: 54,
          height: 54,
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => _fallbackCircle(),
        ),
      );
    }
    return _fallbackCircle();
  }

  Widget _fallbackCircle() {
    return Container(
      width: 54,
      height: 54,
      decoration: BoxDecoration(
        color: const Color(0xFFDAD8D2),
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: 2),
      ),
      alignment: Alignment.center,
      child: const Icon(
        Icons.person_rounded,
        size: 32,
        color: Colors.white,
      ),
    );
  }
}

class _CountryFlagIcon extends StatelessWidget {
  const _CountryFlagIcon({required this.code});

  final String code;

  @override
  Widget build(BuildContext context) {
    if (code == '+967') {
      return ClipRRect(
        borderRadius: BorderRadius.circular(2),
        child: Container(
          width: 24,
          height: 16,
          decoration: BoxDecoration(
            border: Border.all(color: const Color(0xFFD0CCC4), width: 0.5),
          ),
          child: const Column(
            children: [
              Expanded(child: ColoredBox(color: Color(0xFFCE1126))),
              Expanded(child: ColoredBox(color: Colors.white)),
              Expanded(child: ColoredBox(color: Color(0xFF111111))),
            ],
          ),
        ),
      );
    }
    final Color badgeColor = switch (code) {
      '+966' => const Color(0xFF006C35),
      '+971' => const Color(0xFF00732F),
      '+974' => const Color(0xFF8D1B3D),
      '+965' => const Color(0xFF007A3D),
      _ => BunyanColors.primary800,
    };
    return Container(
      width: 24,
      height: 16,
      decoration: BoxDecoration(
        color: badgeColor,
        borderRadius: BorderRadius.circular(2),
      ),
      alignment: Alignment.center,
      child: const Icon(Icons.public, size: 11, color: Colors.white),
    );
  }
}
