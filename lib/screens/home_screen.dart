import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import '../models/attendance_state.dart';
import '../models/daily_mission.dart';
import '../services/app_state.dart';
import '../services/rewarded_ad_service.dart';
import '../theme/app_theme.dart';
import '../widgets/animated_character_widget.dart';
import 'battle_screen.dart';
import 'character_detail_screen.dart';
import 'collection_screen.dart';
import 'draw_screen.dart';
import 'school_ranking_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  void _openInviteSheet(BuildContext context) {
    final appState = context.read<AppState>();
    final codeController = TextEditingController();

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.bg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(
          22,
          20,
          22,
          MediaQuery.of(ctx).viewInsets.bottom + 24,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              '🎁 친구 초대하고 소환권 +5장 받기!',
              style: TextStyle(fontSize: 19, fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 6),
            const Text(
              '친구에게 내 초대 코드를 공유하거나, 친구의 초대 코드를 입력하면 바로 소환권 5장을 받아요.',
              style: TextStyle(color: AppTheme.inkSub, fontSize: 13),
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: const Color(0xFFE5DFD2)),
              ),
              child: Row(
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        '내 초대 코드',
                        style: TextStyle(
                          fontSize: 11,
                          color: AppTheme.inkSub,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        appState.myInviteCode,
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w900,
                          color: AppTheme.secondary,
                          letterSpacing: 1.2,
                        ),
                      ),
                    ],
                  ),
                  const Spacer(),
                  IconButton(
                    tooltip: '복사',
                    icon: const Icon(Icons.copy_rounded),
                    onPressed: () {
                      Clipboard.setData(
                        ClipboardData(text: appState.myInviteCode),
                      );
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('내 초대 코드를 복사했어요!')),
                      );
                    },
                  ),
                  ElevatedButton(
                    onPressed: () {
                      SharePlus.instance.share(
                        ShareParams(
                          text:
                              '🎨 그리몬(GrimMon)에서 내 그림이 캐릭터로 변신해!\n'
                              '초대 코드 [${appState.myInviteCode}] 입력하고 소환권 +5장 받아가! 🎁',
                        ),
                      );
                    },
                    child: const Text('공유'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: codeController,
                    textCapitalization: TextCapitalization.characters,
                    decoration: InputDecoration(
                      hintText: '친구 코드 입력 (예: WELCOME)',
                      filled: true,
                      fillColor: Colors.white,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.accentMint,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 16,
                    ),
                  ),
                  onPressed: () async {
                    final error =
                        await appState.redeemInviteCode(codeController.text);
                    if (!context.mounted) return;
                    if (error != null) {
                      ScaffoldMessenger.of(context)
                          .showSnackBar(SnackBar(content: Text(error)));
                    } else {
                      Navigator.pop(ctx);
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('🎉 축하해요! 소환권 +5장이 지급되었어요!'),
                        ),
                      );
                    }
                  },
                  child: const Text('받기'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _openSettingsSheet(BuildContext context) {
    final appState = context.read<AppState>();
    final keyController = TextEditingController(text: appState.geminiApiKey);
    final fbController =
        TextEditingController(text: appState.firebaseProjectId);

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.bg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(
          22,
          20,
          22,
          MediaQuery.of(ctx).viewInsets.bottom + 24,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              '⚙️ AI 이미지 변신 & 실시간 서버 설정',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 6),
            const Text(
              '키 없이도 로컬 모드로 100% 동작합니다.\n'
              '• Gemini API 키: 내 그림을 진짜 3D/애니 일러스트로 AI 변신!\n'
              '• Firebase Project ID: Cloud Firestore 실시간 전국 학교 랭킹 동기화!',
              style: TextStyle(color: AppTheme.inkSub, fontSize: 12.5),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: keyController,
              obscureText: true,
              decoration: InputDecoration(
                labelText: 'Gemini API Key (AI 그림 변신)',
                hintText: 'AIza...',
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: fbController,
              decoration: InputDecoration(
                labelText: 'Firebase Project ID (실시간 학교 랭킹)',
                hintText: '예: grimmon-live-12345',
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
            ),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () async {
                  await appState.setGeminiApiKey(keyController.text);
                  await appState.setFirebaseProjectId(fbController.text);
                  if (!context.mounted) return;
                  Navigator.pop(ctx);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        '설정이 저장됐어요! '
                        '${appState.hasGeminiKey ? "✨ AI 변신 ON " : ""}'
                        '${appState.hasFirebaseProject ? "☁️ Firebase LIVE ON" : ""}',
                      ),
                    ),
                  );
                },
                child: const Text('저장하기'),
              ),
            ),
            const SizedBox(height: 8),
            Center(
              child: TextButton.icon(
                onPressed: () {
                  showDialog<void>(
                    context: ctx,
                    builder: (dCtx) => AlertDialog(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(22),
                      ),
                      title: const Text(
                        '🔒 개인정보처리방침',
                        style: TextStyle(fontWeight: FontWeight.w900),
                      ),
                      content: const Text(
                        '그리몬은 회원가입이나 실명 정보를 수집하지 않습니다.\n\n'
                        '• 모든 그림과 캐릭터 도감은 기기 내부에만 안전하게 저장됩니다.\n'
                        '• 카메라/앨범 권한은 종이 그림을 불러올 때만 사용됩니다.\n'
                        '• 앱 삭제 시 모든 로컬 데이터가 즉시 삭제됩니다.',
                        style: TextStyle(fontSize: 13, height: 1.5),
                      ),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(dCtx),
                          child: const Text('확인'),
                        ),
                      ],
                    ),
                  );
                },
                icon: const Icon(Icons.privacy_tip_outlined, size: 16),
                label: const Text(
                  '개인정보처리방침 안내',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final featured = appState.featuredCharacter;

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Top bar: Brand + Ticket pill + Settings
              Row(
                children: [
                  const Text(
                    '🎨 그리몬',
                    style: TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.w900,
                      color: AppTheme.ink,
                      letterSpacing: -0.5,
                    ),
                  ),
                  const Spacer(),
                  GestureDetector(
                    onTap: () => _openInviteSheet(context),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 7,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFF0C2),
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: AppTheme.accentYellow),
                      ),
                      child: Row(
                        children: [
                          const Text('🎟️', style: TextStyle(fontSize: 15)),
                          const SizedBox(width: 4),
                          Text(
                            '${appState.tickets}장',
                            style: const TextStyle(
                              fontWeight: FontWeight.w900,
                              color: AppTheme.ink,
                            ),
                          ),
                          const SizedBox(width: 4),
                          const Icon(Icons.add_circle_rounded,
                              size: 16, color: AppTheme.primary),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  IconButton(
                    tooltip: 'AI 엔진 설정',
                    icon: Icon(
                      Icons.settings_rounded,
                      color: appState.hasGeminiKey
                          ? AppTheme.secondary
                          : AppTheme.inkSub,
                    ),
                    onPressed: () => _openSettingsSheet(context),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              // Featured Character Stage or Welcome Banner
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(30),
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xFF5B4BFF), Color(0xFF8E54FF)],
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: AppTheme.secondary.withValues(alpha: 0.3),
                      blurRadius: 20,
                      offset: const Offset(0, 10),
                    ),
                  ],
                ),
                child: featured == null
                    ? Column(
                        children: [
                          const Text('✨🦖🤖🦄✨',
                              style: TextStyle(fontSize: 34)),
                          const SizedBox(height: 10),
                          const Text(
                            '네가 그린 그림이 살아 움직여!',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 21,
                              fontWeight: FontWeight.w900,
                            ),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 6),
                          Text(
                            '낙서도 OK! 공룡, 괴물, 내 캐릭터를 그려서\n친구들과 배틀하고 카드로 자랑해보자!',
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.88),
                              fontSize: 13,
                              height: 1.4,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ],
                      )
                    : Row(
                        children: [
                          AnimatedCharacterWidget(
                            character: featured,
                            size: 126,
                            onTapReaction: () {
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => CharacterDetailScreen(
                                    characterId: featured.id,
                                  ),
                                ),
                              );
                            },
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withValues(alpha: 0.2),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: const Text(
                                    '⭐ 대표 그리몬',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  featured.name,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 23,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                                Text(
                                  '${featured.element.emoji} 전투력 ${featured.powerScore}',
                                  style: TextStyle(
                                    color: Colors.white.withValues(alpha: 0.9),
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 10),
                                ElevatedButton(
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: Colors.white,
                                    foregroundColor: AppTheme.secondary,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 14,
                                      vertical: 8,
                                    ),
                                  ),
                                  onPressed: () {
                                    Navigator.of(context).push(
                                      MaterialPageRoute(
                                        builder: (_) => CharacterDetailScreen(
                                          characterId: featured.id,
                                        ),
                                      ),
                                    );
                                  },
                                  child: const Text('놀이터 & 공유 →'),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
              ),
              const SizedBox(height: 18),
              // Primary Hero CTA: Draw!
              SizedBox(
                width: double.infinity,
                height: 64,
                child: ElevatedButton.icon(
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const DrawScreen()),
                    );
                  },
                  icon: const Icon(Icons.brush_rounded, size: 28),
                  label: const Text(
                    '새 그림 그려서 캐릭터 만들기!',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
                  ),
                ),
              ),
              // School Rivalry Quick Banner
              const SizedBox(height: 12),
              GestureDetector(
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const SchoolRankingScreen(),
                    ),
                  );
                },
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFF4E6),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: AppTheme.primary.withValues(alpha: 0.4),
                      width: 1.5,
                    ),
                  ),
                  child: Row(
                    children: [
                      const Text('🏆', style: TextStyle(fontSize: 24)),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              appState.mySchool == null
                                  ? '전국 학교 대항전 참가하기!'
                                  : '${appState.mySchool!.name} · 전국 ${appState.mySchoolRank}위',
                              style: const TextStyle(
                                fontWeight: FontWeight.w900,
                                fontSize: 14,
                                color: AppTheme.ink,
                              ),
                            ),
                            Text(
                              appState.mySchool == null
                                  ? '우리 유치원·초등·중학교 등록하고 1등 만들기 🔥'
                                  : '현재 ${appState.mySchool!.score}점 · 탭해서 실시간 순위 보기',
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppTheme.inkSub,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Icon(
                        Icons.chevron_right_rounded,
                        color: AppTheme.primary,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),
              // Daily Viral Missions Card
              _DailyMissionsCard(appState: appState),
              const SizedBox(height: 14),
              // 7-Day Attendance Streak & Rewarded Ticket Card
              _AttendanceAndRewardCard(appState: appState),
              const SizedBox(height: 14),
              // 2-column feature cards: Battle Arena & Collection
              Row(
                children: [
                  Expanded(
                    child: _menuCard(
                      emoji: '⚔️',
                      title: '배틀 아레나',
                      subtitle: '누적 ${appState.totalWins}승',
                      color: const Color(0xFFFFEFEA),
                      onTap: () {
                        if (featured == null) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('먼저 캐릭터를 하나 그려서 소환해 주세요! 🎨'),
                            ),
                          );
                          return;
                        }
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) =>
                                BattleScreen(playerCharacter: featured),
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _menuCard(
                      emoji: '📖',
                      title: '내 도감',
                      subtitle: '총 ${appState.characters.length}마리 수집',
                      color: const Color(0xFFEEF2FF),
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const CollectionScreen(),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              // Viral Invite Banner
              GestureDetector(
                onTap: () => _openInviteSheet(context),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE6FBF5),
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(
                      color: AppTheme.accentMint.withValues(alpha: 0.45),
                      width: 1.5,
                    ),
                  ),
                  child: const Row(
                    children: [
                      Text('🎁', style: TextStyle(fontSize: 28)),
                      SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '친구 초대하고 소환권 +5장 받기',
                              style: TextStyle(
                                fontWeight: FontWeight.w900,
                                fontSize: 15,
                                color: AppTheme.ink,
                              ),
                            ),
                            Text(
                              '초대 코드 WELCOME을 입력해보세요!',
                              style: TextStyle(
                                fontSize: 12,
                                color: AppTheme.inkSub,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Icon(Icons.chevron_right_rounded, color: AppTheme.ink),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _menuCard({
    required String emoji,
    required String title,
    required String subtitle,
    required Color color,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: Colors.black.withValues(alpha: 0.05)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(emoji, style: const TextStyle(fontSize: 30)),
            const SizedBox(height: 8),
            Text(
              title,
              style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w900,
                color: AppTheme.ink,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              subtitle,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: AppTheme.inkSub,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DailyMissionsCard extends StatelessWidget {
  final AppState appState;

  const _DailyMissionsCard({required this.appState});

  @override
  Widget build(BuildContext context) {
    final completedCount =
        appState.missions.where((m) => m.isCompleted).length;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Text(
                  '🎯 오늘의 바이럴 미션',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900),
                ),
                const Spacer(),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEEF2FF),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    '$completedCount / ${appState.missions.length} 완료',
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.secondary,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            ...appState.missions.map(
              (m) => _missionRow(context, m),
            ),
            if (appState.canClaimAllClear || appState.allClearClaimed) ...[
              const Divider(height: 18),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: appState.allClearClaimed
                        ? const Color(0xFFD1D5DB)
                        : AppTheme.accentYellow,
                    foregroundColor: AppTheme.ink,
                    padding: const EdgeInsets.symmetric(vertical: 11),
                  ),
                  onPressed: appState.canClaimAllClear
                      ? () async {
                          final ok = await appState.claimAllClearBonus();
                          if (ok && context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content:
                                    Text('🎉 올클리어 보너스! 소환권 +3장 & 학교 점수 +60점!'),
                              ),
                            );
                          }
                        }
                      : null,
                  icon: const Icon(Icons.emoji_events_rounded, size: 18),
                  label: Text(
                    appState.allClearClaimed
                        ? '오늘의 올클리어 보너스 완료!'
                        : '올클리어 보너스 받기! (소환권 +3장)',
                    style: const TextStyle(fontWeight: FontWeight.w900),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _missionRow(BuildContext context, DailyMission mission) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Text(mission.type.emoji, style: const TextStyle(fontSize: 20)),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  mission.type.title,
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 13,
                    color: mission.claimed ? AppTheme.inkSub : AppTheme.ink,
                    decoration:
                        mission.claimed ? TextDecoration.lineThrough : null,
                  ),
                ),
                Text(
                  '보상: 소환권 +${mission.type.rewardTickets}장 · 학교 +${mission.type.schoolPoints}점',
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppTheme.inkSub,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          if (mission.claimed)
            const Icon(Icons.check_circle_rounded,
                color: AppTheme.accentMint, size: 22)
          else if (mission.canClaim)
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.accentMint,
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              onPressed: () async {
                final ok = await appState.claimMissionReward(mission.type);
                if (ok && context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        '🎁 소환권 +${mission.type.rewardTickets}장 & 학교 +${mission.type.schoolPoints}점 획득!',
                      ),
                    ),
                  );
                }
              },
              child: const Text(
                '받기',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w900),
              ),
            )
          else
            Text(
              '${mission.progress}/${mission.target}',
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                color: AppTheme.inkSub,
              ),
            ),
        ],
      ),
    );
  }
}

