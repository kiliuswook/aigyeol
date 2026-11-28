// 한 문항씩 답하기: 한 화면에 문항과 선택지가 모두 보인다. 고르면 짧은 선택 연출(약 0.4초) 뒤 다음 문항.
// 다시 검사할 때는 선택지 옆에 지난번 내 답과 다른 양육자의 답을 보여 준다.
import '../i18n.dart';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../ads.dart';
import '../content.dart';
import '../main.dart';
import '../scoring.dart';
import '../sync.dart';
import '../stats.dart';
import '../store.dart';
import 'kit.dart';
import 'account.dart';
import 'report.dart' show eun;
import 'share.dart';

class TestScreen extends StatefulWidget {
  const TestScreen({super.key});
  @override
  State<TestScreen> createState() => _TestScreenState();
}

class _TestScreenState extends State<TestScreen> with SingleTickerProviderStateMixin {
  late final List<Item> list;
  int i = 0;

  /// 고른 답 연출: 고른 칸이 살짝 커졌다 돌아오고 체크가 뜨며, 나머지는 흐려진다. 끝나면 다음 문항.
  late final _fx = AnimationController(vsync: this, duration: const Duration(milliseconds: 420));
  int? _picked;

  @override
  void initState() {
    super.initState();
    final left = C.items.where((x) => store.cur.ans[x.id] == null).toList();
    list = left.isEmpty ? List.of(C.items) : left;
    // 검사 중에는 앱 오프닝 광고로 끊지 않는다
    ads.hold(true);
  }

  /// 구간 쉼표(2026-11-28): 네 번에 나눠 1/4 지점마다 짧게 보여 준다. 값은 몇 번째 구간이 끝났는지(1~3).
  int? _rest;
  static const _secPerItem = 9; // 한 문항 평균 약 9초(66문항 약 10분)

  bool get re => store.cur.prev?.ans != null;

  @override
  void dispose() {
    ads.hold(false);
    _fx.dispose();
    super.dispose();
  }

  // 고른 뒤 다음 문항이 뜰 때까지(쉼표 카드 포함) 다른 칸을 눌러도 무시한다. 빨리 여러 번 눌러 문항을 건너뛰지 않게
  bool _busy = false;

  Future<void> pick(int a) async {
    if (_busy || _fx.isAnimating || _rest != null) return;
    _busy = true;
    store.answer(list[i], a);
    setState(() => _picked = a);
    await _fx.forward(from: 0);
    if (!mounted) return;
    _picked = null;
    _fx.value = 0;
    await next();
    _busy = false;
  }

