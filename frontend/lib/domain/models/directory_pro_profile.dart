import 'yemen_location.dart';

/// ألبوم مشروع منفّذ ضمن معرض أعمال المهني في الملف العام (الشاشة 07 — مطابق لبطاقات Projects في Houzz 20-280).
class ProPortfolioAlbum {
  const ProPortfolioAlbum({
    required this.id,
    required this.title,
    required this.locationLabel,
    required this.workType,
    required this.photos,
    required this.declaredPhotoCount,
    required this.summary,
  });

  final String id;
  final String title;
  final String locationLabel;
  final String workType;
  final List<String> photos;
  final int declaredPhotoCount;
  final String summary;

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'locationLabel': locationLabel,
        'workType': workType,
        'photos': photos,
        'declaredPhotoCount': declaredPhotoCount,
        'summary': summary,
      };

  factory ProPortfolioAlbum.fromJson(Map<String, dynamic> json) {
    final rawPhotos = json['photos'] as List<dynamic>? ?? const [];
    final photos = rawPhotos.map((e) => e.toString()).toList();
    return ProPortfolioAlbum(
      id: json['id'] as String? ?? '',
      title: json['title'] as String? ?? '',
      locationLabel: json['locationLabel'] as String? ?? '',
      workType: json['workType'] as String? ?? '',
      photos: photos,
      declaredPhotoCount:
          (json['declaredPhotoCount'] as num?)?.toInt() ?? photos.length,
      summary: json['summary'] as String? ?? '',
    );
  }
}

/// مراجعة عميل حقيقية مرتبطة بمشروع منجز عبر المنصة مع ردّ المهني الاختياري (مطابق للقطتَي Houzz 40-200 و 45-672).
class ProClientReview {
  const ProClientReview({
    required this.id,
    required this.clientName,
    required this.projectContext,
    required this.rating,
    required this.dateLabel,
    required this.comment,
    this.proReply,
    this.proReplyDate,
  });

  final String id;
  final String clientName;
  final String projectContext;
  final double rating;
  final String dateLabel;
  final String comment;
  final String? proReply;
  final String? proReplyDate;
}

/// نموذج ملف المهني الكامل في الدليل العام والملف التفصيلي (الشاشة 06 والشاشة 07)
/// مبني بدقة على الإصدار 03 (الصفحات 8–10 و 13–14).
class DirectoryProProfile {
  const DirectoryProProfile({
    required this.id,
    required this.name,
    required this.categoryId,
    required this.categoryTitle,
    required this.servicesProvided,
    required this.headquarters,
    required this.coverages,
    required this.portfolioAssets,
    required this.yearsExperience,
    required this.completedProjectsCount,
    required this.bio,
    this.foundedYear,
    this.albums = const <ProPortfolioAlbum>[],
    this.reviews = const <ProClientReview>[],
    this.isVerified = true,
    this.rating,
    this.reviewCount = 0,
  });

  final String id;
  final String name;
  final String categoryId;
  final String categoryTitle;
  final List<String> servicesProvided;
  final String headquarters;
  final Map<String, GovernorateCoverage> coverages;
  final List<String> portfolioAssets;
  final int yearsExperience;
  final int completedProjectsCount;
  final String bio;
  final int? foundedYear;
  final List<ProPortfolioAlbum> albums;
  final List<ProClientReview> reviews;
  final bool isVerified;
  final double? rating;
  final int reviewCount;

  bool get hasPortfolio => portfolioAssets.isNotEmpty || albums.isNotEmpty;
  bool get hasReviews => rating != null && reviewCount > 0;

  /// التحقق مما إذا كان المهني يغطي الموقع المطلوب (محافظة فقط، أو محافظة + مديرية)
  /// وفق قاعدة الإصدار 03 (الصفحة 8).
  bool matchesLocation({
    String? governorateId,
    String? directorateId,
  }) {
    if (governorateId == null) return true;
    final cov = coverages[governorateId];
    if (cov == null || !cov.isNotEmpty) return false;
    if (directorateId == null) return true;
    return cov.coversEntireGovernorate ||
        cov.directorateIds.contains(directorateId);
  }
}

/// حالة الفلاتر المطبّقة على دليل المهنيين (الشاشة 06).
class DirectoryFilterState {
  const DirectoryFilterState({
    this.searchQuery = '',
    this.governorateId,
    this.directorateId,
    this.categoryId,
    this.workType,
    this.verifiedOnly = false,
    this.minRating,
    this.withPortfolioOnly = false,
  });

  final String searchQuery;
  final String? governorateId;
  final String? directorateId;
  final String? categoryId;
  final String? workType;
  final bool verifiedOnly;
  final double? minRating;
  final bool withPortfolioOnly;

  bool get hasLocation => governorateId != null;
  bool get hasCategory => categoryId != null;
  bool get hasWorkType => workType != null && workType!.isNotEmpty;
  bool get hasExtraFilters =>
      verifiedOnly || minRating != null || withPortfolioOnly;

  int get activeFilterCount {
    var count = 0;
    if (governorateId != null) count++;
    if (directorateId != null) count++;
    if (categoryId != null) count++;
    if (hasWorkType) count++;
    if (verifiedOnly) count++;
    if (minRating != null) count++;
    if (withPortfolioOnly) count++;
    return count;
  }

  bool get hasAnyFilter =>
      activeFilterCount > 0 || searchQuery.trim().isNotEmpty;

  DirectoryFilterState copyWith({
    String? searchQuery,
    String? governorateId,
    bool clearGovernorate = false,
    String? directorateId,
    bool clearDirectorate = false,
    String? categoryId,
    bool clearCategory = false,
    String? workType,
    bool clearWorkType = false,
    bool? verifiedOnly,
    double? minRating,
    bool clearMinRating = false,
    bool? withPortfolioOnly,
  }) {
    return DirectoryFilterState(
      searchQuery: searchQuery ?? this.searchQuery,
      governorateId:
          clearGovernorate ? null : (governorateId ?? this.governorateId),
      directorateId: (clearGovernorate || clearDirectorate)
          ? null
          : (directorateId ?? this.directorateId),
      categoryId: clearCategory ? null : (categoryId ?? this.categoryId),
      workType: clearWorkType ? null : (workType ?? this.workType),
      verifiedOnly: verifiedOnly ?? this.verifiedOnly,
      minRating: clearMinRating ? null : (minRating ?? this.minRating),
      withPortfolioOnly: withPortfolioOnly ?? this.withPortfolioOnly,
    );
  }
}

/// نتيجة مهني مؤهل مع أسباب الظهور الديناميكية المستنتجة من بيانات ملفه والفلاتر النشطة.
class RankedDirectoryPro {
  const RankedDirectoryPro({
    required this.profile,
    required this.matchReasons,
    required this.coverageSummary,
    required this.relevanceScore,
    this.matchExplanation,
  });

  final DirectoryProProfile profile;
  final List<String> matchReasons;
  final String coverageSummary;
  final int relevanceScore;
  final String? matchExplanation;
}
