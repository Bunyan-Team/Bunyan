import '../../domain/models/directory_pro_profile.dart';
import '../../domain/models/service_category.dart';
import '../../domain/models/yemen_location.dart';
import 'yemen_locations_repository.dart';

/// تعريف نوع عمل / مهنة في السوق اليمني مع المسمى الواضح، الشرح العامي، والمرادفات البحثية.
class WorkTypeTaxonomyEntry {
  const WorkTypeTaxonomyEntry({
    required this.categoryId,
    required this.title,
    required this.colloquialHint,
    required this.keywords,
  });

  final String categoryId;
  final String title;
  final String colloquialHint;
  final List<String> keywords;
}

class _CategoryTaxonomyMeta {
  const _CategoryTaxonomyMeta({
    required this.category,
    required this.aliases,
  });

  final ServiceCategory category;
  final List<String> aliases;
}

class _CachedProSearchIndex {
  const _CachedProSearchIndex({
    required this.normName,
    required this.normCat,
    required this.normLocations,
    required this.normAlbums,
    required this.normBioAndReviews,
    required this.serviceTexts,
    required this.allText,
  });

  final String normName;
  final String normCat;
  final String normLocations;
  final String normAlbums;
  final String normBioAndReviews;
  final List<({String title, String primary, String hints})> serviceTexts;
  final String allText;
}

/// قاموس وتصنيف المهن والأعمال الإنشائية في اليمن (الفصحى الواضحة + العامية اليمنية الدارجة).
/// يخدم الرئيسية، الدليل، البحث الحر، الفلاتر، وتجهيز ملف المهني وطلبات الخدمة.
class YemeniTradesTaxonomy {
  const YemeniTradesTaxonomy._();

  static final Map<String, _CachedProSearchIndex> _searchIndexCache =
      <String, _CachedProSearchIndex>{};

  static Map<String, Governorate>? _govMapCache;
  static Map<String, Governorate> get _govMap {
    return _govMapCache ??= {
      for (final g in const YemenLocationsRepository().getGovernorates())
        g.id: g,
    };
  }

  static _CachedProSearchIndex _indexForPro(DirectoryProProfile pro) {
    final existing = _searchIndexCache[pro.id];
    if (existing != null) return existing;

    final locationNames = <String>[pro.headquarters];
    final govMap = _govMap;
    for (final cov in pro.coverages.values) {
      if (!cov.isNotEmpty) continue;
      locationNames.add(cov.governorateName);
      final gov = govMap[cov.governorateId];
      if (gov != null) {
        if (cov.coversEntireGovernorate) {
          for (final d in gov.directorates) {
            locationNames.add(d.name);
          }
        } else {
          for (final d in gov.directorates) {
            if (cov.directorateIds.contains(d.id)) {
              locationNames.add(d.name);
            }
          }
        }
      }
    }

    final normName = normalizeArabicSearch(pro.name);
    final normCat = normalizeArabicSearch(
      '${pro.categoryTitle} ${getAliasesForCategory(pro.categoryId).join(' ')}',
    );
    final normLocations = normalizeArabicSearch(locationNames.join(' '));
    final normAlbums = normalizeArabicSearch(
      pro.albums
          .map((a) => '${a.title} ${a.locationLabel} ${a.workType} ${a.summary}')
          .join(' '),
    );
    final normBioAndReviews = normalizeArabicSearch(
      '${pro.bio} '
      '${pro.reviews.map((r) => '${r.projectContext} ${r.comment} ${r.proReply ?? ''}').join(' ')}',
    );

    final serviceTexts = <({String title, String primary, String hints})>[];
    for (final srv in pro.servicesProvided) {
      final entry = findEntryByTitle(srv);
      final primary = normalizeArabicSearch(
        '$srv ${entry?.keywords.join(' ') ?? ''}',
      );
      final hints = normalizeArabicSearch(entry?.colloquialHint ?? '');
      serviceTexts.add((title: srv, primary: primary, hints: hints));
    }

    final everything = StringBuffer()
      ..write(normName)
      ..write(' ')
      ..write(normCat)
      ..write(' ')
      ..write(normLocations)
      ..write(' ')
      ..write(normAlbums)
      ..write(' ')
      ..write(normBioAndReviews);
    for (final s in serviceTexts) {
      everything
        ..write(' ')
        ..write(s.primary)
        ..write(' ')
        ..write(s.hints);
    }

    final built = _CachedProSearchIndex(
      normName: normName,
      normCat: normCat,
      normLocations: normLocations,
      normAlbums: normAlbums,
      normBioAndReviews: normBioAndReviews,
      serviceTexts: serviceTexts,
      allText: everything.toString(),
    );
    _searchIndexCache[pro.id] = built;
    return built;
  }

