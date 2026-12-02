// 육아 스타일 검사(2026-12-02 원더 요청): 양육자가 아이를 대하는 방식과 태도를 아이 나이에 맞춘 문항으로 본다.
// 6개 영역(애정 표현·함께하는 시간·공감과 존중·규칙과 일관성·긍정 훈육·미디어 습관) × 4문항 = 24문항.
// 답을 고를 때마다 더 나은 방법이 있으면 '알아 두기'를 보여 줘서, 답하는 동안 스스로 돌아보게 한다.
// 결과: 양육 점수, 영역별 점수, 양육 유형(Baumrind 양육 유형: 따뜻함 × 체계 + 거친 훈육), 이번 주 해 볼 것.
// 설명: docs/systems/parenting.md. 문항: assets/data/par.json(자체 문항, 전문가 감수 전 초안).
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'i18n.dart';
import 'stats.dart' show Avg, kStatMin, countryOf, countryBucket;
import 'store.dart';

/// 문항 하나. g: 나이 묶음(0 만 2세 전, 1 만 2~3세, 2 만 4~5세, 3 만 6세부터). o 보기, s 보기마다 점수(0~3).
/// ok: 잘하고 있을 때 짧은 이름, k: 알아 두기, act: 해 볼 것 한 줄
class ParItem {
  final String id, d, t, ok, k, act;
  final List<int> g, s;
  final List<String> o;
  ParItem(Map j)
      : id = j['id'], d = j['d'], t = j['t'], ok = j['ok'], k = j['k'], act = j['act'],
        g = List<int>.from(j['g']), s = List<int>.from(j['s']), o = List<String>.from(j['o']);
  int get best => s.reduce((a, b) => a > b ? a : b);
}

class ParDomain {
  final String id, n, d;
  ParDomain(Map j) : id = j['id'], n = j['n'], d = j['d'];
}

/// 양육 유형 하나. b: 이론 이름(Baumrind), good 강점, next 다음 한 걸음
class ParType {
  final String id, n, b, d, good, next;
  ParType(this.id, Map j) : n = j['n'], b = j['b'], d = j['d'], good = j['good'], next = j['next'];
}

class ParContent {
  final List<ParDomain> domains;
  final List<ParItem> items;
  final Map<String, List<String>> lv;
  final Map<String, ParType> types;
  ParContent(Map j)
      : domains = [for (final d in j['domains']) ParDomain(d)],
        items = [for (final i in j['items']) ParItem(i)],
        lv = {for (final e in (j['lv'] as Map).entries) '${e.key}': List<String>.from(e.value)},
        types = {for (final e in (j['types'] as Map).entries) '${e.key}': ParType('${e.key}', e.value)};
  late final byId = {for (final x in items) x.id: x};
  ParDomain domain(String id) => domains.firstWhere((d) => d.id == id);
}

late ParContent PV;

Future<void> loadPar() async => PV = ParContent(jsonDecode(await loadLocalized('assets/data/par.json')));

// ---------- 나이 묶음과 문항 ----------

/// 개월 수 → 나이 묶음. 0: 24개월 전, 1: 24~47, 2: 48~71, 3: 72개월부터
int parGroup(int mo) => mo < 24 ? 0 : mo < 48 ? 1 : mo < 72 ? 2 : 3;

/// '만 2~3세 문항'
String parGroupLabel(int g) => [tr('만 2세 전'), tr('만 2~3세'), tr('만 4~5세'), tr('만 6세 이상')][g.clamp(0, 3)];

/// 나이 묶음 [g]에서 묻는 문항: 영역 순서대로 영역마다 4개
List<ParItem> parItems(int g) => [
      for (final d in PV.domains) ...PV.items.where((x) => x.d == d.id && x.g.contains(g)),
    ];

// ---------- 기록 ----------

