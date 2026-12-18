import 'dart:math';
import 'package:flutter/material.dart';
import '../models/drawing_stroke.dart';
import '../models/grim_character.dart';

class DrawingAnalysis {
  final ElementType element;
  final Rarity rarity;
  final Color primaryColor;
  final Color accentColor;
  final int hp;
  final int atk;
  final int spd;
  final int strokeCount;
  final int distinctColorCount;

  const DrawingAnalysis({
    required this.element,
    required this.rarity,
    required this.primaryColor,
    required this.accentColor,
    required this.hp,
    required this.atk,
    required this.spd,
    required this.strokeCount,
    required this.distinctColorCount,
  });
}

class DrawingAnalyzer {
  static DrawingAnalysis analyze({
    required List<DrawingStroke> strokes,
    required ArtStyle style,
    Random? random,
  }) {
    final rng = random ?? Random();
    final activeStrokes =
        strokes.where((s) => !s.isEraser && s.points.isNotEmpty).toList();

    final colorWeights = <int, int>{};
    double totalLength = 0;

    for (final stroke in activeStrokes) {
      final weight = max(1, stroke.points.length);
      final key = stroke.color.toARGB32();
      colorWeights[key] = (colorWeights[key] ?? 0) + weight;

      for (var i = 1; i < stroke.points.length; i++) {
        totalLength += (stroke.points[i] - stroke.points[i - 1]).distance;
      }
    }

    Color primaryColor;
    Color accentColor;

    if (colorWeights.isEmpty) {
      final fallbackColors = [
        const Color(0xFFFF5A36),
        const Color(0xFF1EA7FD),
        const Color(0xFF2ECC71),
        const Color(0xFFFFB800),
        const Color(0xFF8E54FF),
      ];
      primaryColor = fallbackColors[rng.nextInt(fallbackColors.length)];
      accentColor = fallbackColors[rng.nextInt(fallbackColors.length)];
    } else {
      final sorted = colorWeights.entries.toList()
        ..sort((a, b) => b.value.compareTo(a.value));
      primaryColor = Color(sorted.first.key);
      accentColor = sorted.length > 1
          ? Color(sorted[1].key)
          : _complementaryAccent(primaryColor);
    }

    final element = _elementFromColor(primaryColor);
    final rarity = _rollRarity(
      strokeCount: activeStrokes.length,
      colorCount: colorWeights.length,
      totalLength: totalLength,
      rng: rng,
    );

    final mult = rarity.statMultiplier;
    final styleHpBonus = style == ArtStyle.toy3d ? 18 : 0;
    final styleAtkBonus = style == ArtStyle.anime ? 8 : 0;
    final styleSpdBonus = style == ArtStyle.pixel ? 9 : 0;

    final baseHp = 110 + min(50, activeStrokes.length * 3) + rng.nextInt(25);
    final baseAtk = 26 + min(18, colorWeights.length * 3) + rng.nextInt(12);
    final baseSpd = 22 + min(16, (totalLength / 180).round()) + rng.nextInt(12);

    return DrawingAnalysis(
      element: element,
      rarity: rarity,
      primaryColor: primaryColor,
      accentColor: accentColor,
      hp: ((baseHp + styleHpBonus) * mult).round(),
      atk: ((baseAtk + styleAtkBonus) * mult).round(),
      spd: ((baseSpd + styleSpdBonus) * mult).round(),
      strokeCount: activeStrokes.length,
      distinctColorCount: colorWeights.length,
    );
  }

  static ElementType _elementFromColor(Color color) {
    final hsl = HSLColor.fromColor(color);
    if (hsl.saturation < 0.18) {
      return ElementType.cosmic;
    }
    final hue = hsl.hue;
    if (hue < 32 || hue >= 335) return ElementType.fire;
    if (hue < 72) return ElementType.thunder;
    if (hue < 165) return ElementType.leaf;
    if (hue < 250) return ElementType.water;
    return ElementType.cosmic;
  }

  static Color _complementaryAccent(Color color) {
    final hsl = HSLColor.fromColor(color);
    return hsl
        .withHue((hsl.hue + 45) % 360)
        .withLightness((hsl.lightness + 0.15).clamp(0.25, 0.85))
        .toColor();
  }

  static Rarity _rollRarity({
    required int strokeCount,
    required int colorCount,
    required double totalLength,
    required Random rng,
  }) {
    // Effort bonus rewards kids who draw with multiple strokes & colors!
    final effortBonus = min(22, strokeCount * 2 + colorCount * 3) +
        (totalLength > 600 ? 6 : 0);
    final roll = rng.nextInt(100) + effortBonus;

    if (roll >= 112) return Rarity.legend;
    if (roll >= 94) return Rarity.ssr;
    if (roll >= 70) return Rarity.superRare;
    if (roll >= 38) return Rarity.rare;
    return Rarity.common;
  }
}
