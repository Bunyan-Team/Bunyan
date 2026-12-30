import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';

import '../../../../data/repositories/pro_directory_repository.dart';
import '../../../../domain/models/directory_pro_profile.dart';
import '../../../../domain/models/pro_profile_draft.dart';
import '../../../../domain/models/yemen_location.dart';
import '../../../core/layout/adaptive_shell.dart';

/// نموذج الوجهة المحفوظة عندما يضغط الزائر على إجراء أو تبويب يتطلب تسجيل الدخول
/// ليعود إليها تلقائياً فور إتمام الدخول (مع فتح نموذج الطلب مباشرة عند الحاجة).
class PendingAuthIntent {
  const PendingAuthIntent({
    required this.actionLabel,
    this.categoryId,
    this.workType,
    this.governorateId,
    this.directorateId,
    this.targetProId,
    this.targetTab,
    this.openRequestComposer = false,
  });

  final String actionLabel;
  final String? categoryId;
  final String? workType;
  final String? governorateId;
  final String? directorateId;
  final String? targetProId;
  final BunyanTab? targetTab;
  final bool openRequestComposer;
}

/// حالات الملف المهني التي تحدد ظهور الأيقونة الخامسة «أعمالي» في المنتصف ومحتواها.
enum ProProfileState {
  none,
  incomplete,
  underReview,
  needsCompletion,
  verified,
}

/// خيارات سؤال «كيف تريد استخدام بُنيان؟» مرة واحدة عند التسجيل الجديد.
enum BunyanUsageChoice {
  seekingService,
  offeringServices,
}

class _SavedAccountRecord {
  const _SavedAccountRecord({
    required this.email,
    required this.fullName,
    this.countryCode = '+967',
    this.phoneNumber = '',
    required this.proState,
    required this.proDraft,
    this.adminReviewNote,
    this.linkedDirectoryProId,
  });

  final String email;
  final String fullName;
  final String countryCode;
  final String phoneNumber;
  final ProProfileState proState;
  final ProProfileDraft proDraft;
  final String? adminReviewNote;
  final String? linkedDirectoryProId;

  _SavedAccountRecord copyWith({
    String? fullName,
    String? countryCode,
    String? phoneNumber,
    ProProfileState? proState,
    ProProfileDraft? proDraft,
    String? adminReviewNote,
    bool clearAdminNote = false,
    String? linkedDirectoryProId,
  }) {
    return _SavedAccountRecord(
      email: email,
      fullName: fullName ?? this.fullName,
      countryCode: countryCode ?? this.countryCode,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      proState: proState ?? this.proState,
      proDraft: proDraft ?? this.proDraft,
      adminReviewNote:
          clearAdminNote ? null : (adminReviewNote ?? this.adminReviewNote),
      linkedDirectoryProId: linkedDirectoryProId ?? this.linkedDirectoryProId,
    );
  }

  Map<String, dynamic> toJson() => {
        'email': email,
        'fullName': fullName,
        'countryCode': countryCode,
        'phoneNumber': phoneNumber,
        'proState': proState.name,
        'adminReviewNote': adminReviewNote,
        'linkedDirectoryProId': linkedDirectoryProId,
        'proDraft': {
          'businessName': proDraft.businessName,
          'categoryId': proDraft.categoryId,
          'categoryTitle': proDraft.categoryTitle,
          'selectedServices': proDraft.selectedServices.toList(),
          'businessPhone': proDraft.businessPhone,
          'headquarters': proDraft.headquarters,
          'yearsExperience': proDraft.yearsExperience,
          'bio': proDraft.bio,
          'albums': proDraft.albums.map((a) => a.toJson()).toList(),
          'identityDocumentName': proDraft.identityDocumentName,
          'contractTemplateName': proDraft.contractTemplateName,
          'coverages': proDraft.coverages.map(
            (key, cov) => MapEntry(key, {
              'governorateId': cov.governorateId,
              'governorateName': cov.governorateName,
              'coversEntireGovernorate': cov.coversEntireGovernorate,
              'directorateIds': cov.directorateIds.toList(),
            }),
          ),
        },
      };

