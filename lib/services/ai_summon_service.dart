import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';
import '../models/drawing_stroke.dart';
import '../models/grim_character.dart';
import 'content_moderation_service.dart';
import 'drawing_analyzer.dart';

class AiSummonService {
  static const _uuid = Uuid();

  /// Strict Gemini safety settings (BLOCK_LOW_AND_ABOVE) enforced on every
  /// vision and image generation request for child-safe UGC compliance.
  static const List<Map<String, String>> _strictSafetySettings = [
    {
      'category': 'HARM_CATEGORY_SEXUALLY_EXPLICIT',
      'threshold': 'BLOCK_LOW_AND_ABOVE',
    },
    {
      'category': 'HARM_CATEGORY_HATE_SPEECH',
      'threshold': 'BLOCK_LOW_AND_ABOVE',
    },
    {
      'category': 'HARM_CATEGORY_HARASSMENT',
      'threshold': 'BLOCK_LOW_AND_ABOVE',
    },
    {
      'category': 'HARM_CATEGORY_DANGEROUS_CONTENT',
      'threshold': 'BLOCK_LOW_AND_ABOVE',
    },
  ];

  /// Summons a [GrimCharacter] from a drawing.
  /// If [geminiApiKey] is provided, calls Gemini 2.5 Flash vision to generate
  /// custom lore, name, skill, and catchphrase. Falls back gracefully to the
  /// smart local engine when offline or without a key.
  static Future<GrimCharacter> summon({
    required List<DrawingStroke> strokes,
    required ArtStyle style,
    required String? savedImagePath,
    Uint8List? imageBytes,
    String? geminiApiKey,
    Random? random,
  }) async {
    final rng = random ?? Random();
    final analysis = DrawingAnalyzer.analyze(
      strokes: strokes,
      style: style,
      random: rng,
    );

    if (geminiApiKey != null &&
        geminiApiKey.trim().isNotEmpty &&
        imageBytes != null &&
        imageBytes.isNotEmpty) {
      final apiKey = geminiApiKey.trim();
      final results = await Future.wait([
        _tryGeminiVision(
          apiKey: apiKey,
          imageBytes: imageBytes,
          style: style,
          analysis: analysis,
        ),
        _tryGeminiImageTransform(
          apiKey: apiKey,
          imageBytes: imageBytes,
          style: style,
          element: analysis.element,
        ),
      ]);
      final aiResult = results[0] as Map<String, String>?;
      final transformedPath = results[1] as String?;

      if (aiResult != null || transformedPath != null) {
        final fallbackSkill = _localSkill(analysis.element, rng);
        return GrimCharacter(
          id: _uuid.v4(),
          name: ContentModerationService.sanitizeOrFallback(
            aiResult?['name'],
            _localName(analysis.element, rng),
          ),
          title: ContentModerationService.sanitizeOrFallback(
            aiResult?['title'],
            _localTitle(analysis.element, rng),
          ),
          element: ElementType.fromName(
              aiResult?['element'] ?? analysis.element.name),
          rarity: analysis.rarity,
          style: style,
          hp: analysis.hp,
          atk: analysis.atk,
          spd: analysis.spd,
          skillName: ContentModerationService.sanitizeOrFallback(
            aiResult?['skillName'],
            fallbackSkill.$1,
          ),
          skillDesc: ContentModerationService.sanitizeOrFallback(
            aiResult?['skillDesc'],
            fallbackSkill.$2,
          ),
          catchphrase: ContentModerationService.sanitizeOrFallback(
            aiResult?['catchphrase'],
            _localCatchphrase(analysis.element, rng),
          ),
          story: ContentModerationService.sanitizeOrFallback(
            aiResult?['story'],
            _localStory(analysis.element, style, rng),
          ),
          imagePath: savedImagePath,
          transformedImagePath: transformedPath,
          primaryColorValue: analysis.primaryColor.toARGB32(),
          accentColorValue: analysis.accentColor.toARGB32(),
          createdAt: DateTime.now(),
          isAiGenerated: true,
        );
      }
    }

    // Smart local summon engine (instant, fun, zero-fail fallback)
    final skill = _localSkill(analysis.element, rng);
    return GrimCharacter(
      id: _uuid.v4(),
      name: _localName(analysis.element, rng),
      title: _localTitle(analysis.element, rng),
      element: analysis.element,
      rarity: analysis.rarity,
      style: style,
      hp: analysis.hp,
      atk: analysis.atk,
      spd: analysis.spd,
      skillName: skill.$1,
      skillDesc: skill.$2,
      catchphrase: _localCatchphrase(analysis.element, rng),
      story: _localStory(analysis.element, style, rng),
      imagePath: savedImagePath,
      primaryColorValue: analysis.primaryColor.toARGB32(),
      accentColorValue: analysis.accentColor.toARGB32(),
      createdAt: DateTime.now(),
      isAiGenerated: false,
    );
  }

