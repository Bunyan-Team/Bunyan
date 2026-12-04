import 'package:flutter/foundation.dart';

import '../../../../data/repositories/home_repository.dart';
import '../../../../data/repositories/pro_directory_repository.dart';
import '../../../../data/repositories/yemen_locations_repository.dart';
import '../../../../data/repositories/yemeni_trades_taxonomy.dart';
import '../../../../domain/models/directory_pro_profile.dart';
import '../../../../domain/models/service_category.dart';
import '../../../../domain/models/yemen_location.dart';

/// توحيد النصوص العربية للبحث المتسامح مع الهمزات والتاء المربوطة والألف المقصورة والتشكيل.
String normalizeArabicText(String input) =>
    YemeniTradesTaxonomy.normalizeArabicSearch(input);

/// محرك حالة وفلترة وترتيب دليل المهنيين (الشاشة 06) — مطابق حرفياً لقواعد الإصدار 03:
/// 1. ترابط الفئة ونوع العمل: عند تغيير الفئة يُحفظ نوع العمل إن كان متوافقاً، وإلا يُعاد لحالته العامة مع رسالة توضيحية.
/// 2. ترابط المحافظة والمديرية: عند تغيير المحافظة يُعاد ضبط المديرية تلقائياً.
/// 3. مطابقة الموقع بنطاق الخدمة المعلن في الملف (وليس بمقر المكتب فقط).
/// 4. ترتيب المؤهلين حسب الملاءمة وتوليد «أسباب الظهور» من بيانات الملف الفعلية.
/// 5. حفظ الاختيارات عند الرجوع من ملف مهني، أو عند حدوث خطأ تحميل مع إجراء «حاول مرة أخرى».
class ProDirectoryViewModel extends ChangeNotifier {
  ProDirectoryViewModel({
    ProDirectoryRepository? directoryRepository,
    HomeRepository? homeRepository,
    YemenLocationsRepository? locationsRepository,
    DirectoryFilterState initialFilter = const DirectoryFilterState(),
  })  : _directoryRepository =
            directoryRepository ?? const ProDirectoryRepository(),
        _homeRepository = homeRepository ?? const HomeRepository(),
        _locationsRepository =
            locationsRepository ?? const YemenLocationsRepository(),
        _filter = initialFilter;

  final ProDirectoryRepository _directoryRepository;
  final HomeRepository _homeRepository;
  final YemenLocationsRepository _locationsRepository;

  DirectoryFilterState _filter;
  DirectoryFilterState get filter => _filter;

  bool _hasLoadError = false;
  bool get hasLoadError => _hasLoadError;

  String? _filterAdjustmentBanner;
  String? get filterAdjustmentBanner => _filterAdjustmentBanner;

  List<RankedDirectoryPro>? _cachedRankedResults;

  @override
  void notifyListeners() {
    _cachedRankedResults = null;
    super.notifyListeners();
  }

  List<ServiceCategory> get categories => _homeRepository.getCategories();
  List<Governorate> get governorates => _locationsRepository.getGovernorates();

  /// أنواع العمل المتاحة بحسب الفئة المختارة حالياً (أو جميع الأنواع إن لم تُحدد فئة).
  List<String> get availableWorkTypes =>
      _homeRepository.getWorkTypes(categoryId: _filter.categoryId);

  Governorate? get selectedGovernorate {
    final govId = _filter.governorateId;
    if (govId == null) return null;
    for (final g in governorates) {
      if (g.id == govId) return g;
    }
    return null;
  }

  Directorate? get selectedDirectorate {
    final gov = selectedGovernorate;
    final dirId = _filter.directorateId;
    if (gov == null || dirId == null) return null;
    for (final d in gov.directorates) {
      if (d.id == dirId) return d;
    }
    return null;
  }

  ServiceCategory? get selectedCategory {
    final catId = _filter.categoryId;
    if (catId == null) return null;
    for (final c in categories) {
      if (c.id == catId) return c;
    }
    return null;
  }

  void dismissAdjustmentBanner() {
    if (_filterAdjustmentBanner == null) return;
    _filterAdjustmentBanner = null;
    notifyListeners();
  }

  /// تهيئة الدليل عند فتحه من بطاقة فئة في «استكشف» أو من شريط البحث العام.
  void enterDirectory({
    String? categoryId,
    String? initialWorkType,
    bool preserveExistingIfNonePassed = false,
  }) {
    _hasLoadError = false;
    _filterAdjustmentBanner = null;
    if (preserveExistingIfNonePassed &&
        categoryId == null &&
        initialWorkType == null) {
      notifyListeners();
      return;
    }
    _filter = DirectoryFilterState(
      categoryId: categoryId,
      workType: initialWorkType,
    );
    notifyListeners();
  }

  /// فتح الدليل مع تعبئة البحث أو التخصص أو الفئة مباشرة من شاشة «ابحث في بُنيان».
  void enterDirectoryWithSearch({
    String query = '',
    String? categoryId,
    String? workType,
  }) {
    _hasLoadError = false;
    _filterAdjustmentBanner = null;
    _filter = DirectoryFilterState(
      searchQuery: query.trim(),
      categoryId: categoryId,
      workType: workType,
    );
    notifyListeners();
  }