  factory _SavedAccountRecord.fromJson(Map<String, dynamic> json) {
    final stateName = json['proState'] as String? ?? 'none';
    final rawDraft = json['proDraft'] as Map<String, dynamic>? ?? const {};
    final rawCovs = rawDraft['coverages'] as Map<String, dynamic>? ?? const {};
    final covMap = <String, GovernorateCoverage>{};
    for (final entry in rawCovs.entries) {
      if (entry.value is Map<String, dynamic>) {
        final c = entry.value as Map<String, dynamic>;
        covMap[entry.key] = GovernorateCoverage(
          governorateId: c['governorateId'] as String? ?? entry.key,
          governorateName: c['governorateName'] as String? ?? '',
          coversEntireGovernorate:
              c['coversEntireGovernorate'] as bool? ?? false,
          directorateIds: (c['directorateIds'] as List<dynamic>? ?? const [])
              .map((e) => e.toString())
              .toSet(),
        );
      }
    }

    final parsedAlbums = (rawDraft['albums'] as List<dynamic>? ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(ProPortfolioAlbum.fromJson)
        .toList();

    final parsedDraft = ProProfileDraft(
      businessName: rawDraft['businessName'] as String? ?? '',
      categoryId: rawDraft['categoryId'] as String?,
      categoryTitle: rawDraft['categoryTitle'] as String?,
      selectedServices:
          (rawDraft['selectedServices'] as List<dynamic>? ?? const [])
              .map((e) => e.toString())
              .toSet(),
      businessPhone: rawDraft['businessPhone'] as String? ?? '',
      coverages: covMap,
      headquarters:
          (rawDraft['headquarters'] as String?)?.trim().isNotEmpty == true
              ? (rawDraft['headquarters'] as String).trim()
              : 'أمانة العاصمة',
      yearsExperience: (rawDraft['yearsExperience'] as num?)?.toInt() ?? 5,
      bio: rawDraft['bio'] as String? ?? '',
      albums: parsedAlbums,
      identityDocumentName: rawDraft['identityDocumentName'] as String?,
      contractTemplateName: rawDraft['contractTemplateName'] as String?,
    );
    final rawPhone = (json['phoneNumber'] as String? ?? '').trim();

    return _SavedAccountRecord(
      email: (json['email'] as String? ?? '').trim().toLowerCase(),
      fullName: json['fullName'] as String? ?? '',
      countryCode: (json['countryCode'] as String?)?.trim().isNotEmpty == true
          ? (json['countryCode'] as String).trim()
          : '+967',
      phoneNumber: rawPhone.isNotEmpty ? rawPhone : parsedDraft.businessPhone,
      proState: ProProfileState.values.firstWhere(
        (s) => s.name == stateName,
        orElse: () => ProProfileState.none,
      ),
      adminReviewNote: json['adminReviewNote'] as String?,
      linkedDirectoryProId: json['linkedDirectoryProId'] as String?,
      proDraft: parsedDraft,
    );
  }
}

/// مدير جلسة الحساب الموحد مع حفظ الحالة والمسودات محلياً لدعم المستخدم العائد.
class AuthSessionController extends ChangeNotifier {
  AuthSessionController({this.storageFilePath}) {
    _seedBuiltInAccounts();
    _loadFromDisk();
  }

  final String? storageFilePath;
  final Map<String, _SavedAccountRecord> _accounts = {};

  bool _isAuthenticated = false;
  bool get isAuthenticated => _isAuthenticated;

  String? _userEmail;
  String? get userEmail => _userEmail;

  String? _userFullName;
  String? get userFullName => _userFullName;

  String _userCountryCode = '+967';
  String get userCountryCode => _userCountryCode;

