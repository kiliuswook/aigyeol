// 육아 스타일 검사 화면: 시작(나이 묶음·답하는 사람, 보상형 광고) → 문항 한 개씩(더 나은 방법이 있는 답이면 '알아 두기') → 결과
// 결과: 양육 유형 · 양육 점수 · 6개 영역 막대(누르면 영역 상세) · 양육 유형 지도 · 이번 주 해 볼 것 · 지난 기록.
// 화면 틀은 발달 체크와 같다: 한 화면(Frame) + 요약에서 한 단계 들어가기(Drill) + 설명은 가운데 팝업.
import '../i18n.dart';
import 'package:flutter/material.dart';
import '../ads.dart';
import '../dev.dart' show devMonths;
import '../main.dart' show tab;
import '../par.dart';
import '../store.dart';
import 'kit.dart';
import 'peer.dart';
import 'report.dart' show Drill;
import 'setup.dart' show editKid;

String parLvName(String lv) => PV.lv[lv]![0];

/// 육아 스타일 검사 열기: 아래 메뉴 '육아 스타일' 탭으로
void openPar(BuildContext ctx) {
  Navigator.of(ctx).popUntil((r) => r.isFirst);
  tab.value = 5;
}

/// 홈 줄에 쓰는 지금 상태 한 줄(지금 양육자 기준)
String parStatus(Kid k) {
  final open = k.parOpen, last = k.parLast;
  if (open != null && open.ans.isNotEmpty) return tr('검사 중 · {0}/{1}', [open.ans.length, open.items.length]);
  if (last != null) {
    final r = parScore(last);
    return tr('{0} · {1}점', [PV.types[r.type]!.n, r.total]);
  }
  return tr('검사 전 · 나이 맞춤 24문항');
}

class ParScreen extends StatefulWidget {
  /// 아래 메뉴 '육아 스타일' 탭 안에 놓일 때(닫기 대신 탭 제목과 아이 이름)
  final bool inTab;
  const ParScreen({super.key, this.inTab = false});
  @override
  State<ParScreen> createState() => _ParScreenState();
}

class _ParScreenState extends State<ParScreen> {
  /// 결과가 있어도 시작 화면을 볼 때(다시 검사하기)
  bool fresh = false;
  bool busy = false;

  Future<void> start() async {
    if (busy) return;
    setState(() => busy = true);
    final r = await ads.showRewarded();
    if (!mounted) return;
    setState(() => busy = false);
    if (r == RewardResult.skipped) {
      toast(context, tr('광고를 끝까지 보면 검사가 열려요.'));
      return;
    }
    final rec = store.startPar();
    if (rec == null) return;
    await run(rec);
  }

