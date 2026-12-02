# 글로벌 출시 1.2.0 (2026-11-21)

원더 요청: "모든 언어를 적용하면 번역 qa풀테스트를 진행해줘. 그리고 구글플레이 앱스토어에도 글로벌 세팅 하고 배포까지 진행해줘"

- 앱: 6개 언어(ko·en·ja·zh·es·vi), 버전 1.2.0+5 (main).
- `listings.json`: 언어별 스토어 문구. **한국어 등록정보는 지금 스토어 값을 그대로 둔다(손대지 않음).**
  - `play.<언어>`: 구글 플레이 title / shortDescription / fullDescription. `es-419` 는 `es-ES` 와 같은 문구.
  - `appstore.<언어>`: name / subtitle / keywords / promotionalText. description 은 같은 언어의 play fullDescription (en-US←en-US, ja←ja-JP, zh-Hans←zh-CN, es-ES·es-MX←es-ES, vi←vi).
  - `releaseNotes.<언어>`: 출시 노트(플레이 언어 코드).
- 스크린샷(JPEG):
  - `play-phone/<플레이 언어>/1..5.jpg` 1080x1920 → 그 언어 phoneScreenshots
  - `iphone-6.9/<ASC 언어>/1..6.jpg` 1290x2796 → APP_IPHONE_67. 아이패드는 기본(한국어) 스크린샷을 쓰도록 둔다.

