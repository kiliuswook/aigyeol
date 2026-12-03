// 정밀 리포트(리포트 탭의 기질·성격): 유형 · 네 축 · 이렇게 말해 보세요 · 아래 줄(자라는 힘 / 양육자 비교 / 형제 / 달라진 점).
// 2026-12-03 덜어내기: 위 탭 5칸 대신 줄, 돋보기·자세히 보기 대신 줄 누르기, 가끔 쓰는 것은 ⋯
import '../i18n.dart';
import 'dart:math';
import 'package:flutter/material.dart';
import '../content.dart';
import '../main.dart';
import '../scoring.dart';
import '../store.dart';
import 'flow.dart';
import 'insight.dart';
import '../stats.dart';
import 'kit.dart';
import 'peer.dart';
import 'share.dart' show inviteCg;
import 'setup.dart';
import 'sibling.dart';

class ReportView extends StatefulWidget {
  const ReportView({super.key});
  @override
  State<ReportView> createState() => _ReportViewState();
}

class _ReportViewState extends State<ReportView> {
  @override
  Widget build(BuildContext context) {
    final cur = store.cur;
    if (!fullDone(cur.ans)) {
      final n = answered(cur.ans), nm = store.nm;
      final other = store.demo != null ? null : store.kid.recs.entries.where((e) => e.key != store.kid.who && fullDone(e.value.ans) && e.value.paid).firstOrNull;
      return Frame(
        body: NineBox(nCard,
            padding: const EdgeInsets.fromLTRB(18, 14, 18, 16),
            child: Column(children: [
              Expanded(child: Padding(padding: const EdgeInsets.all(8), child: Image.asset('assets/img/mascot_child.webp', fit: BoxFit.contain))),
              if (cur.paid) ...[
                Text(tr('검사 중이에요'), style: disp(26)),
                const SizedBox(height: 6),
                ProgressBar(n / C.items.length),
                const SizedBox(height: 4),
                Text(tr('{0} / {1}문항 · 언제든 이어서 할 수 있어요', [n, C.items.length]), style: smallMuted),
              ] else ...[
                FittedBox(fit: BoxFit.scaleDown, child: Text.rich(TextSpan(style: disp(26), children: [TextSpan(text: tr('{0}의 ', [nm])), const TextSpan(text: 'MBTI', style: TextStyle(color: kAccentInk)), TextSpan(text: tr('는?', [nm]))]), maxLines: 1, textAlign: TextAlign.center)),
                const SizedBox(height: 4),
                Text(tr('기질 4축 · 자라는 힘 · 양육자 비교 · 또래 평균'), textAlign: TextAlign.center, style: smallMuted),
                const SizedBox(height: 6),
                FittedBox(fit: BoxFit.scaleDown, child: Row(mainAxisSize: MainAxisSize.min, children: [Tag(tr('무료')), const SizedBox(width: 6), Tag(tr('66문항')), const SizedBox(width: 6), Tag(tr('약 10분'))])),
              ],
              // 답하는 사람: 누르면 양육자를 골라 검사(2026-12-02 원더)
              if (store.demo == null) Center(key: const Key('rep-who'), child: linkBtn(tr('답하는 사람: {0} ▾', [cg(store.kid.who)]), () => testPicker(context))),
            ])),
        foot: [
          Btn(cur.paid ? tr('검사 이어서 하기 ({0}/{1})', [n, C.items.length]) : tr('광고 보고 무료로 검사 시작'), () => startFull(context), kind: BtnKind.dark),
          // 가족이 먼저 검사한 결과가 있으면(가족 연결로 받은 기록) 그 결과를 바로 볼 수 있다
          if (other != null)
            Center(child: linkBtn(tr('{0}의 결과 보기', [cg(other.key)]), () => setState(() => store.setWho(other.key))))
          else
            Center(child: linkBtn(tr('샘플 리포트 먼저 보기'), () => showSample(context))),
        ],
      );
    }
    final r = score(cur.ans);
    // 2026-12-03 덜어내기: 위 탭 5칸(기질·자라는 힘·양육자 비교·달라진 점·형제)을 없애고, 기질 요약 아래 한 줄씩으로.
    // 양육자 비교·달라진 점·형제는 볼 기록이 있을 때만 줄이 생긴다. 각 묶음은 같은 Drill 안에서 '이전'으로 돌아온다.
    final kid = store.kid;
    final cgN = kid.cgs.where((e) => fullDone(e.value.ans)).length;
    final sib = store.kids.length > 1 && store.demo == null, chg = cur.prev != null;
    Map<String, Widget> sub(String p, void Function(String) open, Map<String, Widget> Function(void Function(String)) f) {
      final m = f((k) => open('$p:$k'));
      return {for (final e in m.entries) '$p:${e.key}': e.value};
    }

    return Frame(
      body: Drill(
          key: ValueKey('rep-${kid.id}-${kid.who}-${sibOther.value}'),
          (open) => {
                ...tempTab(r, open, cgN: cgN, sib: sib, chg: chg),
                ...sub('grow', open, (o) => growTab(r, o)),
                ...sub('cg', open, cgTab),
                if (chg) ...sub('chg', open, (o) => changeTab(r, o)),
                if (sib) ...sub('sib', open, (o) => sibTab(context, o, hub)),
              }),
    );
  }

  /// 요약 한 장 + 줄마다 '자세히 보기'. pages[0] 이 요약, 나머지는 제목 줄로 들어간다.
  /// 줄이 넷 이상이면 앞의 두 줄만 강조하고 나머지는 연한 '자세히 보기'(2026-11-28)
  Map<String, Widget> hub(void Function(String) open, List<String> titles, List<Widget> pages) => {
        'root': col([
          pages[0],
          for (var i = 1; i < pages.length; i++) Row(children: [Expanded(child: Text(titles[i], style: disp(tight(context) ? 17 : 19).copyWith(height: 1.1))), MoreBtn(() => open('p$i'), light: pages.length > 4 && i > 2, slim: tight(context))]),
        ], gap: tight(context) ? 2 : 8),
        for (var i = 1; i < pages.length; i++) 'p$i': pages[i],
      };

  List<(String, Color)> letters(Result r) => [for (final x in r.ax) (x.letter, x.a.color)];