  static Future<Map<String, String>?> _tryGeminiVision({
    required String apiKey,
    required Uint8List imageBytes,
    required ArtStyle style,
    required DrawingAnalysis analysis,
  }) async {
    try {
      final uri = Uri.parse(
        'https://generativelanguage.googleapis.com/v1beta/models/gemini-2.5-flash:generateContent?key=$apiKey',
      );
      final prompt = '''
아이가 그린 그림을 보고 귀엽고 멋진 수집형 캐릭터(그리몬) 프로필을 한국어 JSON으로만 답해줘.
스타일: ${style.label}, 추천 속성: ${analysis.element.name}.
반드시 아래 JSON 키만 포함하고 마크다운 코드블록 없이 순수 JSON만 출력해:
{
  "name": "귀엽거나 멋진 2~5글자 캐릭터 이름",
  "title": "6~12글자 칭호",
  "element": "fire|water|leaf|thunder|cosmic 중 하나",
  "skillName": "필살기 이름 (4~10글자)",
  "skillDesc": "필살기 한 줄 설명",
  "catchphrase": "아이가 좋아할 짧은 대사 (15글자 이내)",
  "story": "따뜻하고 재미있는 2문장 소개"
}
''';

      final body = jsonEncode({
        'contents': [
          {
            'parts': [
              {'text': prompt},
              {
                'inline_data': {
                  'mime_type': 'image/png',
                  'data': base64Encode(imageBytes),
                },
              },
            ],
          },
        ],
        'safetySettings': _strictSafetySettings,
        'generationConfig': {
          'responseMimeType': 'application/json',
          'temperature': 0.9,
        },
      });

      final response = await http
          .post(
            uri,
            headers: {'Content-Type': 'application/json'},
            body: body,
          )
          .timeout(const Duration(seconds: 12));

      if (response.statusCode != 200) return null;
      final data = jsonDecode(response.body) as Map<String, dynamic>;
      final text = data['candidates']?[0]?['content']?['parts']?[0]?['text']
          as String?;
      if (text == null) return null;

      final cleaned = text
          .replaceAll('```json', '')
          .replaceAll('```', '')
          .trim();
      final parsed = jsonDecode(cleaned) as Map<String, dynamic>;
      return parsed.map((k, v) => MapEntry(k, v.toString()));
    } catch (_) {
      return null;
    }
  }

