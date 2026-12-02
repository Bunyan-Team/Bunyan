import '../../domain/models/pro_summary.dart';
import '../../domain/models/service_category.dart';

/// مستودع بيانات الرئيسية والدليل — مطابق لمرجع تصميم وتنفيذ واجهات بُنيان MVP (2026-11-27).
class HomeRepository {
  const HomeRepository();

  /// أنواع العمل السريعة المرتبطة بالفئات الأربع المعتمدة.
  List<String> getWorkTypes({String? categoryId}) {
    final map = <String, List<String>>{
      'engineering': const [
        'تصميم مخططات معمارية وإنشائية',
        'إشراف هندسي ميداني على التنفيذ',
        'فحص وتقييم هندسي لمبنى قائم',
        'حصر كميات ومواصفات فنية',
      ],
      'contracting': const [
        'بناء عظم أو تسليم مفتاح',
        'ترميم وتوسعة مبنى سكني',
        'إصلاح تسربات الأسطح والعزل المائي',
        'تشطيبات متكاملة للواجهات والداخل',
      ],
      'craftsmen': const [
        'تأسيس وصيانة الكهرباء المنزلية',
        'أعمال السباكة والتمديدات الصحية',
        'اللياسة والبلاط والسيراميك',
        'الدهانات والديكورات الجبسية والنجارة',
      ],
      'materials': const [
        'توريد حديد تسليح وإسمنت وخرسانة',
        'توريد أحجار بناء وبلك وياجور',
        'توريد مواد سباكة وكهرباء وإنارة',
        'توريد بلاط ورخام وأخشاب بناء',
      ],
    };

    if (categoryId != null && map.containsKey(categoryId)) {
      return map[categoryId]!;
    }
    return map.values.expand((items) => items).toList();
  }

  /// فئات البناء الأربع المعتمدة رسمياً كنقاط دخول إلى الخدمات في الشاشة الرئيسية.
  List<ServiceCategory> getCategories() {
    return const [
      ServiceCategory(
        id: 'engineering',
        title: 'هندسة ومكاتب هندسية',
        imageAsset: 'assets/images/cat_engineering.jpg',
        proCount: 42,
      ),
      ServiceCategory(
        id: 'contracting',
        title: 'مقاولات وشركات',
        imageAsset: 'assets/images/cat_contracting.jpg',
        proCount: 65,
      ),
      ServiceCategory(
        id: 'craftsmen',
        title: 'حرفيون',
        imageAsset: 'assets/images/cat_craftsmen.jpg',
        proCount: 83,
      ),
      ServiceCategory(
        id: 'materials',
        title: 'توريد مواد',
        imageAsset: 'assets/images/cat_materials.jpg',
        proCount: 37,
      ),
    ];
  }

  List<ProSummary> getTopVerifiedPros() {
    return const [
      ProSummary(
        id: 'pro_1',
        name: 'مكتب معمار اليمن للاستشارات الهندسية',
        specialty: 'هندسة ومكاتب هندسية',
        location: 'يخدم صنعاء، ذمار، عمران',
        rating: 4.9,
        reviewCount: 38,
        coverAsset: 'assets/images/pro_cover_1.jpg',
        isVerified: true,
        merits: [
          'يخدم صنعاء',
          'تصميم مخططات معمارية وإنشائية',
          '11 سنة خبرة',
        ],
      ),
      ProSummary(
        id: 'pro_2',
        name: 'شركة الرواسي للمقاولات والإنشاءات',
        specialty: 'مقاولات وشركات',
        location: 'يخدم صنعاء وضواحيها',
        rating: 4.8,
        reviewCount: 51,
        coverAsset: 'assets/images/pro_cover_2.jpg',
        isVerified: true,
        merits: [
          'يخدم صنعاء',
          'إصلاح تسربات الأسطح والعزل المائي',
          '14 سنة خبرة',
        ],
      ),
    ];
  }
}
