import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:childmbti/content.dart';
import 'package:childmbti/daily.dart';
import 'package:childmbti/dev.dart';
import 'package:childmbti/par.dart';
import 'package:childmbti/notify.dart';
import 'package:childmbti/main.dart';
import 'package:childmbti/scoring.dart';
import 'package:childmbti/ui/account.dart';
import 'package:childmbti/ui/intro.dart';
import 'package:childmbti/ui/kit.dart';
import 'package:childmbti/ui/today.dart';
import 'package:childmbti/stats.dart';
import 'package:childmbti/store.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

/// 통계 서버로 보낸 요청들
final sent = <String>[];

/// 서버에 모인 검사 건수(가짜)
var statN = 3;

Future<void> boot(WidgetTester t, Size size, {bool intro = false}) async {
  SharedPreferences.setMockInitialValues({});
  await t.runAsync(() async {
    await loadContent();
    await loadDaily();
    await loadDev();
    await loadPar();
    await store.load();
    await daily.load();
  });
  notify.off = true;
  daily.days.clear();
  daily.plans.clear();
  store.kids = [Kid()];
  store.kidId = store.kids.first.id;
  sent.clear();
  statN = 3;
  stats.clear();
  stats.client = MockClient((q) async {
    if (q.method == 'POST') sent.add(q.body);
    return http.Response(q.method == 'POST' ? '{}' : '{"fields":{"n":{"integerValue":"$statN"},"sA":{"integerValue":"150"},"sG1":{"integerValue":"300"}}}', 200);
  });
  devStats.clear();
  devStats.client = MockClient((q) async {
    if (q.method == 'POST') sent.add(q.body);
    return http.Response(q.method == 'POST' ? '{}' : '{"fields":{"n":{"integerValue":"$statN"},"sgm":{"integerValue":"${statN * 70}"},"hn":{"integerValue":"$statN"},"hs":{"integerValue":"${statN * 950}"}}}', 200);
  });
  tab.value = 0;
  lastRep = 1;
  introDone.value = !intro;
  await t.binding.setSurfaceSize(size);
  await t.pumpWidget(const App());
  await t.pump();
}

Future<void> backAll(WidgetTester t) async {
  while (find.byKey(const Key('back')).evaluate().isNotEmpty) {
    await t.tap(find.byKey(const Key('back')));
    await t.pumpAndSettle();
  }
}

/// 한 묶음 안의 '자세히 보기'와 줄을 모두 눌러 들어갔다가 그 묶음 요약으로 돌아온다(경로 한 칸씩)
Future<void> walkPage(WidgetTester t) async {
  final n = find.byType(MoreBtn).evaluate().length;
  for (var k = 0; k < n; k++) {
    await t.ensureVisible(find.byType(MoreBtn).at(k));
    await t.tap(find.byType(MoreBtn).at(k));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('back')));
    await t.pumpAndSettle();
  }
  for (var i = 0; find.byKey(Key('gr-$i')).evaluate().isNotEmpty; i++) {
    await t.ensureVisible(find.byKey(Key('gr-$i')));
    await t.tap(find.byKey(Key('gr-$i')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('back')));
    await t.pumpAndSettle();
  }
}

/// 기질·성격 리포트: 네 축 상세(이렇게 말해 보세요 팝업·기질 설명), 말 상자, ⋯ 메뉴, 아래 줄 묶음까지 모두 들어갔다 나온다
Future<void> walk(WidgetTester t) async {
  for (var i = 0; i < 4; i++) {
    await t.ensureVisible(find.byKey(Key('ax-$i')));
    await t.tap(find.byKey(Key('ax-$i')));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('back')), findsOneWidget);
    // 상세 안의 자세히 보기는 화면을 옮기지 않고 팝업창을 띄운다
    await t.ensureVisible(find.byType(MoreBtn).first);
    await t.tap(find.byType(MoreBtn).first);
    await t.pumpAndSettle();
    expect(find.textContaining('이런 말은 피해 주세요'), findsOneWidget);
    await t.tap(find.byKey(const Key('popup-close')));
    await t.pumpAndSettle();
    await t.tap(find.text('기질 설명'));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('popup-close')));
    await t.pumpAndSettle();
    await backAll(t);
  }
  await t.ensureVisible(find.byKey(const Key('rep-say-box')));
  await t.tap(find.byKey(const Key('rep-say-box')));
  await t.pumpAndSettle();
  await backAll(t);
  for (final k in ['rep-st', 'rep-say']) {
    await t.tap(find.byKey(const Key('rep-menu')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(Key(k)));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('back')), findsOneWidget);
    await backAll(t);
  }
  for (final k in ['rtab-grow', 'rtab-cg', 'rtab-chg', 'rtab-sib']) {
    if (find.byKey(Key(k)).evaluate().isEmpty) continue;
    await t.ensureVisible(find.byKey(Key(k)));
    await t.tap(find.byKey(Key(k)));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('back')), findsOneWidget);
    await walkPage(t);
    await backAll(t);
  }
}

