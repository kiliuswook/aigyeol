# 공유 링크 · 가족 연결 · 결과 그림 공유

2026-11-21 원더 요청: "웹으로 연동하지 않고 바로 구글플레이, 앱스토어 링크를 연결 / 양육자 초대인 경우는 계정과 정보가 연동되도록 / 공유시 이미지를 캡쳐해서 공유".

## 1. 공유 링크는 스토어로 (go/)

앱의 공유 링크는 모두 `https://childmbti.wonderwheel.co.kr/go/#값` 이다(`kGo`, app/lib/store.dart). 웹 검사(index.html)로 보내지 않는다.
`go/index.html` 이 기기를 보고 바로 보낸다.

2026-12-02 원더: "특정 아이의 결과를 공유하거나 양육자 초대를 했을 때는 공유 그림에 그 아이의 결과를 / 일반 공유는 링크 사이트에서 간단한 앱 설명과 구글 플레이·앱스토어 다운로드 링크 / 웹에서 바로 검사는 제거".

| 공유 | 동작 |
|---|---|
| 일반(앱 추천 `r=app`, 결과 공유 `t=유형`) | 자동으로 넘기지 않는다. 마스코트(결과 공유면 그 유형 그림과 네 글자) + 한 줄 설명 + 특징 4줄 + 구글 플레이·앱스토어 버튼. 기기에 맞는 스토어가 위(진하게), 휴대폰은 '앱 열기' 링크도. |
| 양육자 초대(`f=`, 예전 `i=`) 안드로이드 | `intent://open?값#Intent;scheme=childmbti;package=…;S.browser_fallback_url=플레이;end` 로 바로 이동. 앱이 있으면 앱이 열리고, 없으면 구글 플레이(`&referrer=값`). |
| 양육자 초대 아이폰 | 초대 코드를 복사하고 앱스토어로(`IOS_STORE`). 앱 열기 링크. |
| 양육자 초대 PC | 초대 코드 + 두 스토어 버튼. |

웹 검사로 보내는 버튼은 없앴다(예전 `IOS_LIVE` 출시 전 안내도 없앰, 아이폰 1.3.1 출시됨).

값: `f=가족 연결 코드&w=역할`(초대), `t=유형`(결과 공유), `r=app`(앱 추천), `i=`·`c=`(예전 초대·결과 링크, 인터넷이 없어 코드를 못 만들 때).
문구는 6개 언어(브라우저 언어).

앱이 받는 곳: `childmbti://open?값` (AndroidManifest intent-filter, iOS CFBundleURLSchemes) → `app_links` → `Landing.parse` → `LandScreen` (app/lib/deeplink.dart).
플러터 기본 딥링크 경로 이동은 껐다(`flutter_deeplinking_enabled` / `FlutterDeepLinkingEnabled` false).

웹(index.html)도 결과 공유·앱 추천은 go/ 로(`SHARE.store`). 웹끼리 주고받는 초대·결과 링크는 웹 주소 그대로.

## 2. 가족 연결(공동 양육자 초대) — app/lib/fam.dart

초대할 때 서버(Firestore `fam/{코드}`)에 아이 정보와 이 휴대폰의 양육자 결과를 올리고 코드를 아이(`Kid.fam`)에 붙인다.
같은 코드를 가진 휴대폰끼리 그 아이의 양육자별 결과가 자동으로 오간다. 결과 링크를 다시 보낼 필요가 없다.

- 코드: 10자리, `ABCDEFGHJKLMNPQRSTUVWXYZ23456789`(0·O·1·I 없음), 보일 때 `ABCDE-FGH23`. 로그인 없이 쓰고, 코드를 아는 사람만 그 문서를 읽고 고친다(규칙 `firestore.rules` 의 fam: get 만, list·delete 막음, 바꿀 수 있는 칸은 recs·이름·연령·생년월·성별).
- 문서: `{k 아이 key, n 이름, a 연령, b 생년월, s 성별, f 초대한 양육자, p 첫 검사 여부, at, recs: {양육자: {x 66문항 답, d 검사일, t 바뀐 때}}}`
- 올리기: 기록이 바뀌면 3초 뒤, 이 휴대폰에서 직접 답한 기록(받은 결과·샘플 제외)만 `recs.<양육자>` 로.
- 받기: 앱을 켤 때(Firebase 준비 뒤), 앱으로 돌아올 때, 리포트 탭을 열 때(20초에 한 번). 받은 기록은 `recv: true`. 이 휴대폰에서 직접 답한 같은 이름의 기록은 덮지 않는다.
- **가족 초대(2026-12-02 원더: "양육자 초대가 아닌 가족 초대, 초대를 받으면 데이터가 공유")**: 초대 창은 누구를 초대할지 묻지 않고(링크에 역할 `w` 없음), 받은 사람이 초대장에서 '나는'을 고른 뒤 **가족 연결하기**를 누르면 검사 전이라도 바로 다른 사람 결과를 받는다. 검사하지 않은 사람은 리포트 탭의 '〇〇의 결과 보기'로 본다. (예전: 자기 검사를 마칠 때까지 받지 않음)
- 양육자 초대 창에 초대 코드와 **코드 복사** 버튼(2026-11-22): 창을 열면 코드를 바로 받아 와 보여 주고, 버튼을 누르면 `ABCDE-FGH23` 꼴로 복사한다.
- 인터넷이 없거나 Firebase 를 못 쓰면 예전 방식(아이 정보를 실은 `#i=` 링크 + 결과 링크 보내기)으로 대신한다.