  void setSearchQuery(String query) {
    _filter = _filter.copyWith(searchQuery: query);
    notifyListeners();
  }

  /// تطبيق فلتر الموقع (المحافظة + المديرية التابعة لها).
  void applyLocation({String? governorateId, String? directorateId}) {
    _filterAdjustmentBanner = null;
    if (governorateId == null) {
      _filter = _filter.copyWith(
        clearGovernorate: true,
        clearDirectorate: true,
      );
    } else {
      _filter = DirectoryFilterState(
        searchQuery: _filter.searchQuery,
        governorateId: governorateId,
        directorateId: directorateId,
        categoryId: _filter.categoryId,
        workType: _filter.workType,
        verifiedOnly: _filter.verifiedOnly,
        minRating: _filter.minRating,
        withPortfolioOnly: _filter.withPortfolioOnly,
      );
    }
    notifyListeners();
  }

  /// توسيع البحث ليشمل كامل المحافظة الحالية (إجراء «ابحث في كل أمانة العاصمة» عند خلو مديرية).
  void expandToEntireGovernorate() {
    if (_filter.governorateId == null) return;
    _filterAdjustmentBanner = null;
    _filter = _filter.copyWith(clearDirectorate: true);
    notifyListeners();
  }

  /// تطبيق الفئة المهنية مع فحص توافق «نوع العمل» المختار مسبقاً وفق الإصدار 03 (الصفحة 9).
  void applyCategory(String? categoryId) {
    _filterAdjustmentBanner = null;
    if (categoryId == null) {
      _filter = _filter.copyWith(clearCategory: true);
      notifyListeners();
      return;
    }

    final currentWorkType = _filter.workType;
    final allowedForNewCategory =
        _homeRepository.getWorkTypes(categoryId: categoryId);
    final shouldResetWorkType = currentWorkType != null &&
        !allowedForNewCategory.contains(currentWorkType);

    final newCatTitle = categories
        .firstWhere(
          (c) => c.id == categoryId,
          orElse: () => categories.first,
        )
        .title;

    _filter = _filter.copyWith(
      categoryId: categoryId,
      clearWorkType: shouldResetWorkType,
    );

    if (shouldResetWorkType) {
      _filterAdjustmentBanner =
          'تمت إعادة ضبط «نوع العمل» لعرض الخدمات المتوافقة مع فئة «$newCatTitle».';
    }
    notifyListeners();
  }

  void applyWorkType(String? workType) {
    _filterAdjustmentBanner = null;
    if (workType == null || workType.isEmpty) {
      _filter = _filter.copyWith(clearWorkType: true);
    } else {
      _filter = _filter.copyWith(workType: workType);
    }
    notifyListeners();
  }

  void applyAllFilters(DirectoryFilterState nextState) {
    _filterAdjustmentBanner = null;
    // التحقق من توافق نوع العمل مع الفئة في حال تغيرت الفئة من داخل «كل الفلاتر»
    if (nextState.categoryId != null && nextState.workType != null) {
      final allowed =
          _homeRepository.getWorkTypes(categoryId: nextState.categoryId);
      if (!allowed.contains(nextState.workType)) {
        final newCatTitle = categories
            .firstWhere((c) => c.id == nextState.categoryId)
            .title;
        _filter = nextState.copyWith(clearWorkType: true);
        _filterAdjustmentBanner =
            'تمت إعادة ضبط «نوع العمل» لعرض الخدمات المتوافقة مع فئة «$newCatTitle».';
        notifyListeners();
        return;
      }
    }
    _filter = nextState;
    notifyListeners();
  }

  void resetAllFilters() {
    _filterAdjustmentBanner = null;
    _filter = const DirectoryFilterState();
    notifyListeners();
  }

  void clearEverything() {
    _filterAdjustmentBanner = null;
    _filter = const DirectoryFilterState();
    notifyListeners();
  }

  /// محاكاة وإصلاح حالة تعذر التحميل مع الحفاظ التام على الفلاتر المختارة (الصفحة 9).
  void triggerSimulatedNetworkError() {
    _hasLoadError = true;
    notifyListeners();
  }

  void retryLoading() {
    _hasLoadError = false;
    notifyListeners();
  }

  static String _formatCompletedProjects(int count) {
    if (count <= 0) return 'جديد على بُنيان';
    if (count == 1) return 'مشروع منجز على بُنيان';
    if (count == 2) return 'مشروعان منجزان على بُنيان';
    if (count <= 10) return '$count مشاريع منجزة على بُنيان';
    return '$count مشروعاً منجزاً على بُنيان';
  }

  static String _formatExperience(int years) {
    if (years <= 2) return 'خبرة سنتين';
    if (years <= 10) return 'خبرة $years سنوات';
    return 'خبرة $years سنة';
  }

