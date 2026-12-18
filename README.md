# 🎨 그리몬 (GrimMon)

> **네가 그린 그림이 살아 움직이고, 3단계로 진화해 친구와 1:1 배틀한다!**  
> 유아(4~7세) · 초등(8~13세) · 중등(14~16세) 전 연령 타겟 iOS / Android 크로스플랫폼 Flutter 앱

---

## ✨ 핵심 기능

### 1. 드로잉 캔버스 & 하이브리드 AI 변신
* **대형 키즈 팔레트 캔버스:** 12색 팔레트, 3단계 브러시, 지우개/되돌리기, **종이 그림 카메라 촬영·앨범 불러오기**
* **4가지 변신 스타일:** 🧸 3D 토이 / ⚡ 애니메이션 / 👾 픽셀아트 / 📖 동화책
* **하이브리드 AI 엔진:**
  * API 키 없이도 그림의 색상·획 수·밀도를 분석해 속성(불꽃/물결/자연/번개/우주), 등급(N~LEGEND), 스탯, 필살기를 즉시 생성
  * 설정에서 **Gemini API 키**를 입력하면 `gemini-2.5-flash` 비전 분석 + `gemini-2.5-flash-image` 실제 스타일 일러스트 변환 자동 활성화

### 2. 놀이터 & 3단계 진화 시스템
* 캐릭터를 터치하면 점프·회전하며 말풍선으로 대답하고 경험치(`+5 EXP`) 획득
* **🌱 아기 그리몬(Lv.1~2) → ⭐ 성장 그리몬(Lv.3~4) → 👑 궁극 그리몬(Lv.5+)** 진화 시 실제 전투력 상승 및 왕관/별 배지 해금

### 3. 1:1 배틀 아레나 & 친구 도전 코드
* 속성 상성, 크리티컬, **필살기 풀스크린 컷인 + 햅틱 진동**이 적용된 자동 턴제 배틀
* 내 캐릭터를 짧은 코드(`GRIM-...`)로 복사·공유해 친구 캐릭터와 즉시 1:1 대결

### 4. 바이럴 성장 엔진 (유저 확보 & 리텐션)
* **📸 비포 & 애프터 공유 카드:** 원본 그림 + 변신 캐릭터 + 등급/스탯 + 우리 학교 순위 배지를 한 장의 SNS 카드로 원클릭 공유
* **🏆 전국 학교 대항전 랭킹:** 유치원·어린이집 / 초등학교 / 중학교 등록 및 활동별 학교 점수 자동 적립 (Cloud Firestore `LIVE` 동기화 지원)
* **🎯 일일 바이럴 미션 & 📅 7일 연속 출석 체크:** 소환권 무료 충전 및 친구 초대 코드(`+5장`) 보상

---

## 🚀 로컬 실행 및 빌드

```bash
# 의존성 설치
flutter pub get

# 정적 분석 & 단위/위젯 테스트 (8/8)
flutter analyze
flutter test

# iOS / Android 실행
flutter run

# Google Play 릴리즈 AAB 빌드
flutter build appbundle --release

# iOS App Store 릴리즈 IPA 빌드
flutter build ipa --release
```

---

## ☁️ Firebase 실시간 서버 & 개인정보처리방침 배포

`firebase.json`과 `firestore.rules`가 이미 구성되어 있습니다.

```bash
npx -y firebase-tools@latest deploy --only firestore:rules,hosting --project <YOUR_PROJECT_ID>
```
* **Hosting (`docs/`):** [docs/index.html](docs/index.html) (지원 페이지), [docs/privacy.html](docs/privacy.html) (개인정보처리방침)
* **Firestore Rules:** [firestore.rules](firestore.rules) (`schools/{schoolId}` 랭킹 변조 방지 보안 규칙)

---

## 📦 스토어 출시 자산

* **출시 체크리스트:** [STORE_LAUNCH_CHECKLIST.md](STORE_LAUNCH_CHECKLIST.md)
* **앱 아이콘 (1024×1024):** `store_assets/store_icon_1024x1024.png`
* **Google Play 피처 그래픽 (1024×500):** `store_assets/play_feature_graphic_1024x500.png`
* **실기기 스크린샷 6종:** `store_assets/screenshots/01_home.png` ~ `06_battle.png`
