// 영어 화면 점검: 모든 탭을 돌며 넘침이 없는지, 화면에 한국어가 남지 않았는지 본다.
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:childmbti/content.dart';
import 'package:childmbti/daily.dart';
import 'package:childmbti/dev.dart';
import 'package:childmbti/par.dart';
import 'package:childmbti/i18n.dart';
import 'package:childmbti/notify.dart';
import 'package:childmbti/main.dart';
import 'package:childmbti/stats.dart';
import 'package:childmbti/store.dart';
import 'package:childmbti/ui/intro.dart';
import 'package:childmbti/ui/kit.dart';
import 'package:childmbti/ui/today.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

final _hangul = RegExp('[가-힣]');

/// 화면에 보이는 글 중 한국어가 든 것
List<String> korean(WidgetTester t) => [
      for (final e in find.byType(RichText).evaluate())
        if (_hangul.hasMatch((e.widget as RichText).text.toPlainText())) (e.widget as RichText).text.toPlainText(),
    ];

Future<void> boot(WidgetTester t, String code) async {
  SharedPreferences.setMockInitialValues({});
  await t.runAsync(() async {
    await setLang(code, () async => Future.wait([loadContent(), loadDaily(), loadDev(), loadPar()]));
    await store.load();
    await daily.load();
  });
  notify.off = true;
  daily.days.clear();
  daily.plans.clear();
  store.kids = [Kid()];
  store.kidId = store.kids.first.id;
  stats.clear();
  stats.client = MockClient((q) async => http.Response('{"fields":{"n":{"integerValue":"9"},"sA":{"integerValue":"450"}}}', 200));
  tab.value = 0;
  lastRep = 1;
  introDone.value = true;
  await t.binding.setSurfaceSize(const Size(360, 640));
}

Future<void> check(WidgetTester t, String where) async {
  await t.pumpAndSettle();
  final k = korean(t);
  expect(k, isEmpty, reason: '$where: $k');
}