  String _userPhone = '';
  String get userPhone =>
      _userPhone.isNotEmpty ? _userPhone : _proDraft.businessPhone;

  ProProfileState _proProfileState = ProProfileState.none;
  ProProfileState get proProfileState => _proProfileState;

  ProProfileDraft _proDraft = const ProProfileDraft();
  ProProfileDraft get proDraft => _proDraft;

  String? _adminReviewNote;
  String? get adminReviewNote => _adminReviewNote;

  String? _linkedDirectoryProId;
  String? get linkedDirectoryProId => _linkedDirectoryProId;

  /// تظهر الأيقونة الخامسة «أعمالي» في منتصف شريط الشاشة الرئيسية فقط عند الدخول كمهني.
  bool get hasProWorkspace =>
      _isAuthenticated && _proProfileState != ProProfileState.none;

  PendingAuthIntent? _pendingIntent;
  PendingAuthIntent? get pendingIntent => _pendingIntent;

  void _seedBuiltInAccounts() {
    DirectoryProProfile? mimarPro;
    for (final p in const ProDirectoryRepository().getAllProfiles()) {
      if (p.id == 'pro_mimar_yemen') {
        mimarPro = p;
        break;
      }
    }
    // حساب مهني معتمد جاهز للتجربة والاختبار المتكامل بين المالك والمهني
    _accounts['mimar@bunyan.ye'] = _SavedAccountRecord(
      email: 'mimar@bunyan.ye',
      fullName: 'مكتب معمار اليمن للاستشارات الهندسية',
      countryCode: '+967',
      phoneNumber: '771122334',
      proState: ProProfileState.verified,
      linkedDirectoryProId: 'pro_mimar_yemen',
      proDraft: ProProfileDraft(
        businessName: 'مكتب معمار اليمن للاستشارات الهندسية',
        categoryId: 'engineering',
        categoryTitle: 'مهندسون ومكاتب هندسية',
        selectedServices: mimarPro?.servicesProvided.toSet() ??
            const {
              'تصميم خرائط ومخططات معمارية وإنشائية',
              'إشراف هندسي ومتابعة البناء في الموقع',
              'حصر كميات وحساب تكلفة البناء',
            },
        businessPhone: '771122334',
        coverages: mimarPro?.coverages ??
            const {
              'amanat_alasimah': GovernorateCoverage(
                governorateId: 'amanat_alasimah',
                governorateName: 'أمانة العاصمة',
                coversEntireGovernorate: true,
              ),
            },
        headquarters:
            mimarPro?.headquarters ?? 'أمانة العاصمة — حدة (السبعين)',
        yearsExperience: mimarPro?.yearsExperience ?? 12,
        bio: mimarPro?.bio ?? '',
        albums: mimarPro?.albums ?? const [],
        identityDocumentName: 'رخصة_مكتب_معمار_اليمن.pdf',
        contractTemplateName: 'عقد_الاستشارات_المعتمد.pdf',
      ),
    );
  }

  void _loadFromDisk() {
    if (storageFilePath == null || kIsWeb) return;
    try {
      final file = File(storageFilePath!);
      if (!file.existsSync()) return;
      final decoded = jsonDecode(file.readAsStringSync());
      if (decoded is! Map<String, dynamic>) return;

      final rawAccounts =
          decoded['accounts'] as Map<String, dynamic>? ?? const {};
      for (final entry in rawAccounts.entries) {
        if (entry.value is Map<String, dynamic>) {
          final rec = _SavedAccountRecord.fromJson(
            entry.value as Map<String, dynamic>,
          );
          if (rec.email.isNotEmpty) {
            _accounts[rec.email] = rec;
          }
        }
      }

      final activeEmail =
          (decoded['activeEmail'] as String?)?.trim().toLowerCase();
      if (activeEmail != null && _accounts.containsKey(activeEmail)) {
        final active = _accounts[activeEmail]!;
        _isAuthenticated = true;
        _userEmail = active.email;
        _userFullName = active.fullName;
        _userCountryCode = active.countryCode;
        _userPhone = active.phoneNumber;
        _proProfileState = active.proState;
        _proDraft = active.proDraft;
        _adminReviewNote = active.adminReviewNote;
        _linkedDirectoryProId = active.linkedDirectoryProId;
      }
    } catch (_) {
      // تجاهل الأخطاء غير الحرجة عند قراءة التخزين المحلي
    }
  }

