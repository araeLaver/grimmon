import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:grimmon/main.dart';
import 'package:grimmon/models/daily_mission.dart';
import 'package:grimmon/models/drawing_stroke.dart';
import 'package:grimmon/models/grim_character.dart';
import 'package:grimmon/models/school_ranking.dart';
import 'package:grimmon/services/app_state.dart';
import 'package:grimmon/services/battle_engine.dart';
import 'package:grimmon/services/content_moderation_service.dart';
import 'package:grimmon/services/drawing_analyzer.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('GrimMon Core Logic', () {
    test('DrawingAnalyzer detects fire element from red strokes', () {
      final strokes = [
        const DrawingStroke(
          points: [Offset(0, 0), Offset(50, 50), Offset(100, 20)],
          color: Color(0xFFFF3B30),
          strokeWidth: 10,
        ),
      ];
      final analysis = DrawingAnalyzer.analyze(
        strokes: strokes,
        style: ArtStyle.toy3d,
        random: Random(42),
      );
      expect(analysis.element, ElementType.fire);
      expect(analysis.hp, greaterThan(100));
      expect(analysis.atk, greaterThan(20));
    });

    test('Challenge code round-trip preserves character stats', () {
      final original = GrimCharacter(
        id: 'c1',
        name: '불꽃룡',
        title: '뜨거운 용사',
        element: ElementType.fire,
        rarity: Rarity.ssr,
        style: ArtStyle.anime,
        hp: 210,
        atk: 55,
        spd: 44,
        skillName: '메테오 크레파스',
        skillDesc: '강력한 유성우 공격!',
        catchphrase: '덤벼라!',
        story: '테스트 스토리',
        primaryColorValue: 0xFFFF5A36,
        accentColorValue: 0xFFFFD93D,
        createdAt: DateTime(2026, 12, 13),
      );

      final code = original.toChallengeCode();
      expect(code.startsWith('GRIM-'), isTrue);

      final decoded = GrimCharacter.fromChallengeCode(code);
      expect(decoded, isNotNull);
      expect(decoded!.name, '불꽃룡');
      expect(decoded.element, ElementType.fire);
      expect(decoded.rarity, Rarity.ssr);
      expect(decoded.hp, 210);
      expect(decoded.atk, 55);
      expect(decoded.spd, 44);
    });

    test('BattleEngine produces a valid battle with turns and winner', () {
      final player = GrimCharacter(
        id: 'p1',
        name: '아쿠몬',
        title: '파도 기사',
        element: ElementType.water,
        rarity: Rarity.rare,
        style: ArtStyle.toy3d,
        hp: 160,
        atk: 40,
        spd: 35,
        skillName: '버블 샷',
        skillDesc: '물방울 공격',
        catchphrase: '첨벙!',
        story: '스토리',
        primaryColorValue: 0xFF1EA7FD,
        accentColorValue: 0xFFFFD93D,
        createdAt: DateTime(2026, 12, 13),
      );
      final enemy = BattleEngine.generateRivalFor(player, random: Random(7));
      final result = BattleEngine.simulate(
        player: player,
        enemy: enemy,
        random: Random(7),
      );

      expect(result.turns, isNotEmpty);
      expect(result.playerMaxHp, 160);
      expect(
        result.turns.last.playerHpAfter == 0 ||
            result.turns.last.enemyHpAfter == 0 ||
            result.turns.length == 30,
        isTrue,
      );
    });

    test('AppState invite code grants +5 tickets and blocks duplicate reuse',
        () async {
      SharedPreferences.setMockInitialValues({});
      final state = AppState();
      await state.init();

      final initialTickets = state.tickets;
      final err1 = await state.redeemInviteCode('WELCOME');
      expect(err1, isNull);
      expect(state.tickets, initialTickets + 5);

      final err2 = await state.redeemInviteCode('WELCOME');
      expect(err2, isNotNull);
    });

    test('School registration, scoring, and daily mission rewards work',
        () async {
      SharedPreferences.setMockInitialValues({});
      final state = AppState();
      await state.init();

      final created = await state.registerAndJoinSchool(
        name: '서울햇살초등학교',
        region: '서울',
        level: SchoolLevel.elementary,
      );
      expect(state.mySchool?.id, created.id);
      expect(state.mySchool?.score, 100);
      expect(state.mySchoolRank, isNotNull);

      final testChar = GrimCharacter(
        id: 'm1',
        name: '별빛냥',
        title: '은하수 친구',
        element: ElementType.cosmic,
        rarity: Rarity.rare,
        style: ArtStyle.toy3d,
        hp: 140,
        atk: 32,
        spd: 28,
        skillName: '별똥별 펀치',
        skillDesc: '반짝 공격!',
        catchphrase: '야옹!',
        story: '스토리',
        primaryColorValue: 0xFF8E54FF,
        accentColorValue: 0xFFFFD93D,
        createdAt: DateTime(2026, 12, 14),
      );

      // Summoning grants +30 school points and completes summon mission
      await state.addCharacter(testChar);
      expect(state.mySchool?.score, 130);

      // Battle win grants +50 school points and completes battleWin mission
      await state.recordBattleOutcome(testChar.id, true);
      expect(state.mySchool?.score, 180);

      // Share grants +25 school points and completes shareCard mission
      await state.recordShareAction();
      expect(state.mySchool?.score, 205);

      // Claim individual mission rewards + all-clear bonus
      final beforeTickets = state.tickets;
      expect(await state.claimMissionReward(MissionType.summon), isTrue);
      expect(await state.claimMissionReward(MissionType.battleWin), isTrue);
      expect(await state.claimMissionReward(MissionType.shareCard), isTrue);
      expect(state.canClaimAllClear, isTrue);
      expect(await state.claimAllClearBonus(), isTrue);

      // Tickets: +1 (summon) +1 (battle) +2 (share) +3 (all-clear) = +7
      expect(state.tickets, beforeTickets + 7);
      // School points: 205 + 40*3 + 60 = 385
      expect(state.mySchool?.score, 385);
    });

    test('Character EXP triggers 3-stage evolution and boosts effective stats',
        () async {
      SharedPreferences.setMockInitialValues({});
      final state = AppState();
      await state.init();

      final baby = GrimCharacter(
        id: 'evo1',
        name: '꼬마공룡',
        title: '아기 용사',
        element: ElementType.leaf,
        rarity: Rarity.rare,
        style: ArtStyle.toy3d,
        hp: 120,
        atk: 30,
        spd: 25,
        skillName: '덩굴 펀치',
        skillDesc: '강력한 덩굴!',
        catchphrase: '크앙!',
        story: '스토리',
        primaryColorValue: 0xFF2ECC71,
        accentColorValue: 0xFFFFD93D,
        createdAt: DateTime(2026, 12, 14),
      );
      await state.addCharacter(baby);
      expect(state.characters.first.evolutionStage, 1);
      expect(state.characters.first.effectiveHp, 120);

      // +200 EXP -> Lv.3 -> Stage 2 evolution!
      final evolvedTo2 = await state.grantCharacterExp(baby.id, 200);
      expect(evolvedTo2, isTrue);
      expect(state.characters.first.level, 3);
      expect(state.characters.first.evolutionStage, 2);
      expect(state.characters.first.effectiveHp, greaterThan(120));

      // +200 EXP -> Lv.5 -> Stage 3 ultimate evolution!
      final evolvedTo3 = await state.grantCharacterExp(baby.id, 200);
      expect(evolvedTo3, isTrue);
      expect(state.characters.first.level, 5);
      expect(state.characters.first.evolutionStage, 3);
      expect(state.characters.first.evolutionLabel, '👑 궁극 그리몬');
    });

    test('7-day attendance check-in and daily rewarded ticket limits work',
        () async {
      SharedPreferences.setMockInitialValues({});
      final state = AppState();
      await state.init();

      final initialTickets = state.tickets;
      expect(state.hasCheckedInToday, isFalse);

      // Day 1 attendance grants +2 tickets
      final r1 = await state.claimDailyAttendance();
      expect(r1, isNotNull);
      expect(r1!.day, 1);
      expect(state.hasCheckedInToday, isTrue);
      expect(state.tickets, initialTickets + 2);

      // Duplicate check-in on the same day is blocked
      final r2 = await state.claimDailyAttendance();
      expect(r2, isNull);

      // Rewarded ad tickets: max 3 views/day (+2 tickets each = +6)
      expect(await state.claimRewardedAdTickets(), isTrue);
      expect(await state.claimRewardedAdTickets(), isTrue);
      expect(await state.claimRewardedAdTickets(), isTrue);
      expect(await state.claimRewardedAdTickets(), isFalse);
      expect(state.remainingRewardViews, 0);
      expect(state.tickets, initialTickets + 2 + 6);
    });

    test('ContentModerationService blocks objectionable words and PII, and blockSchool hides school',
        () async {
      expect(ContentModerationService.isSafeText('서울하늘초등학교'), isTrue);
      expect(ContentModerationService.isSafeText('불꽃꼬마룡'), isTrue);
      expect(ContentModerationService.isSafeText('nude photo'), isFalse);
      expect(ContentModerationService.isSafeText('씨발학교'), isFalse);
      expect(ContentModerationService.isSafeText('010-1234-5678'), isFalse);
      expect(
        ContentModerationService.sanitizeOrFallback('nsfw monster', '별빛몬'),
        '별빛몬',
      );

      SharedPreferences.setMockInitialValues({});
      final state = AppState();
      await state.init();

      final targetId = state.rankedSchools.first.id;
      await state.reportContent(
        targetId: targetId,
        targetType: 'school',
        reason: 'test_report',
      );
      await state.blockSchool(targetId);

      expect(state.reportedItems, isNotEmpty);
      expect(state.rankedSchools.any((s) => s.id == targetId), isFalse);
    });
  });

  testWidgets('HomeScreen renders brand, school banner, missions, and CTA',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    final appState = AppState();
    await appState.init();

    await tester.pumpWidget(GrimMonApp(appState: appState));
    await tester.pumpAndSettle();

    expect(find.text('🎨 그리몬'), findsOneWidget);
    expect(find.text('새 그림 그려서 캐릭터 만들기!'), findsOneWidget);
    expect(find.text('전국 학교 대항전 참가하기!'), findsOneWidget);
    expect(find.text('🎯 오늘의 바이럴 미션'), findsOneWidget);
    expect(find.text('📅 7일 연속 출석 & 무료 충전'), findsOneWidget);
    expect(find.text('배틀 아레나'), findsOneWidget);
    expect(find.text('내 도감'), findsOneWidget);
  });
}
