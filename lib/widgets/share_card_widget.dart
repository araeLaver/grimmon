import 'dart:io';
import 'package:flutter/material.dart';
import '../models/grim_character.dart';
import '../theme/app_theme.dart';

/// Viral Before & After photo card designed to be captured and shared on
/// KakaoTalk, Instagram Stories, and parent group chats.
class ShareCardWidget extends StatelessWidget {
  final GrimCharacter character;
  final String? schoolName;
  final int? schoolRank;

  const ShareCardWidget({
    super.key,
    required this.character,
    this.schoolName,
    this.schoolRank,
  });

  @override
  Widget build(BuildContext context) {
    final hasOriginal = character.imagePath != null &&
        character.imagePath!.isNotEmpty &&
        File(character.imagePath!).existsSync();
    final hasTransformed = character.transformedImagePath != null &&
        character.transformedImagePath!.isNotEmpty &&
        File(character.transformedImagePath!).existsSync();

    return Container(
      width: 340,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            const Color(0xFF1F2333),
            character.element.color.withValues(alpha: 0.85),
          ],
        ),
        border: Border.all(color: Colors.white, width: 3),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Header
          Row(
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  gradient: LinearGradient(colors: character.rarity.gradient),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '${character.rarity.badge} · ${character.rarity.label}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w900,
                    fontSize: 12,
                  ),
                ),
              ),
              const Spacer(),
              Text(
                '${character.element.emoji} ${character.element.label}',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                  fontSize: 13,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          // Before & After visual row
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    children: [
                      const Text(
                        '내가 그린 그림',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.inkSub,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Container(
                        height: 110,
                        decoration: BoxDecoration(
                          color: const Color(0xFFFAF8F5),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: const Color(0xFFE5E0D5)),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: hasOriginal
                            ? Image.file(
                                File(character.imagePath!),
                                fit: BoxFit.contain,
                              )
                            : Center(
                                child: Text(
                                  character.style.emoji,
                                  style: const TextStyle(fontSize: 38),
                                ),
                              ),
                      ),
                    ],
                  ),
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 6),
                  child: Column(
                    children: [
                      Text('✨', style: TextStyle(fontSize: 18)),
                      Icon(Icons.arrow_forward_rounded,
                          color: AppTheme.primary, size: 22),
                    ],
                  ),
                ),
                Expanded(
                  child: Column(
                    children: [
                      Text(
                        '${character.style.label} 변신!',
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.primary,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Container(
                        height: 110,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              character.primaryColor.withValues(alpha: 0.25),
                              character.accentColor.withValues(alpha: 0.3),
                            ],
                          ),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: character.rarity.color,
                            width: 2.5,
                          ),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            if (hasTransformed)
                              Image.file(
                                File(character.transformedImagePath!),
                                fit: BoxFit.cover,
                              )
                            else if (hasOriginal)
                              Padding(
                                padding: const EdgeInsets.all(6),
                                child: Image.file(
                                  File(character.imagePath!),
                                  fit: BoxFit.contain,
                                ),
                              )
                            else
                              Center(
                                child: Text(
                                  character.style.emoji,
                                  style: const TextStyle(fontSize: 42),
                                ),
                              ),
                            Positioned(
                              right: 6,
                              bottom: 6,
                              child: Text(
                                character.element.emoji,
                                style: const TextStyle(fontSize: 18),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          // Name & Catchphrase
          Text(
            '${character.name}  Lv.${character.level}',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            '“${character.catchphrase}”',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.92),
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 12),
          // Stats bar
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _statChip('❤️ HP', '${character.effectiveHp}'),
              _statChip('⚔️ ATK', '${character.effectiveAtk}'),
              _statChip('⚡ SPD', '${character.effectiveSpd}'),
            ],
          ),
          const SizedBox(height: 12),
          // Skill + Viral Watermark
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.25),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              children: [
                const Text('💥', style: TextStyle(fontSize: 16)),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    '필살기: ${character.skillName}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      fontSize: 12,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          if (schoolName != null) ...[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                '🏫 $schoolName${schoolRank != null ? ' · 전국 $schoolRank위' : ''}',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 11,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
            const SizedBox(height: 6),
          ],
          Text(
            '🎨 그리몬 (GrimMon) · 내 그림으로 캐릭터 만들기',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.8),
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  Widget _statChip(String label, String value) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Text(
            label,
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 10,
              fontWeight: FontWeight.w700,
            ),
          ),
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 15,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }
}
