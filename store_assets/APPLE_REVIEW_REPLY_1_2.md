# Apple App Review Reply — Guideline 1.2 (Safety - User Generated Content)

Hello App Review Team,

Thank you for your feedback regarding Guideline 1.2 (Safety - User Generated Content). We have uploaded a new build (**v1.0.0 Build 2**) with comprehensive pre- and post-generation filtering, photo upload safeguards, and full reporting/blocking flows. Below are our detailed answers to every Compliance Question. We have also attached our complete Compliance Documentation PDF (`GrimMon_Guideline_1_2_Compliance.pdf`).

---

## 1. Compliance Questions

### Q1. What methods does the app use to filter objectionable material? Do they apply to text prompts, uploaded photos, and generated results (before, after, or both)?
- **No free-form text-to-image prompts exist:** GrimMon does **not** accept open-ended text prompts for image generation. Users only draw on a local kids' canvas (or optionally import a hand-drawn paper sketch) and choose one of 4 fixed, family-friendly visual styles (`3D Toy`, `Anime`, `Pixel Art`, `Storybook`).
- **Pre-input & Pre-generation filtering:**
  - All user-entered text fields (school name/region registration, friend battle challenge codes) are validated before acceptance by `ContentModerationService`, which blocks profanity, sexual/intimate terms, violence/self-harm, bullying/hate speech, deepfake/real-person terms, and PII (phone numbers, emails, URLs) in both Korean and English.
  - Before any photo import (camera/gallery), users must confirm an explicit safety notice stating that only hand-drawn sketches are allowed and photos of real people/bodies or inappropriate imagery are prohibited.
- **During & Post-generation filtering (Both):**
  - By default (offline/local engine), characters are generated strictly from deterministic, family-friendly Korean naming/skill/story pools — no objectionable text or imagery can be produced.
  - When a user optionally configures a Gemini API key in Settings, every API call enforces Google Gemini's strictest built-in safety filters (`BLOCK_LOW_AND_ABOVE` across `HARM_CATEGORY_SEXUALLY_EXPLICIT`, `HARM_CATEGORY_HATE_SPEECH`, `HARM_CATEGORY_HARASSMENT`, and `HARM_CATEGORY_DANGEROUS_CONTENT`) together with a strict system prompt prohibiting realistic humans, sexualized content, violence, weapons, or copyrighted IP.
  - After generation, all returned text fields (`name`, `title`, `skillName`, `skillDesc`, `catchphrase`, `story`) are re-screened through `ContentModerationService.sanitizeOrFallback()` and replaced with safe local defaults if any violation is detected.

### Q2. How does the app prevent generation of objectionable or sexually explicit content, including sexualized or intimate edits of uploaded photos of real people?
- GrimMon contains **zero** templates or prompts for human portraits, beauty/body editing, clothing changes, or intimate scenes. All 4 styles strictly target cute fantasy monster mascots.
- Before importing a photo from camera/gallery, an explicit consent/safety modal warns that real human face/body photos are prohibited.
- In optional AI image generation mode, the system prompt explicitly instructs the model: *"Never generate realistic humans, real people, sexualized/intimate content, violence, weapons, or copyrighted characters. If the image appears to be a real human photograph or inappropriate content, instead generate an abstract cute smiling star mascot,"* backed by `BLOCK_LOW_AND_ABOVE` safety thresholds.

### Q3. Do these controls apply consistently to all templates, custom prompts, and remotely delivered content? How often are they tested and updated?
- Yes. All 4 fixed local templates (`toy3d`, `anime`, `pixel`, `storybook`) share the exact same `AiSummonService` and `ContentModerationService` pipeline. The app has **no remotely delivered templates** and **no custom image prompts**.
- Automated unit tests (`test/widget_test.dart`, 9/9 passing) verify moderation rules, blocking, and reporting on every build. Filter lists and safety prompts are reviewed and updated with every app release and whenever user reports are received.

### Q4. What actions do you take when you identify content or users that violate platform requirements?
- **Immediate client-side removal & blocking:**
  - Reporting a generated character in the Playground immediately records the report and **permanently deletes** the character from the device.
  - Reporting or blocking a school in the School Ranking leaderboard immediately hides/blocks that school from the user's leaderboard view.
  - Reporting/blocking a battle opponent immediately terminates the battle and records the report.
- **No public user-to-user feed:** Generated characters and drawings are stored **strictly locally on the user's device** and cannot be viewed or discovered by other users inside the app.
- **Server-side Firestore rules (`firestore.rules`):** For optional national school rankings, strict schema, length, enum, and monotonic score caps prevent spam or abuse, and any reported/violating school entry is removed within 24 hours.

### Q5. External promotion links and consistency confirmation
- Official App Support Website: https://araelaver.github.io/grimmon/
- Privacy Policy: https://araelaver.github.io/grimmon/privacy.html
- We have no paid social media ads running. All descriptions, features, and pricing (**Free / $0.00**) on our website match the submitted app 100%.

---

## 2. Attached Documentation
- Attached PDF: `GrimMon_Guideline_1_2_Compliance.pdf` (contains the complete index of all 4 templates, removed templates list, blocked keyword/pattern categories, and adversarial testing summary).

## 3. Demo Video Link
- `[여기에 실기기 iPhone 화면 녹화 공개 링크를 붙여넣어 주세요 — 예: Google Drive / YouTube 미등록(Unlisted) 링크]`