  // ---------- 기질 탭 ----------
  bool showWatch = false;
  Map<String, Widget> tempTab(Result r, void Function(String) open, {int cgN = 0, bool sib = false, bool chg = false}) {
    final kid = store.kid, cur = store.cur;
    // 첫 화면의 '이렇게 말해 보세요': 가장 뚜렷한 축의 한 문장
    final top = r.ax.reduce((a, b) => b.d > a.d ? b : a);
    final others = kid.cgs.where((e) => e.key != kid.who && fullDone(e.value.ans)).map((e) => cg(e.key)).toList();
    return {
      // 요약: 유형 · 한 문장 · 네 축(줄을 누르면 상세) · 이렇게 말해 보세요 한 문장 · 아래 줄 링크. 가끔 쓰는 것은 ⋯
      'root': col([
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          // 홈·결과 공개와 같은 '글자 안기' 그림(2026-11-28)
          hugImg(r.code, size: tight(context) ? 76 : 96),
          const SizedBox(width: 8),
          Expanded(
              child: col([
            eyebrow(tr('정밀검사 결과 · {0}', ['${cg(kid.who)} · ${cur.date}'])),
            FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: codeText(letters(r), size: 40)),
            Text(C.nick[r.code]!, style: disp(22)),
          ], gap: 0, x: CrossAxisAlignment.start)),
          menuBtn(context, key: const Key('rep-menu'), [
            ('rep-st', tr('강점 · 살펴볼 점'), () => open('st')),
            ('rep-say', tr('{0}에게 잘 통하는 말', [store.nm]), () => open('say')),
            if (store.demo == null) ('rep-test', tr('검사하기 (다른 양육자 · 다시 검사)'), () => testPicker(context)),
            ('rep-info', tr('검사 정보와 읽는 법'), () => reportInfo(context)),
          ]),
        ]),
        Text(tr('{0}{1} {2}', [store.nm, eun(store.nm), oneLine(r)]), style: small),
        for (var i = 0; i < r.ax.length; i++)
          GestureDetector(
            key: Key('ax-$i'),
            behavior: HitTestBehavior.opaque,
            onTap: () => open('ax$i'),
            child: Row(children: [
              Expanded(
                  child: col([
                Text.rich(
                    TextSpan(children: [
                      TextSpan(text: r.ax[i].a.lo, style: TextStyle(color: r.ax[i].sc < 50 ? kFg : kMuted)),
                      const TextSpan(text: ' · ', style: TextStyle(color: kMuted)),
                      TextSpan(text: r.ax[i].a.hi, style: TextStyle(color: r.ax[i].sc >= 50 ? kFg : kMuted)),
                    ]),
                    maxLines: 1,
                    style: disp(17).copyWith(height: 1.1)),
                Track(r.ax[i].sc, r.ax[i].a.c, thin: tight(context), fill: true),
              ], gap: 2)),
              const SizedBox(width: 8),
              Image.asset('assets/ui/i_tri.webp', width: 12, height: 12),
            ]),
          ),
        // 이렇게 말해 보세요: 가장 뚜렷한 축의 한 문장. 누르면 그 축의 상세(상황별 말 4가지)
        GestureDetector(
          key: const Key('rep-say-box'),
          behavior: HitTestBehavior.opaque,
          onTap: () => open('ax${r.ax.indexOf(top)}'),
          child: NineBox(nPink,
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
              child: col([
                Row(children: [
                  Image.asset('assets/ui/i_bulb.webp', width: 22, height: 22),
                  const SizedBox(width: 6),
                  Expanded(child: Text(tr('이렇게 말해 보세요'), style: disp(18))),
                ]),
                Text('“${me(C.poles[top.letter]!.say)}”', maxLines: 3, overflow: TextOverflow.ellipsis, style: disp(17, w: FontWeight.w400)),
              ], gap: 4)),
        ),
        col([
          navRow(tr('자라는 힘'), [for (final g in r.gr) if (g.sc != null) '${g.g.n} ${g.sc}'].join(' · '), () => open('grow:root'), key: const Key('rtab-grow')),
          if (cgN >= 2) navRow(tr('양육자 비교'), others.join(listSep), () => open('cg:root'), key: const Key('rtab-cg')),
          if (sib) navRow(tr('형제 궁합'), store.kids.where((k) => k.id != kid.id).map((k) => k.label(store.kids.indexOf(k))).join(listSep), () => open('sib:root'), key: const Key('rtab-sib')),
          if (chg) navRow(tr('달라진 점'), tr('이전 검사와 비교'), () => open('chg:root'), key: const Key('rtab-chg')),
        ], gap: 0),
      ], gap: tight(context) ? 6 : 10),
      for (var i = 0; i < r.ax.length; i++) 'ax$i': axisPage(r.ax[i]),
      'say': col([
        h2(tr('{0}에게 잘 통하는 말', [store.nm])),
        for (final x in r.ax) col([muted(tr('{0} 기질에게', [x.pole])), say(C.poles[x.letter]!.say)], gap: 4),
      ], gap: 14),
      'st': col([
        Row(children: [
          for (final (w, t) in [(false, tr('타고난 강점')), (true, tr('살펴볼 점'))]) ...[
            if (w) const SizedBox(width: 8),
            Expanded(
                child: GestureDetector(
                    onTap: () => setState(() => showWatch = w),
                    child: NineBox(showWatch == w ? nChipOn : nChip,
                        padding: const EdgeInsets.symmetric(vertical: 9),
                        child: Center(child: Text(t, style: disp(17, color: showWatch == w ? kOnAccent : kMuted)))))),
          ],
        ]),
        for (final x in r.ax)
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Padding(padding: const EdgeInsets.only(top: 5), child: Image.asset('assets/ui/dot_${x.a.c}.webp', width: 12, height: 12)),
            const SizedBox(width: 8),
            Expanded(child: Text(showWatch ? C.poles[x.letter]!.wa : C.poles[x.letter]!.st, style: body)),
          ]),
      ], gap: 14),
    };
  }

  /// 예시 문장 속 '엄마'를 지금 답하는 양육자로 바꾼다(아빠·할머니·할아버지가 볼 때)
  String me(String t) => const ['아빠', '할머니', '할아버지'].contains(store.kid.who) ? t.replaceAll(tr('엄마'), cg(store.kid.who)) : t;

  /// 지표 옆 '평균' 버튼. 누르면 같은 나이·성별 아이들의 평균을 보여 준다.
  Widget avgBtn(String key, String name, int sc, String c, {String? lo, String? hi}) => peerBtn(Key('avg-$key'), () => avgPopup(key, name, sc, c, lo: lo, hi: hi));

  void avgPopup(String key, String name, int sc, String c, {String? lo, String? hi}) {
    final kid = store.kid, nm = store.nm, b = bucketOf(kid, store.cur.date);
    popup(context, title: tr('또래 평균 · {0}', [name]), (ctx, set) {
      if (b == null) {
        return [
          Text(tr('같은 나이, 같은 성별 아이들의 평균과 비교하려면 {0}의 {1}이 필요합니다.', [nm, kid.sex.isEmpty ? tr('성별') : tr('태어난 해와 달')]), style: small),
          Btn(tr('아이 정보 넣기'), () async {
            Navigator.of(ctx).pop();
            await editKid(context);
            if (mounted && bucketOf(store.kid, store.cur.date) != null) avgPopup(key, name, sc, c, lo: lo, hi: hi);
          }),
        ];
      }
      return [
        FutureBuilder(
            future: stats.load(b),
            builder: (_, snap) {
              if (snap.connectionState != ConnectionState.done) return const Padding(padding: EdgeInsets.all(20), child: Center(child: CircularProgressIndicator()));
              // 평균은 언제나 모든 나라를 합친 값(나라별 묶음은 서버에 쌓아 두기만 한다)
              final all = snap.data, a = all?[key], label = bucketLabel(b);
              if (all == null) return Text(tr('평균을 불러오지 못했습니다. 인터넷 연결을 확인해 주세요.'), style: small);
              if (a == null || a.n < kStatMin) {
                return col([
                  peerCollecting(label),
                  Row(children: [SizedBox(width: 72, child: Text(nm, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700))), Expanded(child: Track(sc, c, thin: true)), SizedBox(width: 36, child: Text('$sc', textAlign: TextAlign.right, style: disp(19)))]),
                ]);
              }
              final av = a.avg.round(), d = sc - av;
              final diff = d.abs() < 5
                  ? tr('{0} 평균과 비슷합니다.', [label])
                  : lo != null
                      ? tr('{0} 평균보다 {1}점 {2} 쪽입니다.', [label, d.abs(), d > 0 ? hi : lo])
                      : tr('{0} 평균보다 {1}점 {2}.', [label, d.abs(), d > 0 ? tr('높습니다') : tr('낮습니다')]);
              Widget line(String t, int v, {bool ring = false}) => Row(children: [
                    SizedBox(width: 72, child: Text(t, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontWeight: ring ? FontWeight.w500 : FontWeight.w700, fontSize: 14))),
                    Expanded(child: ring ? Track(null, c, thin: true, was: v) : Track(v, c, thin: true)),
                    SizedBox(width: 36, child: Text('$v', textAlign: TextAlign.right, style: disp(19))),
                  ]);
              return col([
                Align(alignment: Alignment.centerLeft, child: Tag(label)),
                if (lo != null) Row(children: [const SizedBox(width: 72), Expanded(child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [muted(lo), muted(hi!)])), const SizedBox(width: 36)]),
                line(nm, sc),
                line(tr('또래 평균'), av, ring: true),
                Text(diff, style: body.copyWith(fontWeight: FontWeight.w700)),
                muted(lo != null ? tr('기질에는 좋고 나쁨이 없습니다. 평균과의 차이는 {0}의 개성입니다.', [nm]) : tr('자라는 힘은 나이가 들수록 높아집니다. 평균은 이 앱으로 검사한 같은 나이 아이들의 값입니다.')),
              ]);
            }),
      ];
    });
  }

  Widget say(String t, {bool avoid = false}) => Container(
        padding: const EdgeInsets.fromLTRB(12, 2, 0, 2),
        decoration: BoxDecoration(border: Border(left: BorderSide(color: avoid ? kColors['c3']! : kAccent, width: 3))),
        child: Text('“${me(t)}”',
            style: avoid ? const TextStyle(fontSize: 13, color: kMuted, decoration: TextDecoration.lineThrough) : disp(18, w: FontWeight.w400)),
      );

  /// 축 상세: 막대·요약·말 가이드·세부 기질 3가지. 더 깊은 내용(상황별 말 4가지, 기질 설명)은 팝업창
  Widget axisPage(AxScore x) {
    final pl = C.poles[x.letter]!, bal = x.d < 8;
    return col([
      Row(children: [Expanded(child: Text('${x.a.hi} · ${x.a.lo}', style: disp(23))), avgBtn(x.a.id, '${x.a.hi} · ${x.a.lo}', x.sc, x.a.c, lo: x.a.lo, hi: x.a.hi), const SizedBox(width: 4), Flexible(child: Pill('${x.pole} ${x.clar}', x.a.c))]),
      axisBar(x.a, x.sc),
      Text(pl.sum, style: body),
      // 이렇게 말해 보세요: 크게 강조. 자세히 보기에서 상황 4가지
      NineBox(nPink,
          padding: const EdgeInsets.fromLTRB(14, 12, 10, 14),
          child: col([
            Row(children: [
              Image.asset('assets/ui/i_bulb.webp', width: 30, height: 30),
              const SizedBox(width: 8),
              Expanded(child: Text(tr('이렇게 말해 보세요'), style: disp(24))),
            ]),
            Text('“${me(pl.say)}”', style: disp(20, w: FontWeight.w400)),
            Row(children: [Expanded(child: Text(tr('상황별 말 예시 4가지'), style: smallMuted)), MoreBtn(() => popup(context, title: tr('이렇게 말해 보세요'), icon: 'i_bulb', (c, set) => axisMore(x)))]),
          ], gap: 8)),
      Row(children: [
        Expanded(child: muted(tr('세부 기질 · {0}', [x.a.q]))),
        linkBtn(
            tr('기질 설명'),
            () => popup(context, title: tr('{0} 기질', [x.pole]), (c, set) => [
                  Wrap(spacing: 6, runSpacing: 6, children: [for (final t in pl.tags) Tag('#$t')]),
                  if (bal) rich(tr('**균형에 가까움.** 상황에 따라 {0}, {1} 두 모습을 오가며, 굳이 나누면 {2} 쪽입니다.', [x.a.hi, x.a.lo, x.pole]), style: small),
                  Text(pl.det, style: body),
                ])),
      ]),
      for (var i = 0; i < x.a.subs.length; i++) subRow(x.a, x.a.subs[i], x.subs[i], i),
    ], gap: 10);
  }

  /// 이렇게 말해 보세요 팝업: 상황 4가지와 그때 해 볼 말, 피하면 좋은 말
  List<Widget> axisMore(AxScore x) {
    final pl = C.poles[x.letter]!;
    return [
      Align(alignment: Alignment.centerLeft, child: Pill(tr('{0} 기질에게', [x.pole]), x.a.c)),
      for (var i = 0; i < pl.says.length; i++)
        NineBox(nSoft,
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
            child: col([
              Text('${i + 1}. ${pl.says[i][0]}', style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: kAccentInk)),
              Text('“${me(pl.says[i][1])}”', style: disp(19, w: FontWeight.w400)),
            ], gap: 3)),
      col([muted(tr('이런 말은 피해 주세요')), say(pl.no, avoid: true)], gap: 4),
    ];
  }

  Widget subRow(Ax a, Sub s, int? sc, [int i = -1]) => sc == null
      ? col([Row(children: [Expanded(child: Text(s.n, style: const TextStyle(fontWeight: FontWeight.w700))), muted(tr('정보 부족'))]), muted(tr("이 항목은 '잘 모르겠다'로 답한 문항이 많아 판단하지 않았습니다."))], gap: 2)
      : col([
          Row(children: [
            Flexible(flex: 3, child: Text(s.n, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700))),
            if (i >= 0) avgBtn('${a.id}$i', s.n, sc, a.c, lo: s.lo, hi: s.hi),
            const SizedBox(width: 4),
            Expanded(flex: 2, child: Text(sc < 40 ? s.lo : sc > 60 ? s.hi : tr('중간'), textAlign: TextAlign.right, maxLines: 1, overflow: TextOverflow.ellipsis, style: smallMuted)),
          ]),
          Track(sc, a.c, thin: true),
        ], gap: 4);

  // ---------- 성격 탭 ----------
  Map<String, Widget> growTab(Result r, void Function(String) open) {
    final lvName = [tr('지금 자라는 중'), tr('고르게 자라는 중'), tr('탄탄함')];
    return {
      'root': col([
        eyebrow(tr('성격 결과')),
        h2(tr('자라는 힘')),
        muted(tr('기질은 타고나지만 끈기, 스스로 힘, 함께 힘은 경험으로 자랍니다. 나이가 어릴수록 낮게 나오는 것이 자연스럽습니다.')),
        // 2026-12-03 덜어내기: 돋보기·자세히 보기 대신 줄 전체를 누르면 상세(또래 평균은 상세 안에)
        for (var i = 0; i < r.gr.length; i++)
          GestureDetector(
            key: Key('gr-$i'),
            behavior: HitTestBehavior.opaque,
            onTap: () => open('g$i'),
            child: col([
              Row(children: [
                Expanded(child: Text(r.gr[i].g.n, style: disp(19).copyWith(height: 1.15))),
                Text(r.gr[i].sc == null ? tr('정보 부족') : lvName[r.gr[i].lv!], style: smallMuted),
                const SizedBox(width: 6),
                Image.asset('assets/ui/i_tri.webp', width: 12, height: 12),
              ]),
              if (r.gr[i].sc != null)
                Row(children: [
                  Expanded(child: Track(r.gr[i].sc, 'g', fill: true)),
                  SizedBox(width: 40, child: Text('${r.gr[i].sc}', textAlign: TextAlign.right, style: disp(20))),
                ]),
            ], gap: 4),
          ),
        if (store.cur.prev != null) navRow(tr('지난번과 달라진 점'), '', () => open('cmp'), key: const Key('gr-cmp')),
      ], gap: 14),
      for (var i = 0; i < r.gr.length; i++)
        'g$i': () {
          final x = r.gr[i];
          return col([
            eyebrow(tr('자라는 힘')),
            Row(children: [Expanded(child: h2(x.g.n)), if (x.sc != null) ...[avgBtn(x.g.id, x.g.n, x.sc!, 'g'), const SizedBox(width: 4), Flexible(child: Pill(lvName[x.lv!], 'g'))]]),
            muted(x.g.d),
            if (x.sc == null)
              Note(Text(tr("'잘 모르겠다'로 답한 문항이 많아 판단하지 않았습니다.")))
            else ...[
              Row(children: [
                Expanded(child: Track(x.sc, 'g', fill: true)),
                SizedBox(width: 40, child: Text('${x.sc}', textAlign: TextAlign.right, style: disp(20))),
              ]),
              Text(x.g.lv[x.lv!][0], style: body.copyWith(fontWeight: FontWeight.w700)),
              Text(x.g.lv[x.lv!][1], style: body),
            ],
          ]);
        }(),
      'cmp': cmpPage(r),
    };
  }

  Widget cmpPage(Result r) {
    final kid = store.kid, c = compareGrow(r, store.cur.prev, kid.who, store.cur.ans);
    final cmpv = [(tr('비슷함'), 'c2'), (tr('자랐음'), 'c4'), (tr('낮아졌음'), 'c1')];
    return col([
      eyebrow(tr('이전 검사와 비교')),
      h2(tr('지난번과 달라진 점')),
      if (c.p != null) muted(tr('이전 검사 {0} · 평가자 {1}{2}', [c.p!.date.isEmpty ? tr('날짜 없음') : c.p!.date, cg(c.p!.who), c.p!.sample ? tr(' · 샘플 예시 기록') : ''])),
      if (c.none)
        rich(tr("**비교 기록 없음.** 비교할 이전 점수가 남아 있지 않습니다. '다시 검사하기'를 하면 그 전 점수가 남아 이곳에 나란히 보입니다."), style: small)
      else if (c.otherWho)
        rich(tr('**평가자가 달라 직접 비교하기 어렵습니다.** 이전 검사는 {0}, 이번 검사는 {1}가 답했습니다.', [cg(c.p!.who), cg(kid.who)]), style: small)
      else ...[
        for (final o in c.rows) growRow(o, cmpv),
        muted(tr("작은 점수 차이는 답하는 날의 기분이나 상황으로도 생기므로 '비슷함'으로 봅니다. 순위나 진단이 아니라 같은 평가자가 본 변화의 방향입니다.")),
      ],
    ]);
  }

  Widget growRow(GrowCmpRow o, List<(String, String)> cmpv) => o.skip != null
      ? col([Text(o.x.g.n, style: const TextStyle(fontWeight: FontWeight.w700)), muted(tr("{0}에서 '잘 모르겠다'가 절반 이상이라 비교하지 않았습니다.", [o.skip]))], gap: 2)
      : Row(children: [
          SizedBox(width: 72, child: Text(o.x.g.n, style: const TextStyle(fontWeight: FontWeight.w700))),
          Expanded(child: Text(tr('이전 {0} → 지금 {1}', [o.ps, o.x.sc]), style: small)),
          Pill(cmpv[o.v!].$1, cmpv[o.v!].$2),
        ]);

  /// 긴 목록을 쪽으로 나눈다
  List<List<T>> chunk<T>(List<T> l, int n) => [for (var i = 0; i < l.length; i += n) l.sublist(i, min(i + n, l.length))];

  /// 해석 한 덩어리: 굵은 머리 + 본문 (+ 질문·조언 상자)
  Widget insight(String head, String text, {String? tip, String? tipLabel, Widget? right}) => col([
        Row(children: [Expanded(child: Text(head, style: disp(19))), if (right != null) right]),
        Text(text, style: small),
        if (tip != null) Note(rich('**${tipLabel ?? tr('함께 이야기해 보세요')}** $tip', style: small)),
      ], gap: 6);

  /// 숫자 한 칸(요약용)
  Widget stat(String n, String label) => Expanded(
      child: NineBox(nSoft,
          padding: const EdgeInsets.fromLTRB(6, 8, 6, 10),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            FittedBox(fit: BoxFit.scaleDown, child: Text(n, style: disp(24))),
            Text(label, textAlign: TextAlign.center, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, color: kMuted)),
          ])));

  // ---------- 양육자 비교 탭 ----------
  Map<String, Widget> cgTab(void Function(String) open) {
    final kid = store.kid, nm = store.nm, all = kid.cgs, fin = all.where((e) => fullDone(e.value.ans)).toList();
    if (fin.length < 2) {
      return hub(open, const [''], [
        col([
          eyebrow(tr('양육자 비교')),
          h2(tr('양육자마다 다르게 본 점')),
          muted(tr('같은 아이도 함께 지내는 시간과 장면이 달라 다르게 보일 수 있습니다.')),
          rich(tr("**비교할 양육자가 아직 없습니다.** 정밀검사를 마친 양육자가 두 명 이상이면 일치도, 다르게 본 이유, 함께 정할 약속까지 이곳에 정리됩니다. 지금 마친 사람: {0}.", [fin.isEmpty ? tr('없음') : fin.map((e) => cg(e.key)).join(listSep)]), style: small),
          Tile(tr('이 휴대폰에서 다른 양육자 검사'), icon: 'i_heart', sub: tr('광고 1번 보고 무료'), onTap: () => addWho(context, invite: () => inviteCg(context))),
          Tile(tr('다른 휴대폰으로 초대 보내기'), icon: 'i_share', sub: tr('검사를 마치면 이곳에 저절로 합쳐집니다'), onTap: () => inviteCg(context)),
        ])
      ]);
    }
    final rs = [for (final e in fin) (who: e.key, rec: e.value, r: score(e.value.ans))];
    final codes = rs.map((x) => x.r.code).toSet();
    final axv = [
      for (var i = 0; i < C.axes.length; i++)
        () {
          final sc = rs.map((x) => x.r.ax[i].sc), letters = rs.map((x) => x.r.ax[i].letter).toSet(), range = sc.reduce(max) - sc.reduce(min);
          final split = letters.length > 1;
          return (a: C.axes[i], i: i, split: split, range: range, v: split ? (tr('시선이 갈림'), 'c1') : range >= Cmp.same ? (tr('정도가 다름'), 'c3') : (tr('비슷하게 봄'), 'c2'));
        }()
    ];
    final splitAx = axv.where((x) => x.split).toList();
    final diffAx = axv.where((x) => x.split || x.range >= Cmp.same).toList(), sameAx = axv.where((x) => !x.split).toList();
    final summary = codes.length == 1
        ? tr('{0} 모두 **{1} {2}**로 같은 유형이 나왔습니다.', [rs.map((x) => cg(x.who)).join(', '), codes.first, C.nick[codes.first]])
        : tr('{0}로 유형이 다르게 나왔습니다.', [rs.map((x) => tr('{0}는 **{1}**', [cg(x.who), x.r.code])).join(', ')]);
    final summary2 = splitAx.isNotEmpty ? tr(' **{0}** 축에서 방향이 갈렸고, 나머지 {1}축은 같은 방향입니다.', [splitAx.map((x) => '${x.a.hi}·${x.a.lo}').join(', '), 4 - splitAx.length]) : tr(' 네 축 모두 같은 방향으로 보았습니다.');
    // 문항별 답 차이
    final spreads = [
      for (final it in C.items)
        () {
          final a = rs.map((o) => o.rec.ans[it.id]).whereType<int>().where((x) => x > 0).toList();
          return (it: it, n: a.length, spread: a.length > 1 ? a.reduce(max) - a.reduce(min) : 0);
        }()
    ];
    final both = spreads.where((x) => x.n > 1).toList(), close = both.where((x) => x.spread <= 1).length;
    final agree = both.isEmpty ? null : (close * 100 / both.length).round();
    final split = spreads.where((x) => x.spread >= Cmp.gap).toList()..sort((x, y) => y.spread - x.spread);
    Widget qrow(Item it) => col([
          Text(it.t, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
          Wrap(spacing: 12, children: [for (final o in rs) rich('**${cg(o.who)}** ${optName(o.rec.ans[it.id])}', style: small)]),
        ], gap: 2);
    // 세부 기질 12가지: 사람마다 점수 차
    final subv = [
      for (var ai = 0; ai < C.axes.length; ai++)
        for (var si = 0; si < C.axes[ai].subs.length; si++)
          () {
            final sc = [for (final o in rs) (who: o.who, s: o.r.ax[ai].subs[si])].where((x) => x.s != null).toList();
            if (sc.length < 2) return null;
            final hi = sc.reduce((a, b) => a.s! >= b.s! ? a : b), lo = sc.reduce((a, b) => a.s! <= b.s! ? a : b);
            return (a: C.axes[ai], s: C.axes[ai].subs[si], sc: sc, hi: hi, lo: lo, range: hi.s! - lo.s!);
          }()
    ].nonNulls.toList()
      ..sort((x, y) => y.range - x.range);
    final subFar = subv.where((x) => x.range >= Cmp.same).take(3).toList(), subNear = subv.reversed.where((x) => x.range < Cmp.same).take(3).toList();
    Widget subCmp(dynamic x) => col([
          Row(children: [Expanded(child: Text(x.s.n, style: const TextStyle(fontWeight: FontWeight.w700))), Text([for (final o in x.sc) '${cg(o.who)} ${o.s}'].join(' · '), style: small)]),
          for (final o in x.sc)
            Row(children: [
              SizedBox(width: 64, child: Text(cg(o.who), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12.5, color: kMuted))),
              Expanded(child: Track(o.s, x.a.c, thin: true)),
            ]),
          if (x.range >= Cmp.same) muted(tr('{0}는 {1} 쪽으로, {2}는 {3} 쪽으로 더 보았습니다.', [cg(x.hi.who), x.s.hi, cg(x.lo.who), x.s.lo])),
        ], gap: 3);
    // 자라는 힘
    final grv = [
      for (var gi = 0; gi < C.grows.length; gi++)
        () {
          final sc = rs.map((o) => o.r.gr[gi].sc).toList(), ok = sc.whereType<int>().toList();
          return (g: C.grows[gi], sc: sc, range: ok.length > 1 ? ok.reduce(max) - ok.reduce(min) : null);
        }()
    ];
    final level = agree == null ? '' : agree >= 80 ? tr('매우 비슷하게 보고 있습니다') : agree >= 60 ? tr('대체로 비슷하게 보고 있습니다') : tr('서로 다른 장면을 많이 보고 있습니다');
    return hub(open, [
      '',
      tr('기질 4축, 사람마다'),
      tr('다르게 본 이유와 대화'),
      tr('세부 기질 비교'),
      tr('자라는 힘, 사람마다'),
      tr('함께 지키는 약속'),
      tr('답이 크게 갈린 문항{0}', [split.isEmpty ? '' : ' ${split.length}']),
    ], [
      col([
        eyebrow(tr('양육자 비교 · {0}', [rs.map((x) => cg(x.who)).join(', ')])),
        rich(summary + summary2, style: small),
        Row(children: [
          stat(agree == null ? '-' : '$agree%', tr('답 일치도')),
          const SizedBox(width: 6),
          stat('${4 - splitAx.length}/4', tr('같은 방향 축')),
          const SizedBox(width: 6),
          stat('${split.length}', tr('크게 갈린 문항')),
        ]),
        // 짧은 화면에서는 위 '답 일치도' 칸과 겹치는 설명 줄을 뺀다
        if (agree != null && !tight(context)) muted(tr('함께 답한 {0}문항 중 {1}문항이 한 칸 이내로 같았습니다. {2}.', [both.length, close, level])),
      ], gap: 8),
      col([
        h2(tr('기질 4축, 사람마다')),
        Wrap(spacing: 12, runSpacing: 4, children: [
          for (final o in rs) Row(mainAxisSize: MainAxisSize.min, children: [mascot(o.r.code, size: 40), const SizedBox(width: 4), Flexible(child: rich('**${cg(o.who)}** ${o.r.code}', style: small))]),
        ]),
        for (final x in axv)
          col([
            Row(children: [Expanded(child: Text('${x.a.lo} ← → ${x.a.hi}', style: disp(18))), Pill(x.v.$1, x.v.$2)]),
            for (final o in rs)
              Row(children: [
                SizedBox(width: 64, child: Text(cg(o.who), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700))),
                Expanded(child: Track(o.r.ax[x.i].sc, x.a.c, thin: true)),
                SizedBox(width: 44, child: Text('${o.r.ax[x.i].letter} ${o.r.ax[x.i].sc}', textAlign: TextAlign.right, style: small)),
              ]),
          ], gap: 4),
        linkBtn(tr('읽는 법'), () => popup(context, title: tr('읽는 법'), (c, set) => [
              Text(tr("점 위치는 0~100 점수입니다. 가운데 옅은 띠(40~60)는 균형 구간입니다. 방향(글자)이 다르면 '시선이 갈림', 같은 방향이어도 {0}점 넘게 벌어지면 '정도가 다름'으로 표시합니다.", [Cmp.same]), style: small),
              Text(tr('어느 쪽이 맞다는 뜻이 아니라, {0}{1} 사람과 상황에 따라 다른 모습을 보인다는 단서입니다.', [nm, ga2(nm)]), style: small),
            ])),
      ], gap: 9),
      col([
        h2(tr('다르게 본 이유와 대화')),
        if (diffAx.isEmpty)
          Text(tr('네 축 모두 비슷하게 보았습니다. {0}{1} 누구 앞에서나 한결같은 모습을 보인다는 뜻이고, 양육자들이 아이를 같은 눈으로 보고 있다는 좋은 신호입니다. 같은 말과 같은 순서로 대해 주면 아이가 더 편안해합니다.', [nm, ga2(nm)]), style: body)
        else
          for (final x in diffAx.take(2))
            insight('${x.a.hi} · ${x.a.lo}', '${rs.map((o) => tr('{0}는 {1} {2}', [cg(o.who), o.r.ax[x.i].pole, o.r.ax[x.i].sc])).join(', ')}. ${cgWhy[x.a.id]}', tip: cgAsk[x.a.id], right: Pill(x.v.$1, x.v.$2)),
        if (diffAx.length > 2)
          Align(
              alignment: Alignment.centerLeft,
              child: linkBtn(tr('나머지 {0}개 축 더 보기', [diffAx.length - 2]), () => popup(context, title: tr('다르게 본 이유와 대화'), (c, set) => [
                    for (final x in diffAx.skip(2)) insight('${x.a.hi} · ${x.a.lo}', '${rs.map((o) => tr('{0}는 {1} {2}', [cg(o.who), o.r.ax[x.i].pole, o.r.ax[x.i].sc])).join(', ')}. ${cgWhy[x.a.id]}', tip: cgAsk[x.a.id]),
                  ]))),
      ], gap: 12),
      col([
        h2(tr('세부 기질 비교')),
        muted(tr('세부 기질 12가지 중 가장 다르게 본 것과 가장 비슷하게 본 것입니다.')),
        if (subFar.isNotEmpty) ...[eyebrow(tr('가장 다르게 본 세부 기질')), for (final x in subFar) subCmp(x)] else Text(tr('크게 다르게 본 세부 기질이 없습니다.'), style: small),
        if (subNear.isNotEmpty) ...[
          eyebrow(tr('가장 비슷하게 본 세부 기질')),
          Text(subNear.map((x) => '${x.s.n}(${[for (final o in x.sc) '${o.s}'].join('·')})').join(', '), style: small),
        ],
      ], gap: 9),
      col([
        h2(tr('자라는 힘, 사람마다')),
        for (final x in grv)
          col([
            Row(children: [
              SizedBox(width: 72, child: Text(x.g.n, style: const TextStyle(fontWeight: FontWeight.w700))),
              Expanded(child: Text([for (var k = 0; k < rs.length; k++) '${cg(rs[k].who)} ${x.sc[k] ?? tr('판단 안 함')}'].join(' · '), style: small)),
              if (x.range != null) Flexible(child: Pill(x.range! < Cmp.same ? tr('비슷하게 봄') : tr('정도가 다름'), x.range! < Cmp.same ? 'c2' : 'c3')),
            ]),
            if (x.range != null && x.range! >= Cmp.same) muted(cgGrowWhy[x.g.id]!),
          ], gap: 4),
        if (grv.every((x) => x.range == null || x.range! < Cmp.same)) muted(tr('자라는 힘은 모두 비슷하게 보았습니다. 끈기, 스스로 힘, 함께 힘은 경험으로 자라므로, 같은 기준으로 칭찬해 주면 더 빨리 자랍니다.')),
      ], gap: 12),
      col([
        h2(tr('함께 지키는 약속')),
        for (var i = 0; i < cgPromises.length; i++) col([Text('${i + 1}. ${cgPromises[i].$1}', style: const TextStyle(fontWeight: FontWeight.w700)), muted(cgPromises[i].$2)], gap: 2),
        if (sameAx.isNotEmpty) ...[
          eyebrow(tr('모두 같은 방향으로 본 기질 · 함께 쓸 말')),
          for (final x in sameAx.take(2)) col([muted(tr('{0} 기질에게', [rs.first.r.ax[x.i].pole])), say(C.poles[rs.first.r.ax[x.i].letter]!.say)], gap: 3),
        ],
      ], gap: 10),
      col([
        h2(tr('답이 크게 갈린 문항')),
        if (split.isEmpty)
          Text(tr('{0}칸 이상 벌어진 문항이 없습니다. 양육자들이 {1}{2} 꽤 비슷하게 보고 있습니다.', [Cmp.gap, nm, ga2(nm)]), style: small)
        else ...[
          muted(tr('{0}칸 이상 다른 답을 고른 문항 {1}개 중 차이가 큰 순서입니다. 이 장면을 언제, 어디서 봤는지 서로 이야기해 보세요.', [Cmp.gap, split.length])),
          for (final x in split.take(4)) qrow(x.it),
          if (split.length > 4)
            Align(alignment: Alignment.centerLeft, child: linkBtn(tr('나머지 {0}문항 더 보기', [split.length - 4]), () => popup(context, title: tr('답이 크게 갈린 문항'), (c, set) => [for (final x in split.skip(4)) qrow(x.it)]))),
        ],
      ], gap: 12),
    ]);
  }

  // ---------- 달라진 점 탭 ----------
  Map<String, Widget> changeTab(Result r, void Function(String) open) {
    final kid = store.kid, cur = store.cur, pv = cur.prev;
    final head = [
      eyebrow(tr('이전 검사와 비교 · {0}', [cg(kid.who)])),
      if (pv != null) muted(tr('이전 {0} → 이번 {1}{2}', [pv.date.isEmpty ? tr('날짜 없음') : pv.date, cur.date, pv.sample ? tr(' · 샘플 예시 기록') : ''])),
    ];
    if (pv == null) {
      return hub(open, const [''], [
        col([
          ...head,
          h2(tr('다시 검사로 달라진 점')),
          rich(tr("**비교 기록 없음.** {0}의 이전 검사 기록이 없습니다. 다시 검사하면 지금 결과가 이전 기록으로 남고, 유형·4축·세부 기질·자라는 힘이 어떻게 달라졌는지와 그 뜻을 정리해 드립니다.", [cg(kid.who)]), style: small),
          muted(tr('기질은 천천히 변하므로 3~6개월 간격으로 다시 검사하면 변화를 가장 잘 볼 수 있습니다.')),
          if (store.demo == null) Tile(tr('다시 검사하기'), icon: 'i_retry', sub: tr('시간이 지나 달라진 점을 봅니다'), onTap: () => startRetest(context)),
        ])
      ]);
    }
    if (pv.who.isNotEmpty && pv.who != kid.who) {
      return hub(open, const [''], [
        col([...head, h2(tr('다시 검사로 달라진 점')), rich(tr("**평가자가 달라 직접 비교하기 어렵습니다.** 이전 검사는 {0}, 이번 검사는 {1}가 답했습니다. 양육자 사이의 차이는 '양육자 비교' 탭에서 볼 수 있습니다.", [cg(pv.who), cg(kid.who)]), style: small)])
      ]);
    }
    final axr = pv.ax == null
        ? []
        : [
            for (final x in r.ax)
              () {
                final ps = pv.ax![x.a.id] ?? 50, d = x.sc - ps, flip = (ps >= 50) != (x.sc >= 50);
                return (
                  x: x, ps: ps, d: d, flip: flip,
                  v: flip ? ('${ps >= 50 ? x.a.hi : x.a.lo} → ${x.pole}', 'c1') : d.abs() < Cmp.same ? (tr('비슷함'), 'c2') : (tr('{0} 쪽으로 이동', [d > 0 ? x.a.hi : x.a.lo]), 'c4')
                );
              }()
          ];
    final moved = axr.where((o) => o.flip || o.d.abs() >= Cmp.same).toList();
    final subs = pv.sub == null
        ? []
        : ([
            for (final x in r.ax)
              for (var i = 0; i < x.a.subs.length; i++) (a: x.a, s: x.a.subs[i], ps: pv.sub![x.a.id]?[i], cs: x.subs[i])
          ].where((o) => o.ps != null && o.cs != null && (o.cs! - o.ps!).abs() >= Cmp.sub).toList()
            ..sort((a, b) => (b.cs! - b.ps!).abs() - (a.cs! - a.ps!).abs()));
    final pa = pv.ans, ca = cur.ans;
    final ch = pa == null ? <Item>[] : C.items.where((it) => pa[it.id] != null && ca[it.id] != null && pa[it.id] != ca[it.id]).toList();
    final big = ch.where((it) => pa![it.id]! > 0 && ca[it.id]! > 0 && (pa[it.id]! - ca[it.id]!).abs() >= Cmp.gap).toList()
      ..sort((a, b) => (pa![b.id]! - ca[b.id]!).abs() - (pa[a.id]! - ca[a.id]!).abs());
    final unkCh = ch.where((it) => pa![it.id] == 0 || ca[it.id] == 0).length;
    final sum = (pv.code == r.code ? tr('유형은 **{0} {1}** 그대로입니다.', [r.code, C.nick[r.code]]) : tr('유형이 **{0}**에서 **{1}**로 바뀌었습니다.', [pv.code, r.code])) +
        (axr.isNotEmpty ? (moved.isNotEmpty ? tr(' 4축 중 **{0}** 축이 움직였고, 나머지는 비슷합니다.', [moved.map((o) => '${o.x.a.hi}·${o.x.a.lo}').join(', ')]) : tr(' 4축 모두 비슷합니다.')) : '');
    Widget qrow(Item it) => col([
          Text(it.t, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
          Wrap(spacing: 12, children: [rich(tr('**이전** {0}', [optName(pa![it.id])]), style: small), rich(tr('**지금** {0}', [optName(ca[it.id])]), style: small)]),
        ], gap: 2);
    Widget subRow2(dynamic o) => col([
          Row(children: [Expanded(child: Text(o.s.n, style: const TextStyle(fontWeight: FontWeight.w700))), Text('${o.ps} → ${o.cs}', style: small)]),
          Track(o.cs, o.a.c, thin: true, was: o.ps),
          muted(tr('{0} 쪽으로 {1}점 움직였습니다.', [o.cs! > o.ps! ? o.s.hi : o.s.lo, (o.cs! - o.ps!).abs()])),
        ], gap: 3);
    final g = compareGrow(r, pv, kid.who, ca);
    final cmpv = [(tr('비슷함'), 'c2'), (tr('자랐음'), 'c4'), (tr('낮아졌음'), 'c1')];
    Widget typeMini(String label, String code, {bool faded = false}) => Row(mainAxisSize: MainAxisSize.min, children: [
          if (C.nick.containsKey(code)) Opacity(opacity: faded ? .6 : 1, child: mascot(code, size: 40)),
          const SizedBox(width: 4),
          Flexible(child: col([rich('$label **$code**', style: small), Text(C.nick[code] ?? '', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, color: kMuted))], gap: 0, x: CrossAxisAlignment.start)),
        ]);
    // 다음 검사까지 지켜볼 것
    final watch = [...moved.map((o) => '${o.x.a.hi}·${o.x.a.lo}'), ...subs.take(2).map((o) => '${o.s.n}')];
    dynamic top;
    for (final o in moved) {
      if (top == null || o.d.abs() > top.d.abs()) top = o;
    }
    return hub(open, [
      '',
      if (axr.isNotEmpty) tr('기질 4축 변화'),
      if (axr.isNotEmpty) tr('변화가 뜻하는 것'),
      if (pv.sub != null) tr('달라진 세부 기질{0}', [subs.isEmpty ? '' : ' ${subs.length}']),
      if (g.rows.isNotEmpty) tr('자라는 힘 변화'),
      if (pa != null) tr('답이 크게 바뀐 문항{0}', [big.isEmpty ? '' : ' ${big.length}']),
      tr('다음 검사까지'),
    ], [
      col([
        ...head,
        rich(sum, style: small),
        Row(children: [Expanded(child: typeMini(tr('이전'), pv.code, faded: true)), const SizedBox(width: 6), Expanded(child: typeMini(tr('지금'), r.code))]),
        Row(children: [
          stat('${moved.length}/4', tr('움직인 축')),
          const SizedBox(width: 6),
          stat('${subs.length}/12', tr('달라진 세부 기질')),
          const SizedBox(width: 6),
          stat(pa == null ? '-' : '${ch.length}', tr('바뀐 답')),
        ]),
      ], gap: 8),
      if (axr.isNotEmpty)
        col([
          h2(tr('기질 4축 변화')),
          for (final o in axr)
            col([
              Row(children: [Expanded(child: Text('${o.x.a.hi} · ${o.x.a.lo}', style: const TextStyle(fontWeight: FontWeight.w700))), muted('${o.ps} → ${o.x.sc}  '), Pill(o.v.$1, o.v.$2)]),
              Row(children: [
                SizedBox(width: 44, child: Text(o.x.a.lo, style: small)),
                Expanded(child: Track(o.x.sc, o.x.a.c, thin: true, was: o.ps)),
                SizedBox(width: 44, child: Text(o.x.a.hi, textAlign: TextAlign.right, style: small)),
              ]),
            ], gap: 6),
          muted(tr("빈 동그라미: 이전, 색 점: 지금. {0}점보다 작은 차이는 '비슷함'", [Cmp.same])),
          Note(Text(tr('두 검사 사이의 차이는 아이가 자란 모습일 수도, 답한 날의 기분이나 최근 일의 영향일 수도 있습니다.'))),
        ], gap: 14),
      if (axr.isNotEmpty)
        col([
          h2(tr('변화가 뜻하는 것')),
          if (moved.isEmpty)
            Text(tr('네 축 모두 지난번과 비슷합니다. {0} 지금 쓰고 있는 말과 방식이 아이에게 잘 맞고 있다는 뜻이기도 합니다.', [chgStable]), style: body)
          else
            for (final o in moved.take(2))
              insight('${o.x.a.hi} · ${o.x.a.lo}', chgMove[o.x.letter]!, tipLabel: tr('이렇게 말해 보세요'), tip: '“${me(C.poles[o.x.letter]!.say)}”', right: Pill(o.v.$1, o.v.$2)),
          if (moved.length > 2)
            Align(
                alignment: Alignment.centerLeft,
                child: linkBtn(tr('나머지 {0}개 축 더 보기', [moved.length - 2]), () => popup(context, title: tr('변화가 뜻하는 것'), (c, set) => [
                      for (final o in moved.skip(2)) insight('${o.x.a.hi} · ${o.x.a.lo}', chgMove[o.x.letter]!, tipLabel: tr('이렇게 말해 보세요'), tip: '“${me(C.poles[o.x.letter]!.say)}”'),
                    ]))),
          if (moved.isNotEmpty && moved.length < 4) muted(tr('나머지 {0}개 축은 {1}', [4 - moved.length, chgStable])),
        ], gap: 12),
      if (pv.sub != null)
        col([
          h2(tr('달라진 세부 기질')),
          if (subs.isEmpty)
            Text(tr('세부 기질 12가지 모두 {0}점 안쪽으로만 움직였습니다. 큰 변화 없이 안정적입니다.', [Cmp.sub]), style: small)
          else ...[
            muted(tr('세부 기질 12가지 중 {0}점 이상 움직인 {1}가지입니다. 많이 움직인 순서입니다.', [Cmp.sub, subs.length])),
            for (final o in subs.take(4)) subRow2(o),
            if (subs.length > 4)
              Align(alignment: Alignment.centerLeft, child: linkBtn(tr('나머지 {0}가지 더 보기', [subs.length - 4]), () => popup(context, title: tr('달라진 세부 기질'), (c, set) => [for (final o in subs.skip(4)) subRow2(o)]))),
          ],
        ], gap: 10),
      if (g.rows.isNotEmpty)
        col([
          h2(tr('자라는 힘 변화')),
          for (final o in g.rows)
            col([
              growRow(o, cmpv),
              if (o.skip == null) muted(o.v == 0 ? chgGrowSame : chgGrow[o.x.g.id]![o.v! - 1]),
            ], gap: 4),
        ], gap: 12),
      if (pa != null)
        col([
          h2(tr('답이 크게 바뀐 문항')),
          muted(tr('{0}문항 중 {1}문항의 답이 바뀌었고, 그중 {2}칸 이상 바뀐 문항은 {3}개입니다.{4}', [C.items.length, ch.length, Cmp.gap, big.length, big.isEmpty ? '' : tr(' 이 장면에서 요즘 무엇이 달라졌는지 떠올려 보세요.')])),
          for (final it in big.take(4)) qrow(it),
          if (big.length > 4)
            Align(alignment: Alignment.centerLeft, child: linkBtn(tr('나머지 {0}문항 더 보기', [big.length - 4]), () => popup(context, title: tr('답이 크게 바뀐 문항'), (c, set) => [for (final it in big.skip(4)) qrow(it)]))),
          if (unkCh > 0) muted(tr("'잘 모르겠다'로 바뀌었거나 '잘 모르겠다'에서 답이 생긴 문항이 {0}개 있습니다.", [unkCh])),
        ], gap: 12),
      col([
        h2(tr('다음 검사까지')),
        col([
          Text(tr('1. 지켜볼 것'), style: TextStyle(fontWeight: FontWeight.w700)),
          muted(watch.isEmpty ? tr('큰 변화가 없었습니다. 새 기관, 이사, 동생처럼 환경이 바뀔 때 아이의 반응을 눈여겨봐 주세요.') : tr('{0}. 이 모습이 계속되는지, 특정한 날에만 그런지 지켜봐 주세요.', [watch.join(', ')])),
        ], gap: 2),
        col([
          Text(tr('2. 해 볼 것'), style: TextStyle(fontWeight: FontWeight.w700)),
          muted(top == null ? tr("기질 탭의 '이렇게 말해 보세요' 문장 중 하나를 골라 2주 동안 써 보세요.") : tr("가장 크게 움직인 {0}·{1} 축의 '이렇게 말해 보세요' 문장을 2주 동안 써 보세요.", [top.x.a.hi, top.x.a.lo])),
        ], gap: 2),
        col([
          Text(tr('3. 다시 검사할 때'), style: TextStyle(fontWeight: FontWeight.w700)),
          muted(tr('기질은 천천히 변하므로 3~6개월 뒤가 알맞습니다. 같은 사람이 답해야 변화를 정확히 볼 수 있습니다.')),
        ], gap: 2),
        if (store.demo == null) Tile(tr('다시 검사하기'), icon: 'i_retry', sub: tr('지금 결과가 이전 기록으로 남습니다'), onTap: () => startRetest(context)),
      ], gap: 12),
    ]);
  }
}

