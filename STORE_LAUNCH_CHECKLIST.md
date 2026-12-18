# 그리몬 (GrimMon) iOS & Android 스토어 출시 가이드

## 1. 앱 기본 정보 (스토어 등록용)
* **앱 이름:** 그리몬 - 내 그림이 캐릭터로!
* **부제 (30자):** 낙서로 몬스터 소환, 3단계 진화 & 학교 대항전
* **패키지 ID / Bundle ID:** `com.grimmon.grimmon`
* **버전:** `1.0.0+1`
* **권장 연령 등급:** 전체이용가 / 4+ (아동 대상 앱 심사 대응: 외부 광고/외부 결제 없음, 안전한 로컬+선택형 공유)
* **핵심 키워드:** 그림, 캐릭터 만들기, AI 그림, 몬스터 배틀, 유아 그림판, 초등 게임, 학교 랭킹, 키즈 앱

---

## 2. 앱 스토어 소개 문구 (초안)
> **네가 그린 그림이 살아 움직이고, 친구와 1:1 배틀한다!**
>
> 1. **낙서도 OK! 그림 그리기 & 종이 그림 촬영**
>    손가락으로 쓱쓱 그리거나 스케치북에 그린 그림을 사진으로 찍어보세요.
> 2. **4가지 스타일 변신 & 3단계 진화**
>    3D 토이, 애니메이션, 픽셀아트, 동화책 스타일로 캐릭터가 탄생하고, 놀아주거나 배틀하면 아기 → 성장 → 궁극 그리몬으로 진화해요!
> 3. **비포 & 애프터 자랑 카드 공유**
>    내가 그린 그림과 변신한 캐릭터를 한 장의 포토카드로 저장해 가족·친구에게 바로 자랑하세요.
> 4. **전국 학교 대항전 & 친구 코드 1:1 배틀**
>    우리 유치원·초등학교·중학교를 등록하고 친구들과 함께 전국 1등에 도전하세요!

---

## 3. Android (Google Play) 릴리즈 빌드 절차
1. **업로드 키스토어 생성 (최초 1회):**
   ```bash
   keytool -genkey -v -keystore ~/grimmon-upload-keystore.jks \
     -keyalg RSA -keysize 2048 -validity 10000 -alias upload
   ```
2. `android/key.properties` 파일 생성 (Git에 커밋 금지):
   ```properties
   storePassword=<비밀번호>
   keyPassword=<비밀번호>
   keyAlias=upload
   storeFile=/Users/<사용자>/grimmon-upload-keystore.jks
   ```
3. **Play Store 업로드용 AAB 빌드:**
   ```bash
   flutter build appbundle --release
   ```
   생성 경로: `build/app/outputs/bundle/release/app-release.aab`

---

## 4. iOS (App Store Connect) 릴리즈 빌드 절차
1. `ios/Runner.xcworkspace`를 Xcode에서 열고 **Signing & Capabilities**에서 Apple Developer Team 선택
2. **App Store 업로드용 IPA 빌드:**
   ```bash
   flutter build ipa --release
   ```
   또는 Xcode → `Product > Archive` → `Distribute App`으로 TestFlight 및 심사 제출

---

## 5. 출시 전 최종 체크리스트
- [x] 1024×1024 3D 앱 아이콘 생성 및 iOS/Android 전 해상도 적용 (`assets/icon/app_icon.png`, `store_assets/store_icon_1024x1024.png`)
- [x] Google Play 피처 그래픽 1024×500 생성 (`store_assets/play_feature_graphic_1024x500.png`)
- [x] iOS / Android 12+ 네이티브 스플래시 화면 적용
- [x] 카메라 / 사진 보관함 한국어 권한 설명 문구 작성 (`Info.plist`, `AndroidManifest.xml`)
- [x] 아동·청소년 안전 보호 개인정보처리방침 & 지원 웹페이지 제작 (`docs/privacy.html`, `docs/index.html`) + 앱 내 안내 연결
- [x] 정적 분석 (`flutter analyze`) 및 단위/위젯 테스트 (`flutter test`) 전체 통과
- [x] Android 릴리즈 APK (`app-release.apk`) & Play Store 업로드용 AAB (`app-release.aab`) 빌드 검증
- [ ] `docs/` 폴더를 GitHub Pages 또는 Firebase Hosting에 배포해 스토어 콘솔에 개인정보처리방침 URL 입력
- [ ] Firebase 프로덕션 프로젝트 ID 기본값 설정 (실시간 전국 학교 랭킹 활성화 시)
- [x] 실기기/에뮬레이터 스토어 스크린샷 6장 촬영 완료 (`store_assets/screenshots/01_home.png` ~ `06_battle.png`)
