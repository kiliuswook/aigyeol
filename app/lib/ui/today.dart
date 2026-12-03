// 오늘의 미션: 부모 칭찬 스티커 미션 + 이번 주 스티커판. 2026-12-03 원더: 오늘 탭을 홈과 합침(홈 아래 칸).
// 약속·일정과 상황 카드 화면은 뺐다(저장된 약속과 예약 알림은 그대로, 상황 카드 팝업 sitPopup 은 형제 궁합에서 씀).
// 문장은 assets/data/daily.json(미리 쓴 글, AI 호출 없음). 기록은 daily.dart.
import '../i18n.dart';
import 'package:flutter/material.dart';
import '../content.dart';
import '../daily.dart';
import '../notify.dart';
import '../store.dart';
import 'kit.dart';

final _reacts = [tr('잘 통했어요'), tr('그냥 그랬어요'), tr('안 통했어요')];
final _wd = [tr('월'), tr('화'), tr('수'), tr('목'), tr('금'), tr('토'), tr('일')];

String _md(DateTime d) => tr('{0}월 {1}일({2})', [d.month, d.day, _wd[d.weekday - 1]]);

/// 고를 스티커 6개: 우리 아이 유형 그림 + 날마다 바뀌는 다른 유형 그림
List<String> _stickers(Kid k) {
  final all = C.nick.keys.toList();
  final own = kidResult(k)?.code;
  final n = missionDay.difference(DateTime(2026, 1, 1)).inDays;
  final out = <String>[?own];
  for (var i = 0; out.length < 6 && i < all.length; i++) {
    final c = all[(n * 5 + i * 3) % all.length];
    if (!out.contains(c)) out.add(c);
  }
  return out;
}

Widget _sticker(String code, {double size = 30}) => mascot(code, size: size);

/// 부모가 스티커를 고르는 칸(2026-11-20 원더: 아이가 아니라 부모가 고른다)
List<Widget> _pickSticker(BuildContext c, Kid k, void Function(String) onPick) => [
      Text(tr('오늘 받을 스티커를 골라 주세요.'), style: body),
      muted(tr('마음에 드는 스티커를 골라 엄마·아빠 스티커판에 붙여요.')),
      Wrap(alignment: WrapAlignment.center, spacing: 10, runSpacing: 10, children: [
        for (final s in _stickers(k))
          GestureDetector(
            key: Key('sticker-$s'),
            onTap: () => onPick(s),
            child: NineBox(nSoft, padding: const EdgeInsets.all(8), child: _sticker(s, size: 72)),
          ),
      ]),
    ];

// ---------------- 오늘의 미션 ----------------
class MissionPane extends StatelessWidget {
  final Kid k;
  const MissionPane(this.k, {super.key});

  Future<void> doIt(BuildContext context) {
    var step = 0, react = 0;
    final memo = TextEditingController();
    return popup(context, title: tr('해 봤어요'), icon: 'i_check', (c, set) {
      if (step == 1) {
        return _pickSticker(c, k, (s) {
          daily.complete(k, sticker: s, react: react, memo: memo.text.trim());
          Navigator.of(c).pop();
          toast(context, tr('스티커 1개를 받았어요. 오늘도 해냈어요!'));
        });
      }
      return [
        Text(tr('{0}의 반응은 어땠나요?', [store.nm]), style: body),
        chips([for (var i = 0; i < 3; i++) ChipBtn(_reacts[i], on: react == i, onTap: () => set(() => react = i))]),
        PaperField(memo, hint: tr('한 줄 메모 (선택) 예: 처음엔 웃기만 했어요'), maxLength: 60),
        Btn(tr('다음: 스티커 고르기'), () => set(() => step = 1), kind: BtnKind.dark),
      ];
    });
  }

  Future<void> log(BuildContext context) => popup(context, title: tr('잘 통한 말 기록'), icon: 'i_doc', (c, set) {
        final g = daily.goodLog(k);
        return [
          if (g.isEmpty) muted(tr('"잘 통했어요"를 고르거나 메모를 남긴 날이 여기에 모여요.')),
          for (final (d, t) in g) Text.rich(TextSpan(style: small, children: [TextSpan(text: '${_md(dparse(d))}  ', style: const TextStyle(color: kMuted)), TextSpan(text: t)])),
        ];
      });

