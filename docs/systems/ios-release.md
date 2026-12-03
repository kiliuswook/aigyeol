# iOS 출시 (App Store · TestFlight)

- 최종 수정일: 2026-12-03
- 버전: 1.3.4 (pubspec `1.3.4+15`, iOS 빌드 번호는 Codemagic 15)

## 지금 상태

| 항목 | 값 |
|---|---|
| Apple 팀 | 원더휠 주식회사 (팀 키, `%USERPROFILE%\keystores\appstore\`) |
| 번들 ID | `kr.co.wonderwheel.childmbti` (2026-11-19 API 로 등록, 이름 ChildMBTI) |
| 배포 프로파일 | `ChildMBTI App Store` (2026-11-19, 팀 배포 인증서 `wonderwheel_distribution`) |
| ASC 앱 | '내 아이의 MBTI', Apple ID 6836670196, SKU `childmbti`, 기본 언어 한국어 (2026-11-19 크롬으로 만듦) |
| 빌드 | Codemagic 워크플로 `ios-testflight` (저장소 루트 `codemagic.yaml`, `working_directory: app`) |
| 최소 iOS | 15.0 (`project.pbxproj`) |
| TestFlight | 1.0.1 (1), 1.0.2 (2), 1.0.2 (3, 영상 스플래시·커밋 632db1b). 내부 그룹 '내부 테스트'(모든 빌드 자동, 팀 계정 contact@)에 셋 다. 외부 그룹 '외부 테스트'(kilius@naver.com)에 1.0.1 (1)·1.0.2 (3), 둘 다 2026-11-19 베타 심사 제출(WAITING_FOR_BETA_REVIEW). 통과하면 초대 메일이 간다. 1.1.0 (4, AdMob 광고·결제 제거, 커밋 6a40b49): 2026-11-20 외부 그룹 추가·베타 심사 제출  1.2.0 (6, 6개 언어·업데이트 알림·평가 권유, 커밋 c90d5a5): 2026-11-21 앱스토어 편집 중 버전 1.2.0 에 연결, 외부 그룹 추가·베타 심사 제출. 6개 언어 등록정보·아이폰 6.9" 스크린샷 입력(release/store-global/result.md) 1.2.1 (7, 공유하기 개선, 커밋 9071d79, Codemagic #7): 2026-11-21 외부 그룹 추가·테스트할 것 7개 언어·베타 심사 제출(WAITING_FOR_REVIEW). 앱스토어 편집 중 버전(1.2.0)·등록정보는 그대로 |

## 정식 출시 1.2.1 (2026-11-22, 진행 중)

- 원더 요청 "정식출시". Codemagic `ios-testflight` #8 (main 2ea919c) → **1.2.1 (8) VALID**.
- 편집 중 버전 1.2.0 → **1.2.1** (API), 빌드 8 연결, 출시 방식 `AFTER_APPROVAL`(승인 후 자동 출시).
- 이미 채워진 것: 심사 연락처, 연령 등급 4+, 가격 무료·175개 국가, 콘텐츠 권한, 수출 규정(`ITSAppUsesNonExemptEncryption=false`), 7개 언어 등록정보·스크린샷.
- 심사 제출 시도(API `reviewSubmissionItems`) → 409 `App submission blocked: Cannot submit version due to unfulfilled compliance requirement.` 앱 정보에 걸린 규정 설문 2개: `SECURITYASF395E`, `AIGENERATEFD1DE`(AI 생성 콘텐츠). API 없음 → ASC 화면에서 채워야 함. 크롬 ASC 로그인이 풀려 원더 로그인 대기.
- 빈 리뷰 제출 묶음 `daa52b3d-…` 가 READY_FOR_REVIEW 로 남아 있음(다음 제출 때 다시 씀).

## 빌드 방법

- Windows 에서는 iOS 빌드를 못 하므로 Codemagic 의 Mac(`mac_mini_m2`)에서 한다. 푸시로 자동 시작하지 않고, Codemagic 화면의 Start new build 로 시작한다.
- 서명·업로드는 Codemagic Integrations 의 팀 API 키 `Codemagic` 로 한다. 이 저장소에는 비밀값이 없다(공개 저장소).
- 표시 버전은 pubspec 의 `+` 앞, 빌드 번호는 Codemagic `$BUILD_NUMBER`.
- Firebase iOS SDK 새 버전이 CocoaPods 에 없어 Swift Package Manager 를 켠다(`flutter config --enable-swift-package-manager`).
- `Info.plist` 에 `ITSAppUsesNonExemptEncryption=false` (표준 HTTPS 만 씀).
- `.github/workflows/ios.yml` 은 서명 없는 빌드 확인만 한다(GitHub 맥 러너).
- 2026-11-20 부터 결제 없음(보상형 광고로 검사, docs/systems/ads.md). 정식 심사 전 할 일: 앱 개인정보 설문에 광고 데이터 추가, AdMob iOS 앱에 스토어 연결.
- 계정(Firebase 메일 로그인·동기화): Firebase 프로젝트 `childmbti-wonderwheel` 에 iOS 앱 '내 아이의 MBTI iOS'(앱 ID `1:799874537360:ios:dd24a7bc0ac936976d0515`, 2026-11-19 콘솔에서 등록)를 만들고, `GoogleService-Info.plist` 를 Xcode 프로젝트에 넣는 대신 `app/lib/sync.dart` 의 `_iosOptions` 로 값을 넘긴다(안드로이드는 `google-services.json`). 메일 인증·비밀번호 재설정은 Firebase 기본 웹 페이지 링크라 iOS 에 URL 스킴이 따로 필요 없다. 또래 평균 통계는 REST 라 로그인과 상관없다.

## 남은 일

- 정식 심사 제출은 하지 않는다(결제가 시제품). 인앱결제를 붙이고 원더가 내라고 할 때 등록정보·스크린샷(`store/appstore/`, appstore-connect 스킬)과 함께 낸다.
- 외부 테스터는 내부 그룹에 못 넣는다(내부 그룹은 ASC 팀 사용자만). 새 빌드도 외부 그룹에 붙이고 베타 심사를 다시 받아야 외부 테스터에게 간다.
- iOS 계정 기능은 다음 TestFlight 빌드부터 들어간다(빌드 1 에는 없음).

## 홈 화면 앱 이름 (2026-11-30)

- 애플 2.3.8(기기 이름과 스토어 이름이 너무 다름) 대응. 앱스토어 이름이 부모용(예: '육아 MBTI - 부모용 기질검사', 'Parenting MBTI: Temperament')으로 바뀌어서 홈 화면 이름도 언어별로 맞춘다: `ios/Runner/<언어>.lproj/InfoPlist.strings` 의 `CFBundleDisplayName`(ko 육아 MBTI, en Parenting MBTI, ja 子育てMBTI, zh-Hans 育儿MBTI, zh-Hant 育兒MBTI, es MBTI crianza, vi MBTI cha mẹ). `CFBundleLocalizations` 에 7개 언어. 앱 안 제목은 그대로.

## 1.3.3 정식 출시 (2026-12-02, 심사 대기)

- 원더 요청 "여기까지 작업을 구글플레이, 앱스토어 프로덕션에 올려줘 + 앱스토어 정보가 예전 컨셉이면 갱신". 플레이는 클라우드 스레드가 Actions Play deploy 로 진행.
- Codemagic `ios-testflight` #14 (main 56f245e) → **1.3.3 (14) VALID** (21:27 KST). 편집 중이던 1.3.2(빌드 없음) 를 API 로 **1.3.3** 으로 바꾸고 빌드 14 연결, 출시 방식 `AFTER_APPROVAL` 그대로.
- 등록정보: 이름·부제·키워드·홍보 문구는 그대로(원더 결정). 7개 언어(ko, en-US, ja, zh-Hans, es-ES, es-MX, vi) '새로운 기능' = `release/store-global/listings.json` releaseNotes(es-MX ← es-419). 설명은 예전 '같은 아이를 검사하는 링크' 공유 단락을 '가족 초대와 결과 공유'(초대하면 결과·기록을 함께 봄)로 바꾸고 '성장 발달 체크' 단락을 더했다. 바꾸기 전 값은 PC `higgsfield/characters_f/store/ios_20261202/asc_text_before_1.3.3.json`.
- 스크린샷: 새 하단 메뉴 아이콘이 들어간 화면으로 다시 찍어 7개 언어 × (아이폰 6.9" 5장 + 아이패드 13" 5장) = 70장 교체, 모두 COMPLETE·체크섬이 저장소 파일과 같음(release/store-global/README.md).
- 앱 아이콘(`AppIcon.appiconset`)은 11-26 새 캐릭터 얼굴 그대로.
- 심사 제출: API reviewSubmissions `9a1e29a9-…` → **WAITING_FOR_REVIEW** (2026-12-02 21:28 KST). 심사 메모(1.3.1 때 2.3.8·ATT·영상 설명)는 그대로. 승인되면 자동 출시.

## 1.3.4 정식 출시 (2026-12-03, 심사 대기)

- 원더 요청 "구글, 앱스토어 모두 라이브 빌드올려줘". 플레이는 클라우드 스레드가 Actions Play deploy(production)로 진행. 1.3.3 은 그 사이 승인되어 READY_FOR_SALE.
- 유니버설 링크(커밋 1a98602, `Runner.entitlements` 의 `applinks:childmbti.wonderwheel.co.kr`) 때문에 번들 ID 에 Associated Domains 기능이 켜지면서 배포 프로파일 `ChildMBTI App Store` 가 INVALID 가 됐다. API 로 지우고 같은 이름으로 다시 만들고(`asc_setup.py profile`), Codemagic Code signing identities 에서 옛 `childmbti_app_store` 를 지운 뒤 Fetch profiles 로 같은 참조 이름으로 받았다. 앞으로 앱 기능(Capability)을 더하면 프로파일을 이렇게 다시 만든다.
- Codemagic `ios-testflight` #15 (main f22b8d8) → **1.3.4 (15) VALID**. 무료 Mac 대기열에서 약 40분 기다림, 빌드 10분.
- ASC 새 버전 **1.3.4** 를 API 로 만들고(출시 방식 `AFTER_APPROVAL`) 빌드 15 연결. 7개 언어(ko, en-US, ja, zh-Hans, es-ES, es-MX, vi) '새로운 기능' = `release/store-global/listings.json` releaseNotes(zh-Hans ← zh-CN, es-MX ← es-419). 이름·부제·설명·키워드·스크린샷은 1.3.3 그대로(ASC 가 새 버전에 복사).
- 앱 개인정보 설문·심사 메모는 그대로(육아 스타일 검사 결과는 기기와 기존 로그인 동기화에만 저장, 새 서버 수집 없음).
- 심사 제출: API reviewSubmissions `69297c63-…` → **WAITING_FOR_REVIEW** (2026-12-03 23:04 KST). 승인되면 자동 출시.
