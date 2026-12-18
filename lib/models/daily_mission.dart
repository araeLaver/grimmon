enum MissionType {
  summon,
  battleWin,
  shareCard;

  String get title => switch (this) {
        MissionType.summon => '새 그림 캐릭터 1마리 소환하기',
        MissionType.battleWin => '배틀 아레나 1회 승리하기',
        MissionType.shareCard => '내 캐릭터 자랑 카드 공유하기',
      };

  String get emoji => switch (this) {
        MissionType.summon => '🎨',
        MissionType.battleWin => '⚔️',
        MissionType.shareCard => '📸',
      };

  int get rewardTickets => switch (this) {
        MissionType.summon => 1,
        MissionType.battleWin => 1,
        MissionType.shareCard => 2,
      };

  int get schoolPoints => 40;
}

class DailyMission {
  final MissionType type;
  final int progress;
  final int target;
  final bool claimed;

  const DailyMission({
    required this.type,
    required this.progress,
    required this.target,
    required this.claimed,
  });

  bool get isCompleted => progress >= target;
  bool get canClaim => isCompleted && !claimed;

  DailyMission copyWith({
    int? progress,
    bool? claimed,
  }) {
    return DailyMission(
      type: type,
      progress: progress ?? this.progress,
      target: target,
      claimed: claimed ?? this.claimed,
    );
  }

  Map<String, dynamic> toJson() => {
        'type': type.name,
        'progress': progress,
        'target': target,
        'claimed': claimed,
      };

  factory DailyMission.fromJson(Map<String, dynamic> json) {
    final type = MissionType.values.firstWhere(
      (e) => e.name == json['type'],
      orElse: () => MissionType.summon,
    );
    return DailyMission(
      type: type,
      progress: (json['progress'] as num?)?.toInt() ?? 0,
      target: (json['target'] as num?)?.toInt() ?? 1,
      claimed: json['claimed'] as bool? ?? false,
    );
  }

  static List<DailyMission> freshList() => const [
        DailyMission(
          type: MissionType.summon,
          progress: 0,
          target: 1,
          claimed: false,
        ),
        DailyMission(
          type: MissionType.battleWin,
          progress: 0,
          target: 1,
          claimed: false,
        ),
        DailyMission(
          type: MissionType.shareCard,
          progress: 0,
          target: 1,
          claimed: false,
        ),
      ];
}