/// 요약 화면('root')에서 '자세히 보기'로 들어가고 '이전'으로 돌아오는 묶음. 화면마다 카드 한 장.
class Drill extends StatefulWidget {
  final Map<String, Widget> Function(void Function(String) open) build;
  /// 이 묶음이 놓인 아래 메뉴 번호. 다른 메뉴로 가면 요약으로 되돌린다.
  final int tabIndex;
  const Drill(this.build, {super.key, this.tabIndex = 1});
  @override
  State<Drill> createState() => _DrillState();
}

class _DrillState extends State<Drill> {
  final path = <String>[];
  void open(String k) => setState(() => path.add(k));
  void back() => setState(() => path.removeLast());
  // 다른 메뉴로 가면 요약으로 되돌린다(뒤로 가기가 리포트에 붙잡히지 않게)
  void onTab() {
    if (tab.value != widget.tabIndex && path.isNotEmpty) setState(path.clear);
  }

  @override
  void initState() {
    super.initState();
    tab.addListener(onTab);
  }

  @override
  void dispose() {
    tab.removeListener(onTab);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final pages = widget.build(open);
    while (path.isNotEmpty && !pages.containsKey(path.last)) {
      path.removeLast();
    }
    final key = path.isEmpty ? 'root' : path.last;
    return PopScope(
      canPop: path.isEmpty,
      onPopInvokedWithResult: (did, _) {
        if (!did && path.isNotEmpty) back();
      },
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        if (path.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Align(
              alignment: Alignment.centerLeft,
              child: GestureDetector(
                key: const Key('back'),
                onTap: back,
                child: NineBox(nChip,
                    padding: const EdgeInsets.fromLTRB(12, 7, 16, 7),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      Image.asset('assets/ui/i_arrow_l.webp', width: 18, height: 18),
                      const SizedBox(width: 6),
                      Text(tr('이전'), style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: kFg)),
                    ])),
              ),
            ),
          ),
        Expanded(
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 200),
            transitionBuilder: (c, a) => FadeTransition(opacity: a, child: SlideTransition(position: Tween(begin: const Offset(.06, 0), end: Offset.zero).animate(a), child: c)),
            child: NineBox(nCard, key: ValueKey(key), padding: const EdgeInsets.fromLTRB(20, 18, 20, 18), child: Fit(pages[key]!)),
          ),
        ),
      ]),
    );
  }
}

