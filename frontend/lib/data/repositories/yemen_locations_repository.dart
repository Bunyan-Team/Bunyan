import '../../domain/models/yemen_location.dart';

/// قائمة المحافظات والمديريات الموحدة بمعرّفات ثابتة وفق التقسيم الإداري الرسمي
/// (المركز الوطني للمعلومات — شاملاً المديريات العشر لأمانة العاصمة).
class YemenLocationsRepository {
  const YemenLocationsRepository();

  List<Governorate> getGovernorates() {
    return const [
      Governorate(
        id: 'amanat_alasimah',
        name: 'أمانة العاصمة',
        directorates: [
          Directorate(id: 'sabain', name: 'السبعين'),
          Directorate(id: 'maeen', name: 'معين'),
          Directorate(id: 'wahdah', name: 'الوحدة'),
          Directorate(id: 'safiyah', name: 'الصافية'),
          Directorate(id: 'thawrah', name: 'الثورة'),
          Directorate(id: 'tahrir', name: 'التحرير'),
          Directorate(id: 'azal', name: 'آزال'),
          Directorate(id: 'shuub', name: 'شعوب'),
          Directorate(id: 'old_sanaa', name: 'صنعاء القديمة'),
          Directorate(id: 'bani_alharith', name: 'بني الحارث'),
        ],
      ),
      Governorate(
        id: 'sanaa_gov',
        name: 'محافظة صنعاء',
        directorates: [
          Directorate(id: 'sanhan', name: 'سنحان وبني بهلول'),
          Directorate(id: 'hamdan', name: 'همدان'),
          Directorate(id: 'bani_matar', name: 'بني مطر'),
          Directorate(id: 'arhab', name: 'أرحب'),
        ],
      ),
      Governorate(
        id: 'aden',
        name: 'عدن',
        directorates: [
          Directorate(id: 'khormaksar', name: 'خور مكسر'),
          Directorate(id: 'mansoora', name: 'المنصورة'),
          Directorate(id: 'sheikh_othman', name: 'الشيخ عثمان'),
          Directorate(id: 'crater', name: 'صيرة (كريتر)'),
        ],
      ),
      Governorate(
        id: 'taiz',
        name: 'تعز',
        directorates: [
          Directorate(id: 'qahirah', name: 'القاهرة'),
          Directorate(id: 'mudhaffar', name: 'المظفر'),
          Directorate(id: 'salah', name: 'صالة'),
        ],
      ),
      Governorate(
        id: 'ibb',
        name: 'إب',
        directorates: [
          Directorate(id: 'dhihar', name: 'الظهار'),
          Directorate(id: 'mashannah', name: 'المشنة'),
          Directorate(id: 'jiblah', name: 'جبلة'),
        ],
      ),
      Governorate(
        id: 'hadhramaut',
        name: 'حضرموت',
        directorates: [
          Directorate(id: 'mukalla', name: 'مدينة المكلا'),
          Directorate(id: 'seiyun', name: 'سيئون'),
          Directorate(id: 'tarim', name: 'تريم'),
        ],
      ),
    ];
  }

  /// تنسيق نصي واضح لنطاق التغطية المختار ليظهر في نموذج إعداد الملف المهني والبطاقات.
  String formatCoverageSummary(Map<String, GovernorateCoverage> coverages) {
    final govMap = {for (final g in getGovernorates()) g.id: g};
    final parts = <String>[];

    for (final entry in coverages.entries) {
      final cov = entry.value;
      if (!cov.isNotEmpty) continue;
      final gov = govMap[cov.governorateId];
      if (gov == null) continue;

      if (cov.coversEntireGovernorate) {
        parts.add('${gov.name} (كامل المحافظة)');
      } else {
        final dirNames = gov.directorates
            .where((d) => cov.directorateIds.contains(d.id))
            .map((d) => d.name)
            .toList();
        if (dirNames.isNotEmpty) {
          parts.add('${gov.name}: ${dirNames.join('، ')}');
        }
      }
    }
    return parts.join(' · ');
  }
}