  Future<void> next() async {
    if (i < list.length - 1) {
      final n = list.length, done = i + 1;
      // 문항이 많을 때(20개 이상)만 1/4·2/4·3/4 지점에서 한 번씩 쉼표를 보여 준다
      final q = n >= 20 ? [for (var k = 1; k <= 3; k++) (n * k / 4).round()].indexOf(done) : -1;
      if (q >= 0) {
        setState(() => _rest = q + 1);
        await Future.delayed(const Duration(milliseconds: 1300));
        if (!mounted) return;
        setState(() => _rest = null);
      }
      setState(() => i++);
    } else {
      stats.submitPending();
      tab.value = 1;
      final full = fullDone(store.cur.ans);
      // 결과가 나오면 공개 화면을 거쳐 리포트로 간다(다 답하지 않았으면 바로 리포트)
      if (full) {
        ads.quietFor(const Duration(minutes: 2));
        Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const RevealScreen()));
      } else {
        Navigator.of(context).pop();
      }
    }
  }

  /// 축마다 그 축 이야기를 하는 아이 그림을 질문 위에 둔다(성격 문항은 마스코트)
  static const _axKid = {'A': 'ENFP', 'B': 'INFJ', 'C': 'ESFP', 'D': 'ISTJ'};

  Widget restCard(int q, int left) => Fit(
      key: ValueKey('rest$q'),
      align: Alignment.center,
      col([
        Center(child: mascot(['ESFJ', 'INTP', 'ESTP'][q - 1], size: 150)),
        Center(child: Text(tr('{0}/4 끝났어요', [q]), style: disp(30))),
        Center(child: Text(tr('약 {0}분 남았어요', [math.max(1, (left * _secPerItem / 60).ceil())]), style: smallMuted)),
      ], gap: 10));

  void help() => popup(context, title: tr('답하기 애매할 때'), (c, set) => [
        Text(tr("'보통이다'는 그럴 때도 있고 아닐 때도 있다는 뜻입니다. 예시와 꼭 같지 않아도 비슷한 모습이면 됩니다."), style: small),
        Text(tr("떠오르는 장면이 없으면 '잘 모르겠다'를 골라 주세요. 그 문항은 점수에 넣지 않고 비슷한 다른 문항으로 판단합니다."), style: small),
        if (re) Text(tr('다시 검사 중에는 선택지 옆에 지난번 나({0})와 다른 양육자가 고른 답이 보입니다. 지난 답에 맞추지 말고 요즘 모습대로 골라 주세요.', [store.cur.prev!.date]), style: small),
        Btn(tr('확인'), () => Navigator.of(c).pop(), kind: BtnKind.ghost),
      ]);

  @override
  Widget build(BuildContext context) {
    final it = list[i], n = list.length, cur = store.cur, kid = store.kid;
    final others = re ? kid.cgs.where((e) => e.key != kid.who && e.value.ans[it.id] != null).toList() : <MapEntry<String, Rec>>[];
    List<String> marks(int k) => [
          if (re && cur.prev!.ans![it.id] == k) tr('지난번 나'),
          for (final o in others) if (o.value.ans[it.id] == k) o.key,
        ];
    Widget opt(int k, String label) {
      final sel = cur.ans[it.id] == k, unk = k == 0, m = marks(k), hit = _picked == k;
      final box = GestureDetector(
        onTap: () => pick(k),
        child: NineBox(sel ? nOptSel : unk ? nOptUnk : nOpt,
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
            child: Row(children: [
              Container(
                width: 28, height: 28,
                decoration: const BoxDecoration(image: DecorationImage(image: AssetImage('assets/ui/dot_ring.webp'), fit: BoxFit.fill)),
                child: Center(child: Text(unk ? '?' : '$k', style: disp(15))),
              ),
              const SizedBox(width: 12),
              Expanded(child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 15.5, fontWeight: sel ? FontWeight.w700 : FontWeight.w500, color: unk ? kMuted : kFg))),
              for (final x in m) Padding(padding: const EdgeInsets.only(left: 4), child: Tag(x)),
              if (hit)
                FadeTransition(
                  opacity: CurvedAnimation(parent: _fx, curve: const Interval(0, .4)),
                  child: Padding(padding: const EdgeInsets.only(left: 6), child: Image.asset('assets/ui/i_check.webp', width: 22, height: 22)),
                ),
            ])),
      );
      if (_picked == null) return box;
      // 고른 칸: 1 → 1.05 → 1 로 톡 튀기, 나머지 칸: 흐리게
      return AnimatedBuilder(
        animation: _fx,
        builder: (_, child) => hit
            ? Transform.scale(scale: 1 + .05 * math.sin(math.pi * math.min(1, _fx.value / .6)), child: child)
            : Opacity(opacity: 1 - .55 * math.min(1, _fx.value / .3), child: child),
        child: box,
      );
    }

    return Scaffold(
      body: SafeArea(
        child: Frame(
          top: Row(children: [
            InkWell(
              borderRadius: BorderRadius.circular(22),
              onTap: () => Navigator.of(context).pop(),
              child: SizedBox(width: 40, height: 44, child: Center(child: Image.asset('assets/ui/i_close.webp', width: 22, height: 22))),
            ),
            Expanded(child: ProgressBar(i / n)),
            SizedBox(width: 64, child: Text('${i + 1} / $n', textAlign: TextAlign.right, style: smallMuted)),
          ]),
          body: AnimatedSwitcher(
            duration: const Duration(milliseconds: 180),
            child: _rest != null ? restCard(_rest!, n - i - 1) : Fit(
                key: ValueKey(it.id),
                align: Alignment.center,
                col([
                  Center(child: mascot(_axKid[it.ax], size: 76)),
                  muted(tr('{0}최근 한 달간 {1}의 모습 · {2} 답함', [re ? tr('다시 검사 · ') : '', store.nm, cg(kid.who)])),
                  Text(it.t, style: disp(25, w: FontWeight.w700)),
                  Note(rich(tr('**예** {0}', [it.ex]), style: small)),
                ], gap: 12)),
          ),
          foot: [
            for (var k = 1; k <= 5; k++) opt(k, C.opt[k - 1]),
            opt(0, tr('잘 모르겠다')),
            Row(children: [
              linkBtn(tr('← 이전 문항'), i == 0 || _picked != null || _rest != null ? () {} : () => setState(() => i--)),
              const Spacer(),
              linkBtn(tr('답하기 애매할 때'), help),
            ]),
          ],
        ),
      ),
    );
  }
}


/// 결과 공개(2026-11-28): 검사를 다 마치면 리포트 전에 한 화면으로 결과를 보여 준다.
/// 아이가 자기 유형 글자를 끌어안은 큰 그림 · 별명 · 한 줄 설명 · 리포트 보기 · 결과 카드 공유 · (로그인 전이면) 기록 지키기.
class RevealScreen extends StatelessWidget {
  const RevealScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final r = score(store.cur.ans);
    return Scaffold(
      body: SafeArea(
        child: Frame(
          body: Fit(
              align: Alignment.center,
              col([
                Center(child: eyebrow(tr('{0}의 결과가 나왔어요', [store.nm]))),
                Center(child: hugImg(r.code, size: 250)),
                Center(child: Text(C.nick[r.code]!, textAlign: TextAlign.center, style: disp(28))),
                Text(tr('{0}{1} {2}', [store.nm, eun(store.nm), oneLine(r)]), textAlign: TextAlign.center, style: small),
              ], gap: 10)),
          foot: [
            Btn(tr('리포트 보기'), () => Navigator.of(context).pop()),
            Btn(tr('결과 카드 공유'), () => shareResult(context), kind: BtnKind.ghost),
            if (!sync.signedIn)
              Center(child: linkBtn(tr('기록 지키기 · 메일로 로그인'), () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const AccountScreen())))),
          ],
        ),
      ),
    );
  }
}
