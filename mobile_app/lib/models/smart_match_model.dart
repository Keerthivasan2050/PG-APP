class SmartMatchBreakdownItem {
  final int points;
  final int maxPoints;
  final bool matched;
  final String explanation;

  const SmartMatchBreakdownItem({
    required this.points,
    required this.maxPoints,
    required this.matched,
    required this.explanation,
  });

  factory SmartMatchBreakdownItem.fromJson(Map<String, dynamic>? json) {
    if (json == null) {
      return const SmartMatchBreakdownItem(
        points: 0,
        maxPoints: 10,
        matched: false,
        explanation: '',
      );
    }
    return SmartMatchBreakdownItem(
      points: (json['points'] as num?)?.toInt() ?? 0,
      maxPoints: (json['maxPoints'] as num?)?.toInt() ?? 10,
      matched: json['matched'] as bool? ?? false,
      explanation: json['explanation'] as String? ?? '',
    );
  }
}

class SmartMatchResult {
  final int score;
  final String label;
  final String algorithm;
  final Map<String, SmartMatchBreakdownItem> breakdown;
  final List<String> matchedReasons;

  const SmartMatchResult({
    required this.score,
    required this.label,
    this.algorithm = 'rule-based-weighted-v1',
    this.breakdown = const {},
    this.matchedReasons = const [],
  });

  factory SmartMatchResult.fromJson(Map<String, dynamic> json) {
    final rawBreakdown = json['breakdown'] as Map<String, dynamic>? ?? {};
    final parsedBreakdown = <String, SmartMatchBreakdownItem>{};
    rawBreakdown.forEach((key, value) {
      if (value is Map<String, dynamic>) {
        parsedBreakdown[key] = SmartMatchBreakdownItem.fromJson(value);
      }
    });

    return SmartMatchResult(
      score: (json['score'] as num?)?.toInt() ?? 0,
      label: json['label'] as String? ?? 'Limited Match',
      algorithm: json['algorithm'] as String? ?? 'rule-based-weighted-v1',
      breakdown: parsedBreakdown,
      matchedReasons: (json['matchedReasons'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
    );
  }
}