### 초대 링크로 자동 연동(2026-12-03 원더: "초대코드를 복사하지 않고 링크를 타고 앱을 실행하면 자동으로 연동")

| 상황 | 방법 |
|---|---|
| 앱이 있음(안드로이드) | 앱 링크(App Links). `https://childmbti.wonderwheel.co.kr/go/…` 를 누르면 앱이 바로 열린다(AndroidManifest `autoVerify` intent-filter, pathPrefix `/go`). 확인 파일 `.well-known/assetlinks.json`: 플레이 앱 서명 키 SHA-256 `D5:DF:72:…:7E:A8` + 업로드 키 `D2:CA:3C:…:E1:F6`. 브라우저에서 열리면 go/ 페이지가 예전처럼 intent 로 앱을 연다. |
| 앱이 있음(아이폰) | 유니버설 링크. `Runner.entitlements` 의 `applinks:childmbti.wonderwheel.co.kr`, 확인 파일 `.well-known/apple-app-site-association`(팀 ID 8Z97K9QV65, 경로 `/go/*`). App ID 에 Associated Domains 기능을 켰다(2026-12-03, ASC API). 브라우저에서 열리면 go/ 페이지의 '앱 열기'. |
| 새 설치(안드로이드) | 플레이 설치 정보(Install Referrer, `MainActivity.kt` 의 `referrer`). 설치 뒤 처음 켤 때 한 번 읽는다(`childmbti_ref_done`). |
| 새 설치(아이폰) | 앱스토어는 설치 정보를 넘겨주지 않는다. go/ 페이지의 '초대 코드 복사하고 앱스토어로' 버튼이 초대 링크(`https://childmbti.wonderwheel.co.kr/go/#f=코드`)를 복사한 뒤 앱스토어로 간다. 앱이 설치 뒤 처음 켜질 때 한 번(`childmbti_clip_done`), 기록이 하나도 없을 때만, 복사된 것이 웹 주소일 때만 읽는다(`AppDelegate.swift` 채널 `childmbti/clip`, `deeplink.dart` `_clip`·`inviteFromClip`). 이때 아이폰의 '붙여넣기 허용' 창이 한 번 뜬다. 안 되면 **더보기 › 초대 코드 입력** 또는 처음 화면 **가족에게 초대받았어요**. |

- 링크가 카카오톡 안 브라우저로 열릴 때: 안드로이드는 go/ 페이지의 intent 로 앱이 열린다. 아이폰 카카오톡이 유니버설 링크를 바로 앱으로 넘기는지는 실기기 확인 전.
- GitHub Pages 는 `.well-known` 을 그대로 내보낸다(`.nojekyll`). apple-app-site-association 은 확장자가 없어 application/octet-stream 으로 나간다.
- 앱 쪽(앱 링크·유니버설 링크·클립보드 읽기)은 새 스토어 빌드부터. iOS 는 Associated Domains 를 켠 뒤 첫 빌드라 배포 프로파일이 새로 만들어져야 한다(Codemagic 자동 서명).

## 3. 결과 그림 공유

결과 공유 창(`shareResult`, app/lib/ui/share.dart)에 공유용 결과 카드(`ResultCard`: 유형 캐릭터·네 글자·별명·네 축 막대·앱 이름)가 보이고, 보이는 그대로 PNG 로 찍어(`capture`, 3배 해상도) 링크와 함께 보낸다.
- 아이 이름은 늘 카드 제목에 넣는다(2026-12-02 원더: 넣기·빼기 선택 없앰, 창의 안내 문구도 없앰). 답한 내용은 보내지 않는다.
- 카카오톡 버튼은 카카오 가이드 색(#FEE500)과 말풍선 심볼(`KakaoBtn`, kit.dart).
- 카카오톡: 그림을 카카오 서버에 올려(`ShareClient.uploadImage`) 카드 그림으로 쓴다. 실패하면 기본 그림(assets/og_v2.png, 1.3.1 이전 앱 빌드는 assets/og.png — 두 파일 모두 새 캐릭터 그림).
- 다른 앱: 휴대폰 공유 창에 그림 파일 + 문구·링크.
- **양육자 초대·결과 보내기도 그 아이의 결과 카드 그림을 함께 보낸다**(2026-12-02). 창에는 카드가 없어서 `kidCardImage`(share.dart)가 `ResultCard(withName: true)` 를 화면 밖에 잠깐 그려 찍는다(`captureOffscreen`, links.dart). 지금 양육자의 결과가 아직 없으면 그림 없이(카카오는 기본 그림).
- 받은 사람이 링크를 열 때 보이는 미리보기(og:image)는 go/ 페이지의 고정 그림이다(주소의 # 뒤는 서버로 가지 않아 유형별로 바꿀 수 없음).

## 원더 확인·할 일
- 카카오 콘솔 iOS 앱스토어 ID(6836670196) 입력 여부 확인.
- 새 기능은 새 빌드(1.2.1)부터 동작한다. 예전 빌드가 만든 초대 링크(`#i=`)는 웹으로 가던 것 그대로다.
