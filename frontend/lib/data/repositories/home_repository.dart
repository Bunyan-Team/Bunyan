import '../../domain/models/pro_summary.dart';
import '../../domain/models/service_category.dart';
import 'yemeni_trades_taxonomy.dart';

/// مستودع بيانات الرئيسية والدليل — مرتبط بقاموس المهن والأعمال اليمنية المعتمد.
class HomeRepository {
  const HomeRepository();

  /// أنواع العمل السريعة المرتبطة بالفئات الأربع المعتمدة.
  List<String> getWorkTypes({String? categoryId}) {
    return YemeniTradesTaxonomy.getWorkTypes(categoryId: categoryId);
  }

  /// فئات البناء الأربع المعتمدة رسمياً كنقاط دخول إلى الخدمات في الشاشة الرئيسية.
  List<ServiceCategory> getCategories() {
    return YemeniTradesTaxonomy.getCategories();
  }

  List<ProSummary> getTopVerifiedPros() {
    return const [
      ProSummary(
        id: 'pro_1',
        name: 'مكتب معمار اليمن للاستشارات الهندسية',
        specialty: 'مهندسون ومكاتب هندسية',
        location: 'يخدم صنعاء، ذمار، عمران',
        rating: 4.9,
        reviewCount: 38,
        coverAsset: 'assets/images/pro_cover_1.jpg',
        isVerified: true,
        merits: [
          'يخدم صنعاء',
          'تصميم خرائط ومخططات معمارية وإنشائية',
          '11 سنة خبرة',
        ],
      ),
      ProSummary(
        id: 'pro_2',
        name: 'شركة الرواسي للمقاولات والإنشاءات',
        specialty: 'مقاولون وشركات بناء',
        location: 'يخدم صنعاء وضواحيها',
        rating: 4.8,
        reviewCount: 51,
        coverAsset: 'assets/images/pro_cover_2.jpg',
        isVerified: true,
        merits: [
          'يخدم صنعاء',
          'عزل أسطح وخزانات وإصلاح تسربات المياه',
          '14 سنة خبرة',
        ],
      ),
    ];
  }
}