  void _saveToDisk() {
    if (storageFilePath == null || kIsWeb) return;
    try {
      final file = File(storageFilePath!);
      file.parent.createSync(recursive: true);
      file.writeAsStringSync(
        jsonEncode({
          'activeEmail': _isAuthenticated ? _userEmail : null,
          'accounts': _accounts.map((k, v) => MapEntry(k, v.toJson())),
        }),
      );
    } catch (_) {
      // الحفظ المحلي اختياري ولا يعطل التشغيل
    }
  }

  void _syncActiveRecord() {
    final email = _userEmail?.trim().toLowerCase();
    if (email == null || email.isEmpty) return;
    final prev = _accounts[email];
    _accounts[email] = _SavedAccountRecord(
      email: email,
      fullName: _userFullName ?? prev?.fullName ?? 'مستخدم بُنيان',
      countryCode: _userCountryCode,
      phoneNumber: _userPhone.isNotEmpty ? _userPhone : (prev?.phoneNumber ?? ''),
      proState: _proProfileState,
      proDraft: _proDraft,
      adminReviewNote: _adminReviewNote,
      linkedDirectoryProId: _linkedDirectoryProId ?? prev?.linkedDirectoryProId,
    );
    _saveToDisk();
  }

  bool hasRegisteredAccount(String email) {
    return _accounts.containsKey(email.trim().toLowerCase());
  }

  void savePendingIntent(PendingAuthIntent intent) {
    _pendingIntent = intent;
    notifyListeners();
  }

  void clearPendingIntent() {
    if (_pendingIntent == null) return;
    _pendingIntent = null;
    notifyListeners();
  }

  /// إتمام تسجيل الدخول واستعادة الحالة والمسودة المحفوظة تلقائياً إن كان الحساب عائداً.
  PendingAuthIntent? completeSignIn({
    required String email,
    String? fullName,
    String? countryCode,
    String? phoneNumber,
    ProProfileState? proState,
    String? linkedDirectoryProId,
  }) {
    final normEmail = email.trim().toLowerCase();
    final existing = _accounts[normEmail];

    _isAuthenticated = true;
    _userEmail = normEmail;

    if (existing != null) {
      _userFullName = (fullName != null && fullName.trim().isNotEmpty)
          ? fullName.trim()
          : existing.fullName;
      _userCountryCode = (countryCode != null && countryCode.trim().isNotEmpty)
          ? countryCode.trim()
          : existing.countryCode;
      _userPhone = (phoneNumber != null && phoneNumber.trim().isNotEmpty)
          ? phoneNumber.trim()
          : existing.phoneNumber;
      _proProfileState = proState ?? existing.proState;
      _proDraft = existing.proDraft;
      _adminReviewNote = existing.adminReviewNote;
      _linkedDirectoryProId =
          linkedDirectoryProId ?? existing.linkedDirectoryProId;
    } else {
      _userFullName = (fullName != null && fullName.trim().isNotEmpty)
          ? fullName.trim()
          : 'مستخدم بُنيان';
      _userCountryCode = (countryCode != null && countryCode.trim().isNotEmpty)
          ? countryCode.trim()
          : '+967';
      _userPhone = phoneNumber?.trim() ?? '';
      _proProfileState = proState ?? ProProfileState.none;
      _proDraft = const ProProfileDraft();
      _adminReviewNote = null;
      _linkedDirectoryProId = linkedDirectoryProId;
    }

    _syncActiveRecord();
    final resolvedIntent = _pendingIntent;
    _pendingIntent = null;
    notifyListeners();
    return resolvedIntent;
  }

