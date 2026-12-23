import 'dart:io';
import 'dart:math';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import '../models/grim_character.dart';
import '../services/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/animated_character_widget.dart';
import '../widgets/share_card_widget.dart';
import 'battle_screen.dart';

class CharacterDetailScreen extends StatefulWidget {
  final String characterId;

  const CharacterDetailScreen({super.key, required this.characterId});

  @override
  State<CharacterDetailScreen> createState() => _CharacterDetailScreenState();
}

class _CharacterDetailScreenState extends State<CharacterDetailScreen> {
  final GlobalKey _shareCardKey = GlobalKey();
  String? _speechBubble;
  bool _sharing = false;

  static const _playLines = [
    '히히! 간지러워~ 😆',
    '점프! 나 엄청 높게 뛰지? 🚀',
    '친구랑 배틀하고 싶어! ⚔️',
    '나를 그려줘서 고마워! 💖',
    '필살기 연습 중이야! 💥',
    '오늘 기분 최고야! ✨',
  ];

  Future<void> _triggerPlayReaction(GrimCharacter c) async {
    HapticFeedback.selectionClick();
    final rng = Random();
    setState(() {
      _speechBubble = rng.nextBool()
          ? c.catchphrase
          : _playLines[rng.nextInt(_playLines.length)];
    });
    final evolved = await context.read<AppState>().grantCharacterExp(c.id, 5);
    if (evolved && mounted) {
      HapticFeedback.heavyImpact();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('✨🎉 축하해요! ${c.name}이(가) 다음 단계로 진화했어요!'),
        ),
      );
    }
  }

  Future<void> _shareBeforeAfterCard(GrimCharacter c) async {
    if (_sharing) return;
    final appState = context.read<AppState>();
    setState(() => _sharing = true);
    try {
      final boundary = _shareCardKey.currentContext?.findRenderObject()
          as RenderRepaintBoundary?;
      if (boundary == null) return;
      final image = await boundary.toImage(pixelRatio: 2.5);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      final bytes = byteData?.buffer.asUint8List();
      if (bytes == null) return;

      final tempDir = await getTemporaryDirectory();
      final file = File('${tempDir.path}/grimmon_card_${c.id}.png');
      await file.writeAsBytes(bytes);

      final schoolLine = appState.mySchool != null
          ? '\n🏫 ${appState.mySchool!.name} (전국 ${appState.mySchoolRank}위) 응원 중!'
          : '';
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(file.path)],
          text:
              '내가 그린 그림이 [${c.rarity.badge}] ${c.name}(으)로 변신했어! 🎨✨$schoolLine\n'
              '배틀 도전 코드: ${c.toChallengeCode()}',
        ),
      );
      await appState.recordShareAction();
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('공유 창을 여는 중 문제가 생겼어요.')),
      );
    } finally {
      if (mounted) setState(() => _sharing = false);
    }
  }

  Future<void> _copyChallengeCode(GrimCharacter c) async {
    final code = c.toChallengeCode();
    await Clipboard.setData(ClipboardData(text: code));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('도전 코드가 복사됐어요! 카톡으로 친구에게 보내 배틀해보세요 ⚔️'),
      ),
    );
  }

  void _openReportCharacterDialog(BuildContext context, GrimCharacter c) {
    final appState = context.read<AppState>();
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        title: const Text(
          '🛡️ 부적절한 콘텐츠 신고',
          style: TextStyle(fontWeight: FontWeight.w900),
        ),
        content: const Text(
          '생성된 캐릭터나 문구에 부적절하거나 불편한 내용이 있나요?\n'
          '신고하시면 즉시 도감에서 삭제하고 안전 검토 기록에 남깁니다.',
          style: TextStyle(fontSize: 13.5, height: 1.5),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('취소'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent),
            onPressed: () async {
              await appState.reportContent(
                targetId: c.id,
                targetType: 'character',
                reason: 'objectionable_generated_content',
              );
              await appState.deleteCharacter(c.id);
              if (!context.mounted) return;
              Navigator.pop(ctx);
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('✅ 신고가 접수되었으며 해당 캐릭터를 즉시 삭제했어요.'),
                ),
              );
            },
            child: const Text('신고 및 삭제'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final match =
        appState.characters.where((item) => item.id == widget.characterId);
    if (match.isEmpty) {
      return Scaffold(
        appBar: AppBar(),
        body: const Center(child: Text('캐릭터를 찾을 수 없어요.')),
      );
    }
    final c = match.first;
    final isFeatured = appState.featuredCharacter?.id == c.id;

    return Scaffold(
      appBar: AppBar(
        title: Text('${c.name} 놀이터'),
        actions: [
          IconButton(
            tooltip: '대표 캐릭터로 설정',
            icon: Icon(
              isFeatured ? Icons.star_rounded : Icons.star_border_rounded,
              color: isFeatured ? AppTheme.accentYellow : AppTheme.inkSub,
            ),
            onPressed: () {
              appState.setFeatured(c.id);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('${c.name}을(를) 대표 캐릭터로 정했어요! ⭐')),
              );
            },
          ),
          IconButton(
            tooltip: '콘텐츠 신고 및 삭제',
            icon: const Icon(Icons.flag_outlined, color: AppTheme.inkSub),
            onPressed: () => _openReportCharacterDialog(context, c),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
        child: Column(
          children: [
            // Interactive Playground Stage
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 22, horizontal: 16),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(28),
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    c.element.color.withValues(alpha: 0.16),
                    Colors.white,
                  ],
                ),
                border: Border.all(
                  color: c.element.color.withValues(alpha: 0.35),
                  width: 2,
                ),
              ),
              child: Column(
                children: [
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 220),
                    child: Container(
                      key: ValueKey(_speechBubble ?? c.catchphrase),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 10),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(18),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.06),
                            blurRadius: 10,
                          ),
                        ],
                      ),
                      child: Text(
                        _speechBubble ?? '톡톡 눌러서 나랑 놀아줘! (${c.catchphrase})',
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 14,
                          color: AppTheme.ink,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  AnimatedCharacterWidget(
                    character: c,
                    size: 200,
                    onTapReaction: () => _triggerPlayReaction(c),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    '👆 캐릭터를 터치하면 점프하고 경험치(+5 EXP)가 쌓여요!',
                    style: TextStyle(
                      color: AppTheme.inkSub.withValues(alpha: 0.85),
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 12),
                  // Evolution & Level EXP bar
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.9),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            Text(
                              'Lv.${c.level} · ${c.evolutionLabel}',
                              style: const TextStyle(
                                fontWeight: FontWeight.w900,
                                fontSize: 13,
                                color: AppTheme.ink,
                              ),
                            ),
                            const Spacer(),
                            Text(
                              'EXP ${c.expIntoLevel}/100',
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 12,
                                color: AppTheme.secondary,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: LinearProgressIndicator(
                            value: c.levelProgress,
                            minHeight: 8,
                            backgroundColor: const Color(0xFFE5DFD2),
                            color: AppTheme.secondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            // Action Row: Battle + Challenge Code
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => BattleScreen(playerCharacter: c),
                        ),
                      );
                    },
                    icon: const Icon(Icons.sports_mma_rounded),
                    label: const Text('1:1 배틀하기'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.secondary,
                    ),
                    onPressed: () => _copyChallengeCode(c),
                    icon: const Icon(Icons.link_rounded),
                    label: const Text('도전 코드 복사'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            // Story & Skill info card
            Card(
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          '${c.element.emoji} ${c.title}',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        const Spacer(),
                        Text(
                          '전적 ${c.wins}승 ${c.losses}패',
                          style: const TextStyle(
                            color: AppTheme.inkSub,
                            fontWeight: FontWeight.w800,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      c.story,
                      style: const TextStyle(
                        color: AppTheme.inkSub,
                        height: 1.45,
                        fontSize: 14,
                      ),
                    ),
                    const Divider(height: 22),
                    Text(
                      '💥 필살기: ${c.skillName}',
                      style: const TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 15,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      c.skillDesc,
                      style: const TextStyle(
                        color: AppTheme.inkSub,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 18),
            // Viral Before & After Share Card Preview
            const Align(
              alignment: Alignment.centerLeft,
              child: Text(
                '📸 친구·가족에게 자랑하기 카드',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
            const SizedBox(height: 10),
            Center(
              child: RepaintBoundary(
                key: _shareCardKey,
                child: ShareCardWidget(
                  character: c,
                  schoolName: appState.mySchool?.name,
                  schoolRank: appState.mySchoolRank,
                ),
              ),
            ),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              height: 54,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.accentMint,
                ),
                onPressed: _sharing ? null : () => _shareBeforeAfterCard(c),
                icon: const Icon(Icons.share_rounded),
                label: Text(
                  _sharing ? '카드 만드는 중...' : '카톡 · 인스타에 카드 공유하기',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