  @override
  Widget build(BuildContext context) {
    // 미션은 매일 오전 9시에 바뀐다(9시 전에는 어제 미션)
    final t0 = missionDay;
    final (_, m) = daily.mission(k, t0);
    final rec = daily.peek(k, t0);
    final done = rec?.done ?? false;
    final pole = daily.mission(k, t0).$1.substring(0, 1);
    final mon = t0.subtract(Duration(days: t0.weekday - 1));
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Expanded(
        child: NineBox(nCard,
            padding: const EdgeInsets.fromLTRB(18, 12, 18, 14),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              // 홈 아래 칸이라 자리가 좁을 수 있다: 버튼 줄만 고정하고 나머지(분류·미션 글)는 칸에 맞춰 줄인다
              Expanded(
                  child: Fit(
                      Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                        Row(children: [
                          Tag(m.k),
                          const SizedBox(width: 8),
                          Expanded(child: Text(pole == 'X' ? tr('{0}에게', [store.nm]) : tr('{0} {1}에게', [poleName(pole), store.nm]), maxLines: 1, overflow: TextOverflow.ellipsis, style: smallMuted)),
                        ]),
                        const SizedBox(height: 6),
                        Text(m.t, style: disp(tight(context) ? 20 : 23)),
                        SizedBox(height: tight(context) ? 4 : 8),
                        Text(m.w, style: smallMuted),
                      ]),
                      align: Alignment.centerLeft)),
              const SizedBox(height: 8),
              if (done)
                Row(children: [
                  _sticker(rec!.st, size: 44),
                  const SizedBox(width: 10),
                  Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                    Text(tr('오늘 스티커를 받았어요'), style: disp(20)),
                    if (rec.r >= 0) Text(_reacts[rec.r] + (rec.memo.isNotEmpty ? ' · ${rec.memo}' : ''), maxLines: 1, overflow: TextOverflow.ellipsis, style: smallMuted),
                  ])),
                  linkBtn(tr('취소'), () => daily.undo(k)),
                ])
              else
                Row(children: [
                  Expanded(flex: 2, child: Btn(tr('다른 미션'), () => daily.swap(k), kind: BtnKind.ghost, dense: true)),
                  const SizedBox(width: 8),
                  Expanded(flex: 3, child: Btn(tr('해 봤어요'), () => doIt(context), kind: BtnKind.dark, dense: true)),
                ]),
            ])),
      ),
      const SizedBox(height: 8),
      // 이번 주 스티커판(누르면 잘 통한 말 기록)
      GestureDetector(
        key: const Key('sticker-board'),
        behavior: HitTestBehavior.opaque,
        onTap: () => log(context),
        child: NineBox(nSoft,
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Row(children: [
              Expanded(child: Text(tr('엄마·아빠 스티커판'), style: disp(19))),
              // 연속 기록을 크게(2026-11-28)
              Flexible(child: FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerRight, child: Text(tr('연속 {0}일 · 이번 달 {1}개', [daily.streak(k), daily.stickers(k, from: DateTime(t0.year, t0.month))]), maxLines: 1, style: disp(17, color: kAccentInk)))),
            ]),
            const SizedBox(height: 4),
            Row(children: [
              for (var i = 0; i < 7; i++)
                Expanded(child: () {
                  final d = mon.add(Duration(days: i));
                  final s = daily.peek(k, d);
                  final isToday = d == t0;
                  return Column(mainAxisSize: MainAxisSize.min, children: [
                    Text(_wd[i], style: TextStyle(fontSize: 12, fontWeight: isToday ? FontWeight.w700 : FontWeight.w400, color: isToday ? kAccentInk : kMuted)),
                    SizedBox(
                        width: tight(context) ? 34 : 44, height: tight(context) ? 34 : 44,
                        child: s?.done ?? false
                            ? _sticker(s!.st, size: tight(context) ? 34 : 44)
                            : Padding(padding: const EdgeInsets.all(6), child: Image.asset(isToday ? 'assets/ui/dot_ring_blue.webp' : 'assets/ui/dot_ring.webp', fit: BoxFit.contain))),
                  ]);
                }()),
            ]),
          ]))),
    ]);
  }
}