  /// قائمة المهنيين المؤهلين مرتّبين حسب الملاءمة وفق قواعد الإصدار 03 (الصفحتان 8 و 9).
  List<RankedDirectoryPro> get rankedResults {
    final cached = _cachedRankedResults;
    if (cached != null) return cached;

    final all = _directoryRepository.getAllProfiles();
    final q = _filter.searchQuery.trim();
    final gov = selectedGovernorate;
    final dir = selectedDirectorate;

    final matched = <RankedDirectoryPro>[];

    for (final pro in all) {
      // 1. فلتر الموقع الجغرافي (يقابل نطاق التغطية المعلن في الملف)
      if (!pro.matchesLocation(
        governorateId: _filter.governorateId,
        directorateId: _filter.directorateId,
      )) {
        continue;
      }

      // 2. فلتر الفئة المهنية
      if (_filter.categoryId != null && pro.categoryId != _filter.categoryId) {
        continue;
      }

      // 3. فلتر نوع العمل التفصيلي
      if (_filter.hasWorkType &&
          !pro.servicesProvided.contains(_filter.workType)) {
        continue;
      }

      // 4. الفلاتر الإضافية من لوحة «كل الفلاتر»
      if (_filter.verifiedOnly && !pro.isVerified) {
        continue;
      }
      if (_filter.minRating != null &&
          (pro.rating == null || pro.rating! < _filter.minRating!)) {
        continue;
      }
      if (_filter.withPortfolioOnly && !pro.hasPortfolio) {
        continue;
      }

      // 5. البحث النصي الحر الداعم للفصحى والعامية اليمنية و«ال» التعريف وتوحيد الهمزات
      var queryScore = 0;
      String? matchedServiceFromQuery;
      if (q.isNotEmpty) {
        final queryEval = YemeniTradesTaxonomy.evaluateProForQuery(pro, q);
        if (queryEval == null) {
          continue;
        }
        queryScore = queryEval.score;
        matchedServiceFromQuery = queryEval.matchedServiceTitle;
      }

      // حساب درجة الملاءمة الجغرافية (إظهار المعلومة الحاسمة التي اختارها المالك أولاً بدون قطع)
      final reasons = <String>[];
      var score = queryScore;

      if (dir != null) {
        final cov = pro.coverages[gov!.id]!;
        if (cov.directorateIds.contains(dir.id)) {
          score += 35;
        } else if (cov.coversEntireGovernorate) {
          score += 30;
        }
      } else if (gov != null) {
        final cov = pro.coverages[gov.id]!;
        score += cov.coversEntireGovernorate ? 25 : 20;
      }

      // الشريحة الأولى: سجل الإنجاز الفعلي على بُنيان (مطابق لـ X Hires on Houzz في H04)
      if (pro.completedProjectsCount > 0) {
        reasons.add(_formatCompletedProjects(pro.completedProjectsCount));
      } else {
        reasons.add('انضم حديثاً إلى بُنيان');
      }

      // الشريحة الثانية: الخدمة المطابقة عند الفلترة بنوع العمل، أو سنوات الخبرة المعتمدة
      if (_filter.hasWorkType) {
        reasons.add(_filter.workType!);
        score += 40;
      } else {
        reasons.add(_formatExperience(pro.yearsExperience));
      }

      if (pro.hasPortfolio) {
        score += 22;
      } else {
        score += 5;
      }

      if (pro.isVerified) {
        score += 15;
      }
      if (pro.rating != null) {
        score += (pro.rating! * 2).round();
      }

      final decisiveCoverage = dir != null
          ? 'يخدم مديرية ${dir.name}'
          : gov != null
              ? (pro.coverages[gov.id]?.coversEntireGovernorate ?? false)
                  ? 'يخدم كامل ${gov.name}'
                  : 'يخدم ${gov.name}'
              : _locationsRepository.formatCoverageSummary(pro.coverages);

      final highlightedWork = _filter.hasWorkType
          ? _filter.workType
          : matchedServiceFromQuery;
      String? explanation;
      if (highlightedWork != null && dir != null) {
        explanation = 'يقدّم $highlightedWork ويخدم مديرية ${dir.name}';
      } else if (highlightedWork != null && gov != null) {
        explanation = 'يقدّم $highlightedWork ويخدم ${gov.name}';
      } else if (highlightedWork != null) {
        explanation = 'يقدّم $highlightedWork';
      } else if (dir != null) {
        explanation = 'يخدم منطقة مشروعك (${dir.name})';
      }

      matched.add(
        RankedDirectoryPro(
          profile: pro,
          matchReasons: reasons,
          coverageSummary: decisiveCoverage,
          relevanceScore: score,
          matchExplanation: explanation,
        ),
      );
    }

    matched.sort((a, b) {
      final byScore = b.relevanceScore.compareTo(a.relevanceScore);
      if (byScore != 0) return byScore;
      return b.profile.reviewCount.compareTo(a.profile.reviewCount);
    });

    final frozen = List<RankedDirectoryPro>.unmodifiable(matched);
    _cachedRankedResults = frozen;
    return frozen;
  }
}