/// 검사 한 번. ans: 문항 id → 고른 보기 번호. goals: '해 볼게요'로 고른 문항 id.
class ParRec {
  String id, date, who;
  int mo, g, t;
  Map<String, int> ans;
  List<String> goals;
  /// 또래 평균(서버 pstats)에 이미 더했는지
  bool st;
  ParRec({String? id, required this.date, required this.who, required this.mo, required this.g, Map<String, int>? ans, List<String>? goals, this.t = 0, this.st = false})
      : id = id ?? 'p${rid()}', ans = ans ?? {}, goals = goals ?? [];
  List<ParItem> get items => parItems(g);
  bool get done => items.every((x) => ans[x.id] != null);
  void touch() => t = DateTime.now().millisecondsSinceEpoch;
  /// 문항 점수(0~3)
  int sc(ParItem x) {
    final a = ans[x.id];
    return a == null || a < 0 || a >= x.s.length ? 0 : x.s[a];
  }

  Map<String, dynamic> toJson() => {'id': id, 'date': date, 'who': who, 'mo': mo, 'g': g, 'ans': ans, if (goals.isNotEmpty) 'goals': goals, if (t > 0) 't': t, if (st) 'st': true};
  factory ParRec.fromJson(dynamic j) => ParRec(
        id: '${j['id']}', date: '${j['date'] ?? ''}', who: '${j['who'] ?? ''}', mo: (j['mo'] as num?)?.round() ?? 0, g: (j['g'] as num?)?.round() ?? 0,
        ans: j['ans'] is Map ? {for (final e in (j['ans'] as Map).entries) '${e.key}': (e.value as num).round()} : {},
        goals: j['goals'] is List ? [for (final x in j['goals']) '$x'] : [],
        t: (j['t'] as num?)?.round() ?? 0,
        st: j['st'] == true,
      );
}

/// 두 기록 목록 합치기(기기 사이 동기화): 같은 id 는 더 최근(t)인 쪽, 없는 것은 더한다. 시간순.
List<ParRec> mergePars(List<ParRec> mine, List<ParRec> other) {
  final m = {for (final r in mine) r.id: r};
  for (final o in other) {
    final l = m[o.id];
    if (l == null || o.t > l.t) m[o.id] = o;
  }
  return m.values.toList()..sort((a, b) => a.t.compareTo(b.t));
}

// ---------- 채점 ----------

/// 영역 판정: strong 잘하고 있어요 · ok 괜찮아요 · watch 다듬어 볼 점 · focus 먼저 바꿔 볼 영역
const kParLv = ['strong', 'ok', 'watch', 'focus'];
const kParLvColor = {'strong': 'g', 'ok': 'c4', 'watch': 'c1', 'focus': 'c3'};

String parLv(int sc) => sc >= 80 ? 'strong' : sc >= 60 ? 'ok' : sc >= 40 ? 'watch' : 'focus';

class ParDomainResult {
  final ParDomain d;
  final int sc; // 0~100
  final List<ParItem> good, grow; // 가장 좋은 답 / 바꿔 볼 점(가장 좋은 답이 아님, 점수 낮은 순)
  ParDomainResult(this.d, this.sc, this.good, this.grow);
  String get lv => parLv(sc);
}

class ParResult {
  final List<ParDomainResult> ds;
  /// 따뜻함(애정·함께·공감 평균), 체계(규칙·미디어 평균), 긍정 훈육 점수, 전체 점수
  final int warm, struct, calm, total;
  /// 양육 유형 A·P·M·R·N
  final String type;
  /// 때리거나 거칠게 다룬 적이 있다고 답함(안내를 띄운다)
  final bool harsh;
  /// 해 볼 것: 점수가 가장 낮은 문항부터(0점 → 1점 → 2점), 영역이 겹치지 않게 먼저 고른다
  final List<ParItem> next;
  ParResult(this.ds, this.warm, this.struct, this.calm, this.total, this.type, this.harsh, this.next);
  ParDomainResult of(String id) => ds.firstWhere((x) => x.d.id == id);
}