/// 받침이 있으면 '은', 없으면 '는'
String eun(String n) => !isKo ? '' : _jong(n) ? '은' : '는';

/// 받침이 있으면 '가'(이름 뒤 '이가'가 아니라 '가'), 웹과 같이 '가'로 통일
String ga2(String n) => isKo ? '가' : '';
bool _jong(String n) {
  if (n.isEmpty) return false;
  final c = n.codeUnitAt(n.length - 1);
  return c >= 0xAC00 && c <= 0xD7A3 && (c - 0xAC00) % 28 != 0;
}

/// 검사 정보와 결과 읽는 법(2026-12-02 더보기 탭으로 옮김). 지금 아이·양육자의 결과가 있으면 그 응답 정보도.
void reportInfo(BuildContext context) {
  final kid = store.kid, cur = store.cur, r = fullDone(cur.ans) ? score(cur.ans) : null;
  popup(context, title: tr('검사 정보와 결과 읽는 법'), (c, set) => [
        if (r != null) rich(tr('66문항 · 5점 척도 · 응답 일관성 **{0}** · 잘 모르겠다 {1}문항', [r.cons ?? tr('판단 불가'), r.unk]), style: small),
        muted(
            tr("이 보고서는 {0}가 관찰한 내용을 바탕으로 하므로 평가자의 시선이 반영됩니다. 다른 양육자가 답하면 결과가 달라질 수 있으며, '양육자 비교' 탭에서 나란히 볼 수 있습니다.{1} 점수는 또래와 비교한 순위가 아니라 문항 응답으로 본 아이 안의 경향입니다. 기질에는 좋고 나쁨이 없으며, 이 검사는 의학적 진단이나 발달 평가를 대신하지 않습니다.", [cg(kid.who), r != null && r.cons == tr('낮음') ? tr(' 이번 응답은 비슷한 문항 사이에 답이 엇갈린 경우가 많아, 시간을 두고 다시 검사해 보기를 권합니다.') : ''])),
        muted(tr('막대 가운데 옅은 띠는 균형 구간(40~60)입니다. 끝에 가까울수록 뚜렷합니다.')),
      ]);
}

