/// نموذج فئة خدمات البناء في الشاشة الرئيسية ودليل المهنيين.
class ServiceCategory {
  const ServiceCategory({
    required this.id,
    required this.title,
    required this.imageAsset,
    required this.proCount,
  });

  final String id;
  final String title;
  final String imageAsset;
  final int proCount;
}