class _AttendanceAndRewardCard extends StatefulWidget {
  final AppState appState;

  const _AttendanceAndRewardCard({required this.appState});

  @override
  State<_AttendanceAndRewardCard> createState() =>
      _AttendanceAndRewardCardState();
}

class _AttendanceAndRewardCardState extends State<_AttendanceAndRewardCard> {
  bool _watchingReward = false;

  Future<void> _watchRewardedTicket() async {
    if (_watchingReward || widget.appState.remainingRewardViews <= 0) return;
    setState(() => _watchingReward = true);
    try {
      final earned = await RewardedAdService.showRewardedClip();
      if (!earned || !mounted) return;
      final ok = await widget.appState.claimRewardedAdTickets();
      if (ok && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              '🎬 보너스 완료! 소환권 +${RewardedAdService.rewardTicketsPerView}장이 충전되었어요!',
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _watchingReward = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final appState = widget.appState;
    final checkedToday = appState.hasCheckedInToday;
    final streak = appState.attendanceStreak;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Text(
                  '📅 7일 연속 출석 & 무료 충전',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900),
                ),
                const Spacer(),
                Text(
                  '$streak/7일',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w900,
                    color: AppTheme.primary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: AttendanceReward.sevenDayTable.map((item) {
                final done = item.day <= streak;
                final isNext = !checkedToday && item.day == appState.nextAttendanceDay;
                return Expanded(
                  child: Container(
                    margin: const EdgeInsets.symmetric(horizontal: 2),
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    decoration: BoxDecoration(
                      color: done
                          ? const Color(0xFFE6FBF5)
                          : (isNext
                              ? const Color(0xFFFFF0C2)
                              : const Color(0xFFF6F4EE)),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: done
                            ? AppTheme.accentMint
                            : (isNext
                                ? AppTheme.accentYellow
                                : const Color(0xFFE5DFD2)),
                        width: isNext ? 2 : 1,
                      ),
                    ),
                    child: Column(
                      children: [
                        Text(
                          '${item.day}일',
                          style: const TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            color: AppTheme.inkSub,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          done ? '✅' : (item.day == 7 ? '🎁' : '🎟️'),
                          style: const TextStyle(fontSize: 14),
                        ),
                        Text(
                          '+${item.tickets}',
                          style: const TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w900,
                            color: AppTheme.ink,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: checkedToday
                          ? const Color(0xFFD1D5DB)
                          : AppTheme.primary,
                      padding: const EdgeInsets.symmetric(vertical: 11),
                    ),
                    onPressed: checkedToday
                        ? null
                        : () async {
                            final reward =
                                await appState.claimDailyAttendance();
                            if (reward != null && context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    '🎉 ${reward.label} 출석 완료! 소환권 +${reward.tickets}장 & 학교 +${reward.schoolPoints}점!',
                                  ),
                                ),
                              );
                            }
                          },
                    child: Text(
                      checkedToday
                          ? '오늘 출석 완료 ✅'
                          : '출석 도장 찍기 (+${appState.nextAttendanceReward.tickets}장)',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: appState.remainingRewardViews > 0
                        ? AppTheme.secondary
                        : const Color(0xFFD1D5DB),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 11,
                    ),
                  ),
                  onPressed: (_watchingReward ||
                          appState.remainingRewardViews <= 0)
                      ? null
                      : _watchRewardedTicket,
                  icon: _watchingReward
                      ? const SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.play_circle_fill_rounded, size: 17),
                  label: Text(
                    _watchingReward
                        ? '충전 중...'
                        : '+2장 (${appState.remainingRewardViews})',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