/// 검사하기(2026-12-02 원더: "다시 검사 대신 검사하기 버튼을 두고, 양육자 선택 후 검사하기 진행"):
/// 누가 답할지 고르면 그 사람의 상태에 맞게 처음 검사 · 이어서 하기 · 다시 검사하기. 결과가 있는 사람은 결과 보기도.
Future<void> testPicker(BuildContext context) {
  final kid = store.kid;
  var sel = kid.who;
  String st(String n) {
    final r = kid.recs[n];
    if (r == null) return '';
    if (fullDone(r.ans)) return score(r.ans).code;
    return r.paid ? '${answered(r.ans)}/${C.items.length}' : '';
  }
  final names = [...kCgl.where((n) => n != kOtherCg), ...kid.recs.keys.where((n) => !kCgl.contains(n))];
  return popup(context, title: tr('누가 답하나요?'), (c, set) {
    final r = kid.recs[sel], done = r != null && fullDone(r.ans), part = r != null && r.paid && !done;
    void go(Future<void> Function(BuildContext) f) {
      Navigator.of(c).pop();
      store.setWho(sel);
      f(context);
    }
    return [
      chips([
        for (final n in names) ChipBtn(st(n).isEmpty ? cg(n) : '${cg(n)} · ${st(n)}', on: n == sel, onTap: () => set(() => sel = n)),
        ChipBtn(tr('{0} (이름 적기)', [cg(kOtherCg)]), onTap: () async {
          final n = await askCgName(c, taken: kid.recs.keys.toSet());
          if (n != null) set(() => sel = n);
        }),
      ]),
      if (!names.contains(sel)) Text(cg(sel), style: const TextStyle(fontWeight: FontWeight.w700)),
      Btn(
          key: const Key('pick-go'),
          done ? tr('다시 검사하기') : part ? tr('검사 이어서 하기 ({0}/{1})', [answered(r.ans), C.items.length]) : tr('광고 보고 무료로 검사 시작'),
          () => go(done ? startRetest : startFull),
          kind: BtnKind.dark),
      if (done && sel != kid.who)
        Center(child: linkBtn(tr('{0}의 결과 보기', [cg(sel)]), () {
          Navigator.of(c).pop();
          store.setWho(sel);
        })),
      Btn(tr('다른 휴대폰으로 초대하기'), () {
        Navigator.of(c).pop();
        inviteCg(context);
      }, kind: BtnKind.ghost),
    ];
  });
}
