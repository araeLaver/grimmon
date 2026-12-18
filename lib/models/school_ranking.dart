enum SchoolLevel {
  kindergarten,
  elementary,
  middle;

  String get label => switch (this) {
        SchoolLevel.kindergarten => '유치원·어린이집',
        SchoolLevel.elementary => '초등학교',
        SchoolLevel.middle => '중학교',
      };

  String get shortLabel => switch (this) {
        SchoolLevel.kindergarten => '유치원',
        SchoolLevel.elementary => '초등',
        SchoolLevel.middle => '중등',
      };

  String get emoji => switch (this) {
        SchoolLevel.kindergarten => '🐥',
        SchoolLevel.elementary => '🎒',
        SchoolLevel.middle => '⚡',
      };

  static SchoolLevel fromName(String? value) {
    return SchoolLevel.values.firstWhere(
      (e) => e.name == value,
      orElse: () => SchoolLevel.elementary,
    );
  }
}

class SchoolEntry {
  final String id;
  final String name;
  final String region;
  final SchoolLevel level;
  final int score;
  final int memberCount;

  const SchoolEntry({
    required this.id,
    required this.name,
    required this.region,
    required this.level,
    required this.score,
    required this.memberCount,
  });

  SchoolEntry copyWith({
    int? score,
    int? memberCount,
  }) {
    return SchoolEntry(
      id: id,
      name: name,
      region: region,
      level: level,
      score: score ?? this.score,
      memberCount: memberCount ?? this.memberCount,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'region': region,
        'level': level.name,
        'score': score,
        'memberCount': memberCount,
      };

  factory SchoolEntry.fromJson(Map<String, dynamic> json) {
    return SchoolEntry(
      id: json['id'] as String,
      name: json['name'] as String,
      region: json['region'] as String? ?? '전국',
      level: SchoolLevel.fromName(json['level'] as String?),
      score: (json['score'] as num?)?.toInt() ?? 0,
      memberCount: (json['memberCount'] as num?)?.toInt() ?? 1,
    );
  }

  /// Seed leaderboard so kids immediately feel the excitement of national school rivalry.
  static List<SchoolEntry> defaultSchools() => const [
        SchoolEntry(
          id: 'sch_1',
          name: '서울하늘초등학교',
          region: '서울',
          level: SchoolLevel.elementary,
          score: 1420,
          memberCount: 64,
        ),
        SchoolEntry(
          id: 'sch_2',
          name: '분당별빛중학교',
          region: '경기',
          level: SchoolLevel.middle,
          score: 1290,
          memberCount: 53,
        ),
        SchoolEntry(
          id: 'sch_3',
          name: '해운대파도초등학교',
          region: '부산',
          level: SchoolLevel.elementary,
          score: 1140,
          memberCount: 48,
        ),
        SchoolEntry(
          id: 'sch_4',
          name: '무지개꿈유치원',
          region: '인천',
          level: SchoolLevel.kindergarten,
          score: 980,
          memberCount: 39,
        ),
        SchoolEntry(
          id: 'sch_5',
          name: '대전사이언스중학교',
          region: '대전',
          level: SchoolLevel.middle,
          score: 860,
          memberCount: 35,
        ),
        SchoolEntry(
          id: 'sch_6',
          name: '도토리숲어린이집',
          region: '경기',
          level: SchoolLevel.kindergarten,
          score: 720,
          memberCount: 28,
        ),
        SchoolEntry(
          id: 'sch_7',
          name: '대구사과초등학교',
          region: '대구',
          level: SchoolLevel.elementary,
          score: 640,
          memberCount: 26,
        ),
        SchoolEntry(
          id: 'sch_8',
          name: '제주돌하르방중학교',
          region: '제주',
          level: SchoolLevel.middle,
          score: 510,
          memberCount: 21,
        ),
      ];
}
