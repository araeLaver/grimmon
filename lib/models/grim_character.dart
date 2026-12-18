import 'dart:convert';
import 'package:flutter/material.dart';

enum ElementType {
  fire,
  water,
  leaf,
  thunder,
  cosmic;

  String get label => switch (this) {
        ElementType.fire => '불꽃',
        ElementType.water => '물결',
        ElementType.leaf => '자연',
        ElementType.thunder => '번개',
        ElementType.cosmic => '우주',
      };

  String get emoji => switch (this) {
        ElementType.fire => '🔥',
        ElementType.water => '💧',
        ElementType.leaf => '🌿',
        ElementType.thunder => '⚡',
        ElementType.cosmic => '✨',
      };

  Color get color => switch (this) {
        ElementType.fire => const Color(0xFFFF5A36),
        ElementType.water => const Color(0xFF1EA7FD),
        ElementType.leaf => const Color(0xFF2ECC71),
        ElementType.thunder => const Color(0xFFFFB800),
        ElementType.cosmic => const Color(0xFF8E54FF),
      };

  /// Returns multiplier against [defender].
  double effectivenessAgainst(ElementType defender) {
    if (this == ElementType.fire && defender == ElementType.leaf) return 1.3;
    if (this == ElementType.leaf && defender == ElementType.water) return 1.3;
    if (this == ElementType.water && defender == ElementType.fire) return 1.3;
    if (this == ElementType.thunder && defender == ElementType.water) {
      return 1.25;
    }
    if (this == ElementType.cosmic && defender == ElementType.thunder) {
      return 1.25;
    }
    if (this == ElementType.thunder && defender == ElementType.cosmic) {
      return 1.25;
    }
    if (this == ElementType.leaf && defender == ElementType.fire) return 0.8;
    if (this == ElementType.water && defender == ElementType.leaf) return 0.8;
    if (this == ElementType.fire && defender == ElementType.water) return 0.8;
    return 1.0;
  }

  static ElementType fromName(String? value) {
    return ElementType.values.firstWhere(
      (e) => e.name.toLowerCase() == value?.toLowerCase(),
      orElse: () => ElementType.cosmic,
    );
  }
}

enum Rarity {
  common,
  rare,
  superRare,
  ssr,
  legend;

  String get badge => switch (this) {
        Rarity.common => 'N',
        Rarity.rare => 'R',
        Rarity.superRare => 'SR',
        Rarity.ssr => 'SSR',
        Rarity.legend => 'LEGEND',
      };

  String get label => switch (this) {
        Rarity.common => '노멀',
        Rarity.rare => '레어',
        Rarity.superRare => '슈퍼레어',
        Rarity.ssr => 'SSR',
        Rarity.legend => '레전드',
      };

  Color get color => switch (this) {
        Rarity.common => const Color(0xFF7F8C8D),
        Rarity.rare => const Color(0xFF2E86DE),
        Rarity.superRare => const Color(0xFF9B59B6),
        Rarity.ssr => const Color(0xFFFF9F1A),
        Rarity.legend => const Color(0xFFFF2E93),
      };

  List<Color> get gradient => switch (this) {
        Rarity.common => [const Color(0xFF95A5A6), const Color(0xFF7F8C8D)],
        Rarity.rare => [const Color(0xFF48DBFB), const Color(0xFF2E86DE)],
        Rarity.superRare => [const Color(0xFFD980FA), const Color(0xFF8E44AD)],
        Rarity.ssr => [const Color(0xFFFFE066), const Color(0xFFFF6B00)],
        Rarity.legend => [
            const Color(0xFFFF2E93),
            const Color(0xFFFFB800),
            const Color(0xFF00D2FF),
          ],
      };

  double get statMultiplier => switch (this) {
        Rarity.common => 1.0,
        Rarity.rare => 1.12,
        Rarity.superRare => 1.25,
        Rarity.ssr => 1.4,
        Rarity.legend => 1.58,
      };

  static Rarity fromName(String? value) {
    return Rarity.values.firstWhere(
      (r) =>
          r.name.toLowerCase() == value?.toLowerCase() ||
          r.badge.toLowerCase() == value?.toLowerCase(),
      orElse: () => Rarity.rare,
    );
  }
}

enum ArtStyle {
  toy3d,
  anime,
  pixel,
  storybook;