void main() {
  // 작은 폰(360x640)과 보통 폰(390x844) 모두에서 넘침 없이 끝까지 간다
  for (final size in const [Size(360, 640), Size(390, 844)]) {
    testWidgets('처음 → 아이 등록 → 광고 → 66문항 → 리포트 (${size.width.round()}x${size.height.round()})', (t) async {
      await boot(t, size);
      expect(find.text('시작하기'), findsOneWidget);
      await t.tap(find.text('시작하기'));
      await t.pumpAndSettle();
      await t.enterText(find.byType(TextField), '콩이');
      final by = DateTime.now().year - 5;
      await t.tap(find.text('태어난 해'));
      await t.pumpAndSettle();
      await t.tap(find.text('$by년').last);
      await t.pumpAndSettle();
      await t.tap(find.text('태어난 달'));
      await t.pumpAndSettle();
      await t.tap(find.text('1월').last);
      await t.pumpAndSettle();
      expect(store.kid.birth, '$by-01');
      await t.tap(find.text('남자아이'));
      await t.pump();
      expect(store.kid.sex, 'M');
      expect(store.kid.age, startsWith('만 '));
      await t.tap(find.text('다음'));
      await t.pumpAndSettle();
      await t.tap(find.text('아빠'));
      await t.pump();
      // 2026-11-28: 따로 있던 무료 검사 화면을 없애고 아이 등록 2/2 에서 바로 광고 → 검사
      expect(find.text('검사 준비 끝'), findsNothing);
      await t.tap(find.textContaining('광고 보고 무료로 검사 시작'));
      await t.pumpAndSettle();
      expect(store.kid.name, '콩이');
      expect(store.kid.who, '아빠');
      var rests = 0;
      for (var i = 0; i < C.items.length; i++) {
        await t.tap(find.text(C.opt[i % 5]));
        await t.pumpAndSettle();
        // 1/4 지점마다 쉼표 카드가 잠깐 나온다
        if (find.textContaining('/4 끝났어요').evaluate().isNotEmpty) rests++;
        await t.pump(const Duration(milliseconds: 1400));
        await t.pumpAndSettle();
      }
      expect(rests, 3);
      // 다 마치면 결과 공개 화면 → 리포트 보기
      expect(find.text('리포트 보기'), findsOneWidget);
      expect(find.text('결과 카드 공유'), findsOneWidget);
      await t.tap(find.text('리포트 보기'));
      await t.pumpAndSettle();
      expect(tab.value, 1);
      expect(find.textContaining('정밀검사 결과'), findsOneWidget);
      // 홈의 결과 공유는 더보기로 가지 않고 공유 창을 바로 연다
      tab.value = 0;
      await t.pumpAndSettle();
      await t.tap(find.byKey(const Key('home-share-0')));
      await t.pumpAndSettle();
      expect(tab.value, 0);
      expect(find.text('카카오톡'), findsOneWidget);
      await t.tap(find.byKey(const Key('popup-close')));
      await t.pumpAndSettle();
      tab.value = 1;
      await t.pumpAndSettle();
      // 끝난 검사는 나이·성별 묶음으로 통계에 한 번만 보낸다
      await t.runAsync(() => stats.submitPending());
      expect(sent.length, 1);
      expect(sent.first, contains('/stats/y'));
      expect(sent.first, contains('_M'));
      expect(store.cur.st, true);
      await t.runAsync(() => stats.submitPending());
      expect(sent.length, 1);
      // 지표 옆 아이콘: 5건 이상 모인 지표만 평균이 나온다
      await t.pumpAndSettle();
      await t.tap(find.byKey(const Key('ax-0')));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const Key('avg-A')));
      await t.runAsync(() => Future.delayed(const Duration(milliseconds: 50)));
      await t.pumpAndSettle();
      expect(find.textContaining('수집 중'), findsOneWidget);
      await t.tap(find.byKey(const Key('popup-close')));
      await t.pumpAndSettle();
      await backAll(t);
      statN = 6;
      stats.clear();
      await t.ensureVisible(find.byKey(const Key('rtab-grow')));
      await t.tap(find.byKey(const Key('rtab-grow')));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const Key('gr-0')));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const Key('avg-G1')));
      await t.runAsync(() => Future.delayed(const Duration(milliseconds: 50)));
      await t.pumpAndSettle();
      expect(find.text('또래 평균'), findsOneWidget);
      expect(find.textContaining('6건'), findsNothing);
      expect(find.byKey(const Key('scope-US')), findsNothing);
      expect(find.textContaining('전체 국가'), findsNothing);
      await t.tap(find.byKey(const Key('popup-close')));
      await t.pumpAndSettle();
      await backAll(t);
      // 리포트의 모든 줄, 모든 쪽을 넘겨 본다(양육자가 한 명이면 양육자 비교·달라진 점 줄은 없다)
      expect(find.byKey(const Key('rtab-cg')), findsNothing);
      expect(find.byKey(const Key('rtab-chg')), findsNothing);
      await walk(t);
      // ⋯ → 검사하기 → '다른 휴대폰으로 초대하기' 는 더보기 탭으로 가지 않고 초대 창을 바로 연다
      await t.tap(find.byKey(const Key('rep-menu')));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const Key('rep-test')));
      await t.pumpAndSettle();
      await t.ensureVisible(find.text('다른 휴대폰으로 초대하기'));
      await t.tap(find.text('다른 휴대폰으로 초대하기'));
      await t.pumpAndSettle();
      // 가족 초대 창: 초대 코드 칸이 있고, 누구를 초대할지는 묻지 않는다
      expect(find.byKey(const Key('fam-code')), findsOneWidget);
      expect(find.text('누구를 초대하나요?'), findsNothing);
      expect(tab.value, 1);
      await t.tap(find.byKey(const Key('popup-close')));
      await t.pumpAndSettle();
      for (final k in [2, 0]) {
        tab.value = k;
        await t.pumpAndSettle();
      }
      // 홈 아이 MBTI 카드를 누르면 리포트의 기질·성격으로
      expect(find.byKey(const Key('home-temp-0')), findsOneWidget);
      await t.tap(find.byKey(const Key('home-temp-0')));
      await t.pumpAndSettle();
      expect(tab.value, 1);
    });
  }

  testWidgets('아이 등록: 기타 양육자는 이름을 직접 적는다', (t) async {
    await boot(t, const Size(390, 844));
    await t.tap(find.text('시작하기'));
    await t.pumpAndSettle();
    await t.tap(find.text('다음'));
    await t.pumpAndSettle();
    await t.tap(find.text('기타 양육자'));
    await t.pumpAndSettle();
    // 빈 이름은 받지 않는다
    await t.tap(find.text('확인'));
    await t.pump();
    expect(find.text('이름을 적어 주세요.'), findsOneWidget);
    await t.enterText(find.byType(TextField).last, '이모');
    await t.tap(find.text('확인'));
    await t.pumpAndSettle();
    expect(store.kid.who, '이모');
    expect(find.text('이모'), findsOneWidget);
  });

  testWidgets('인트로: 원더휠 스플래시 → 타이틀(버튼 없음) → 화면을 터치하면 홈', (t) async {
    await boot(t, const Size(360, 640), intro: true);
    expect(find.byKey(const ValueKey('splash')), findsOneWidget);
    expect(find.text('시작하기'), findsNothing);
    await t.pump(const Duration(milliseconds: 1900));
    await t.pump(const Duration(milliseconds: 600));
    expect(find.text('화면을 터치하면 시작해요'), findsOneWidget);
    expect(find.text('시작하기'), findsNothing);
    expect(find.text('샘플 리포트 먼저 보기'), findsNothing);
    await t.tap(find.byKey(const Key('intro')));
    await t.pump();
    await t.pump(const Duration(milliseconds: 500));
    expect(introDone.value, true);
    expect(find.text('시작하기'), findsOneWidget);
    expect(find.text('샘플 리포트 먼저 보기'), findsOneWidget);
  });

  testWidgets('인트로: 스플래시 중 화면을 터치하면 바로 타이틀로(그 터치로 홈까지 가지는 않음)', (t) async {
    await boot(t, const Size(360, 640), intro: true);
    await t.pump(const Duration(milliseconds: 300));
    expect(find.text('화면을 터치하면 시작해요'), findsNothing);
    await t.tap(find.byKey(const Key('intro')));
    await t.pump();
    await t.pump(const Duration(milliseconds: 500));
    expect(find.text('화면을 터치하면 시작해요'), findsOneWidget);
    expect(introDone.value, false);
    await t.tap(find.byKey(const Key('intro')));
    await t.pump();
    await t.pump(const Duration(milliseconds: 500));
    expect(introDone.value, true);
  });

  testWidgets('샘플 리포트: 끝까지 보고 닫아도 내 아이 기록에 아무것도 남지 않는다', (t) async {
    await boot(t, const Size(360, 640));
    await t.tap(find.text('샘플 리포트 먼저 보기'));
    await t.pumpAndSettle();
    expect(find.textContaining('정밀검사 결과'), findsOneWidget);
    expect(find.textContaining('예시 아이 콩이의 리포트예요'), findsOneWidget);
    await walk(t);
    // 2026-12-02: 맨 위 아이·양육자 줄은 없앴다(양육자 비교 탭에서 나란히 본다). 샘플에서는 검사하기도 없다
    expect(find.textContaining('누구의 답을 볼까요?'), findsNothing);
    expect(find.byKey(const Key('rep-test')), findsNothing);
    await t.tap(find.byKey(const Key('sample-close')));
    await t.pumpAndSettle();
    expect(store.demo, isNull);
    expect(store.kids.length, 1);
    expect(store.kid.name, '');
    expect(store.kid.recs.values.every((r) => !r.hasAny), true);
    expect(find.text('시작하기'), findsOneWidget);
    tab.value = 2;
    await t.pumpAndSettle();
    // 2026-11-29 설정 단순하게: 줄 한 묶음, 홈과 겹치는 칸·설명 문단 없음
    // 2026-12-03 덜어내기: 가족 초대·코드 입력 → 가족, 검사 정보·평가·방침 → 앱 정보 안으로
    for (final x in ['내 계정', '언어 · Language', '가족', '앱 추천', '앱 정보']) {
      expect(find.text(x), findsOneWidget, reason: x);
    }
    for (final x in ['함께 보기', '내 정보', '양육자 초대', '결과 공유', '이용 안내', '받은 링크 열기', '가족 초대', '초대 코드 입력', '검사 정보와 읽는 법', '앱 평가하기', '개인정보처리방침']) {
      expect(find.text(x), findsNothing, reason: x);
    }
    expect(find.byKey(const Key('more-reset')), findsOneWidget);
    expect(find.byKey(const Key('promo-nyam')), findsOneWidget);
    await t.tap(find.text('앱 정보'));
    await t.pumpAndSettle();
    expect(find.textContaining('의학적 진단이 아닙니다'), findsOneWidget);
    for (final k in ['about-info', 'about-rate', 'about-privacy']) {
      expect(find.byKey(Key(k)), findsOneWidget);
    }
    await t.tap(find.byKey(const Key('popup-close')));
    await t.pumpAndSettle();
    await t.tap(find.text('가족'));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('fam-invite')), findsOneWidget);
    expect(find.byKey(const Key('fam-code')), findsOneWidget);
    await t.tap(find.byKey(const Key('popup-close')));
    await t.pumpAndSettle();
    await t.tap(find.text('앱 추천'));
    await t.pumpAndSettle();
    expect(find.text('카카오톡'), findsOneWidget);
  });

  testWidgets('아이 추가를 그만두면 빈 아이가 남지 않는다', (t) async {
    await boot(t, const Size(390, 844));
    store.setInfo(name: '콩이');
    await t.pumpAndSettle();
    await t.tap(find.text('+ 아이 추가'));
    await t.pumpAndSettle();
    expect(store.kids.length, 2);
    await t.tap(find.descendant(of: find.byType(TopBar), matching: find.byType(InkWell)));
    await t.pumpAndSettle();
    expect(store.kids.length, 1);
  });

  testWidgets('계정 화면: Firebase 없는 기기에서는 안내만', (t) async {
    await t.binding.setSurfaceSize(const Size(390, 844));
    await t.pumpWidget(const MaterialApp(home: AccountScreen()));
    await t.pump();
    expect(find.textContaining('로그인과 동기화를 쓸 수 없어요'), findsOneWidget);
  });

  testWidgets('홈의 오늘의 미션: 다른 미션 · 해 보고 스티커 받기, 약속·상황 카드 화면은 없다 (360x640)', (t) async {
    await boot(t, const Size(360, 640));
    store.setInfo(name: '콩이');
    for (final it in C.items) {
      store.answer(it, 5);
    }
    await t.pumpAndSettle();
    // 2026-12-03 원더: 오늘 탭을 홈과 합침. 아래 메뉴는 홈·리포트·더보기
    expect(find.text('엄마·아빠 스티커판'), findsOneWidget);
    expect(find.text('오늘'), findsNothing);
    expect(find.text('약속·일정'), findsNothing);
    expect(find.text('상황 카드'), findsNothing);
    final before = daily.mission(store.kid, missionDay).$1;
    await t.tap(find.text('다른 미션'));
    await t.pumpAndSettle();
    expect(daily.mission(store.kid, missionDay).$1, isNot(before));
    await t.tap(find.text('해 봤어요'));
    await t.pumpAndSettle();
    await t.tap(find.text('잘 통했어요'));
    await t.tap(find.text('다음: 스티커 고르기'));
    await t.pumpAndSettle();
    await t.tap(find.byKey(Key('sticker-${score(store.kid.cur.ans).code}')));
    await t.pumpAndSettle();
    expect(daily.streak(store.kid), 1);
    expect(find.text('오늘 스티커를 받았어요'), findsOneWidget);
    // 스티커판을 누르면 잘 통한 말 기록
    await t.pump(const Duration(seconds: 5));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('sticker-board')));
    await t.pumpAndSettle();
    expect(find.text('잘 통한 말 기록'), findsOneWidget);
    // 예전 탭 번호 3(오늘)으로 와도 홈
    await t.tap(find.byKey(const Key('popup-close')));
    await t.pumpAndSettle();
    tab.value = 3;
    await t.pumpAndSettle();
    expect(find.text('엄마·아빠 스티커판'), findsOneWidget);
  });

  testWidgets('리포트 형제 탭: 두 아이 궁합, 놀이·부딪히는 상황·칭찬 (360x640)', (t) async {
    await boot(t, const Size(360, 640));
    store.setInfo(name: '콩이');
    for (final it in C.items) {
      store.answer(it, 5);
    }
    store.addKid();
    store.setInfo(name: '별이');
    for (final it in C.items) {
      store.answer(it, 1);
    }
    await t.pumpAndSettle();
    tab.value = 1;
    await t.pumpAndSettle();
    await t.ensureVisible(find.byKey(const Key('rtab-sib')));
    await t.tap(find.byKey(const Key('rtab-sib')));
    await t.pumpAndSettle();
    expect(find.text('정반대 짝꿍'), findsOneWidget);
    expect(find.text('다름'), findsNWidgets(4));
    for (final title in ['잘 맞는 점과 함께할 놀이', '자주 부딪히는 상황', '아이마다 다르게 칭찬하기']) {
      final row = find.ancestor(of: find.text(title), matching: find.byType(Row)).first;
      await t.ensureVisible(row);
      await t.pumpAndSettle();
      await t.tap(find.descendant(of: row, matching: find.byType(MoreBtn)));
      await t.pumpAndSettle();
      expect(find.byKey(const Key('back')), findsOneWidget);
      if (title == '자주 부딪히는 상황') {
        await t.ensureVisible(find.text('형제·자매가 다툴 때'));
        await t.tap(find.text('형제·자매가 다툴 때'));
        await t.pumpAndSettle();
        expect(find.textContaining('이렇게 말해 보세요'), findsWidgets);
        await t.tap(find.byKey(const Key('popup-close')));
        await t.pumpAndSettle();
      }
      if (title == '아이마다 다르게 칭찬하기') expect(find.textContaining('별이에게'), findsWidgets);
      await t.tap(find.byKey(const Key('back')));
      await t.pumpAndSettle();
    }
  });

  // 육아 스타일 검사: 아이 나이 묶음에 맞는 24문항, 답마다 알아 두기, 양육 유형·영역·해 볼 것·지난 기록
  for (final size in const [Size(360, 640), Size(390, 844)]) {
    testWidgets('육아 스타일 검사: 홈 → 광고 → 24문항(알아 두기) → 결과 → 상세 (${size.width.round()}x${size.height.round()})', (t) async {
      await boot(t, size);
      final now = DateTime.now(), b = DateTime(now.year, now.month - 40);
      store.setInfo(name: '콩이', birth: '${b.year}-${b.month.toString().padLeft(2, '0')}');
      await t.pumpAndSettle();
      // 홈 → 아래 메뉴 리포트 → 육아 스타일
      await t.tap(find.byKey(const Key('nav-1')));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const Key('seg-5')));
      expect(tab.value, 5);
      await t.pumpAndSettle();
      expect(find.textContaining('만 2~3세'), findsWidgets);
      await t.tap(find.text('광고 보고 무료로 검사 시작'));
      await t.pumpAndSettle();
      final r = store.kid.parOpen!;
      expect(r.g, 1);
      expect(r.items.length, 24);
      for (var k = 0; k < 24; k++) {
        // 영역마다 첫 문항은 아쉬운 답(알아 두기 → 다음), 나머지는 가장 좋은 답
        if (k % 4 == 0) {
          await t.tap(find.byKey(const Key('par-opt-2')));
          await t.pumpAndSettle();
          expect(find.byKey(const Key('par-tip')), findsOneWidget);
          await t.tap(find.text(k == 23 ? '결과 보기' : '다음'));
        } else {
          await t.tap(find.byKey(const Key('par-opt-0')));
          await t.pump(const Duration(milliseconds: 800));
        }
        await t.pumpAndSettle();
      }
      final last = store.kid.parLast!;
      final res = parScore(last);
      expect(res.next.length, 3);
      expect(find.text(PV.types[res.type]!.n), findsWidgets);
      for (var i = 0; i < 6; i++) {
        await t.ensureVisible(find.byKey(Key('par-d$i')));
        await t.tap(find.byKey(Key('par-d$i')));
        await t.pumpAndSettle();
        await t.tap(find.byKey(const Key('back')));
        await t.pumpAndSettle();
      }
      await t.tap(find.byKey(const Key('par-type')));
      await t.pumpAndSettle();
      expect(find.text('민주적'), findsOneWidget);
      await t.tap(find.byKey(const Key('back')));
      await t.pumpAndSettle();
      await t.ensureVisible(find.byKey(const Key('par-next')));
      await t.tap(find.byKey(const Key('par-next')));
      await t.pumpAndSettle();
      await t.tap(find.byKey(Key('par-goal-${res.next.first.id}')));
      await t.pumpAndSettle();
      expect(store.kid.parLast!.goals, [res.next.first.id]);
      await t.tap(find.byKey(const Key('back')));
      await t.pumpAndSettle();
      // 지난 기록은 ⋯ 안에
      await t.tap(find.byKey(const Key('par-menu')));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const Key('par-hist')));
      await t.pumpAndSettle();
      expect(find.textContaining('육아 스타일 검사 1번'), findsOneWidget);
    });
  }

  // 성장 발달 체크: 개월 수·성별에 맞는 24문항, 키·몸무게 성장 기준, 또래 평균, 기록
  for (final size in const [Size(360, 640), Size(390, 844)]) {
    testWidgets('발달 체크: 아이 정보 → 광고 → 키·몸무게 → 24문항 → 결과 (${size.width.round()}x${size.height.round()})', (t) async {
      await boot(t, size);
      final now = DateTime.now(), b = DateTime(now.year, now.month - 30);
      store.setInfo(name: '콩이', birth: '${b.year}-${b.month.toString().padLeft(2, '0')}');
      await t.pumpAndSettle();
      await t.tap(find.byKey(const Key('nav-1')));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const Key('seg-4')));
      expect(tab.value, 4);
      await t.pumpAndSettle();
      // 이미 넣은 아이 정보로 바로 시작한다(성별이 없어도 다시 묻지 않고 작게 안내만)
      expect(find.text('아이 정보 넣기'), findsNothing);
      expect(find.text('광고 보고 무료로 발달 체크 시작'), findsOneWidget);
      expect(find.textContaining('성별이 없으면'), findsOneWidget);
      store.setInfo(sex: 'F');
      await t.pumpAndSettle();
      expect(find.textContaining('30~32개월'), findsWidgets);
      await t.tap(find.text('광고 보고 무료로 발달 체크 시작'));
      await t.pumpAndSettle();
      await t.enterText(find.byType(TextField).at(0), '91.5');
      await t.enterText(find.byType(TextField).at(1), '13.2');
      await t.tap(find.text('다음'));
      await t.pumpAndSettle();
      final r = store.kid.devOpen!;
      expect(r.mo, 30);
      expect(r.band, 30);
      expect(r.h, 91.5);
      expect(r.items.length, 24);
      for (var k = 0; k < 24; k++) {
        await t.tap(find.byKey(Key('dev-opt-${k < 4 ? 1 : 3}')));
        await t.pump(const Duration(milliseconds: 300));
        await t.pumpAndSettle();
      }
      expect(find.text('있어요'), findsOneWidget);
      await t.tap(find.text('없어요'));
      await t.pump(const Duration(milliseconds: 300));
      await t.pumpAndSettle();
      final last = store.kid.devLast!;
      expect(last.done, true);
      final res = devScore(last);
      expect(res.ds.first.lv, 'red'); // 대근육 1점씩
      expect(res.ds[1].lv, isNot('red'));
      await t.runAsync(() => devStats.submitPending());
      expect(last.st, true);
      expect(sent.any((x) => x.contains('dstats/d30_F')), true);
      expect(find.textContaining('전문가와 함께 살펴보기'), findsOneWidget);
      // 영역 상세 → 성장 → 또래 평균 → 지난 기록
      for (final k in ['dev-d0', 'dev-d5']) {
        await t.ensureVisible(find.byKey(Key(k)));
        await t.tap(find.byKey(Key(k)));
        await t.pumpAndSettle();
        expect(find.text('이렇게 놀아 주세요'), findsOneWidget);
        await t.tap(find.byKey(const Key('back')));
        await t.pumpAndSettle();
      }
      await t.ensureVisible(find.byKey(const Key('dev-growth')));
      await t.tap(find.byKey(const Key('dev-growth')));
      await t.pumpAndSettle();
      expect(find.textContaining('백분위'), findsWidgets);
      await t.tap(find.byKey(const Key('back')));
      await t.pumpAndSettle();
      statN = 3;
      await t.tap(find.byKey(const Key('dev-menu')));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const Key('dev-peer')));
      await t.pumpAndSettle();
      expect(find.textContaining('수집 중'), findsOneWidget);
      await t.tap(find.byKey(const Key('back')));
      await t.pumpAndSettle();
      devStats.clear();
      statN = 8;
      await t.tap(find.byKey(const Key('dev-menu')));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const Key('dev-peer')));
      await t.pumpAndSettle();
      expect(find.textContaining('(8명)'), findsNothing);
      expect(find.byKey(const Key('scope-*')), findsNothing);
      expect(find.textContaining('키 또래 평균 95.0cm'), findsOneWidget);
      await t.tap(find.byKey(const Key('back')));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const Key('dev-menu')));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const Key('dev-hist')));
      await t.pumpAndSettle();
      expect(find.textContaining('발달 체크 1번'), findsOneWidget);
      await t.tap(find.byKey(const Key('back')));
      await t.pumpAndSettle();
      // 다시 체크하기는 시작 화면으로, 저장·불러오기 뒤에도 기록이 남는다
      await t.tap(find.byKey(const Key('dev-menu')));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const Key('dev-again')));
      await t.pumpAndSettle();
      expect(find.text('광고 보고 무료로 발달 체크 시작'), findsOneWidget);
      final j = store.toJson();
      store.fromJson(j);
      expect(store.kid.devs.length, 1);
      expect(store.kid.devs.first.ans.length, 24);
    });
  }

  // 홈: 아이를 고르면(첫째·둘째) 그 아이로 앱이 진행된다. 다른 탭에는 아이 고르기가 없고 이름을 누르면 홈으로
  for (final size in const [Size(360, 640), Size(390, 844)]) {
    testWidgets('홈: 아이 고르기와 바로 가기 (${size.width.round()}x${size.height.round()})', (t) async {
      await boot(t, size);
      store.setInfo(name: '콩이', birth: '2022-03', sex: 'F');
      store.addKid();
      store.setInfo(name: '보리', birth: '2024-01', sex: 'M');
      final first = store.kids.first.id, second = store.kid.id;
      store.setKid(first);
      tab.value = 0;
      await t.pumpAndSettle();
      expect(find.byKey(const Key('home-kid-0')), findsOneWidget);
      expect(find.byKey(const Key('home-kid-1')), findsOneWidget);
      expect(find.text('MBTI 검사 시작 ›'), findsOneWidget);
      // 둘째를 고르면 카드가 둘째로 바뀌고, 리포트도 둘째로 열린다
      await t.tap(find.byKey(const Key('home-kid-1')));
      await t.pumpAndSettle();
      expect(store.kid.id, second);
      await t.tap(find.byKey(const Key('nav-1')));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const Key('seg-4')));
      await t.pumpAndSettle();
      expect(tab.value, 4);
      expect(store.kid.id, second);
      expect(find.text('보리의 리포트'), findsOneWidget);
      // '아이 바꾸기'를 누르면 홈(아이 고르기)으로
      await t.tap(find.text('아이 바꾸기 ▸'));
      await t.pumpAndSettle();
      expect(tab.value, 0);
      await t.tap(find.byKey(const Key('home-kid-0')));
      await t.pumpAndSettle();
      expect(store.kid.id, first);
      await t.tap(find.byKey(const Key('home-temp-0')));
      await t.pumpAndSettle();
      // 검사 전이면 카드를 누르면 바로 검사 시작(결제 화면)
      expect(find.text('광고 보고 무료로 검사 시작'), findsWidgets);
    });
  }

  testWidgets('기기 글자 크기를 200%로 키워도 앱 글자는 그대로(배율 1.0)', (t) async {
    t.platformDispatcher.textScaleFactorTestValue = 2.0;
    t.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(boldText: true);
    addTearDown(t.platformDispatcher.clearAllTestValues);
    await boot(t, const Size(360, 640));
    await t.pumpAndSettle();
    final ctx = t.element(find.byType(Shell));
    expect(MediaQuery.textScalerOf(ctx), TextScaler.noScaling);
    expect(MediaQuery.boldTextOf(ctx), isFalse);
    expect(t.takeException(), isNull);
  });

  testWidgets('좌우로 밀면 아래 메뉴 순서(홈·리포트·더보기)대로 탭이 넘어간다', (t) async {
    await boot(t, const Size(360, 640));
    store.setInfo(name: '콩이');
    await t.pumpAndSettle();
    tab.value = 0;
    await t.pumpAndSettle();
    for (final want in [1, 2, 2]) {
      await t.flingFrom(const Offset(330, 200), const Offset(-250, 0), 1500);
      await t.pumpAndSettle();
      expect(tab.value, want);
    }
    await t.flingFrom(const Offset(30, 200), const Offset(250, 0), 1500);
    await t.pumpAndSettle();
    expect(tab.value, 1);
  });

  testWidgets('기질·성격: 위 탭 없이 줄, ⋯ 검사하기 → 양육자 고르기 → 그 사람 검사', (t) async {
    await boot(t, const Size(360, 640));
    store.setInfo(name: '콩이');
    for (final it in C.items) {
      store.answer(it, 5);
    }
    tab.value = 1;
    await t.pumpAndSettle();
    expect(find.text('+ 추가'), findsNothing);
    expect(find.byKey(const Key('rtab-grow')), findsOneWidget);
    expect(find.byKey(const Key('rep-test')), findsNothing);
    await t.tap(find.byKey(const Key('rep-menu')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('rep-test')));
    await t.pumpAndSettle();
    expect(find.text('누가 답하나요?'), findsOneWidget);
    expect(find.text('다시 검사하기'), findsOneWidget);
    await t.tap(find.text('아빠'));
    await t.pumpAndSettle();
    expect(find.text('광고 보고 무료로 검사 시작'), findsOneWidget);
    await t.tap(find.byKey(const Key('pick-go')));
    await t.pumpAndSettle();
    expect(store.kid.who, '아빠');
    expect(t.takeException(), isNull);
  });
}