  /// تحديث بيانات التواصل للمستخدم المسجّل (الاسم أو رمز الدولة أو رقم الجوال).
  void updateUserContact({
    String? fullName,
    String? countryCode,
    String? phoneNumber,
  }) {
    if (!_isAuthenticated) return;
    if (fullName != null && fullName.trim().isNotEmpty) {
      _userFullName = fullName.trim();
    }
    if (countryCode != null && countryCode.trim().isNotEmpty) {
      _userCountryCode = countryCode.trim();
    }
    if (phoneNumber != null && phoneNumber.trim().isNotEmpty) {
      _userPhone = phoneNumber.trim();
    }
    _syncActiveRecord();
    notifyListeners();
  }

  void startProProfile() {
    _isAuthenticated = true;
    if (_proProfileState == ProProfileState.none) {
      _proProfileState = ProProfileState.incomplete;
    }
    _syncActiveRecord();
    notifyListeners();
  }

  /// حفظ مسودة الملف المهني محلياً دون إرسال الوثائق بعد (الحالة تبقى incomplete).
  void saveProDraft(ProProfileDraft draft) {
    _proDraft = draft;
    if (_userPhone.isEmpty && draft.businessPhone.trim().isNotEmpty) {
      _userPhone = draft.businessPhone.trim();
    }
    if (_proProfileState == ProProfileState.none) {
      _proProfileState = ProProfileState.incomplete;
    }
    _syncActiveRecord();
    notifyListeners();
  }

  /// إرسال الملف المهني مع وثائق الاعتماد وصيغة العقد للمراجعة من قِبل الإدارة.
  void submitProForReview(ProProfileDraft draft) {
    _proDraft = draft;
    if (_userPhone.isEmpty && draft.businessPhone.trim().isNotEmpty) {
      _userPhone = draft.businessPhone.trim();
    }
    _proProfileState = ProProfileState.underReview;
    _adminReviewNote = null;
    _syncActiveRecord();
    notifyListeners();
  }

  /// استخراج ملف المهني الفعّال مع دمج تعديلات النبذة والخبرة والمقر والألبومات من المسودة.
  DirectoryProProfile? resolveActiveProProfile([
    ProDirectoryRepository directoryRepo = const ProDirectoryRepository(),
  ]) {
    if (_proProfileState != ProProfileState.verified) return null;

    DirectoryProProfile? linked;
    if (_linkedDirectoryProId != null) {
      for (final p in directoryRepo.getAllProfiles()) {
        if (p.id == _linkedDirectoryProId) {
          linked = p;
          break;
        }
      }
    }

    final draft = _proDraft;
    final effectiveAlbums = draft.albums.isNotEmpty
        ? draft.albums
        : (linked?.albums ?? const <ProPortfolioAlbum>[]);
    final derivedAssets = <String>{
      for (final album in effectiveAlbums) ...album.photos,
      ...?linked?.portfolioAssets,
    }.toList();

    if (linked != null) {
      return DirectoryProProfile(
        id: linked.id,
        name: draft.businessName.trim().isNotEmpty
            ? draft.businessName.trim()
            : linked.name,
        categoryId: draft.categoryId ?? linked.categoryId,
        categoryTitle: (draft.categoryTitle?.trim().isNotEmpty ?? false)
            ? draft.categoryTitle!.trim()
            : linked.categoryTitle,
        servicesProvided: draft.selectedServices.isNotEmpty
            ? draft.selectedServices.toList()
            : linked.servicesProvided,
        headquarters: draft.headquarters.trim().isNotEmpty
            ? draft.headquarters.trim()
            : linked.headquarters,
        coverages:
            draft.coverages.isNotEmpty ? draft.coverages : linked.coverages,
        portfolioAssets: derivedAssets,
        yearsExperience: draft.yearsExperience > 0
            ? draft.yearsExperience
            : linked.yearsExperience,
        completedProjectsCount: linked.completedProjectsCount,
        bio: draft.bio.trim().isNotEmpty ? draft.bio.trim() : linked.bio,
        foundedYear: linked.foundedYear,
        albums: effectiveAlbums,
        reviews: linked.reviews,
        isVerified: true,
        rating: linked.rating,
        reviewCount: linked.reviewCount,
      );
    }

    if (draft.categoryId == null) return null;
    return DirectoryProProfile(
      id: 'pro_custom_${_userEmail ?? 'user'}',
      name: draft.businessName.trim().isNotEmpty
          ? draft.businessName.trim()
          : (_userFullName ?? 'مهني بُنيان'),
      categoryId: draft.categoryId!,
      categoryTitle: draft.categoryTitle ?? '',
      servicesProvided: draft.selectedServices.toList(),
      headquarters: draft.headquarters.trim().isNotEmpty
          ? draft.headquarters.trim()
          : 'أمانة العاصمة',
      coverages: draft.coverages,
      portfolioAssets: derivedAssets,
      yearsExperience: draft.yearsExperience,
      completedProjectsCount: 0,
      bio: draft.bio.trim(),
      albums: effectiveAlbums,
      isVerified: true,
    );
  }

