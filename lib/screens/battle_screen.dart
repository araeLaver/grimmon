import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import '../models/grim_character.dart';
import '../services/app_state.dart';
import '../services/battle_engine.dart';
import '../theme/app_theme.dart';
import '../widgets/animated_character_widget.dart';

class BattleScreen extends StatefulWidget {
  final GrimCharacter playerCharacter;
  final GrimCharacter? opponentCharacter;

  const BattleScreen({
    super.key,
    required this.playerCharacter,
    this.opponentCharacter,
  });

  @override
  State<BattleScreen> createState() => _BattleScreenState();
}

class _BattleScreenState extends State<BattleScreen> {
  late GrimCharacter _enemy;
  late BattleResult _result;

  int _playerHp = 0;
  int _enemyHp = 0;
  int _currentTurnIndex = -1;
  bool _playerHit = false;
  bool _enemyHit = false;
  bool _finished = false;
  String? _activeSkillCutIn;
  Color _cutInColor = AppTheme.primary;
  final List<String> _logs = [];
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _startNewBattle(widget.opponentCharacter);
  }

  void _startNewBattle([GrimCharacter? customEnemy]) {
    _timer?.cancel();
    _enemy = customEnemy ?? BattleEngine.generateRivalFor(widget.playerCharacter);
    _result = BattleEngine.simulate(
      player: widget.playerCharacter,
      enemy: _enemy,
    );

    setState(() {
      _playerHp = _result.playerMaxHp;
      _enemyHp = _result.enemyMaxHp;
      _currentTurnIndex = -1;
      _playerHit = false;
      _enemyHit = false;
      _finished = false;
      _logs
        ..clear()
        ..add('⚔️ ${widget.playerCharacter.name} vs ${_enemy.name} 배틀 시작!');
    });

    _timer = Timer.periodic(const Duration(milliseconds: 950), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      final nextIndex = _currentTurnIndex + 1;
      if (nextIndex >= _result.turns.length) {
        timer.cancel();
        _finishBattle();
        return;
      }

      final turn = _result.turns[nextIndex];
      final attacker = turn.attackerIsPlayer ? widget.playerCharacter : _enemy;
      if (turn.isSkill) {
        HapticFeedback.heavyImpact();
        SystemSound.play(SystemSoundType.click);
      } else {
        HapticFeedback.lightImpact();
      }
      setState(() {
        _currentTurnIndex = nextIndex;
        _playerHp = turn.playerHpAfter;
        _enemyHp = turn.enemyHpAfter;
        _enemyHit = turn.attackerIsPlayer;
        _playerHit = !turn.attackerIsPlayer;
        _activeSkillCutIn =
            turn.isSkill ? '${attacker.element.emoji} ${attacker.skillName}!' : null;
        _cutInColor = attacker.element.color;
        _logs.insert(0, turn.message);
      });

      Future.delayed(const Duration(milliseconds: 520), () {
        if (!mounted) return;
        setState(() {
          _playerHit = false;
          _enemyHit = false;
          _activeSkillCutIn = null;
        });
      });
    });
  }

  Future<void> _finishBattle() async {
    final appState = context.read<AppState>();
    HapticFeedback.mediumImpact();
    final evolved = await appState.recordBattleOutcome(
      widget.playerCharacter.id,
      _result.playerWon,
    );
    final expGain = _result.playerWon ? 60 : 25;
    final schoolBonusText = appState.mySchool != null
        ? ' (${appState.mySchool!.name} +${_result.playerWon ? 50 : 15}점!)'
        : '';
    if (!mounted) return;
    setState(() {
      _finished = true;
      _logs.insert(
        0,
        _result.playerWon
            ? '🏆 승리! +$expGain EXP$schoolBonusText'
            : '💦 아쉬운 패배! 그래도 +$expGain EXP$schoolBonusText',
      );
      if (evolved) {
        _logs.insert(0, '✨🎉 대박! ${widget.playerCharacter.name}이(가) 진화했어요!');
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final player = widget.playerCharacter;
    final playerRatio = (_playerHp / _result.playerMaxHp).clamp(0.0, 1.0);
    final enemyRatio = (_enemyHp / _result.enemyMaxHp).clamp(0.0, 1.0);

    return Scaffold(
      backgroundColor: const Color(0xFF171929),
      appBar: AppBar(
        foregroundColor: Colors.white,
        title: const Text(
          '⚔️ 1:1 배틀 아레나',
          style: TextStyle(color: Colors.white),
        ),
        actions: [
          IconButton(
            tooltip: '부적절한 상대 신고/차단',
            icon: const Icon(Icons.flag_outlined, color: Colors.white70),
            onPressed: () async {
              final appState = context.read<AppState>();
              await appState.reportContent(
                targetId: _enemy.id,
                targetType: 'battle_opponent',
                reason: 'inappropriate_opponent',
              );
              if (!context.mounted) return;
              _timer?.cancel();
              Navigator.of(context).pop();
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    '✅ [${_enemy.name}] 신고 및 차단이 완료되어 배틀을 종료했어요.',
                  ),
                ),
              );
            },
          ),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 6, 18, 18),
          child: Column(
            children: [
              // Enemy HUD
              _hpBarCard(
                name: _enemy.name,
                badge: '${_enemy.element.emoji} ${_enemy.rarity.badge}',
                hp: _enemyHp,
                maxHp: _result.enemyMaxHp,
                ratio: enemyRatio,
                color: const Color(0xFFFF5A36),
              ),
              const SizedBox(height: 14),
              // Arena stage
              Expanded(
                flex: 5,
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(28),
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        const Color(0xFF282D4D),
                        const Color(0xFF1D2138),
                      ],
                    ),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.14),
                      width: 2,
                    ),
                  ),
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: [
                          Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              AnimatedCharacterWidget(
                                character: player,
                                size: 132,
                                interactive: false,
                                hitShake: _playerHit,
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'Lv.${player.level} 내 그리몬',
                                style: const TextStyle(
                                  color: AppTheme.accentMint,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                          const Text(
                            'VS',
                            style: TextStyle(
                              color: AppTheme.accentYellow,
                              fontSize: 28,
                              fontWeight: FontWeight.w900,
                              fontStyle: FontStyle.italic,
                            ),
                          ),
                          Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              AnimatedCharacterWidget(
                                character: _enemy,
                                size: 132,
                                interactive: false,
                                hitShake: _enemyHit,
                              ),
                              const SizedBox(height: 8),
                              const Text(
                                '라이벌',
                                style: TextStyle(
                                  color: Color(0xFFFF8A65),
                                  fontWeight: FontWeight.w800,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                      // Dramatic Skill Cut-in Banner
                      AnimatedScale(
                        scale: _activeSkillCutIn != null ? 1.0 : 0.7,
                        duration: const Duration(milliseconds: 180),
                        child: AnimatedOpacity(
                          opacity: _activeSkillCutIn != null ? 1.0 : 0.0,
                          duration: const Duration(milliseconds: 160),
                          child: _activeSkillCutIn == null
                              ? const SizedBox.shrink()
                              : Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 20,
                                    vertical: 10,
                                  ),
                                  decoration: BoxDecoration(
                                    color: _cutInColor,
                                    borderRadius: BorderRadius.circular(18),
                                    border: Border.all(
                                      color: Colors.white,
                                      width: 2.5,
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color:
                                            _cutInColor.withValues(alpha: 0.65),
                                        blurRadius: 20,
                                      ),
                                    ],
                                  ),
                                  child: Text(
                                    '💥 $_activeSkillCutIn',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 18,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),
              // Player HUD
              _hpBarCard(
                name: player.name,
                badge: '${player.element.emoji} ${player.rarity.badge}',
                hp: _playerHp,
                maxHp: _result.playerMaxHp,
                ratio: playerRatio,
                color: AppTheme.accentMint,
              ),
              const SizedBox(height: 12),
              // Battle log feed
              Expanded(
                flex: 3,
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: ListView.separated(
                    itemCount: _logs.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 6),
                    itemBuilder: (context, index) {
                      final isLatest = index == 0;
                      return Text(
                        _logs[index],
                        style: TextStyle(
                          color: isLatest ? Colors.white : Colors.white60,
                          fontWeight:
                              isLatest ? FontWeight.w900 : FontWeight.w500,
                          fontSize: isLatest ? 14 : 12,
                        ),
                      );
                    },
                  ),
                ),
              ),
              const SizedBox(height: 12),
              if (_finished)
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () => _startNewBattle(),
                        icon: const Icon(Icons.replay_rounded),
                        label: const Text('새 라이벌 대결'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.secondary,
                        ),
                        onPressed: () async {
                          final appState = context.read<AppState>();
                          await SharePlus.instance.share(
                            ShareParams(
                              text:
                                  '내가 그린 [${player.name}]이(가) ${_enemy.name}과(와) 배틀해서 '
                                  '${_result.playerWon ? "이겼어! 🏆" : "치열하게 싸웠어! ⚔️"}\n'
                                  '내 도전 코드로 붙어보자!\n${player.toChallengeCode()}',
                            ),
                          );
                          await appState.recordShareAction();
                        },
                        icon: const Icon(Icons.share_rounded),
                        label: const Text('친구에게 도전장'),
                      ),
                    ),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _hpBarCard({
    required String name,
    required String badge,
    required int hp,
    required int maxHp,
    required double ratio,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Text(
                name,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w900,
                  fontSize: 15,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                badge,
                style: const TextStyle(
                  color: Colors.white70,
                  fontWeight: FontWeight.w700,
                  fontSize: 12,
                ),
              ),
              const Spacer(),
              Text(
                'HP $hp / $maxHp',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                  fontSize: 13,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: TweenAnimationBuilder<double>(
              tween: Tween<double>(end: ratio),
              duration: const Duration(milliseconds: 350),
              builder: (context, value, _) {
                return LinearProgressIndicator(
                  value: value,
                  minHeight: 10,
                  backgroundColor: Colors.white24,
                  color: color,
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
