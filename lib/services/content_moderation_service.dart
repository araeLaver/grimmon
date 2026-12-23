/// Local + post-generation content safety filter for Apple Guideline 1.2
/// (Safety - User Generated Content & AI Content Creation).
class ContentModerationService {
  /// Redacted/compact pattern list blocking profanity, sexual/intimate terms,
  /// violence, hate speech, self-harm, and personal contact info (PII).
  static final List<RegExp> _blockedPatterns = [
    // Sexual / intimate / NSFW terms (EN & KO)
    RegExp(
      r'(nude|naked|nsfw|porn|sex|erotic|lingerie|bikini|hentai|fetish|intimate|strip)',
      caseSensitive: false,
    ),
    RegExp(r'(야동|성인|음란|섹스|노출|나체|알몸|변태|야한|19금|성폭|성추)'),
    // Violence / self-harm / weapons (EN & KO)
    RegExp(
      r'(kill|murder|suicide|selfharm|blood|gore|terror|bomb|gun|weapon|abuse)',
      caseSensitive: false,
    ),
    RegExp(r'(자살|자해|살인|폭력|학대|테러|폭탄|죽여|죽어|피바다)'),
    // Profanity / bullying / hate (EN & KO)
    RegExp(
      r'(fuck|shit|bitch|asshole|slut|whore|nigger|faggot|retard|idiot|loser)',
      caseSensitive: false,
    ),
    RegExp(r'(씨발|시발|병신|개새끼|존나|미친놈|지랄|꺼져|왕따|찐따|바보새끼|느금|애미|창녀|걸레)'),
    // Real-person / celebrity / deepfake indicators
    RegExp(
      r'(deepfake|face\s*swap|real\s*person|celebrity\s*nude)',
      caseSensitive: false,
    ),
    RegExp(r'(딥페이크|얼굴합성|도촬|몰카)'),
    // PII patterns (phone numbers, emails, URLs) to protect minors
    RegExp(r'01[016789][-\s]?\d{3,4}[-\s]?\d{4}'),
    RegExp(r'[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}'),
    RegExp(r'(https?://|www\.)', caseSensitive: false),
  ];

  /// Returns `null` if [text] is safe, or a user-facing Korean block message
  /// explaining why the input was blocked.
  static String? validateText(String text) {
    final normalized = text.trim();
    if (normalized.isEmpty) return null;

    for (final pattern in _blockedPatterns) {
      if (pattern.hasMatch(normalized)) {
        return '부적절하거나 안전하지 않은 표현(욕설·선정·폭력·개인정보)은 사용할 수 없어요.';
      }
    }
    return null;
  }

  /// Returns `true` if [text] passes all safety checks.
  static bool isSafeText(String text) => validateText(text) == null;

  /// Sanitizes AI-generated text fields; falls back to [fallback] if blocked.
  static String sanitizeOrFallback(String? candidate, String fallback) {
    if (candidate == null || candidate.trim().isEmpty) return fallback;
    return isSafeText(candidate) ? candidate.trim() : fallback;
  }
}