  /// تسجيل ملاحظة إدارية تطلب من المهني استكمال وثيقة أو بيان قبل الاعتماد.
  void requestProCompletion(String note) {
    _proProfileState = ProProfileState.needsCompletion;
    _adminReviewNote = note;
    _syncActiveRecord();
    notifyListeners();
  }

  /// اعتماد فوري في وضع التجربة قبل ربط لوحة الإدارة في Laravel، حتى يتمكن المهني
  /// من معاينة مساحة عمله والفرص وعروض الأسعار فوراً.
  void approveProForDemo() {
    var updatedDraft = _proDraft;
    if (updatedDraft.categoryId == null) {
      updatedDraft = updatedDraft.copyWith(
        categoryId: 'engineering',
        categoryTitle: 'مهندسون ومكاتب هندسية',
      );
    }
    if (updatedDraft.businessName.trim().isEmpty) {
      updatedDraft = updatedDraft.copyWith(
        businessName: (_userFullName != null && _userFullName!.trim().isNotEmpty)
            ? _userFullName!.trim()
            : 'مكتب هندسي ومقاولات',
      );
    }
    if (updatedDraft.selectedServices.isEmpty) {
      updatedDraft = updatedDraft.copyWith(
        selectedServices: const <String>{
          'تصميم خرائط ومخططات معمارية وإنشائية',
          'إشراف هندسي ومتابعة البناء في الموقع',
        },
      );
    }
    if (updatedDraft.coverages.isEmpty) {
      updatedDraft = updatedDraft.copyWith(
        coverages: const <String, GovernorateCoverage>{
          'amanat_alasimah': GovernorateCoverage(
            governorateId: 'amanat_alasimah',
            governorateName: 'أمانة العاصمة',
            coversEntireGovernorate: true,
          ),
        },
      );
    }
    _proDraft = updatedDraft;
    _proProfileState = ProProfileState.verified;
    _adminReviewNote = null;
    _syncActiveRecord();
    notifyListeners();
  }

  void signOut() {
    _isAuthenticated = false;
    _userEmail = null;
    _userFullName = null;
    _userCountryCode = '+967';
    _userPhone = '';
    _proProfileState = ProProfileState.none;
    _proDraft = const ProProfileDraft();
    _adminReviewNote = null;
    _linkedDirectoryProId = null;
    _pendingIntent = null;
    _saveToDisk();
    notifyListeners();
  }
}