/// 푸시 알림 설정(더보기 > 푸시 알림, 오늘 탭 > 알림 설정): 세 가지를 따로 켜고 끈다
Future<void> alarmPopup(BuildContext context) => popup(context, title: tr('푸시 알림'), icon: 'i_bulb', (c, set) {
      Future<void> toggle(void Function() change) async {
        final was = daily.anyAlarm;
        change();
        set(() {});
        // 처음 켜는 것이면 휴대폰 알림 권한을 묻는다
        if (!was && daily.anyAlarm) {
          final ok = await notify.ask();
          if (!ok && c.mounted) toast(c, tr('휴대폰 설정에서 이 앱의 알림을 허용해 주세요'));
        }
      }

      Widget row(String t, String sub, bool v, void Function(bool) on) => NineBox(nCard,
          padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
          child: Row(children: [
            Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
              Text(t, style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700, color: kFg)),
              Text(sub, style: const TextStyle(fontSize: 12.5, color: kMuted)),
            ])),
            Switch(value: v, activeThumbColor: kAccentInk, onChanged: (x) => toggle(() => on(x))),
          ]));

      return [
        if (!notify.supported) muted(tr('푸시 알림은 앱에서 받을 수 있어요.')),
        row(tr('오늘의 미션'), tr('매일 오전 9시, 새 미션이 나올 때'), daily.alarm, (x) => daily.setAlarm(mission: x)),
        row(tr('저녁 확인'), tr('오후 8:30, 그날 미션을 안 했을 때만'), daily.eve, (x) => daily.setAlarm(evening: x)),
        // 약속·일정 화면은 뺐지만(2026-12-03) 이미 적어 둔 약속이 있으면 그 알림을 끌 수 있게 남긴다
        if (store.kids.any((k) => daily.plansOf(k).isNotEmpty)) row(tr('약속·일정'), tr('하루 전, 1시간 전 (시간을 안 정했으면 전날 저녁·당일 아침)'), daily.planAlarm, (x) => daily.setAlarm(plan: x)),
      ];
    });

Future<void> sitPopup(BuildContext context, Kid k, Situation s) {
  final r = kidResult(k);
  final ax = C.axes.firstWhere((a) => a.id == s.ax);
  final mine = r?.ax.firstWhere((x) => x.a.id == s.ax).letter;
  final order = mine == null ? [ax.h, ax.l] : [mine, mine == ax.h ? ax.l : ax.h];
  Widget block(String l, bool own) {
    final t = s.by[l]!;
    return NineBox(own ? nPink : nSoft,
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
        child: col([
          Text(own ? tr('{0} {1}에게', [poleName(l), store.nm]) : mine == null ? tr('{0} 아이라면', [poleName(l)]) : tr('{0} 아이라면 (참고)', [poleName(l)]), style: disp(19)),
          Text.rich(TextSpan(style: small, children: [TextSpan(text: tr('이렇게 말해 보세요  '), style: TextStyle(fontWeight: FontWeight.w700, color: kAccentInk)), TextSpan(text: t.say)])),
          Text.rich(TextSpan(style: small, children: [TextSpan(text: tr('이렇게 해 보세요  '), style: TextStyle(fontWeight: FontWeight.w700, color: kAccentInk)), TextSpan(text: t.act)])),
          Text.rich(TextSpan(style: small, children: [TextSpan(text: tr('이런 말은 피해 주세요  '), style: TextStyle(fontWeight: FontWeight.w700, color: Color(0xFFB4533C))), TextSpan(text: t.no)])),
        ], gap: 6));
  }

  return popup(context, title: s.t, icon: 'i_chat', (c, set) => [
        Text(s.p, style: body),
        for (var i = 0; i < order.length; i++) block(order[i], mine != null && i == 0),
        muted(tr('{0}·{1} 성향에 따라 달라지는 상황이에요. 양육 참고용이며 전문 상담을 대신하지 않습니다.', [ax.hi, ax.lo])),
      ]);
}