  /// توحيد النص العربي للبحث المتسامح مع اختلاف الهمزات والتاء المربوطة والتشكيل.
  static String normalizeArabicSearch(String input) {
    final noDiacritics = input.replaceAll(
      RegExp(r'[\u064B-\u065F\u0670\u0640]'),
      '',
    );
    return noDiacritics
        .replaceAll(RegExp(r'[أإآٱ]'), 'ا')
        .replaceAll('ة', 'ه')
        .replaceAll('ى', 'ي')
        .replaceAll('ؤ', 'و')
        .replaceAll('ئ', 'ي')
        .replaceAll(RegExp(r'[^\w\u0600-\u06FF\s]'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim()
        .toLowerCase();
  }

  /// إزالة «ال» التعريف من الكلمات الطويلة حتى يطابق البحث بـ «السباك» كلمة «سباك» وهكذا.
  static String stripDefiniteArticle(String normalizedToken) {
    if (normalizedToken.startsWith('ال') && normalizedToken.length >= 4) {
      return normalizedToken.substring(2);
    }
    return normalizedToken;
  }

  static List<String> _tokenize(String normalized) {
    return normalized
        .split(' ')
        .where((t) => t.trim().length >= 2)
        .toList();
  }

  static bool _matchesNormalized(String normHaystack, String normToken) {
    if (normToken.isEmpty) return true;
    if (normHaystack.contains(normToken)) return true;
    final stripped = stripDefiniteArticle(normToken);
    if (stripped != normToken && stripped.length >= 2) {
      final words = normHaystack.split(' ');
      for (final w in words) {
        final strippedWord = stripDefiniteArticle(w);
        if (strippedWord.contains(stripped) || w.contains(stripped)) {
          return true;
        }
      }
    }
    return false;
  }

  static bool _matchesAllTokens(String normHaystack, List<String> tokens) {
    if (tokens.isEmpty) return true;
    for (final t in tokens) {
      if (!_matchesNormalized(normHaystack, t)) {
        return false;
      }
    }
    return true;
  }

  static const List<_CategoryTaxonomyMeta> _categoryMetas = [
    _CategoryTaxonomyMeta(
      category: ServiceCategory(
        id: 'engineering',
        title: 'مهندسون ومكاتب هندسية',
        subtitle:
            'تصميم خرائط، إشراف بناء، مسّاح أراضي، حصر كميات وفحص مباني',
        imageAsset: 'assets/images/cat_engineering.jpg',
        proCount: 42,
      ),
      aliases: [
        'مهندس',
        'مهندسين',
        'مهندسون',
        'هندسة',
        'مكتب هندسي',
        'مكاتب هندسية',
        'استشارات هندسية',
        'مصمم',
      ],
    ),
    _CategoryTaxonomyMeta(
      category: ServiceCategory(
        id: 'contracting',
        title: 'مقاولون وشركات بناء',
        subtitle:
            'بناء عظم، تسليم مفتاح، عزل أسطح، ترميم وتعلية، وحفر قواعد',
        imageAsset: 'assets/images/cat_contracting.jpg',
        proCount: 65,
      ),
      aliases: [
        'مقاول',
        'مقاولين',
        'مقاولون',
        'مقاولات',
        'شركة مقاولات',
        'شركات بناء',
        'مؤسسة مقاولات',
        'عمارة',
        'بناء',
      ],
    ),
    _CategoryTaxonomyMeta(
      category: ServiceCategory(
        id: 'craftsmen',
        title: 'معلمون وحرفيون',
        subtitle:
            'سباك، كهربائي، مليّس، مبلّط، رنّاق، موقّص حجر، نجّار، حدّاد، ألمنيوم وجبس',
        imageAsset: 'assets/images/cat_craftsmen.jpg',
        proCount: 83,
      ),
      aliases: [
        'معلم',
        'معلمين',
        'معلمون',
        'حرفي',
        'حرفيون',
        'حرفيين',
        'أسطى',
        'اسطى',
        'فني',
        'صنايعي',
        'عمال بناء',
      ],
    ),
    _CategoryTaxonomyMeta(
      category: ServiceCategory(
        id: 'materials',
        title: 'مواد البناء والتوريد',
        subtitle:
            'حديد، إسمنت، حجر، بلك وبردين، نيس وكري، أخشاب، سباكة وكهرباء ورنج',
        imageAsset: 'assets/images/cat_materials.jpg',
        proCount: 37,
      ),
      aliases: [
        'مورد',
        'موردين',
        'توريد مواد',
        'مواد بناء',
        'مواد البناء',
        'محل مواد',
        'مغلق',
        'تاجر مواد',
        'قلابات',
      ],
    ),
  ];

  static const List<WorkTypeTaxonomyEntry> workTypeEntries = [
    // 1) مهندسون ومكاتب هندسية (6)
    WorkTypeTaxonomyEntry(
      categoryId: 'engineering',
      title: 'تصميم خرائط ومخططات معمارية وإنشائية',
      colloquialHint:
          'خريطة بيت، توزيع غرف، واجهات 3D، تسليح القواعد والأعمدة',
      keywords: [
        'تصميم مخططات معمارية وإنشائية',
        'خريطة',
        'خرائط',
        'مخطط',
        'مخططات',
        'كروكي',
        'توزيع غرف',
        'مهندس معماري',
        'مهندس مدني',
        'مهندس إنشائي',
        'تصميم بيت',
        'واجهات 3D',
      ],
    ),
    WorkTypeTaxonomyEntry(
      categoryId: 'engineering',
      title: 'إشراف هندسي ومتابعة البناء في الموقع',
      colloquialHint:
          'مهندس مشرف، استلام الحديد والصبة، وتقارير مصوّرة للمغتربين',
      keywords: [
        'إشراف هندسي ميداني على التنفيذ',
        'مهندس مشرف',
        'اشراف',
        'إشراف',
        'استلام حديد',
        'استلام صبة',
        'متابعة بناء',
        'مغترب',
        'تقارير مصورة',
      ],
    ),
    WorkTypeTaxonomyEntry(
      categoryId: 'engineering',
      title: 'مسّاح أراضي وتمساح وتحديد الحدود (باللبنة والمتر)',
      colloquialHint:
          'قياس وتمساح أرض، لبنة عشاري وذماري، إسقاط قواعد وبصيرة',
      keywords: [
        'مساح',
        'تمساح',
        'مساحة',
        'لبنة',
        'لبن',
        'عشاري',
        'ذماري',
        'بصيرة',
        'تحديد حدود',
        'اسقاط قواعد',
        'توقيع قواعد',
        'رفع مساحي',
        'فصل أراضي',
        'قسمة أرض',
      ],
    ),
    WorkTypeTaxonomyEntry(
      categoryId: 'engineering',
      title: 'حصر كميات وحساب تكلفة البناء',
      colloquialHint:
          'كم يكلف البناء، جدول كميات الحديد والإسمنت والبلك والمصنعية',
      keywords: [
        'حصر كميات ومواصفات فنية',
        'كم يكلف',
        'حساب تكلفة',
        'تكلفة البناء',
        'جدول كميات',
        'مقايسة',
        'تثمين',
        'تسعير بناء',
      ],
    ),
    WorkTypeTaxonomyEntry(
      categoryId: 'engineering',
      title: 'فحص مبنى جاهز أو قديم قبل الشراء أو التعلية',
      colloquialHint:
          'كشف تشققات وهبوط، وفحص الأعمدة والأساسات لتحمّل دور إضافي',
      keywords: [
        'فحص وتقييم هندسي لمبنى قائم',
        'فحص بيت',
        'فحص مبنى',
        'تشققات',
        'تصدعات',
        'هبوط',
        'تقرير سلامة',
        'قبل الشراء',
        'تحمل دور',
      ],
    ),
    WorkTypeTaxonomyEntry(
      categoryId: 'engineering',
      title: 'تصميم داخلي وديكور وتنسيق مجالس وواجهات',
      colloquialHint:
          'ديكور مجالس يمنية وصالات، ديوان، وتوزيع إنارة وأثاث',
      keywords: [
        'مهندس ديكور',
        'تصميم داخلي',
        'مجالس',
        'ديوان',
        'ديكور مجلس',
        'تأثيث',
        'تصميم واجهة',
      ],
    ),

    // 2) مقاولون وشركات بناء (7)
    WorkTypeTaxonomyEntry(
      categoryId: 'contracting',
      title: 'مقاول بناء عظم (قواعد وأعمدة وأسقف)',
      colloquialHint:
          'تنفيذ هيكل خرساني، قواعد وميدة ورقاب وأعمدة وسقف هوردي أو عادي',
      keywords: [
        'بناء عظم',
        'مقاول عظم',
        'هيكل خرساني',
        'قواعد',
        'ميدة',
        'رقاب',
        'أعمدة',
        'عمدان',
        'هوردي',
        'صبة',
        'صب خرسانة',
        'مصنعية',
        'عمل يد',
      ],
    ),
    WorkTypeTaxonomyEntry(
      categoryId: 'contracting',
      title: 'مقاول تسليم مفتاح (بناء كامل مع التشطيب)',
      colloquialHint:
          'بناء بيت أو فيلا أو عمارة كاملة شاملة المواد والمصنعية',
      keywords: [
        'بناء عظم أو تسليم مفتاح',
        'تسليم مفتاح',
        'شامل المواد',
        'بناء كامل',
        'بناء فيلا',
        'بناء بيت',
        'بناء عمارة',
      ],
    ),
    WorkTypeTaxonomyEntry(
      categoryId: 'contracting',
      title: 'عزل أسطح وخزانات وإصلاح تسربات المياه',
      colloquialHint:
          'منع تسريب وخرير السطح والرطوبة، زفتة ورولات بيتومين وفوم',
      keywords: [
        'إصلاح تسربات الأسطح والعزل المائي',
        'عزل مائي',
        'عزل حراري',
        'عزل أسطح',
        'تسرب',
        'تسريب',
        'خرير',
        'نشع',
        'رطوبة',
        'زفتة',
        'طربال',
        'رولات',
        'بيتومين',
        'فوم',
        'عزل خزان',
      ],
    ),
    WorkTypeTaxonomyEntry(
      categoryId: 'contracting',
      title: 'ترميم بيوت وبناء ملحق أو دور إضافي (تعلية وطيرمانة)',
      colloquialHint:
          'تجديد بيت قديم، توسعة، بناء طيرمانة أو دور ثاني وتدعيم',
      keywords: [
        'ترميم وتوسعة مبنى سكني',
        'ترميم',
        'تجديد',
        'توسعة',
        'تعلية',
        'ملحق',
        'طيرمانة',
        'طيرمانه',
        'منظر علوي',
        'دور ثاني',
        'تدعيم',
      ],
    ),
    WorkTypeTaxonomyEntry(
      categoryId: 'contracting',
      title: 'تشطيبات كاملة للشقق والفلل والواجهات',
      colloquialHint:
          'مقاول تشطيب متكامل داخلي وخارجي من العظم حتى السكن',
      keywords: [
        'تشطيبات متكاملة للواجهات والداخل',
        'مقاول تشطيب',
        'تشطيب شقة',
        'تشطيب فيلا',
        'تشطيب واجهة',
        'تشطيب كامل',
      ],
    ),
    WorkTypeTaxonomyEntry(
      categoryId: 'contracting',
      title: 'حفر قواعد وبيارات وتكسير صخر وردم (بوكلين وكمبريسر)',
      colloquialHint:
          'حفر أساسات وخزانات أرضية وبيارات، بوكلين وكمبريسر وشيول ودفان',
      keywords: [
        'حفر',
        'حفريات',
        'بوكلين',
        'بكلين',
        'كمبريسر',
        'تكسير صخر',
        'حفر صخر',
        'شيول',
        'بيارة',
        'ردم',
        'دفان',
      ],
    ),
    WorkTypeTaxonomyEntry(
      categoryId: 'contracting',
      title: 'بناء أسوار وأحواش وخزانات أرضية وبيارات',
      colloquialHint:
          'تسوير أراضي، سترة سطح، وخزان ماء أرضي حجر أو خرسانة',
      keywords: [
        'سور',
        'أسوار',
        'تسوير',
        'حوش',
        'أحواش',
        'سترة',
        'سترة سطح',
        'خزان أرضي',
        'بيارة صرف',
      ],
    ),

    // 3) معلمون وحرفيون (12)
    WorkTypeTaxonomyEntry(
      categoryId: 'craftsmen',
      title: 'سباك — تأسيس وصيانة سباكة وحمامات وخزانات',
      colloquialHint:
          'تمديد مواسير وبيبات حراري، حمامات ومغاسل، دينمو وخزانات وصرف',
      keywords: [
        'أعمال السباكة والتمديدات الصحية',
        'سباك',
        'سباكة',
        'تمديدات صحية',
        'مواسير',
        'بيبات',
        'قصبات',
        'حراري',
        'حمامات',
        'مغاسل',
        'خلاطات',
        'سخانات',
        'دينمو',
        'ماطور ماء',
        'خزانات',
        'مجاري',
        'صرف صحي',
        'تأسيس سباكة',
      ],
    ),
    WorkTypeTaxonomyEntry(
      categoryId: 'craftsmen',
      title: 'كهربائي منازل وتمديدات ومنظومات طاقة شمسية',
      colloquialHint:
          'تسليك كهرباء وطبلونات وإنارة وتركيب ألواح شمسية وانفرتر',
      keywords: [
        'تأسيس وصيانة الكهرباء المنزلية',
        'كهربائي',
        'كهرباء',
        'تسليك',
        'أسلاك',
        'طبلون',
        'قواطع',
        'إنارة',
        'لمبات',
        'ثريات',
        'طاقة شمسية',
        'ألواح شمسية',
        'منظومة شمسية',
        'انفرتر',
        'بطاريات',
        'تأريض',
      ],
    ),
    WorkTypeTaxonomyEntry(
      categoryId: 'craftsmen',
      title: 'موقّص وبنّاء حجر واجهات وبلك وياجور',
      colloquialHint:
          'نحت وتوقيص حجر يمني (حبش، هراني، أبيض)، وبناء بلك وبردين وياجور',
      keywords: [
        'موقص',
        'موقص حجر',
        'توقيص',
        'نحت حجر',
        'دق حجر',
        'بناء حجر',
        'بناء',
        'حجر حبش',
        'حجر هراني',
        'حجر أبيض',
        'حجر يافعي',
        'بناء بلك',
        'بناء بردين',
        'بردين',
        'ياجور',
        'آجر',
        'معلم حجر',
        'كحلة',
      ],
    ),
    WorkTypeTaxonomyEntry(
      categoryId: 'craftsmen',
      title: 'مليّس — أعمال تلييس ولياسة وقصارة داخلية وخارجية',
      colloquialHint:
          'معلم تلييس وقصارة وتلبيخ، طشاش ورشة وبؤج وأوتار',
      keywords: [
        'مليس',
        'تلييس',
        'لياسة',
        'قصارة',
        'مقصر',
        'تلبيخ',
        'تلبخ',
        'محارة',
        'رشة',
        'طشاش',
        'طرطشة',
        'بؤج',
        'أوتار',
      ],
    ),
    WorkTypeTaxonomyEntry(
      categoryId: 'craftsmen',
      title: 'مبلّط — تركيب بلاط وسيراميك وبورسلان ورخام',
      colloquialHint:
          'معلم بلاط أرضيات وجدران وحمامات، بورسلان ورخام درج وجرانيت',
      keywords: [
        'مبلط',
        'تبليط',
        'بلاط',
        'سيراميك',
        'بورسلان',
        'رخام',
        'جرانيت',
        'درج',
        'سلم',
        'نعلات',
        'وزرة',
        'جلي رخام',
      ],
    ),
    WorkTypeTaxonomyEntry(
      categoryId: 'craftsmen',
      title: 'رنّاق ودهّان — ضرب رنج وبوية ومعجون وديكورات طلاء',
      colloquialHint:
          'معلم رنج وبوية داخلية وخارجية، سحب معجون ورشة أمريكية وبروفايل',
      keywords: [
        'رناق',
        'رنق',
        'دهان',
        'دهانات',
        'رنج',
        'ضرب رنج',
        'بوية',
        'بويه',
        'طلاء',
        'معجون',
        'سحب معجون',
        'رشة أمريكية',
        'بروفايل',
        'ترخيم',
        'جوتن',
      ],
    ),
    WorkTypeTaxonomyEntry(
      categoryId: 'craftsmen',
      title: 'معلم جبس وديكورات أسقف وقمريات يمنية',
      colloquialHint:
          'جبس بورد، أسقف مستعارة وبيت نور، قمريات وعقد ونقوش يمنية',
      keywords: [
        'جبس',
        'جبس بورد',
        'جبسبورد',
        'معلم جبس',
        'ديكور جبس',
        'أسقف مستعارة',
        'سقف مستعار',
        'بيت نور',
        'قمرية',
        'قمريات',
        'عقد يمني',
        'شواقيص',
        'تخريم جبس',
        'نقش صنعاني',
      ],
    ),
    WorkTypeTaxonomyEntry(
      categoryId: 'craftsmen',
      title: 'نجّار مسلح (شدة خشبية للقواعد والأعمدة والأسقف)',
      colloquialHint:
          'تخشيب وصندقة القواعد والرقاب والأعمدة والأسقف بالمرابيع والبليود',
      keywords: [
        'نجار مسلح',
        'نجارة مسلحة',
        'تخشيب',
        'شدة خشبية',
        'صندقة',
        'خشب صب',
        'مرابيع',
        'بليود',
        'جكات',
        'قمط',
      ],
    ),
    WorkTypeTaxonomyEntry(
      categoryId: 'craftsmen',
      title: 'نجّار أبواب وشبابيك وموبيليا وخزائن خشب',
      colloquialHint:
          'تفصيل وتركيب أبواب خشب وحلوق وخزائن ملابس ومطابخ خشبية',
      keywords: [
        'نجار',
        'نجارة',
        'أبواب خشب',
        'باب خشب',
        'شبابيك خشب',
        'حلوق',
        'دواليب',
        'خزائن',
        'موبيليا',
        'مطابخ خشب',
        'تنجير',
      ],
    ),
    WorkTypeTaxonomyEntry(
      categoryId: 'craftsmen',
      title: 'حدّاد مسلح (تجهيز وتسليح حديد القواعد والأسقف)',
      colloquialHint:
          'قص وثني وتربيط حديد القواعد والأعمدة والأسقف والكانات',
      keywords: [
        'حداد مسلح',
        'حدادة مسلحة',
        'تربيط حديد',
        'تسليح',
        'حديد قواعد',
        'حديد سقف',
        'كانات',
        'فرش وغطاء',
      ],
    ),
    WorkTypeTaxonomyEntry(
      categoryId: 'craftsmen',
      title: 'حدّاد أبواب وشبابيك وهناجر ومظلات ودرابزين',
      colloquialHint:
          'ورشة حدادة ولحام، بوابات أحواش، شبك حماية، درابزين، هناجر وشينكو',
      keywords: [
        'حداد',
        'حدادة',
        'ورشة حدادة',
        'لحام',
        'أبواب حديد',
        'بوابة حوش',
        'شبابيك حديد',
        'شبك حماية',
        'شباك حديد',
        'درابزين',
        'دربزين',
        'هناجر',
        'هنجر',
        'شينكو',
        'مظلات',
        'سواتر',
      ],
    ),
    WorkTypeTaxonomyEntry(
      categoryId: 'craftsmen',
      title: 'معلم ألمنيوم وزجاج — شبابيك ومطابخ وواجهات',
      colloquialHint:
          'تفصيل شبابيك ألمنيوم دبل جلاس، مطابخ ألمنيوم، أبواب وزجاج سيكوريت',
      keywords: [
        'ألمنيوم',
        'المنيوم',
        'معلم ألمنيوم',
        'شبابيك ألمنيوم',
        'نوافذ ألمنيوم',
        'دبل جلاس',
        'مطابخ ألمنيوم',
        'أبواب ألمنيوم',
        'زجاج',
        'سيكوريت',
        'شتر',
        'واجهات زجاج',
      ],
    ),

    // 4) مواد البناء والتوريد (8)
    WorkTypeTaxonomyEntry(
      categoryId: 'materials',
      title: 'توريد حديد تسليح وإسمنت وخرسانة جاهزة',
      colloquialHint:
          'حديد تسليح بالطن، أكياس إسمنت، وخرسانة جاهزة مع البمب',
      keywords: [
        'توريد حديد تسليح وإسمنت وخرسانة',
        'حديد تسليح',
        'حديد تركي',
        'حديد صيني',
        'إسمنت',
        'اسمنت',
        'اسمنت عمران',
        'اسمنت باجل',
        'اسمنت الوطنية',
        'خرسانة جاهزة',
        'بمب خرسانة',
        'خلاطة مركزية',
      ],
    ),
    WorkTypeTaxonomyEntry(
      categoryId: 'materials',
      title: 'توريد حجر بناء يمني وبلك وبردين وياجور',
      colloquialHint:
          'حجر واجهات منشور وموقّص (حبش، هراني، أبيض)، بلك أوتوماتيك وبردين وياجور',
      keywords: [
        'توريد أحجار بناء وبلك وياجور',
        'حجر بناء',
        'حجر حبش',
        'حجر هراني',
        'حجر أبيض',
        'حجر يافعي',
        'حجر واجهات',
        'بلك',
        'بلك أوتوماتيك',
        'بلك هوردي',
        'بردين',
        'ياجور',
        'طوب أحمر',
      ],
    ),
    WorkTypeTaxonomyEntry(
      categoryId: 'materials',
      title: 'توريد نيس وكري وحصى ودفان (قلابات للموقع)',
      colloquialHint:
          'قلابات نيس تلييس وبناء، كري صب، حصى، صول ودفان قواعد',
      keywords: [
        'نيس',
        'قلاب نيس',
        'نيس تلييس',
        'نيس بناء',
        'كري',
        'كري صب',
        'حصى',
        'صول',
        'دفان',
        'بطحاء',
        'رمل',
        'قلاب',
        'قلابات',
      ],
    ),
    WorkTypeTaxonomyEntry(
      categoryId: 'materials',
      title: 'توريد مواد سباكة وخزانات ومواطير مياه',
      colloquialHint:
          'مواسير وبيبات حراري، خزانات مياه، دينمو وغطاسات، وأدوات صحية',
      keywords: [
        'توريد مواد سباكة وكهرباء وإنارة',
        'مواد سباكة',
        'مواسير',
        'بيبات',
        'خزان ماء',
        'خزانات',
        'خزانات بلاستيك',
        'خزان ألياف',
        'دينمو',
        'ماطور ماء',
        'غطاس',
        'أدوات صحية',
        'مغاسل',
        'خلاطات',
      ],
    ),
    WorkTypeTaxonomyEntry(
      categoryId: 'materials',
      title: 'توريد مواد كهرباء وإنارة وألواح طاقة شمسية',
      colloquialHint:
          'أسلاك وكابلات وطبلونات ولمبات وألواح شمسية وبطاريات وانفرتر',
      keywords: [
        'مواد كهرباء',
        'أسلاك',
        'كابلات',
        'طبلونات',
        'قواطع',
        'إنارة',
        'لمبات',
        'ثريات',
        'ألواح شمسية',
        'طاقة شمسية',
        'بطاريات',
        'انفرتر',
      ],
    ),
    WorkTypeTaxonomyEntry(
      categoryId: 'materials',
      title: 'توريد بلاط وسيراميك وبورسلان ورخام',
      colloquialHint:
          'بلاط أرضيات وجدران، سيراميك حمامات ومطابخ، بورسلان ورخام وجرانيت',
      keywords: [
        'توريد بلاط ورخام وأخشاب بناء',
        'بلاط',
        'سيراميك',
        'بورسلان',
        'رخام',
        'جرانيت',
        'غراء بلاط',
        'ترويبة',
      ],
    ),
    WorkTypeTaxonomyEntry(
      categoryId: 'materials',
      title: 'توريد أخشاب بناء وبليود ومرابيع ومسامير',
      colloquialHint:
          'مغلق خشب صب، ألواح بليود، مرابيع، قمط وجكات ومسامير وسلك تربيط',
      keywords: [
        'أخشاب بناء',
        'مغلق خشب',
        'خشب صب',
        'بليود',
        'مرابيع',
        'جكات',
        'قمط',
        'مسامير',
        'سلك تربيط',
      ],
    ),
    WorkTypeTaxonomyEntry(
      categoryId: 'materials',
      title: 'توريد رنج ودهانات ومعجون ومواد عزل',
      colloquialHint:
          'بوية ورنج داخلي وخارجي، معجون، ورولات ومواد عزل الأسطح والخزانات',
      keywords: [
        'محل رنج',
        'رنج',
        'بوية',
        'دهانات',
        'معجون',
        'رولات عزل',
        'بيتومين',
        'زفتة',
        'مواد عزل',
      ],
    ),
  ];

  static List<ServiceCategory> getCategories() {
    return _categoryMetas.map((m) => m.category).toList(growable: false);
  }

  static List<String> getAliasesForCategory(String categoryId) {
    for (final meta in _categoryMetas) {
      if (meta.category.id == categoryId) {
        return meta.aliases;
      }
    }
    return const <String>[];
  }

  static WorkTypeTaxonomyEntry? findEntryByTitle(String title) {
    for (final entry in workTypeEntries) {
      if (entry.title == title) return entry;
    }
    final norm = normalizeArabicSearch(title);
    for (final entry in workTypeEntries) {
      if (normalizeArabicSearch(entry.title) == norm ||
          entry.keywords.any((k) => normalizeArabicSearch(k) == norm)) {
        return entry;
      }
    }
    return null;
  }

  static List<String> getWorkTypes({String? categoryId}) {
    return workTypeEntries
        .where((e) => categoryId == null || e.categoryId == categoryId)
        .map((e) => e.title)
        .toList(growable: false);
  }

  /// فلترة أنواع العمل بالبحث العامي أو الفصيح مع دعم «ال» التعريف.
  static List<WorkTypeTaxonomyEntry> filterWorkTypeEntries(
    String rawQuery, {
    String? categoryId,
  }) {
    final normQ = normalizeArabicSearch(rawQuery);
    final tokens = _tokenize(normQ);

    return workTypeEntries.where((entry) {
      if (categoryId != null && entry.categoryId != categoryId) {
        return false;
      }
      if (tokens.isEmpty) return true;
      final combined = normalizeArabicSearch(
        '${entry.title} ${entry.colloquialHint} ${entry.keywords.join(' ')} '
        '${getAliasesForCategory(entry.categoryId).join(' ')}',
      );
      return _matchesAllTokens(combined, tokens);
    }).toList(growable: false);
  }

  /// فلترة الفئات الأربع بالبحث بالاسم أو الوصف أو المسميات العامية المرتبطة بها.
  static List<ServiceCategory> filterCategories(
    String rawQuery,
    List<ServiceCategory> sourceCategories,
  ) {
    final normQ = normalizeArabicSearch(rawQuery);
    final tokens = _tokenize(normQ);
    if (tokens.isEmpty) return sourceCategories;

    return sourceCategories.where((cat) {
      final servicesText = workTypeEntries
          .where((e) => e.categoryId == cat.id)
          .map((e) => '${e.title} ${e.colloquialHint} ${e.keywords.join(' ')}')
          .join(' ');
      final combined = normalizeArabicSearch(
        '${cat.title} ${cat.subtitle} '
        '${getAliasesForCategory(cat.id).join(' ')} $servicesText',
      );
      return _matchesAllTokens(combined, tokens);
    }).toList(growable: false);
  }

  /// تقييم ومطابقة ملف مهني ضد بحث شامل يفتش في الاسم، الفئة، الخدمات ومرادفاتها،
  /// المناطق والمقر، المشاريع المنفّذة، النبذة، وتقييمات العملاء.
  static ({int score, String? matchedServiceTitle, String matchSourceLabel})?
      evaluateProForQuery(
    DirectoryProProfile pro,
    String rawQuery,
  ) {
    final normQ = normalizeArabicSearch(rawQuery);
    final tokens = _tokenize(normQ);
    if (tokens.isEmpty) {
      return (
        score: 0,
        matchedServiceTitle: null,
        matchSourceLabel: '',
      );
    }

    final index = _indexForPro(pro);
    if (!_matchesAllTokens(index.allText, tokens)) {
      return null;
    }

    final normName = index.normName;
    final normCat = index.normCat;
    final normLocations = index.normLocations;
    final normAlbums = index.normAlbums;
    final normBioAndReviews = index.normBioAndReviews;
    final serviceTexts = index.serviceTexts;

    var score = 0;
    String? bestServiceMatch;
    var bestServiceScore = 0;

    for (final s in serviceTexts) {
      var sScore = 0;
      if (_matchesNormalized(s.primary, normQ)) {
        sScore += 45;
      } else {
        for (final t in tokens) {
          if (_matchesNormalized(s.primary, t)) {
            sScore += 28;
          } else if (_matchesNormalized(s.hints, t)) {
            sScore += 18;
          }
        }
      }
      if (sScore > bestServiceScore) {
        bestServiceScore = sScore;
        bestServiceMatch = s.title;
      }
    }

    score += bestServiceScore;

    final nameExact = _matchesNormalized(normName, normQ) ||
        tokens.every((t) => _matchesNormalized(normName, t));
    final namePartial = tokens.any((t) => _matchesNormalized(normName, t));
    if (nameExact) {
      score += 40;
    } else if (namePartial) {
      score += 18;
    }

    final locationHit = tokens.any((t) => _matchesNormalized(normLocations, t));
    if (locationHit) {
      score += 24;
    }

    final catHit = tokens.any((t) => _matchesNormalized(normCat, t));
    if (catHit) {
      score += 18;
    }

    final albumsHit = tokens.any((t) => _matchesNormalized(normAlbums, t));
    if (albumsHit) {
      score += 16;
    }

    final bioReviewHit =
        tokens.any((t) => _matchesNormalized(normBioAndReviews, t));
    if (bioReviewHit) {
      score += 12;
    }

    String sourceLabel;
    if (nameExact) {
      sourceLabel = 'تطابق في اسم المهني';
    } else if (bestServiceMatch != null) {
      sourceLabel = 'يقدّم: $bestServiceMatch';
    } else if (locationHit) {
      sourceLabel = 'يخدم منطقة البحث';
    } else if (albumsHit) {
      sourceLabel = 'في مشاريعه المنفّذة';
    } else if (catHit) {
      sourceLabel = 'ضمن فئة ${pro.categoryTitle}';
    } else {
      sourceLabel = 'في تفاصيل الملف والتقييمات';
    }

    return (
      score: score,
      matchedServiceTitle: bestServiceMatch,
      matchSourceLabel: sourceLabel,
    );
  }
}