void main() {
  tearDown(() async {
    await setLang('ko', () async => Future.wait([loadContent(), loadDaily(), loadDev(), loadPar()]));
  });

  for (final code in kLangs.keys.where((c) => c != 'ko' && _ready(c))) {
  testWidgets('$code: 첫 화면 · 아이 등록', (t) async {
    await boot(t, code);
    await t.pumpWidget(const App());
    await check(t, 'home first');
    await t.tap(find.text(tr('시작하기')));
    await check(t, 'setup');
  });

  testWidgets('$code: 두 아이·두 양육자 결과로 모든 탭 (360x640)', (t) async {
    await boot(t, code);
    store.setInfo(name: 'Kongi');
    for (final it in C.items) {
      store.answer(it, 5);
    }
    store.setWho('아빠');
    for (final it in C.items) {
      store.answer(it, it.id.hashCode % 5 + 1);
    }
    store.addKid();
    store.setInfo(name: 'Byeol');
    for (final it in C.items) {
      store.answer(it, 1);
    }
    store.setKid(store.kids.first.id);
    await t.pumpWidget(const App());
    await check(t, 'home');
    tab.value = 1;
    await check(t, 'report');
    // 축 상세 · 말 상자 · ⋯ 메뉴 · 아래 줄 묶음(자라는 힘·양육자 비교·형제)과 그 안의 자세히 보기
    final keys = ['ax-0', 'ax-1', 'ax-2', 'ax-3', 'rep-say-box', 'rtab-grow', 'rtab-cg', 'rtab-chg', 'rtab-sib'];
    for (final k in keys) {
      if (find.byKey(Key(k)).evaluate().isEmpty) continue;
      await t.ensureVisible(find.byKey(Key(k)));
      await t.tap(find.byKey(Key(k)));
      await check(t, 'report $k');
      final n = find.byType(MoreBtn).evaluate().length;
      for (var j = 0; j < n; j++) {
        await t.ensureVisible(find.byType(MoreBtn).at(j));
        await t.tap(find.byType(MoreBtn).at(j));
        await check(t, 'report $k more $j');
        if (find.byKey(const Key('popup-close')).evaluate().isNotEmpty) {
          await t.tap(find.byKey(const Key('popup-close')));
          await t.pumpAndSettle();
        } else if (find.byKey(const Key('back')).evaluate().isNotEmpty) {
          await t.tap(find.byKey(const Key('back')));
          await t.pumpAndSettle();
        }
      }
      while (find.byKey(const Key('back')).evaluate().isNotEmpty) {
        await t.tap(find.byKey(const Key('back')));
        await t.pumpAndSettle();
      }
    }
    await t.tap(find.byKey(const Key('rep-menu')));
    await check(t, 'report menu');
    await t.tap(find.byKey(const Key('popup-close')));
    await t.pumpAndSettle();
    tab.value = 2;
    await check(t, 'more');
    await t.tap(find.text(tr('가족')));
    await check(t, 'more family');
  });

  testWidgets('$code: 성장 발달 체크 시작 · 문항 · 결과 · 상세 (360x640)', (t) async {
    await boot(t, code);
    devStats.clear();
    devStats.client = MockClient((q) async => http.Response('{"fields":{"n":{"integerValue":"9"},"sgm":{"integerValue":"600"},"hn":{"integerValue":"9"},"hs":{"integerValue":"8400"}}}', 200));
    final now = DateTime.now(), b = DateTime(now.year, now.month - 20);
    store.setInfo(name: 'Kongi', birth: '${b.year}-${b.month.toString().padLeft(2, '0')}', sex: 'M');
    await t.pumpWidget(const App());
    await check(t, 'home');
    tab.value = 4;
    await check(t, 'dev intro');
    await t.tap(find.text(tr('광고 보고 무료로 발달 체크 시작')));
    await check(t, 'dev growth');
    await t.enterText(find.byType(TextField).at(0), '84');
    await t.tap(find.text(tr('다음')));
    await check(t, 'dev item');
    for (var k = 0; k < 24; k++) {
      await t.tap(find.byKey(Key('dev-opt-${k % 4}')));
      await t.pump(const Duration(milliseconds: 300));
      await check(t, 'dev item $k');
    }
    await t.tap(find.byKey(const Key('dev-opt-1')));
    await t.pump(const Duration(milliseconds: 300));
    await check(t, 'dev result');
    for (final k in ['dev-d0', 'dev-d3']) {
      await t.ensureVisible(find.byKey(Key(k)));
      await t.tap(find.byKey(Key(k)));
      await check(t, 'dev $k');
      await t.tap(find.byKey(const Key('back')));
      await t.pumpAndSettle();
    }
    await t.ensureVisible(find.byKey(const Key('dev-growth')));
    await t.tap(find.byKey(const Key('dev-growth')));
    await check(t, 'dev growth page');
    await t.tap(find.byKey(const Key('back')));
    await t.pumpAndSettle();
    for (final k in ['dev-peer', 'dev-hist']) {
      await t.tap(find.byKey(const Key('dev-menu')));
      await check(t, 'dev menu');
      await t.tap(find.byKey(Key(k)));
      await check(t, 'dev $k');
      await t.tap(find.byKey(const Key('back')));
      await t.pumpAndSettle();
    }
    await t.tap(find.byKey(const Key('dev-menu')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('dev-info')));
    await check(t, 'dev info');
  });

  // 육아 스타일 검사: 나이 묶음마다(만 2세 전·만 6세 이상) 문항·알아 두기·결과·상세
  for (final mo in [10, 80]) {
    testWidgets('$code: 육아 스타일 검사 $mo개월 (360x640)', (t) async {
      await boot(t, code);
      final now = DateTime.now(), b = DateTime(now.year, now.month - mo);
      store.setInfo(name: 'Kongi', birth: '${b.year}-${b.month.toString().padLeft(2, '0')}', sex: 'F');
      await t.pumpWidget(const App());
      await check(t, 'home');
      tab.value = 5;
      await check(t, 'par intro');
      await t.tap(find.text(tr('광고 보고 무료로 검사 시작')));
      await check(t, 'par item');
      for (var k = 0; k < 24; k++) {
        await t.tap(find.byKey(Key('par-opt-${k % 3 == 0 ? 2 : 0}')));
        await t.pump(const Duration(milliseconds: 800));
        await check(t, 'par item $k');
        if (k % 3 == 0) {
          await t.tap(find.text(tr(k == 23 ? '결과 보기' : '다음')));
          await t.pumpAndSettle();
        }
      }
      await check(t, 'par result');
      for (final k in ['par-type', 'par-d0', 'par-d4', 'par-next']) {
        await t.ensureVisible(find.byKey(Key(k)));
        await t.pumpAndSettle();
        await t.tap(find.byKey(Key(k)));
        await check(t, 'par $k');
        await t.tap(find.byKey(const Key('back')));
        await t.pumpAndSettle();
      }
      for (final k in ['par-peer', 'par-hist']) {
        await t.tap(find.byKey(const Key('par-menu')));
        await check(t, 'par menu');
        await t.tap(find.byKey(Key(k)));
        await check(t, 'par $k');
        await t.tap(find.byKey(const Key('back')));
        await t.pumpAndSettle();
      }
      await t.tap(find.byKey(const Key('par-menu')));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const Key('par-info')));
      await check(t, 'par info');
    });
  }
  }
}

/// 번역 파일이 있는 언어만
bool _ready(String c) => File('assets/i18n/$c.json').existsSync();