  String get label => switch (this) {
        ArtStyle.toy3d => '3D 토이',
        ArtStyle.anime => '애니메이션',
        ArtStyle.pixel => '픽셀아트',
        ArtStyle.storybook => '동화책',
      };

  String get emoji => switch (this) {
        ArtStyle.toy3d => '🧸',
        ArtStyle.anime => '⚡',
        ArtStyle.pixel => '👾',
        ArtStyle.storybook => '📖',
      };

  String get subtitle => switch (this) {
        ArtStyle.toy3d => '말랑한 피규어 느낌',
        ArtStyle.anime => '멋진 배틀 히어로',
        ArtStyle.pixel => '레트로 도트 몬스터',
        ArtStyle.storybook => '따뜻한 크레파스 동화',
      };

  static ArtStyle fromName(String? value) {
    return ArtStyle.values.firstWhere(
      (s) => s.name.toLowerCase() == value?.toLowerCase(),
      orElse: () => ArtStyle.toy3d,
    );
  }
}

class GrimCharacter {
  final String id;
  final String name;
  final String title;
  final ElementType element;
  final Rarity rarity;
  final ArtStyle style;
  final int hp;
  final int atk;
  final int spd;
  final String skillName;
  final String skillDesc;
  final String catchphrase;
  final String story;
  final String? imagePath;
  final String? transformedImagePath;
  final int primaryColorValue;
  final int accentColorValue;
  final int wins;
  final int losses;
  final int exp;
  final DateTime createdAt;
  final bool isAiGenerated;

  const GrimCharacter({
    required this.id,
    required this.name,
    required this.title,
    required this.element,
    required this.rarity,
    required this.style,
    required this.hp,
    required this.atk,
    required this.spd,
    required this.skillName,
    required this.skillDesc,
    required this.catchphrase,
    required this.story,
    required this.primaryColorValue,
    required this.accentColorValue,
    required this.createdAt,
    this.imagePath,
    this.transformedImagePath,
    this.wins = 0,
    this.losses = 0,
    this.exp = 0,
    this.isAiGenerated = false,
  });

  Color get primaryColor => Color(primaryColorValue);
  Color get accentColor => Color(accentColorValue);

  /// 100 EXP per level, starting at Lv.1.
  int get level => (exp ~/ 100) + 1;
  int get expIntoLevel => exp % 100;
  double get levelProgress => expIntoLevel / 100.0;

  /// Evolution stage: 1 (Lv.1-2), 2 (Lv.3-4), 3 (Lv.5+ Ultimate).
  int get evolutionStage {
    if (level >= 5) return 3;
    if (level >= 3) return 2;
    return 1;
  }

  String get evolutionLabel => switch (evolutionStage) {
        1 => '🌱 아기 그리몬',
        2 => '⭐ 성장 그리몬',
        _ => '👑 궁극 그리몬',
      };

  int get effectiveHp => hp + ((level - 1) * 18) + ((evolutionStage - 1) * 25);
  int get effectiveAtk => atk + ((level - 1) * 5) + ((evolutionStage - 1) * 10);
  int get effectiveSpd => spd + ((level - 1) * 4) + ((evolutionStage - 1) * 6);
  int get powerScore => effectiveHp + (effectiveAtk * 3) + (effectiveSpd * 2);

