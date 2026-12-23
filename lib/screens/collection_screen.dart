import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/grim_character.dart';
import '../services/app_state.dart';
import '../services/content_moderation_service.dart';
import '../theme/app_theme.dart';
import '../widgets/animated_character_widget.dart';
import 'battle_screen.dart';
import 'character_detail_screen.dart';
import 'draw_screen.dart';

class CollectionScreen extends StatefulWidget {
  const CollectionScreen({super.key});

  @override
  State<CollectionScreen> createState() => _CollectionScreenState();
}

class _CollectionScreenState extends State<CollectionScreen> {
  Rarity? _filter;

  void _openFriendChallengeDialog(GrimCharacter myCharacter) {
    final controller = TextEditingController();
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: const Text(
          '⚔️ 친구 도전 코드 입력',
          style: TextStyle(fontWeight: FontWeight.w900),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              '친구가 카톡으로 보낸 GRIM-... 코드를 붙여넣으면 친구 캐릭터와 바로 1:1 대결할 수 있어요!',
              style: TextStyle(fontSize: 13, color: AppTheme.inkSub),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: controller,
              decoration: InputDecoration(
                hintText: 'GRIM-eyJuIjoi...',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('닫기'),
          ),
          ElevatedButton(
            onPressed: () {
              final friendChar =
                  GrimCharacter.fromChallengeCode(controller.text);
              if (friendChar == null) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('올바른 도전 코드가 아니에요! 다시 확인해 주세요.')),
                );
                return;
              }
              final safetyError = ContentModerationService.validateText(
                '${friendChar.name} ${friendChar.title} ${friendChar.catchphrase}',
              );
              if (safetyError != null) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    backgroundColor: const Color(0xFFD63031),
                    content: Text('🛡️ 안전 필터 차단: $safetyError'),
                  ),
                );
                return;
              }
              Navigator.pop(ctx);
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => BattleScreen(
                    playerCharacter: myCharacter,
                    opponentCharacter: friendChar,
                  ),
                ),
              );
            },
            child: const Text('배틀 시작!'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final all = appState.characters;
    final filtered = _filter == null
        ? all
        : all.where((c) => c.rarity == _filter).toList();

    return Scaffold(
      appBar: AppBar(
        title: Text('내 그리몬 도감 (${all.length})'),
        actions: [
          if (appState.featuredCharacter != null)
            TextButton.icon(
              onPressed: () =>
                  _openFriendChallengeDialog(appState.featuredCharacter!),
              icon: const Icon(Icons.qr_code_rounded, size: 18),
              label: const Text(
                '친구코드',
                style: TextStyle(fontWeight: FontWeight.w800),
              ),
            ),
        ],
      ),
      body: Column(
        children: [
          // Rarity filter bar
          SizedBox(
            height: 44,
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              scrollDirection: Axis.horizontal,
              children: [
                ChoiceChip(
                  selected: _filter == null,
                  label: const Text('전체'),
                  onSelected: (_) => setState(() => _filter = null),
                ),
                const SizedBox(width: 8),
                ...Rarity.values.reversed.map(
                  (r) => Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      selected: _filter == r,
                      label: Text(r.badge),
                      selectedColor: r.color,
                      labelStyle: TextStyle(
                        fontWeight: FontWeight.w800,
                        color: _filter == r ? Colors.white : AppTheme.ink,
                      ),
                      onSelected: (_) => setState(() => _filter = r),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Expanded(
            child: filtered.isEmpty
                ? Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text('🎨', style: TextStyle(fontSize: 48)),
                        const SizedBox(height: 10),
                        const Text(
                          '아직 소환한 그리몬이 없어요!',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 12),
                        ElevatedButton.icon(
                          onPressed: () {
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => const DrawScreen(),
                              ),
                            );
                          },
                          icon: const Icon(Icons.brush_rounded),
                          label: const Text('첫 그리몬 그리기'),
                        ),
                      ],
                    ),
                  )
                : GridView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      mainAxisSpacing: 12,
                      crossAxisSpacing: 12,
                      childAspectRatio: 0.82,
                    ),
                    itemCount: filtered.length,
                    itemBuilder: (context, index) {
                      final c = filtered[index];
                      return GestureDetector(
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) =>
                                  CharacterDetailScreen(characterId: c.id),
                            ),
                          );
                        },
                        child: Card(
                          child: Padding(
                            padding: const EdgeInsets.all(12),
                            child: Column(
                              children: [
                                Expanded(
                                  child: AnimatedCharacterWidget(
                                    character: c,
                                    size: 112,
                                    interactive: false,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  c.name,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w900,
                                    fontSize: 15,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                                Text(
                                  '⚡ 전투력 ${c.powerScore} · ${c.wins}승',
                                  style: const TextStyle(
                                    color: AppTheme.inkSub,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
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
