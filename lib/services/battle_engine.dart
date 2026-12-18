import 'dart:math';
import '../models/grim_character.dart';

class BattleTurn {
  final int turnNumber;
  final bool attackerIsPlayer;
  final int damage;
  final bool isCritical;
  final bool isSkill;
  final double effectiveness;
  final String message;
  final int playerHpAfter;
  final int enemyHpAfter;

  const BattleTurn({
    required this.turnNumber,
    required this.attackerIsPlayer,
    required this.damage,
    required this.isCritical,
    required this.isSkill,
    required this.effectiveness,
    required this.message,
    required this.playerHpAfter,
    required this.enemyHpAfter,
  });
}

class BattleResult {
  final List<BattleTurn> turns;
  final bool playerWon;
  final int playerMaxHp;
  final int enemyMaxHp;

  const BattleResult({
    required this.turns,
    required this.playerWon,
    required this.playerMaxHp,
    required this.enemyMaxHp,
  });
}

class BattleEngine {
  static BattleResult simulate({
    required GrimCharacter player,
    required GrimCharacter enemy,
    Random? random,
  }) {
    final rng = random ?? Random();
    int playerHp = player.effectiveHp;
    int enemyHp = enemy.effectiveHp;
    final turns = <BattleTurn>[];

    bool playerTurn = player.effectiveSpd >= enemy.effectiveSpd;
    int turnCount = 0;

    while (playerHp > 0 && enemyHp > 0 && turnCount < 30) {
      turnCount++;
      final attacker = playerTurn ? player : enemy;
      final defender = playerTurn ? enemy : player;

      final isSkill = turnCount % 3 == 0 || rng.nextInt(100) < 22;
      final isCrit = rng.nextInt(100) < 18;
      final eff = attacker.element.effectivenessAgainst(defender.element);

      double rawDamage = attacker.effectiveAtk * (0.85 + rng.nextDouble() * 0.3);
      if (isSkill) rawDamage *= 1.42;
      if (isCrit) rawDamage *= 1.35;
      rawDamage *= eff;

      final damage = max(8, rawDamage.round());

      if (playerTurn) {
        enemyHp = max(0, enemyHp - damage);
      } else {
        playerHp = max(0, playerHp - damage);
      }

      final buffer = StringBuffer();
      if (isSkill) {
        buffer.write('${attacker.name}의 필살기 [${attacker.skillName}]! ');
      } else {
        buffer.write('${attacker.name}의 공격! ');
      }
      if (eff > 1.05) {
        buffer.write('효과가 굉장했다! ');
      } else if (eff < 0.95) {
        buffer.write('효과가 조금 부족했다... ');
      }
      if (isCrit) {
        buffer.write('크리티컬 히트! ');
      }
      buffer.write('-$damage HP');

      turns.add(
        BattleTurn(
          turnNumber: turnCount,
          attackerIsPlayer: playerTurn,
          damage: damage,
          isCritical: isCrit,
          isSkill: isSkill,
          effectiveness: eff,
          message: buffer.toString(),
          playerHpAfter: playerHp,
          enemyHpAfter: enemyHp,
        ),
      );

      playerTurn = !playerTurn;
    }

    return BattleResult(
      turns: turns,
      playerWon: enemyHp <= 0 || playerHp >= enemyHp,
      playerMaxHp: player.effectiveHp,
      enemyMaxHp: enemy.effectiveHp,
    );
  }

  static GrimCharacter generateRivalFor(GrimCharacter player, {Random? random}) {
    final rng = random ?? Random();
    final elements = ElementType.values;
    final element = elements[rng.nextInt(elements.length)];
    final styles = ArtStyle.values;
    final style = styles[rng.nextInt(styles.length)];

    final rivalNames = [
      '메카티렉스',
      '구름슬라임',
      '네온폭스',
      '스타펭귄',
      '마그마킹',
      '초코고블린',
      '번개냥이',
    ];
    final rivalSkills = [
      ('무지개 빔', '알록달록한 빛줄기를 발사합니다!'),
      ('쿵쾅 스탬프', '땅을 흔드는 점프 공격을 합니다!'),
      ('스핀 회오리', '빙글빙글 돌며 빠르게 돌진합니다!'),
    ];
    final skill = rivalSkills[rng.nextInt(rivalSkills.length)];

    // Match power closely for exciting battles
    final hp =
        max(85, (player.effectiveHp * (0.9 + rng.nextDouble() * 0.2)).round());
    final atk = max(
        20, (player.effectiveAtk * (0.88 + rng.nextDouble() * 0.22)).round());
    final spd = max(
        18, (player.effectiveSpd * (0.88 + rng.nextDouble() * 0.24)).round());

    return GrimCharacter(
      id: 'rival_${DateTime.now().millisecondsSinceEpoch}',
      name: rivalNames[rng.nextInt(rivalNames.length)],
      title: '아레나 도전자',
      element: element,
      rarity: player.rarity,
      style: style,
      hp: hp,
      atk: atk,
      spd: spd,
      skillName: skill.$1,
      skillDesc: skill.$2,
      catchphrase: '네 그림 실력, 어디 한번 볼까?',
      story: '배틀 아레나에서 기다리고 있던 강력한 라이벌 그리몬입니다.',
      primaryColorValue: element.color.toARGB32(),
      accentColorValue: 0xFFFFD93D,
      createdAt: DateTime.now(),
    );
  }
}