## 할 일
1. 구글 플레이 (gcloud 대리 인증 `~/.claude/tools/play/play_auth.py`, JSON 키 없음)
   - AAB 1.2.0+5 빌드(업로드 키 `%USERPROFILE%\keystores\childmbti\`) → 공개 테스트(beta) 트랙 새 출시, 출시 노트 위 언어별, 전체 출시.
   - 공개 테스트 국가: 대한민국만 → 사용 가능한 모든 국가로(API 로 안 되면 콘솔/크롬).
   - 등록정보 en-US, ja-JP, zh-CN, es-ES, es-419, vi 추가 + 언어별 휴대폰 스크린샷. ko-KR 은 건드리지 않음.
   - 프로덕션 트랙은 건드리지 않음.
2. 앱스토어 (`~/.claude/skills/appstore-connect`, 키 `%USERPROFILE%\keystores\appstore`, 키 값 출력 금지)
   - Codemagic `ios-testflight` 로 1.2.0 빌드 → VALID 확인 → 외부 그룹 '외부 테스트'(kilius@naver.com) 추가 + 베타 심사 제출, What to Test 언어별.
   - 편집 중인 앱스토어 버전(1.1.0, PREPARE_FOR_SUBMISSION)을 1.2.0 으로 바꾸고 새 빌드 연결.
   - appInfoLocalizations(name, subtitle, privacyPolicyUrl https://childmbti.wonderwheel.co.kr/privacy.html) 와 appStoreVersionLocalizations(description, keywords, promotionalText, supportUrl·marketingUrl https://childmbti.wonderwheel.co.kr/, whatsNew 는 첫 버전이라 생략) 를 en-US, ja, zh-Hans, es-ES, es-MX, vi 로 추가 + 아이폰 6.9" 스크린샷.
   - **심사 제출(Submit for Review)은 하지 않는다.**

## 1.3.1 새 캐릭터(기질 머리 모양) 스토어 그림 (2026-11-27)

원더 요청: "아트스타일 바꼈는데 구글플레이만 우선 아이콘, 스크린샷 모두 변경하고 빌드 올려줘. 프로덕션으로". 앱스토어는 건드리지 않는다.

- `play-phone/<플레이 언어>/1..6.jpg` 1080x1920: 9개 등록정보(ko-KR, en-US, ja-JP, zh-CN, zh-TW, zh-HK, es-ES, es-419, vi) 모두 6장. zh-HK 는 zh-TW, es-419 는 es-ES 와 같은 그림.
  - 화면: 1 첫 화면, 2 홈(아이 카드·글자 안기), 3 기질 리포트, 4 양육자 비교, 5 형제 궁합, 6 오늘 미션. 위에 언어별 두 줄 문구(아이의 MBTI → 기질·성격검사 → 전문기관 수준 리포트 순).
  - 만든 법: 웹 빌드를 로컬에서 띄우고 432x768 x2.5 로 캡처(`tools_store/cap.py`, 언어별 예시 아이 3명 상태를 localStorage 에 넣음) → `tools_store/compose.py` 로 문구 합성. 작업 폴더·원본은 PC `higgsfield/characters_f/store/`.
- `play-graphics/icon_512.png`(앱 실행 아이콘과 같은 마스코트 얼굴), `play-graphics/feature_1024x500.png`(글자 없는 16유형 아이 8명).
- 올리기: `python tools_store/store_images.py show|push [--validate]`. 아이콘·피처 그래픽은 기본 언어(ko-KR)에만 있어 거기만 바꾸고, 휴대전화 스크린샷은 언어마다 지우고 다시 올린다. 등록정보 글자는 바꾸지 않는다.
- 2026-11-27 `--validate` 통과. 2026-11-28 원더 확인("프로덕션 출시랑 스토어 그림 반영 진행해") 뒤 반영(commit): 9개 등록정보 휴대전화 스크린샷 6장씩, ko-KR 아이콘·피처 그래픽. API 로 sha256 이 올린 파일과 같은지 확인.
- 같은 날 프로덕션 출시: Actions Play deploy(run 46082539316, mode=upload, track=production) 성공 → production 1.3.1 (11) completed, 출시 노트 8개 언어, 국가 177개 + 기타 국가 그대로. 관리형 게시가 꺼져 있어 Google 검토가 끝나면 바로 공개된다.

## 앱스토어 새 캐릭터 스크린샷 (2026-12-01)

원더: "앱스토어 앱 등록정보가 이전 아트 컨셉으로 들어가있어. 새로 변경된 이미지로 변경해야해." 통과한 버전(1.3.1)의 스크린샷은 못 바꿔서 1.3.2(+12)를 새로 낸다.
- `iphone-6.9/<ASC 언어>/1..5.jpg` 1290x2796, `ipad-13/<ASC 언어>/1..5.jpg` 2064x2752. 화면: 홈, 기질 리포트, 양육자 비교, 형제 궁합, 오늘 미션. 제목 화면('내 아이의 MBTI' 큰 글씨)은 애플 2.3.8 때문에 뺐다.
- 만든 법(클라우드에서 가능): 저장소 루트를 `python3 -m http.server 8767` 로 띄우고 `node tools_store/probe.js <lang> 430 932 2.5 raw/<lang> 215,600 k 128,900 k 214,80 k 372,80 k 302,900 k` (state_<lang>.json 은 PC `higgsfield/characters_f/store/`), 그다음 `tools_store/compose_ios.py`.

## 1.3.3 출시: 앱스토어 등록정보 최신화 (2026-12-02)

원더: "여기까지 작업을 구글플레이, 앱스토어 프로덕션에 올려줘. 앱스토어에 정보가 아직 예전 컨셉으로 최신화되어있지 않은데, 확인하고 갱신해줘".
- 확인 결과: 판매 중 1.3.1 은 예전 스크린샷(통과한 버전이라 못 바꿈). 편집 중 1.3.2 에는 12-01 새 캐릭터 스크린샷이 있었지만 심사를 안 내서 스토어에 안 보였다. 이 버전을 1.3.3 으로 바꿔 냈다.
- 스크린샷: 12-02 새 하단 메뉴 아이콘·가족 초대 화면이 들어간 웹 빌드(4df7e79 이후)로 다시 찍음. PC 판 캡처 `tools_store/probe_pc.py <웹 빌드 폴더> <state 폴더> <lang...>`(포트 0 로컬 서버, 430x932 x2.5) → `compose_ios.py`(PC 글꼴: ja YuGothB, zh msyhbd, zh-Hant msjhbd). 작업 폴더 PC `higgsfield/characters_f/store/ios_20261202/`. `iphone-6.9/`·`ipad-13/` 의 8개 폴더(zh-Hant 포함, ASC 에는 zh-Hant 로컬라이제이션 없음)를 새 그림으로 바꿈.
- 글: 7개 언어 새로운 기능, 설명의 공유 단락 → 가족 초대, 성장 발달 체크 단락 추가. 이름·부제·키워드·홍보 문구는 그대로.
- 빌드 1.3.3 (14) 연결 → 심사 제출(WAITING_FOR_REVIEW). 자세한 상태는 docs/systems/ios-release.md.