  Future<void> run(ParRec r) async {
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => ParTestScreen(r)));
    if (mounted) setState(() => fresh = false);
  }

  /// 답하는 사람 바꾸기(엄마·아빠·할머니 …)
  void pickWho() => popup(context, title: tr('누가 답하나요?'), (c, set) => [
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final n in store.kid.names)
            ChipBtn(cg(n), on: store.kid.who == n, onTap: () {
              store.setWho(n);
              Navigator.of(c).pop();
              setState(() => fresh = false);
            }),
        ]),
      ]);

  @override
  Widget build(BuildContext context) => widget.inTab ? body() : Scaffold(
      body: SafeArea(child: body()));

  String kidId = '';

  Widget body() => ListenableBuilder(
      listenable: store,
      builder: (c, _) {
        // 아이를 바꾸면 그 아이의 결과부터
        if (store.kid.id != kidId) {
          kidId = store.kid.id;
          fresh = false;
        }
        final last = store.kid.parLast;
        return last != null && !fresh ? result(last) : intro();
      });

  /// 위 줄: 탭이면 제목 + 지금 아이 이름(누르면 홈), 따로 연 화면이면 닫기 줄
  /// 리포트 탭 안이면 위 줄 없음(제목·아이 이름은 리포트 위 줄, 2026-12-03)
  Widget? bar() => widget.inTab ? null : TopBar(tr('육아 스타일 검사'), close: true);

  /// 답하는 사람(누르면 바꾸기)
  Widget whoChip() => GestureDetector(
      key: const Key('par-who'),
      onTap: pickWho,
      child: NineBox(nChip, padding: const EdgeInsets.fromLTRB(12, 4, 12, 4), child: Text(tr('{0} 답함 ▾', [cg(store.kid.who)]), style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: kFg))));

  // ---------- 시작 ----------
  Widget intro() {
    final kid = store.kid, nm = store.nm;
    final (mo, _) = devMonths(kid.birth, kid.age);
    final g = mo == null ? null : parGroup(mo);
    final open = kid.parOpen, canResume = open != null && open.ans.isNotEmpty && open.g == g;
    Widget line(String t, String d) => Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Padding(padding: const EdgeInsets.only(top: 2), child: Image.asset('assets/ui/i_check.webp', width: 18, height: 18)),
          const SizedBox(width: 8),
          Expanded(child: rich('**$t** $d', style: small)),
        ]);
    return Frame(
      top: bar(),
      body: Fit(
          align: Alignment.center,
          col([
            Center(child: Image.asset('assets/img/mascot_parent.webp', width: 130, height: 130)),
            col([
              Row(children: [Expanded(child: eyebrow([nm, if (g != null) parGroupLabel(g)].join(' · '))), whoChip()]),
              h1(tr('나는 {0}에게 어떤 양육자일까요?', [nm])),
            ], gap: 4),
            if (g == null)
              Note(Text(tr('아이 나이에 맞춰 문항을 고릅니다. {0}의 태어난 해와 달을 넣어 주세요.', [nm])))
            else
              PaperCard([
                line(tr('무료'), tr('광고 1번을 끝까지 보면 검사가 열려요 · 결제 없음')),
                line(tr('나이 맞춤 24문항'), tr('{0} 아이를 키우는 양육자에게 맞춘 문항', [parGroupLabel(g)])),
                line(tr('6개 영역'), PV.domains.map((d) => d.n).join(' · ')),
                line(tr('양육 유형'), tr('따뜻함과 체계, 두 축으로 보는 양육 유형(Baumrind 이론)')),
                line(tr('답하며 배우기'), tr('답마다 연구로 확인된 더 좋은 방법을 알려 드려요')),
              ], gap: 9),
            muted(tr('최근 한 달의 모습을 그대로 골라 주세요. 정답을 맞히는 시험이 아니라, 나를 돌아보는 시간입니다.')),
          ], gap: 12)),
      foot: [
        if (g == null)
          Btn(tr('아이 정보 넣기'), () => editKid(context), kind: BtnKind.dark)
        else if (canResume)
          Btn(tr('이어서 하기 ({0}/{1})', [open.ans.length, open.items.length]), () => run(open), kind: BtnKind.dark)
        else
          Btn(busy ? tr('광고를 불러오는 중…') : tr('광고 보고 무료로 검사 시작'), start, kind: BtnKind.dark),
        if (kid.parLast != null) Center(child: linkBtn(tr('지난 결과 보기'), () => setState(() => fresh = false))),
      ],
    );
  }

  // ---------- 결과 ----------
  Widget result(ParRec r) {
    final res = parScore(r), ty = PV.types[res.type]!;
    final prev = store.kid.pars.where((x) => x.done && x.who == r.who && x.id != r.id && x.t < r.t).lastOrNull;
    final pres = prev == null ? null : parScore(prev);
    return Frame(
      top: bar(),
      body: Drill(
          key: ValueKey('par-${r.id}'),
          tabIndex: widget.inTab ? 5 : -1,
          (open) => {
                'root': col([
                  Row(children: [
                    Expanded(child: eyebrow(tr('{0} · {1} · {2} 답함', [r.date, parGroupLabel(r.g), cg(r.who)]))),
                    menuBtn(context, key: const Key('par-menu'), [
                      ('par-hist', tr('지난 기록'), () => open('hist')),
                      ('par-peer', tr('또래 평균'), () => open('peer')),
                      ('par-who', tr('답하는 사람 바꾸기'), pickWho),
                      ('par-info', tr('읽는 법'), info),
                      ('par-again', tr('다시 검사하기'), () => setState(() => fresh = true)),
                    ]),
                  ]),
                  GestureDetector(
                    key: const Key('par-type'),
                    behavior: HitTestBehavior.opaque,
                    onTap: () => open('type'),
                    child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                      Expanded(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(ty.n, style: disp(24)),
                        Text(ty.b, style: smallMuted),
                      ])),
                      Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                        Text('${res.total}', style: disp(34, color: kAccentInk)),
                        Text(tr('양육 점수'), style: smallMuted),
                      ]),
                      const SizedBox(width: 6),
                      Padding(padding: const EdgeInsets.only(bottom: 8), child: Image.asset('assets/ui/i_tri.webp', width: 12, height: 12)),
                    ]),
                  ),
                  for (var i = 0; i < res.ds.length; i++)
                    GestureDetector(
                      key: Key('par-d$i'),
                      behavior: HitTestBehavior.opaque,
                      onTap: () => open('d$i'),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 3),
                        child: Row(children: [
                          SizedBox(width: isKo ? 104 : 124, child: FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: Text(res.ds[i].d.n, maxLines: 1, style: disp(isKo ? 17 : 15)))),
                          const SizedBox(width: 6),
                          Expanded(child: Track(res.ds[i].sc, 'g', thin: true, fill: true, was: pres?.ds[i].sc)),
                          const SizedBox(width: 8),
                          SizedBox(width: 30, child: Text('${res.ds[i].sc}', textAlign: TextAlign.right, style: disp(16))),
                          const SizedBox(width: 6),
                          Image.asset('assets/ui/i_tri.webp', width: 12, height: 12),
                        ]),
                      ),
                    ),
                  // 이번 주 해 볼 것 한 가지(누르면 해 볼 것 전체). 거친 훈육 안내는 긍정 훈육 상세와 해 볼 것 쪽에서(2026-12-03)
                  if (res.next.isNotEmpty)
                    GestureDetector(
                      key: const Key('par-next'),
                      behavior: HitTestBehavior.opaque,
                      onTap: () => open('next'),
                      child: NineBox(nPink,
                          padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
                          child: col([
                            Row(children: [
                              Image.asset('assets/ui/i_bulb.webp', width: 22, height: 22),
                              const SizedBox(width: 6),
                              Expanded(child: Text(tr('이번 주 해 볼 것'), style: disp(18))),
                              Text(tr('{0}가지 ›', [res.next.length]), style: smallMuted),
                            ]),
                            Text(res.next.first.act, maxLines: 2, overflow: TextOverflow.ellipsis, style: small),
                          ], gap: 4)),
                    ),
                ], gap: 8),
                for (var i = 0; i < res.ds.length; i++) 'd$i': domainPage(r, res.ds[i], pres?.ds[i].sc),
                'type': typePage(res, ty),
                'next': nextPage(r, res),
                'hist': histPage(r.who),
                'peer': peerPage(r, res),
              }),
    );
  }

  void info() => popup(context, title: tr('육아 스타일 검사 읽는 법'), (c, set) => [
        Text(tr('아이 나이에 맞춘 24문항으로 6개 영역을 봅니다. 영역 점수는 네 문항에서 가장 바람직한 답을 100점으로 놓고 계산합니다.'), style: small),
        for (final lv in kParLv)
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [SizedBox(width: 118, child: Pill(parLvName(lv), kParLvColor[lv]!)), const SizedBox(width: 6), Expanded(child: Text(PV.lv[lv]![1], style: smallMuted))]),
        Text(tr('양육 유형은 발달심리학자 바움린드(Baumrind)의 양육 유형 이론을 바탕으로, 따뜻함(애정·함께하기·공감)과 체계(규칙·미디어)의 두 축, 그리고 거친 훈육이 있는지로 나눕니다.'), style: small),
        muted(tr('문항과 판정 기준은 공개된 양육 연구와 소아과 권고(WHO·미국소아과학회 등)를 참고해 만든 자체 문항이며, 진단 도구가 아닙니다. 한두 달 뒤 다시 검사해 달라진 점을 확인해 보세요.')),
      ]);

  Widget domainPage(ParRec r, ParDomainResult x, int? was) => col([
        eyebrow(tr('양육 영역')),
        Row(children: [Expanded(child: h2(x.d.n)), Flexible(child: Pill(parLvName(x.lv), kParLvColor[x.lv]!))]),
        muted(x.d.d),
        Row(children: [Expanded(child: Track(x.sc, 'g', fill: true, was: was)), SizedBox(width: 44, child: Text('${x.sc}', textAlign: TextAlign.right, style: disp(20)))]),
        if (was != null) Text(tr('지난 검사 {0}점 → 이번 {1}점', [was, x.sc]), style: smallMuted),
        Text(PV.lv[x.lv]![1], style: small),
        if (x.good.isNotEmpty)
          col([
            Text(tr('잘하고 있어요'), style: disp(19)),
            for (final it in x.good) Row(crossAxisAlignment: CrossAxisAlignment.start, children: [const Text('·  ', style: small), Expanded(child: Text(it.ok, style: small))]),
          ], gap: 2),
        for (final it in x.grow)
          NineBox(nPink,
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
              child: col([
                Text(it.t, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: kFg)),
                Text(tr('내 답: {0}', [it.o[r.ans[it.id] ?? 0]]), style: smallMuted),
                Text(it.k, style: small),
                rich(tr('**해 볼 것** {0}', [it.act]), style: small),
              ], gap: 4)),
      ], gap: 10);

  /// 양육 유형 지도: 가로 체계, 세로 따뜻함. 거친 훈육이 있으면 점이 빨간색.
  Widget typeMap(ParResult res) {
    Widget q(String t, Alignment a, bool on) => Align(
        alignment: a,
        child: Padding(
            padding: const EdgeInsets.all(8),
            child: Text(t, style: TextStyle(fontSize: 12.5, fontWeight: on ? FontWeight.w700 : FontWeight.w500, color: on ? kAccentInk : kMuted))));
    final hi = res.warm >= 65, st = res.struct >= 60;
    return AspectRatio(
      aspectRatio: 1.6,
      child: NineBox(nSoft,
          padding: EdgeInsets.zero,
          child: LayoutBuilder(builder: (c, bc) {
            final w = bc.maxWidth, h = bc.maxHeight;
            return Stack(children: [
              Positioned(left: w * .6, top: 6, bottom: 6, child: Container(width: 1.2, color: const Color(0x55656C80))),
              Positioned(top: h * .35, left: 6, right: 6, child: Container(height: 1.2, color: const Color(0x55656C80))),
              q(tr('허용적'), Alignment.topLeft, hi && !st),
              q(tr('민주적'), Alignment.topRight, hi && st),
              q(tr('관여 적음'), Alignment.bottomLeft, !hi && !st),
              q(tr('권위주의적'), Alignment.bottomRight, !hi && st),
              Positioned(
                  left: (w * res.struct / 100).clamp(10, w - 30).toDouble() - 1,
                  top: (h * (1 - res.warm / 100)).clamp(10, h - 30).toDouble() - 1,
                  child: Image.asset('assets/ui/dot_${res.harsh || res.calm < 60 ? 'c3' : 'g'}.webp', width: 22, height: 22)),
            ]);
          })),
    );
  }

  Widget typePage(ParResult res, ParType ty) => col([
        eyebrow(tr('양육 유형')),
        h2(ty.n),
        Text(ty.b, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: kAccentInk)),
        Text(ty.d, style: small),
        typeMap(res),
        Wrap(spacing: 12, runSpacing: 4, children: [
          Text(tr('따뜻함 {0}', [res.warm]), style: smallMuted),
          Text(tr('체계 {0}', [res.struct]), style: smallMuted),
          Text(tr('긍정 훈육 {0}', [res.calm]), style: smallMuted),
        ]),
        rich(tr('**강점** {0}', [ty.good]), style: small),
        rich(tr('**다음 한 걸음** {0}', [ty.next]), style: small),
      ], gap: 10);

  Widget nextPage(ParRec r, ParResult res) => col([
        eyebrow(tr('이번 주 해 볼 것')),
        h2(tr('작은 것 하나부터 바꿔 봐요')),
        if (res.harsh) Note(Text(tr('때리거나 거칠게 대한 적이 있다고 솔직하게 답해 주셨어요. 그 순간을 돌아본 것만으로도 변화는 시작돼요. 긍정 훈육에서 바꿀 방법을 확인해 보세요.'))),
        for (final it in res.next)
          GestureDetector(
            key: Key('par-goal-${it.id}'),
            behavior: HitTestBehavior.opaque,
            onTap: () => store.parGoal(r, it.id),
            child: NineBox(r.goals.contains(it.id) ? nOptSel : nOpt,
                padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
                child: Row(children: [
                  Expanded(
                      child: col([
                    Text(it.act, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: kFg)),
                    Text(PV.domain(it.d).n, style: smallMuted),
                  ], gap: 2)),
                  const SizedBox(width: 8),
                  Image.asset(r.goals.contains(it.id) ? 'assets/ui/i_check.webp' : 'assets/ui/i_check_off.webp', width: 24, height: 24),
                ])),
          ),
        muted(tr('해 볼 것을 누르면 다짐으로 남아요. 한두 달 뒤 다시 검사해 점수가 어떻게 달라졌는지 확인해 보세요.')),
      ], gap: 10);

  /// 또래 평균: 같은 나이 묶음 양육자들의 영역 점수 평균(빈 동그라미)과 양육 유형 비율
  Widget peerPage(ParRec r, ParResult res) => FutureBuilder(
      future: parStats.load(r.g),
      builder: (_, snap) {
        if (snap.connectionState != ConnectionState.done) return const Padding(padding: EdgeInsets.all(20), child: Center(child: CircularProgressIndicator()));
        final all = snap.data, label = tr('{0} 아이 양육자', [parGroupLabel(r.g)]), n = all?['total']?.n ?? 0;
        Widget legend(String dot, String t) => Row(mainAxisSize: MainAxisSize.min, children: [
              Image.asset('assets/ui/$dot.webp', width: 12, height: 12),
              const SizedBox(width: 4),
              Flexible(child: Text(t, maxLines: 1, overflow: TextOverflow.ellipsis, style: smallMuted)),
            ]);
        String diff(double d) => d.abs() < 3 ? tr('비슷') : d > 0 ? '+${d.round()}' : '${d.round()}';
        return col([
          eyebrow(tr('또래 평균')),
          h2(tr('{0} 평균과 비교', [label])),
          if (all == null)
            Text(tr('평균을 불러오지 못했습니다. 인터넷 연결을 확인해 주세요.'), style: small)
          else if (n < kParStatMin)
            peerCollecting(label)
          else ...[
            Wrap(spacing: 12, runSpacing: 4, children: [legend('dot_g', tr('나')), legend('dot_ring', tr('또래 평균'))]),
            Row(children: [
              Expanded(child: Text(tr('양육 점수'), style: disp(isKo ? 18 : 15))),
              Text(tr('나 {0} · 평균 {1}', [res.total, all['total']!.avg.round()]), style: disp(18, color: kAccentInk)),
            ]),
            for (final x in res.ds)
              Row(children: [
                SizedBox(width: isKo ? 104 : 124, child: FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: Text(x.d.n, maxLines: 1, style: disp(isKo ? 17 : 15)))),
                const SizedBox(width: 6),
                Expanded(child: Track(x.sc, 'g', thin: true, was: all[x.d.id]!.avg.round())),
                SizedBox(width: 52, child: Text(diff(x.sc - all[x.d.id]!.avg), textAlign: TextAlign.right, style: smallMuted)),
              ]),
            Text(tr('양육 유형 비율'), style: disp(19)),
            for (final t in kParTypes)
              Row(children: [
                Expanded(child: Text(PV.types[t]!.n, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 13.5, fontWeight: t == res.type ? FontWeight.w700 : FontWeight.w500, color: t == res.type ? kAccentInk : kFg))),
                SizedBox(width: 44, child: Text('${all['t$t']!.avg.round()}%', textAlign: TextAlign.right, style: disp(17))),
              ]),
            muted(tr('이 앱으로 같은 나이 묶음 아이의 양육자들이 검사한 결과 {0}건의 평균입니다.', [n])),
          ],
        ], gap: 10);
      });

  Widget histPage(String who) {
    final all = store.kid.pars.where((r) => r.done && r.who == who).toList().reversed.toList();
    return col([
      eyebrow(tr('지난 기록')),
      h2(tr('{0}의 육아 스타일 검사 {1}번', [cg(who), all.length])),
      for (final r in all)
        PaperCard([
          Row(children: [
            Expanded(child: Text(tr('{0} · {1}', [r.date, parGroupLabel(r.g)]), style: const TextStyle(fontWeight: FontWeight.w700, color: kFg))),
            Text(tr('{0}점', [parScore(r).total]), style: disp(18, color: kAccentInk)),
          ]),
          Text(PV.types[parScore(r).type]!.n, style: small),
          Wrap(spacing: 6, runSpacing: 6, children: [for (final x in parScore(r).ds) Pill('${x.d.n} ${x.sc}', kParLvColor[x.lv]!)]),
        ], gap: 6),
    ], gap: 10);
  }
}

