/// نموذج ملخص ملف المهني للعرض في البطاقات البانورامية.
class ProSummary {
  const ProSummary({
    required this.id,
    required this.name,
    required this.specialty,
    required this.location,
    required this.rating,
    required this.reviewCount,
    required this.coverAsset,
    required this.merits,
    this.isVerified = true,
    this.matchScorePercent,
  });

  final String id;
  final String name;
  final String specialty;
  final String location;
  final double rating;
  final int reviewCount;
  final String coverAsset;
  final List<String> merits;
  final bool isVerified;
  final int? matchScorePercent;
}

