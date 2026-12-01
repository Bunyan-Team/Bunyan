/// نموذج التقسيم الإداري الموحد (المحافظة ← المديرية) وفق المركز الوطني للمعلومات
/// المعتمد في الإصدار 03 لتحديد موقع المشروع ونطاق تغطية المهني بمعرّفات موحدة.
class Directorate {
  const Directorate({
    required this.id,
    required this.name,
  });

  final String id;
  final String name;
}

class Governorate {
  const Governorate({
    required this.id,
    required this.name,
    required this.directorates,
  });

  final String id;
  final String name;
  final List<Directorate> directorates;
}

/// اختيار تغطية المهني لمحافظة معينة (إما كامل المحافظة أو مديريات محددة منها).
class GovernorateCoverage {
  const GovernorateCoverage({
    required this.governorateId,
    required this.governorateName,
    this.coversEntireGovernorate = false,
    this.directorateIds = const <String>{},
  });

  final String governorateId;
  final String governorateName;
  final bool coversEntireGovernorate;
  final Set<String> directorateIds;

  bool get isNotEmpty => coversEntireGovernorate || directorateIds.isNotEmpty;

  GovernorateCoverage copyWith({
    bool? coversEntireGovernorate,
    Set<String>? directorateIds,
  }) {
    return GovernorateCoverage(
      governorateId: governorateId,
      governorateName: governorateName,
      coversEntireGovernorate:
          coversEntireGovernorate ?? this.coversEntireGovernorate,
      directorateIds: directorateIds ?? this.directorateIds,
    );
  }
}