/// 유형 정하기(자체 기준, 감수 전). 긍정 훈육이 60 미만이면 거친 훈육이 섞인 것으로 본다.
///   거친 훈육: 따뜻함 65 이상 M(오가는 형), 아니면 R(권위주의)
///   아니면: 따뜻함 65 이상 → 체계 60 이상 A(민주적), 아니면 P(허용적) / 따뜻함 65 미만 → 체계 60 이상 R, 아니면 N(관여 적음)
String parType(int warm, int struct, int calm) {
  if (calm < 60) return warm >= 65 ? 'M' : 'R';
  if (warm >= 65) return struct >= 60 ? 'A' : 'P';
  return struct >= 60 ? 'R' : 'N';
}

ParResult parScore(ParRec r) {
  final its = r.items, ds = <ParDomainResult>[];
  for (final d in PV.domains) {
    final xs = its.where((x) => x.d == d.id).toList();
    final sum = xs.fold<int>(0, (s, x) => s + r.sc(x)), max = xs.fold<int>(0, (s, x) => s + x.best);
    final grow = xs.where((x) => r.sc(x) < x.best).toList()..sort((a, b) => r.sc(a).compareTo(r.sc(b)));
    ds.add(ParDomainResult(d, max == 0 ? 0 : (sum * 100 / max).round(), [for (final x in xs) if (r.sc(x) == x.best) x], grow));
  }
  int avg(List<String> ids) => (ids.fold<int>(0, (s, id) => s + ds.firstWhere((x) => x.d.id == id).sc) / ids.length).round();
  final warm = avg(['wm', 'tm', 'em']), struct = avg(['st', 'md']), calm = avg(['ds']);
  final total = (ds.fold<int>(0, (s, x) => s + x.sc) / ds.length).round();
  final harsh = ['ds1', 'ds1b'].any((id) => r.ans[id] != null && r.sc(PV.byId[id]!) < 3) || (r.ans['ds4'] != null && r.sc(PV.byId['ds4']!) == 0);
  // 해 볼 것: 낮은 점수 문항부터, 처음엔 영역마다 하나씩
  final low = its.where((x) => r.sc(x) < x.best).toList()..sort((a, b) => r.sc(a) != r.sc(b) ? r.sc(a).compareTo(r.sc(b)) : its.indexOf(a).compareTo(its.indexOf(b)));
  final next = <ParItem>[], seen = <String>{};
  for (final x in low) {
    if (next.length < 3 && seen.add(x.d)) next.add(x);
  }
  for (final x in low) {
    if (next.length < 3 && !next.contains(x)) next.add(x);
  }
  return ParResult(ds, warm, struct, calm, total, parType(warm, struct, calm), harsh, next);
}

// ---------- 또래 평균(서버) ----------
// 2026-12-02 원더: "성장발달, 육아스타일도 평균을 볼수있게". 같은 나이 묶음 양육자들의 영역 점수 평균과 양육 유형 비율.
// 서버: pstats/p<나이 묶음> 에 검사 건수 n, 영역마다 점수 합 s<영역>, 유형마다 건수 t<유형>. 쓰기는 '한 건 더하기'만 된다.
//       presults/{id} 에 한 건(이름·계정 없이 나이 묶음·개월 수·답한 사람·영역 점수·문항 답·유형). 규칙은 저장소 firestore.rules.

const _docs = 'projects/childmbti-wonderwheel/databases/(default)/documents';
const _base = 'https://firestore.googleapis.com/v1/$_docs';
const kParTypes = ['A', 'P', 'M', 'R', 'N'];

/// 평균 묶음: 'p<나이 묶음>' (예: p2)
String parBucket(ParRec r) => 'p${r.g}';

class ParStats {
  http.Client client = http.Client();
  final _cache = <String, Map<String, Avg>>{};
  final _at = <String, DateTime>{};

  /// 영역별 평균(wm~md), 양육 점수 평균(total), 유형 비율(tA~tN, 0~100). 10분 동안은 받은 값을 다시 쓴다. 못 받으면 null.
  Future<Map<String, Avg>?> load(int g) async {
    final b = 'p$g', at = _at[b];
    if (at != null && DateTime.now().difference(at).inMinutes < 10) return _cache[b];
    try {
      final r = await client.get(Uri.parse('$_base/pstats/$b')).timeout(const Duration(seconds: 8));
      // 404: 아직 한 건도 없음. 403: 서버 규칙이 아직 배포 전 → 둘 다 '수집 중'으로
      if (r.statusCode == 404 || r.statusCode == 403) {
        _cache[b] = {};
      } else if (r.statusCode == 200) {
        _cache[b] = parse(jsonDecode(utf8.decode(r.bodyBytes)));
      } else {
        return _cache[b];
      }
      _at[b] = DateTime.now();
      return _cache[b];
    } catch (_) {
      return _cache[b];
    }
  }

