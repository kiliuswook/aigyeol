// 육아 스타일 검사 채점·문항 구성
import 'package:flutter_test/flutter_test.dart';
import 'package:childmbti/i18n.dart';
import 'package:childmbti/par.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    await setLang('ko', () async => loadPar());
    await loadPar();
  });

  test('나이 묶음마다 6개 영역 × 4문항, 보기 4개와 점수 4개', () {
    for (var g = 0; g < 4; g++) {
      final its = parItems(g);
      expect(its.length, 24, reason: 'g$g');
      for (final d in PV.domains) {
        expect(its.where((x) => x.d == d.id).length, 4, reason: 'g$g ${d.id}');
      }
      for (final x in its) {
        expect(x.o.length, 4, reason: x.id);
        expect(x.s.length, 4, reason: x.id);
        expect(x.best, 3, reason: x.id);
      }
    }
    expect(parGroup(10), 0);
    expect(parGroup(24), 1);
    expect(parGroup(60), 2);
    expect(parGroup(90), 3);
  });

  ParRec rec(int g, int Function(ParItem) pick) {
    final r = ParRec(date: '2026.12.02', who: '엄마', mo: 40, g: g);
    for (final x in r.items) {
      r.ans[x.id] = pick(x);
    }
    return r;
  }

  test('모두 가장 좋은 답이면 100점, 민주적 유형, 해 볼 것 없음', () {
    final res = parScore(rec(1, (x) => x.s.indexOf(3)));
    expect(res.total, 100);
    expect(res.type, 'A');
    expect(res.next, isEmpty);
    expect(res.harsh, isFalse);
  });

  test('따뜻하지만 체벌이 있으면 오가는 형, 해 볼 것은 영역이 겹치지 않게 3개', () {
    final res = parScore(rec(1, (x) => x.d == 'ds' ? 3 : x.d == 'st' ? 2 : 1));
    expect(res.harsh, isTrue);
    expect(res.type, 'M');
    expect(res.next.length, 3);
    expect(res.next.map((x) => x.d).toSet().length, 3);
  });

  test('유형 경계', () {
    expect(parType(80, 40, 90), 'P');
    expect(parType(40, 80, 90), 'R');
    expect(parType(40, 40, 90), 'N');
    expect(parType(40, 80, 30), 'R');
  });

  test('기록 저장·읽기·합치기', () {
    final r = rec(2, (x) => 1)..goals.add('wm1')..t = 5;
    final back = ParRec.fromJson(r.toJson());
    expect(back.ans, r.ans);
    expect(back.goals, ['wm1']);
    final newer = ParRec.fromJson(r.toJson())..t = 9..goals.clear();
    final m = mergePars([r], [newer, ParRec(date: '', who: '아빠', mo: 50, g: 2, t: 7)]);
    expect(m.length, 2);
    expect(m.firstWhere((x) => x.id == r.id).goals, isEmpty);
  });

  test('또래 평균: 보내는 본문과 읽기', () {
    final r = rec(2, (x) => 3);
    final body = ParStats.commitBody(r, '엄마', 'x1', cc: 'KR');
    final w = body['writes'] as List;
    expect(w.length, 3); // 전체·나라 묶음 + 한 건
    expect((w[0]['update'] as Map)['name'], endsWith('/pstats/p2'));
    expect((w[1]['update'] as Map)['name'], endsWith('/pstats/cKR_p2'));
    final tr = (w[0]['updateTransforms'] as List).map((x) => x['fieldPath']).toList();
    expect(tr, containsAll(['n', 'swm', 'sds', 't${parScore(r).type}']));
    expect(tr.where((x) => '$x'.startsWith('t')).length, 1);
    final m = ParStats.parse({
      'fields': {'n': {'integerValue': '4'}, 'swm': {'integerValue': '320'}, 'tA': {'integerValue': '3'}, 'tP': {'integerValue': '1'}},
    });
    expect(m['wm']!.avg, 80);
    expect(m['tA']!.avg, 75);
    expect(m['total']!.n, 4);
  });
}