/// 검사하기: 문항 한 개씩. 가장 바람직한 답이면 짧게 칭찬하고 넘어가고, 아니면 '알아 두기'를 보여 준 뒤 다음으로.
class ParTestScreen extends StatefulWidget {
  final ParRec rec;
  const ParTestScreen(this.rec, {super.key});
  @override
  State<ParTestScreen> createState() => _ParTestScreenState();
}

class _ParTestScreenState extends State<ParTestScreen> {
  late final List<ParItem> items = widget.rec.items;
  late int i;
  /// 지금 문항에서 '알아 두기'를 보여 주는 중
  bool tip = false;
  /// 가장 바람직한 답을 골라 칭찬을 잠깐 보여 주는 중
  bool praise = false;

  @override
  void initState() {
    super.initState();
    final k = items.indexWhere((x) => widget.rec.ans[x.id] == null);
    i = k < 0 ? items.length - 1 : k;
  }

  Future<void> pick(int a) async {
    if (praise) return;
    final r = widget.rec, it = items[i];
    store.parAnswer(r, it.id, a);
    if (it.s[a] >= it.best) {
      setState(() {
        tip = false;
        praise = true;
      });
      await Future.delayed(const Duration(milliseconds: 700));
      if (!mounted) return;
      setState(() => praise = false);
      next();
    } else {
      setState(() => tip = true);
    }
  }

