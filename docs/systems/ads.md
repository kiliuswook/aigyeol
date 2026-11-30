# 광고(AdMob) 수익 모델

2026-11-20 원더 결정: 검사마다 결제하던 방식을 없애고 광고로 운영한다.

| 광고 | 언제 | 코드 |
|---|---|---|
| 보상형 | 검사를 시작할 때 1번(첫 검사, 다른 양육자, 다시 검사하기 모두). 첫 검사는 아이 등록 2/2 의 '광고 보고 무료로 검사 시작'에서 바로(2026-11-28 따로 있던 무료 검사 화면을 합침), 다른 양육자·다시 검사는 검사 시작 화면에서. 끝까지 보면 검사가 열리고, 중간에 닫으면 열리지 않는다. 보여 줄 광고가 없으면(인터넷 끊김, 재고 없음, 광고 미지원) 검사를 막지 않고 그냥 연다. | `lib/ui/pay.dart` `adThenTest()` → `ads.showRewarded()` |
| 배너 | 아래 메뉴(홈·기질·성격·성장 발달·오늘·더보기) 바로 위, 적응형 앵커 배너 | `BannerBox` (`lib/main.dart` Shell) |
| 앱 오프닝 | 2026-11-28 바꿈: 앱이 뒤로 갔다가(10초 이상) 다시 앞으로 올 때만. 마지막 전면 광고(앱 오프닝·보상형)에서 3분이 지났을 때만, 앱을 켠 뒤 첫 3분은 나오지 않는다. 검사 화면이 열려 있는 동안(`ads.hold`)과 결과 공개 뒤 2분(`ads.quietFor`)은 나오지 않는다. 전에는 화면·아래 메뉴를 옮길 때마다 띄웠는데, 검사 끝→결과 사이에도 끼어들 수 있고 구글의 앱 오프닝 광고 안내(앱을 열거나 돌아올 때)와 어긋나 바꿨다. | `main.dart` `AppLifecycleListener(onHide/onResume)` → `ads.onResume()` → `ads.onPageChange()` |

- 광고 ID: `app/lib/ads.dart` 의 `AdIds` 한곳. 디버그 빌드(`flutter run`)는 구글 테스트 광고 ID, 릴리스 빌드만 실제 ID.
- 앱 ID: 안드로이드 `android/app/src/main/AndroidManifest.xml`, iOS `ios/Runner/Info.plist`(`GADApplicationIdentifier`, `SKAdNetworkItems`).
- 동의: 시작할 때 UMP 로 동의 창. AdMob → 개인 정보 보호 및 메시지에 2026-11-24 게시: 'WonderWheel apps GDPR consent'(유럽·영국·스위스, 영어+31개 언어, 모든 나라에 '동의하지 않음' 버튼), 'WonderWheel apps US states'(미국 주 규정, 판매·공유 거부). 둘 다 원더휠 앱 6개(내 아이의 MBTI·무한 장기·주파수 안드로이드·iOS). 그 전에는 메시지가 없어 유럽에서 광고가 제한됐다. 더보기에 '광고 개인정보 설정'(필요한 지역에서만 보임).
- 광고 수위 PG 까지, 아동 대상 아님(부모용 앱).
- iOS 추적 허용(ATT) 요청은 하지 않는다. 맞춤 광고 대신 일반 광고가 나간다.
- 웹(첫 화면 = 플루터 앱 웹 빌드)은 광고 없음(AdMob 은 앱 전용). 검사·발달 체크는 웹에서 광고 없이 바로 열린다.

## AdMob (원더휠 계정, 게시자 pub-8781487635021961)

| | 앱 ID | 배너 | 보상형 | 앱 오프닝 |
|---|---|---|---|---|
| Android | ~6299775807 | /5482352300 | /2894671239 | /6370881815 |
| iOS | ~5169480780 | /1351535601 | /5121379322 | /5159365789 |

- 안드로이드 앱은 플레이 `kr.co.wonderwheel.childmbti` 와 연결(2026-11-20 검토 시작, 보통 2~3일). 검토 끝날 때까지 광고가 적게 나올 수 있다.
- iOS 앱은 앱스토어에 아직 없어 스토어 미연결. 앱스토어 출시 뒤 AdMob → 앱 → 스토어 추가.
- app-ads.txt: https://childmbti.wonderwheel.co.kr/app-ads.txt (이 저장소 루트), 회사 루트 wonderwheel.co.kr/app-ads.txt 에도 같은 줄이 이미 있음.

## 스토어 신고
- 플레이: 앱 콘텐츠 → 광고 '예', 데이터 보안에 광고 ID·기기 ID·앱 상호작용·진단(AdMob, 광고 목적, 제3자 공유) 추가.
- 앱스토어: 앱 개인정보 설문에 기기 ID·광고 데이터·제품 상호작용·진단(제3자 광고, 추적 아님).

## 아이폰 앱 추적 허용(ATT) (2026-11-30)

- 애플 5.1.2 리젝(유럽 동의 창이 추적을 안내하는데 ATT 창이 없음) 대응. `lib/ads.dart` `_askTracking()` 이 UMP 동의 다음, `MobileAds.initialize` 전에 `childmbti/att` 채널로 iOS `ATTrackingManager.requestTrackingAuthorization` 을 부른다(`ios/Runner/AppDelegate.swift`, 패키지 없이).
- 거부해도 광고는 그대로 나오고 구글 SDK 가 광고 ID 없이 요청한다.
- 설명 문구 `NSUserTrackingUsageDescription` 은 `Info.plist`(한국어 기본)와 `ios/Runner/<언어>.lproj/InfoPlist.strings`(7개 언어).
- 앱스토어 앱 개인정보: 기기 ID(광고 ID)·광고 데이터를 "추적에 사용"으로 표시.