  GrimCharacter copyWith({
    String? name,
    int? wins,
    int? losses,
    int? exp,
    String? imagePath,
    String? transformedImagePath,
  }) {
    return GrimCharacter(
      id: id,
      name: name ?? this.name,
      title: title,
      element: element,
      rarity: rarity,
      style: style,
      hp: hp,
      atk: atk,
      spd: spd,
      skillName: skillName,
      skillDesc: skillDesc,
      catchphrase: catchphrase,
      story: story,
      imagePath: imagePath ?? this.imagePath,
      transformedImagePath: transformedImagePath ?? this.transformedImagePath,
      primaryColorValue: primaryColorValue,
      accentColorValue: accentColorValue,
      wins: wins ?? this.wins,
      losses: losses ?? this.losses,
      exp: exp ?? this.exp,
      createdAt: createdAt,
      isAiGenerated: isAiGenerated,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'title': title,
        'element': element.name,
        'rarity': rarity.name,
        'style': style.name,
        'hp': hp,
        'atk': atk,
        'spd': spd,
        'skillName': skillName,
        'skillDesc': skillDesc,
        'catchphrase': catchphrase,
        'story': story,
        'imagePath': imagePath,
        'transformedImagePath': transformedImagePath,
        'primaryColorValue': primaryColorValue,
        'accentColorValue': accentColorValue,
        'wins': wins,
        'losses': losses,
        'exp': exp,
        'createdAt': createdAt.toIso8601String(),
        'isAiGenerated': isAiGenerated,
      };

  factory GrimCharacter.fromJson(Map<String, dynamic> json) {
    return GrimCharacter(
      id: json['id'] as String,
      name: json['name'] as String,
      title: json['title'] as String? ?? '신비한 그림 친구',
      element: ElementType.fromName(json['element'] as String?),
      rarity: Rarity.fromName(json['rarity'] as String?),
      style: ArtStyle.fromName(json['style'] as String?),
      hp: (json['hp'] as num?)?.toInt() ?? 100,
      atk: (json['atk'] as num?)?.toInt() ?? 25,
      spd: (json['spd'] as num?)?.toInt() ?? 20,
      skillName: json['skillName'] as String? ?? '무지개 펀치',
      skillDesc: json['skillDesc'] as String? ?? '강력한 에너지를 모아 돌진합니다!',
      catchphrase: json['catchphrase'] as String? ?? '나랑 같이 놀자!',
      story: json['story'] as String? ?? '스케치북에서 태어난 개성 만점 그리몬입니다.',
      imagePath: json['imagePath'] as String?,
      transformedImagePath: json['transformedImagePath'] as String?,
      primaryColorValue:
          (json['primaryColorValue'] as num?)?.toInt() ?? 0xFFFF6B6B,
      accentColorValue:
          (json['accentColorValue'] as num?)?.toInt() ?? 0xFFFFD93D,
      wins: (json['wins'] as num?)?.toInt() ?? 0,
      losses: (json['losses'] as num?)?.toInt() ?? 0,
      exp: (json['exp'] as num?)?.toInt() ?? 0,
      createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ??
          DateTime.now(),
      isAiGenerated: json['isAiGenerated'] as bool? ?? false,
    );
  }

  /// Encodes character stats into a shareable battle challenge code (`GRIM-...`).
  String toChallengeCode() {
    final compact = {
      'n': name,
      't': title,
      'e': element.name,
      'r': rarity.name,
      's': style.name,
      'h': hp,
      'a': atk,
      'p': spd,
      'sk': skillName,
      'sd': skillDesc,
      'c': catchphrase,
      'c1': primaryColorValue,
      'c2': accentColorValue,
    };
    final encoded = base64Url.encode(utf8.encode(jsonEncode(compact)));
    return 'GRIM-$encoded';
  }

  /// Decodes a friend's battle challenge code into a battle-ready [GrimCharacter].
  static GrimCharacter? fromChallengeCode(String rawCode) {
    try {
      final cleaned = rawCode.trim();
      final payload =
          cleaned.startsWith('GRIM-') ? cleaned.substring(5) : cleaned;
      final normalized = base64Url.normalize(payload);
      final decoded = jsonDecode(utf8.decode(base64Url.decode(normalized)))
          as Map<String, dynamic>;
      return GrimCharacter(
        id: 'friend_${DateTime.now().millisecondsSinceEpoch}',
        name: decoded['n'] as String,
        title: decoded['t'] as String? ?? '친구의 도전 캐릭터',
        element: ElementType.fromName(decoded['e'] as String?),
        rarity: Rarity.fromName(decoded['r'] as String?),
        style: ArtStyle.fromName(decoded['s'] as String?),
        hp: ((decoded['h'] as num).toInt()).clamp(60, 450),
        atk: ((decoded['a'] as num).toInt()).clamp(15, 130),
        spd: ((decoded['p'] as num).toInt()).clamp(10, 120),
        skillName: decoded['sk'] as String? ?? '우정 스트라이크',
        skillDesc: decoded['sd'] as String? ?? '친구의 응원으로 강력한 일격!',
        catchphrase: decoded['c'] as String? ?? '덤벼라! 내가 이길 거야!',
        story: '친구의 도전장으로 소환된 라이벌 그리몬입니다.',
        primaryColorValue:
            (decoded['c1'] as num?)?.toInt() ?? 0xFF6C5CE7,
        accentColorValue:
            (decoded['c2'] as num?)?.toInt() ?? 0xFF00CEC9,
        createdAt: DateTime.now(),
      );
    } catch (_) {
      return null;
    }
  }
}
