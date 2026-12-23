import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import '../models/school_ranking.dart';
import '../services/app_state.dart';
import '../services/content_moderation_service.dart';
import '../theme/app_theme.dart';

class SchoolRankingScreen extends StatefulWidget {
  const SchoolRankingScreen({super.key});

  @override
  State<SchoolRankingScreen> createState() => _SchoolRankingScreenState();
}

class _SchoolRankingScreenState extends State<SchoolRankingScreen> {
  SchoolLevel? _selectedLevel;

  void _openRegisterSchoolSheet(BuildContext context) {
    final nameController = TextEditingController();
    final regionController = TextEditingController();
    SchoolLevel chosenLevel = SchoolLevel.elementary;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.bg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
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
                '🏫 우리 학교 · 유치원 등록하기',
                style: TextStyle(fontSize: 19, fontWeight: FontWeight.w900),
              ),
              const SizedBox(height: 6),
              const Text(
                '목록에 없는 학교나 유치원을 등록하면 즉시 100점과 함께 전국 대항전에 참가해요!',
                style: TextStyle(color: AppTheme.inkSub, fontSize: 13),
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 8,
                children: SchoolLevel.values.map((level) {
                  final active = chosenLevel == level;
                  return ChoiceChip(
                    selected: active,
                    label: Text('${level.emoji} ${level.label}'),
                    selectedColor: AppTheme.secondary,
                    labelStyle: TextStyle(
                      fontWeight: FontWeight.w800,
                      color: active ? Colors.white : AppTheme.ink,
                    ),
                    onSelected: (_) => setModalState(() => chosenLevel = level),
                  );
                }).toList(),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: nameController,
                decoration: InputDecoration(
                  labelText: '학교 / 유치원 이름',
                  hintText: '예: 서울햇살초등학교',
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: regionController,
                decoration: InputDecoration(
                  labelText: '지역 (선택)',
                  hintText: '예: 서울, 경기, 부산',
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () async {
                    if (nameController.text.trim().length < 2) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('학교/유치원 이름을 2글자 이상 입력해 주세요!')),
                      );
                      return;
                    }
                    final nameError = ContentModerationService.validateText(
                      nameController.text,
                    );
                    final regionError = ContentModerationService.validateText(
                      regionController.text,
                    );
                    if (nameError != null || regionError != null) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          backgroundColor: const Color(0xFFD63031),
                          content: Text(nameError ?? regionError!),
                        ),
                      );
                      return;
                    }
                    final created = await context
                        .read<AppState>()
                        .registerAndJoinSchool(
                          name: nameController.text,
                          region: regionController.text,
                          level: chosenLevel,
                        );
                    if (!context.mounted) return;
                    Navigator.pop(ctx);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('🎉 ${created.name} 팀에 합류했어요! 지금부터 점수가 쌓여요!'),
                      ),
                    );
                  },
                  child: const Text('우리 학교로 참가하기!'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _shareSchoolRally(AppState appState, SchoolEntry school) async {
    final rank = appState.mySchoolRank ?? 1;
    await SharePlus.instance.share(
      ShareParams(
        text:
            '🔥 [${school.name}] 지금 그리몬 전국 대항전 $rank위 (${school.score}점)!\n'
            '같이 그림 그려서 우리 학교 1등 만들자! 🏆\n'
            '초대 코드 [${appState.myInviteCode}] 입력하면 소환권 +5장!',
      ),
    );
    await appState.recordShareAction();
  }

  void _openSchoolSafetyMenu(BuildContext context, SchoolEntry school) {
    final appState = context.read<AppState>();
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppTheme.bg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '🛡️ ${school.name} 안전 관리',
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 10),
              ListTile(
                leading: const Icon(Icons.flag_rounded, color: Colors.orange),
                title: const Text(
                  '부적절한 학교명 신고하기',
                  style: TextStyle(fontWeight: FontWeight.w800),
                ),
                subtitle: const Text('욕설·사칭·불쾌한 이름을 신고하고 즉시 숨깁니다.'),
                onTap: () async {
                  await appState.reportContent(
                    targetId: school.id,
                    targetType: 'school',
                    reason: 'inappropriate_school_name',
                  );
                  await appState.blockSchool(school.id);
                  if (!context.mounted) return;
                  Navigator.pop(ctx);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        '✅ 신고가 접수되었으며 [${school.name}]을(를) 목록에서 숨겼어요.',
                      ),
                    ),
                  );
                },
              ),
              ListTile(
                leading: const Icon(Icons.block_rounded, color: Colors.red),
                title: const Text(
                  '이 학교 숨기기 (차단)',
                  style: TextStyle(fontWeight: FontWeight.w800),
                ),
                subtitle: const Text('내 랭킹 화면에서 더 이상 표시하지 않습니다.'),
                onTap: () async {
                  await appState.blockSchool(school.id);
                  if (!context.mounted) return;
                  Navigator.pop(ctx);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('🚫 [${school.name}]을(를) 차단(숨김) 처리했어요.'),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final mySchool = appState.mySchool;
    final myRank = appState.mySchoolRank;
    final pointsGap = appState.pointsToNextRank;
    final schools = appState.rankedSchoolsByLevel(_selectedLevel);

    return Scaffold(
      appBar: AppBar(
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('🏆 전국 학교 대항전'),
            if (appState.hasFirebaseProject) ...[
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: AppTheme.accentMint,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Text(
                  'LIVE',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 10,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ],
          ],
        ),
        actions: [
          if (appState.hasFirebaseProject)
            IconButton(
              tooltip: '실시간 랭킹 새로고침',
              icon: appState.syncingSchools
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.sync_rounded),
              onPressed: appState.syncingSchools
                  ? null
                  : () async {
                      final ok = await appState.syncSchoolLeaderboard();
                      if (!context.mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            ok
                                ? '☁️ 실시간 전국 학교 랭킹을 업데이트했어요!'
                                : '서버 연결을 확인해 주세요. (로컬 랭킹 유지 중)',
                          ),
                        ),
                      );
                    },
            ),
          TextButton.icon(
            onPressed: () => _openRegisterSchoolSheet(context),
            icon: const Icon(Icons.add_home_work_rounded, size: 18),
            label: const Text(
              '학교등록',
              style: TextStyle(fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          // My School Hero Banner
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(26),
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFFFF5E3A), Color(0xFFFF9F1A)],
                ),
                boxShadow: [
                  BoxShadow(
                    color: AppTheme.primary.withValues(alpha: 0.28),
                    blurRadius: 16,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: mySchool == null
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          '🏫 아직 우리 학교가 없어요!',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 19,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '유치원·초등·중학교를 선택하면 그림 소환(+30), 배틀 승리(+50)마다 우리 학교 순위가 올라가요!',
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.92),
                            fontSize: 13,
                          ),
                        ),
                        const SizedBox(height: 12),
                        ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.white,
                            foregroundColor: AppTheme.primary,
                          ),
                          onPressed: () => _openRegisterSchoolSheet(context),
                          icon: const Icon(Icons.flag_rounded),
                          label: const Text('우리 학교 등록하고 참가하기'),
                        ),
                      ],
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.24),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                '전국 $myRank위 · ${mySchool.region}',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w900,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                            const Spacer(),
                            Text(
                              '${mySchool.score}점',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 22,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          '${mySchool.level.emoji} ${mySchool.name}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 21,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          pointsGap == null
                              ? '👑 현재 전국 1위! 친구들과 함께 1위를 지켜보세요!'
                              : '🔥 다음 순위까지 딱 $pointsGap점 남았어요!',
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.95),
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 12),
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.white,
                              foregroundColor: AppTheme.primary,
                            ),
                            onPressed: () =>
                                _shareSchoolRally(appState, mySchool),
                            icon: const Icon(Icons.campaign_rounded),
                            label: const Text('단톡방에 친구 불러모으기 (+25점)'),
                          ),
                        ),
                      ],
                    ),
            ),
          ),
          // Level Filter Bar
          SizedBox(
            height: 42,
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              scrollDirection: Axis.horizontal,
              children: [
                ChoiceChip(
                  selected: _selectedLevel == null,
                  label: const Text('전체 랭킹'),
                  onSelected: (_) => setState(() => _selectedLevel = null),
                ),
                const SizedBox(width: 8),
                ...SchoolLevel.values.map(
                  (lvl) => Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      selected: _selectedLevel == lvl,
                      label: Text('${lvl.emoji} ${lvl.shortLabel}'),
                      selectedColor: AppTheme.secondary,
                      labelStyle: TextStyle(
                        fontWeight: FontWeight.w800,
                        color: _selectedLevel == lvl
                            ? Colors.white
                            : AppTheme.ink,
                      ),
                      onSelected: (_) => setState(() => _selectedLevel = lvl),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          // Ranked School List
          Expanded(
            child: ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
              itemCount: schools.length,
              separatorBuilder: (_, _) => const SizedBox(height: 8),
              itemBuilder: (context, index) {
                final school = schools[index];
                final rank = index + 1;
                final isMine = mySchool?.id == school.id;

                final medal = switch (rank) {
                  1 => '🥇',
                  2 => '🥈',
                  3 => '🥉',
                  _ => '$rank',
                };

                return GestureDetector(
                  onTap: isMine
                      ? null
                      : () async {
                          await appState.selectSchool(school.id);
                          if (!context.mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                '${school.name} 팀으로 변경했어요! 이제부터 점수가 적립돼요 🔥',
                              ),
                            ),
                          );
                        },
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 14,
                    ),
                    decoration: BoxDecoration(
                      color: isMine ? const Color(0xFFFFF4E6) : Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: isMine
                            ? AppTheme.primary
                            : const Color(0xFFEEE7D8),
                        width: isMine ? 2 : 1.2,
                      ),
                    ),
                    child: Row(
                      children: [
                        SizedBox(
                          width: 34,
                          child: Center(
                            child: Text(
                              medal,
                              style: TextStyle(
                                fontSize: rank <= 3 ? 24 : 16,
                                fontWeight: FontWeight.w900,
                                color: AppTheme.ink,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Flexible(
                                    child: Text(
                                      school.name,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w900,
                                        fontSize: 15,
                                      ),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  if (isMine) ...[
                                    const SizedBox(width: 6),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 6,
                                        vertical: 2,
                                      ),
                                      decoration: BoxDecoration(
                                        color: AppTheme.primary,
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: const Text(
                                        'MY',
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontSize: 10,
                                          fontWeight: FontWeight.w900,
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                              Text(
                                '${school.level.emoji} ${school.region} · 참여 ${school.memberCount}명',
                                style: const TextStyle(
                                  color: AppTheme.inkSub,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              '${school.score}점',
                              style: const TextStyle(
                                fontWeight: FontWeight.w900,
                                fontSize: 16,
                                color: AppTheme.secondary,
                              ),
                            ),
                            if (!isMine)
                              const Text(
                                '탭하여 합류',
                                style: TextStyle(
                                  fontSize: 10,
                                  color: AppTheme.inkSub,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                          ],
                        ),
                        IconButton(
                          tooltip: '신고 및 차단',
                          icon: const Icon(
                            Icons.more_vert_rounded,
                            size: 20,
                            color: AppTheme.inkSub,
                          ),
                          onPressed: () =>
                              _openSchoolSafetyMenu(context, school),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