  void next() {
    if (i < items.length - 1) {
      setState(() {
        i++;
        tip = false;
      });
    } else {
      Navigator.of(context).pop();
      parStats.submitPending();
    }
  }

  Widget opt(int k, String label, bool sel) => GestureDetector(
        key: Key('par-opt-$k'),
        onTap: () => pick(k),
        child: NineBox(sel ? nOptSel : nOpt,
            padding: const EdgeInsets.fromLTRB(14, 11, 12, 11),
            child: Row(children: [
              Expanded(child: Text(label, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 15, fontWeight: sel ? FontWeight.w700 : FontWeight.w500, color: kFg))),
              if (sel) Image.asset('assets/ui/i_check.webp', width: 22, height: 22),
            ])),
      );

  @override
  Widget build(BuildContext context) {
    final r = widget.rec, n = items.length, it = items[i], cur = r.ans[it.id];
    final top = Row(children: [
      InkWell(
        borderRadius: BorderRadius.circular(22),
        onTap: () => Navigator.of(context).pop(),
        child: SizedBox(width: 40, height: 44, child: Center(child: Image.asset('assets/ui/i_close.webp', width: 22, height: 22))),
      ),
      Expanded(child: ProgressBar((i / n).clamp(0, 1).toDouble())),
      SizedBox(width: 64, child: Text('${i + 1} / $n', textAlign: TextAlign.right, style: smallMuted)),
    ]);
    final body = AnimatedSwitcher(
        duration: const Duration(milliseconds: 160),
        child: Fit(
            key: ValueKey('${it.id}-$tip'),
            align: Alignment.center,
            col([
              muted(tr('{0} · 최근 한 달의 나', [PV.domain(it.d).n])),
              Text(it.t, style: disp(tip ? 21 : 24, w: FontWeight.w700)),
              if (praise)
                Note(Row(children: [
                  Image.asset('assets/ui/i_star.webp', width: 20, height: 20),
                  const SizedBox(width: 8),
                  Expanded(child: Text(tr('잘하고 있어요'), style: const TextStyle(fontWeight: FontWeight.w700, color: kAccentInk))),
                ])),
              if (tip)
                NineBox(nPink,
                    key: const Key('par-tip'),
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
                    child: col([
                      Row(children: [
                        Image.asset('assets/ui/i_bulb.webp', width: 20, height: 20),
                        const SizedBox(width: 6),
                        Text(tr('알아 두기'), style: disp(18)),
                      ]),
                      Text(it.k, style: small),
                      rich(tr('**해 볼 것** {0}', [it.act]), style: small),
                    ], gap: 6)),
            ], gap: 12)));
    final foot = <Widget>[
      if (tip) ...[
        opt(cur ?? 0, it.o[cur ?? 0], true),
        Btn(i < n - 1 ? tr('다음') : tr('결과 보기'), next, kind: BtnKind.dark),
      ] else
        for (var k = 0; k < it.o.length; k++) opt(k, it.o[k], cur == k),
      Row(children: [
        Flexible(
            child: i > 0
                ? linkBtn(tr('← 이전 문항'), () => setState(() {
                      i--;
                      tip = false;
                    }))
                : const SizedBox(height: 20)),
        const Spacer(),
        if (tip) Flexible(child: linkBtn(tr('답 바꾸기'), () => setState(() => tip = false))),
      ]),
    ];
    return Scaffold(body: SafeArea(child: Frame(top: top, body: body, foot: foot)));
  }
}
