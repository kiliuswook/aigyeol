// 홈: 한 화면. 제목 · 아이 고르기(첫째·둘째 … + 아이 추가) · 고른 아이 MBTI 카드(누르면 리포트) · 오늘의 미션과 스티커판.
// 2026-12-03 원더: 버튼·정보 덜어내기, 오늘 탭을 홈과 합침. 성장 발달·육아 스타일은 리포트 탭에서.
// 아이는 홈에서만 고른다. 리포트는 고른 아이로 진행되고 '아이 바꾸기'를 누르면 홈으로 온다.
import '../i18n.dart';
import 'package:flutter/material.dart';
import '../content.dart';
import '../daily.dart';
import '../main.dart';
import '../scoring.dart';
import '../store.dart';
import 'flow.dart';
import 'today.dart' show MissionPane;
import 'kit.dart';
import 'share.dart' show enterCode, openShare;
import 'setup.dart';

class HomeView extends StatelessWidget {
  const HomeView({super.key});

  void newKid(BuildContext context) {
    store.addKid();
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => const SetupScreen()));
  }

  /// 이 아이의 기질·성격 검사를 마쳤는지
  bool done(Kid k) => fullDone(k.cur.ans) && k.cur.paid;

  Widget header() => Row(children: [
        mascot(null, size: 40),
        const SizedBox(width: 10),
        Expanded(child: Text(tr('내 아이의 MBTI'), style: disp(24))),
      ]);

  /// 아이 한 명의 바로 가기: 그 아이를 고르고 해당 탭으로
  void go(String id, int t) {
    store.setKid(id);
    tab.value = t;
  }

  /// 아이 MBTI 카드(2026-12-03 덜어내기): 그림 · 이름 · 유형과 별명. 검사를 마쳤으면 누르면 리포트, 아니면 검사 시작.
  /// 오른쪽 위에 결과 공유(검사 전이면 샘플 리포트) 하나, 이름 줄의 '바꾸기'로 아이 정보.
  Widget kidCard(BuildContext context, Kid k, int i) {
    final r = kidResult(k), fin = done(k);
    final info = [if (k.ageText.isNotEmpty) ageTx(k.ageText) else tr('나이 미입력'), if (k.sex == 'M') tr('남자아이'), if (k.sex == 'F') tr('여자아이')].join(' · ');
    final small = tight(context);
    return GestureDetector(
      key: Key('home-temp-$i'),
      behavior: HitTestBehavior.opaque,
      onTap: () => r != null ? go(k.id, 1) : startFull(context),
      child: NineBox(nCard,
          padding: const EdgeInsets.fromLTRB(14, 10, 12, 12),
          child: Row(children: [
            SizedBox(width: small ? 84 : 112, height: small ? 84 : 112, child: r != null ? hugImg(r.code) : mascot(null, size: small ? 84 : 112)),
            const SizedBox(width: 10),
            Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
              Row(children: [
                Flexible(child: Text(k.label(i), maxLines: 1, overflow: TextOverflow.ellipsis, style: disp(21))),
                linkBtn(tr('바꾸기'), () {
                  store.setKid(k.id);
                  editKid(context);
                }),
              ]),
              Text(info, maxLines: 1, overflow: TextOverflow.ellipsis, style: smallMuted),
              const SizedBox(height: 4),
              if (r != null) ...[
                FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: codeText([for (final x in r.ax) (x.letter, x.a.color)], size: small ? 30 : 36)),
                Text(C.nick[r.code]!, maxLines: 1, overflow: TextOverflow.ellipsis, style: disp(18)),
              ] else
                FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: Text(k.cur.paid ? tr('검사 중 · {0}/{1}', [answered(k.cur.ans), C.items.length]) : tr('MBTI 검사 시작 ›'), maxLines: 1, style: disp(19, color: kAccentInk))),
            ])),
            // 결과 공유는 아이 카드 한 곳에(검사 전이면 같은 자리에 샘플 리포트)
            Align(
              alignment: Alignment.topRight,
              child: InkWell(
                key: Key('home-share-$i'),
                borderRadius: BorderRadius.circular(22),
                onTap: () => fin ? openShare(context, tr('결과 공유')) : showSample(context),
                child: SizedBox(width: 40, height: 40, child: Center(child: Image.asset(fin ? 'assets/ui/i_share.webp' : 'assets/ui/i_doc.webp', width: 22, height: 22, semanticLabel: fin ? tr('결과 공유') : tr('샘플 리포트')))),
              ),
            ),
          ])),
    );
  }

  /// 아이 고르기 한 칸: 작은 그림 + 이름. 고른 아이로 앱 전체(홈 · 리포트)가 진행된다.
  Widget kidPick(Kid k, int i, bool on) {
    final r = kidResult(k);
    return GestureDetector(
      key: Key('home-kid-$i'),
      onTap: () => store.setKid(k.id),
      child: NineBox(on ? nChipOn : nChip,
          padding: const EdgeInsets.fromLTRB(8, 5, 14, 5),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            mascot(r?.code, size: 30),
            const SizedBox(width: 6),
            Text(k.label(i), style: TextStyle(fontSize: 15, fontWeight: on ? FontWeight.w700 : FontWeight.w500, color: on ? kOnAccent : kFg)),
          ])),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ks = store.kids, kid = store.kid;
    final fresh = ks.length <= 1 && kid.name.isEmpty && !kid.cgs.any((e) => e.value.hasAny);
    if (fresh) return welcome(context);
    final idx = ks.indexWhere((k) => k.id == kid.id), cur = idx < 0 ? 0 : idx;
    // 2026-12-03 원더: 오늘 탭을 홈과 합침. 홈 = 아이 고르기 · 아이 MBTI 카드 · 오늘의 미션 · 스티커판
    return Frame(
      top: header(),
      body: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        chipRow([for (var i = 0; i < ks.length; i++) kidPick(ks[i], i, i == cur), ChipBtn(tr('+ 아이 추가'), onTap: () => newKid(context))]),
        const SizedBox(height: 8),
        kidCard(context, kid, cur),
        const SizedBox(height: 8),
        Expanded(child: ListenableBuilder(listenable: daily, builder: (_, _) => MissionPane(kid))),
      ]),
    );
  }

  /// 처음 연 사람: 무엇을 하게 되는지 세 걸음과 시작 버튼
  Widget welcome(BuildContext context) => Frame(
        top: header(),
        body: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Expanded(
            child: NineBox(nCard,
                padding: const EdgeInsets.fromLTRB(18, 14, 18, 16),
                child: Column(children: [
                  Expanded(child: Padding(padding: const EdgeInsets.all(4), child: Image.asset('assets/img/mascot_child.webp', fit: BoxFit.contain))),
                  FittedBox(fit: BoxFit.scaleDown, child: Text.rich(TextSpan(style: disp(27), children: [TextSpan(text: tr('우리 아이 ')), TextSpan(text: 'MBTI', style: TextStyle(color: kAccentInk)), TextSpan(text: tr(', 알아볼까요?'))]))),
                  const SizedBox(height: 4),
                  Wrap(alignment: WrapAlignment.center, spacing: 6, runSpacing: 6, children: [Tag(tr('무료')), Tag(tr('66문항')), Tag(tr('약 10분'))]),
                  const SizedBox(height: 12),
                  SizedBox(width: double.infinity, child: Btn(tr('시작하기'), () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const SetupScreen())), kind: BtnKind.dark)),
                ])),
          ),
          const SizedBox(height: 4),
          // 2026-12-03 덜어내기: 카드 두 장 대신 글자 링크 둘
          Row(children: [
            Expanded(child: Center(child: FittedBox(fit: BoxFit.scaleDown, child: linkBtn(tr('샘플 리포트 먼저 보기'), () => showSample(context))))),
            Expanded(child: Center(child: FittedBox(fit: BoxFit.scaleDown, child: linkBtn(tr('가족에게 초대받았어요'), () => enterCode(context))))),
          ]),
        ]),
      );
}