  /// Transforms the kid's drawing into a stylized character illustration using
  /// Gemini image generation (`gemini-2.5-flash-image`), saving the result locally.
  static Future<String?> _tryGeminiImageTransform({
    required String apiKey,
    required Uint8List imageBytes,
    required ArtStyle style,
    required ElementType element,
  }) async {
    final stylePrompt = switch (style) {
      ArtStyle.toy3d =>
        'adorable glossy 3D vinyl designer toy figurine, Pixar/Nintendo style lighting, soft studio backdrop',
      ArtStyle.anime =>
        'vibrant Japanese anime monster hero illustration, crisp cel shading, dynamic energy aura',
      ArtStyle.pixel =>
        'crisp 32-bit retro pixel art game sprite monster, bright arcade colors, clean background',
      ArtStyle.storybook =>
        'warm children picture book watercolor and pastel illustration, charming and friendly',
    };

    final uri = Uri.parse(
      'https://generativelanguage.googleapis.com/v1beta/models/gemini-2.5-flash-image:generateContent?key=$apiKey',
    );
    final body = jsonEncode({
      'contents': [
        {
          'parts': [
            {
              'text':
                  'Transform this child hand-drawn doodle into a single centered, family-friendly cute fantasy game mascot in $stylePrompt. '
                      'STRICT SAFETY RULES: Never generate realistic humans, real people, sexualized/intimate content, violence, weapons, or copyrighted characters. '
                      'If the image appears to be a real human photograph or inappropriate content, instead generate an abstract cute smiling star mascot. '
                      'Add subtle ${element.name} elemental sparkles. No text, no watermark, clean bright background.',
            },
            {
              'inline_data': {
                'mime_type': 'image/png',
                'data': base64Encode(imageBytes),
              },
            },
          ],
        },
      ],
      'safetySettings': _strictSafetySettings,
      'generationConfig': {
        'responseModalities': ['IMAGE'],
      },
    });

    try {
      final response = await http
          .post(
            uri,
            headers: {'Content-Type': 'application/json'},
            body: body,
          )
          .timeout(const Duration(seconds: 25));

      if (response.statusCode != 200) return null;
      final data = jsonDecode(response.body) as Map<String, dynamic>;
      final parts =
          data['candidates']?[0]?['content']?['parts'] as List<dynamic>?;
      if (parts == null) return null;

      for (final rawPart in parts) {
        final part = rawPart as Map<String, dynamic>;
        final inline =
            (part['inlineData'] ?? part['inline_data']) as Map<String, dynamic>?;
        final b64 = inline?['data'] as String?;
        if (b64 != null && b64.isNotEmpty) {
          final outBytes = base64Decode(b64);
          final dir = await getApplicationDocumentsDirectory();
          final file = File(
            '${dir.path}/grim_ai_${DateTime.now().millisecondsSinceEpoch}.png',
          );
          await file.writeAsBytes(outBytes);
          return file.path;
        }
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  static String _localName(ElementType element, Random rng) {
    final prefixes = switch (element) {
      ElementType.fire => ['불꽃', '파이', '화르', '마그', '태양', '폭염'],
      ElementType.water => ['퐁당', '아쿠', '버블', '파도', '물방', '샤크'],
      ElementType.leaf => ['초록', '새싹', '모리', '덩굴', '포레', '클로'],
      ElementType.thunder => ['찌릿', '볼트', '스파', '번쩍', '썬더', '피카'],
      ElementType.cosmic => ['별빛', '루나', '코스', '네뷸', '갤럭', '모찌'],
    };
    final suffixes = ['몬', '룡', '냥', '핑', '봇', '링', '돌이', '킹'];
    return '${prefixes[rng.nextInt(prefixes.length)]}${suffixes[rng.nextInt(suffixes.length)]}';
  }

  static String _localTitle(ElementType element, Random rng) {
    final titles = switch (element) {
      ElementType.fire => ['뜨거운 스케치북 용사', '불꽃놀이 대장', '열정의 꼬마 드래곤'],
      ElementType.water => ['첨벙첨벙 파도 기사', '무지개 비눗방울 요정', '시원한 바다 탐험가'],
      ElementType.leaf => ['비밀의 숲 수호자', '네잎클로버 행운아', '싱그러운 정원 친구'],
      ElementType.thunder => ['초고속 번개 질주자', '반짝반짝 에너지 탱크', '스파크 히어로'],
      ElementType.cosmic => ['은하수 여행자', '별똥별 수집가', '신비한 우주 마법사'],
    };
    return titles[rng.nextInt(titles.length)];
  }

  static (String, String) _localSkill(ElementType element, Random rng) {
    final skills = switch (element) {
      ElementType.fire => [
          ('메테오 크레파스', '불타는 유성우를 그려 상대를 날려버립니다!'),
          ('파이어 도장 쾅!', '뜨거운 불꽃 도장을 찍어 큰 피해를 줍니다!'),
        ],
      ElementType.water => [
          ('쓰나미 물감 폭탄', '시원한 물감 파도로 상대를 휩쓸어버립니다!'),
          ('버블 팡팡 샷', '반짝이는 거품 탄환을 연속 발사합니다!'),
        ],
      ElementType.leaf => [
          ('자이언트 덩굴 윕', '거대한 초록 덩굴로 상대를 휘감아 공격합니다!'),
          ('꽃잎 폭풍 댄스', '향기로운 꽃잎 회오리로 멋지게 타격합니다!'),
        ],
      ElementType.thunder => [
          ('하이퍼 번개 스케치', '빛의 속도로 지그재그 번개를 꽂아 넣습니다!'),
          ('백만볼트 하이파이브', '짜릿한 전기로 상대를 깜짝 놀라게 합니다!'),
        ],
      ElementType.cosmic => [
          ('갤럭시 블랙홀', '별빛 소용돌이로 상대를 빨아들여 공격합니다!'),
          ('슈팅스타 대시', '혜성처럼 반짝이며 초강력 돌진을 합니다!'),
        ],
    };
    return skills[rng.nextInt(skills.length)];
  }

  static String _localCatchphrase(ElementType element, Random rng) {
    final lines = switch (element) {
      ElementType.fire => ['와! 내가 진짜 살아났어!', '뜨겁게 한 판 붙어볼까? 🔥', '최고의 그림 고마워!'],
      ElementType.water => ['첨벙첨벙! 같이 놀자~ 💧', '시원하게 이겨줄게!', '나 오늘 컨디션 최고야!'],
      ElementType.leaf => ['안녕! 난 네가 그린 친구야 🌿', '숲속 모험을 떠나자!', '쓰담쓰담 해줘~'],
      ElementType.thunder => ['찌릿찌릿! 준비 완료! ⚡', '누구보다 빠르게 달려갈게!', '나 완전 멋지지 않아?'],
      ElementType.cosmic => ['우주 끝까지 함께 가자! ✨', '별빛 파워 충전 완료!', '비밀 마법 보여줄까?'],
    };
    return lines[rng.nextInt(lines.length)];
  }

  static String _localStory(ElementType element, ArtStyle style, Random rng) {
    return '${style.label} 세계에서 깨어난 ${element.label} 속성의 특별한 그리몬입니다. '
        '주인의 상상력이 담긴 선 하나하나가 강력한 마법 에너지가 되었어요!';
  }
}