  static Map<String, Avg> parse(Map doc) {
    final f = (doc['fields'] ?? {}) as Map;
    num v(String k) => num.tryParse('${(f[k] as Map?)?['integerValue'] ?? (f[k] as Map?)?['doubleValue'] ?? ''}') ?? 0;
    final n = v('n').round();
    if (n <= 0) return {};
    final ds = {for (final d in PV.domains) d.id: v('s${d.id}') / n};
    return {
      for (final e in ds.entries) e.key: (avg: e.value, n: n),
      'total': (avg: ds.values.fold<double>(0, (a, b) => a + b) / (ds.isEmpty ? 1 : ds.length), n: n),
      for (final t in kParTypes) 't$t': (avg: v('t$t') * 100 / n, n: n),
    };
  }

  /// 검사 한 건을 통계에 더하는 요청 본문: pstats 에 더하기(전체 국가 + [cc] 나라) + presults 에 한 건
  static Map<String, dynamic> commitBody(ParRec r, String who, String id, {String? cc}) {
    final res = parScore(r), b = parBucket(r);
    return {
      'writes': [
        for (final sb in [b, if (cc != null) countryBucket(cc, b)])
          {
            'update': {'name': '$_docs/pstats/$sb', 'fields': {}},
            'updateMask': {'fieldPaths': []},
            'updateTransforms': [
              {'fieldPath': 'n', 'increment': {'integerValue': '1'}},
              for (final x in res.ds) {'fieldPath': 's${x.d.id}', 'increment': {'integerValue': '${x.sc}'}},
              {'fieldPath': 't${res.type}', 'increment': {'integerValue': '1'}},
            ],
          },
        {
          'update': {
            'name': '$_docs/presults/$id',
            'fields': {
              'g': {'integerValue': '${r.g}'},
              'mo': {'integerValue': '${r.mo}'},
              'who': {'stringValue': who},
              if (cc != null) 'cc': {'stringValue': cc},
              'sc': {'mapValue': {'fields': {for (final x in res.ds) x.d.id: {'integerValue': '${x.sc}'}}}},
              'a': {'mapValue': {'fields': {for (final e in r.ans.entries) e.key: {'integerValue': '${e.value}'}}}},
              'ty': {'stringValue': res.type},
            },
          },
          'currentDocument': {'exists': false},
          'updateTransforms': [
            {'fieldPath': 'at', 'setToServerValue': 'REQUEST_TIME'},
          ],
        },
      ],
    };
  }

  void clear() {
    _cache.clear();
    _at.clear();
  }

  bool _busy = false;

  /// 아직 보내지 않은 끝난 검사를 보낸다. 인터넷이 없으면 다음에.
  Future<void> submitPending() async {
    if (_busy) return;
    _busy = true;
    try {
      for (final k in List.of(store.kids)) {
        for (final r in List.of(k.pars)) {
          if (r.st || !r.done) continue;
          final who = kCgl.contains(r.who) ? r.who : '기타 양육자';
          final res = await client
              .post(Uri.parse('$_base:commit'), headers: {'content-type': 'application/json'}, body: jsonEncode(commitBody(r, who, rid(), cc: countryOf())))
              .timeout(const Duration(seconds: 10));
          if (res.statusCode != 200) return;
          r.st = true;
          _at.remove(parBucket(r));
          store.save();
        }
      }
    } catch (_) {
    } finally {
      _busy = false;
    }
  }
}

final parStats = ParStats();

/// 평균을 보여 주는 최소 건수(기질 통계와 같게)
const kParStatMin = kStatMin;
