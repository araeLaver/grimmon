import 'dart:math';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/drawing_stroke.dart';
import '../models/grim_character.dart';
import '../services/ai_summon_service.dart';
import '../services/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/animated_character_widget.dart';
import 'battle_screen.dart';
import 'character_detail_screen.dart';

class SummonScreen extends StatefulWidget {
  final List<DrawingStroke> strokes;
  final ArtStyle style;
  final String? savedImagePath;
  final Uint8List? imageBytes;

  const SummonScreen({
    super.key,
    required this.strokes,
    required this.style,
    required this.savedImagePath,
    required this.imageBytes,
  });

  @override
  State<SummonScreen> createState() => _SummonScreenState();
}

class _SummonScreenState extends State<SummonScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _spinController;
  GrimCharacter? _summoned;

  @override
  void initState() {
    super.initState();
    _spinController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat();
    _runSummon();
  }

  Future<void> _runSummon() async {
    final appState = context.read<AppState>();
    final start = DateTime.now();

    final character = await AiSummonService.summon(
      strokes: widget.strokes,
      style: widget.style,
      savedImagePath: widget.savedImagePath,
      imageBytes: widget.imageBytes,
      geminiApiKey: appState.geminiApiKey,
    );

    // Ensure exciting gacha anticipation delay (~1.8s)
    final elapsed = DateTime.now().difference(start);
    const minDelay = Duration(milliseconds: 1800);
    if (elapsed < minDelay) {
      await Future.delayed(minDelay - elapsed);
    }

    await appState.addCharacter(character);
    if (!mounted) return;
    setState(() => _summoned = character);
  }

  @override
  void dispose() {
    _spinController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = _summoned;

    return Scaffold(
      backgroundColor: const Color(0xFF171929),
      body: SafeArea(
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 500),
          child: c == null ? _buildSummoningLoader() : _buildReveal(c),
        ),
      ),
    );
  }

  Widget _buildSummoningLoader() {
    return Center(
      key: const ValueKey('loading'),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          AnimatedBuilder(
            animation: _spinController,
            builder: (context, child) {
              return Transform.rotate(
                angle: _spinController.value * 2 * pi,
                child: child,
              );
            },
            child: Container(
              width: 170,
              height: 170,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: const SweepGradient(
                  colors: [
                    Color(0xFFFF5E3A),
                    Color(0xFFFFC933),
                    Color(0xFF00C9A7),
                    Color(0xFF5B4BFF),
                    Color(0xFFFF5E3A),
                  ],
                ),
                boxShadow: [
                  BoxShadow(
                    color: AppTheme.primary.withValues(alpha: 0.45),
                    blurRadius: 34,
                  ),
                ],
              ),
              child: Center(
                child: Container(
                  width: 136,
                  height: 136,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    color: Color(0xFF171929),
                  ),
                  child: Center(
                    child: Text(
                      widget.style.emoji,
                      style: const TextStyle(fontSize: 54),
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 28),
          const Text(
            '✨ 그림에 생명을 불어넣는 중...',
            style: TextStyle(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '어떤 등급의 그리몬이 태어날까요?',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.72),
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildReveal(GrimCharacter c) {
    return Padding(
      key: const ValueKey('revealed'),
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
            decoration: BoxDecoration(
              gradient: LinearGradient(colors: c.rarity.gradient),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              '🎉 ${c.rarity.badge} · ${c.rarity.label} 탄생!',
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w900,
                fontSize: 16,
              ),
            ),
          ),
          const Spacer(),
          AnimatedCharacterWidget(character: c, size: 220),
          const SizedBox(height: 18),
          Text(
            c.name,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 32,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '${c.element.emoji} ${c.title}',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.85),
              fontSize: 15,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Text(
              '“${c.catchphrase}”',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 15,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _miniStat('❤️ HP', c.hp),
              const SizedBox(width: 12),
              _miniStat('⚔️ ATK', c.atk),
              const SizedBox(width: 12),
              _miniStat('⚡ SPD', c.spd),
            ],
          ),
          const Spacer(),
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.secondary,
                  ),
                  onPressed: () {
                    Navigator.of(context).pushReplacement(
                      MaterialPageRoute(
                        builder: (_) => BattleScreen(playerCharacter: c),
                      ),
                    );
                  },
                  icon: const Icon(Icons.sports_mma_rounded),
                  label: const Text('바로 배틀!'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () {
                    Navigator.of(context).pushReplacement(
                      MaterialPageRoute(
                        builder: (_) => CharacterDetailScreen(characterId: c.id),
                      ),
                    );
                  },
                  icon: const Icon(Icons.celebration_rounded),
                  label: const Text('놀이터 & 공유'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _miniStat(String label, int val) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        children: [
          Text(
            label,
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
          Text(
            '$val',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }
}
