// 더보기(설정): 같은 모양의 줄 한 묶음(아이콘 · 이름 · 지금 값 · 화살표). 설명은 줄을 눌러 가운데 팝업에서 본다. 한 화면.
// 2026-11-29 단순하게: 홈에도 있는 양육자 초대·결과 공유 칸, 줄마다 달린 설명, 묶음 제목, 아래 안내 문단을 뺐다.
import '../i18n.dart';
import 'package:flutter/material.dart';
import '../ads.dart';
import '../main.dart';
import '../store.dart';
import '../sync.dart';
import 'account.dart';
import 'kit.dart';
import 'share.dart';
import 'today.dart' show alarmPopup;
import '../daily.dart';
import '../dev.dart';
import '../par.dart';
import '../content.dart';
import '../notify.dart';
import 'pay.dart';
import '../upgrade.dart';
import 'package:flutter/foundation.dart' show defaultTargetPlatform, TargetPlatform;
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import 'links.dart';
import 'report.dart' show reportInfo;

/// 언어 고르기. 처음에는 휴대폰 언어를 따른다.
Future<void> langPopup(BuildContext context) => popup(context, title: langCode == 'en' ? 'Language' : '${tr('언어')} · Language', (c, set) => [
      chips([
        ChipBtn(tr('휴대폰 언어 따르기'), on: langPick.isEmpty, onTap: () => _pick(c, '')),
        for (final e in kLangs.entries) ChipBtn(e.value, on: langPick == e.key, onTap: () => _pick(c, e.key)),
      ]),
    ]);

Future<void> _pick(BuildContext c, String code) async {
  Navigator.of(c).pop();
  await setLang(code, () async {
    await Future.wait([loadContent(), loadDaily(), loadDev(), loadPar()]);
  });
  // 알림 문구도 새 언어로 다시 건다
  await notify.reschedule();
}

class MoreView extends StatelessWidget {
  const MoreView({super.key});

  Future<void> reset(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(tr('{0}의 기록을 지울까요?', [store.nm])),
        content: Text(tr('이 아이의 검사 답과 검사 기록이 이 휴대폰에서 모두 지워집니다. 되돌릴 수 없어요.')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: Text(tr('취소'))),
          TextButton(onPressed: () => Navigator.pop(c, true), child: Text(tr('지우기'), style: TextStyle(color: Color(0xFFC0392B)))),
        ],
      ),
    );
    if (ok == true) {
      store.resetKid();
      tab.value = 0;
    }
  }

  /// 앱 정보: 버전 · 검사 정보와 읽는 법 · 앱 평가하기 · 개인정보처리방침 · 만든 사람(2026-12-03 네 줄을 하나로)
  Future<void> about(BuildContext context, String? ver) => popup(context, title: tr('앱 정보'), (c, set) {
        Widget row(String k, String t, VoidCallback f) => navRow(t, '', () {
              Navigator.of(c).pop();
              f();
            }, key: Key(k));
        return [
          if (ver != null) Text('${tr('내 아이의 MBTI')} $ver', style: body),
          col([
            row('about-info', tr('검사 정보와 읽는 법'), () => reportInfo(context)),
            row('about-rate', tr('앱 평가하기'), upgrade.openStore),
            row('about-privacy', tr('개인정보처리방침'), openPrivacy),
          ], gap: 0),
          priceNote(),
          muted(tr('양육 참고용이며 의학적 진단이 아닙니다. 검사는 광고를 보고 무료로 이용합니다.')),
          Row(children: [
            Image.asset('assets/img/wonderwheel.png', height: 30, errorBuilder: (_, _, _) => const SizedBox()),
            const SizedBox(width: 8),
            Flexible(child: Text('${tr('만든 사람')} ${tr('원더휠 WonderWheel')}', style: smallMuted)),
          ]),
        ];
      });

  /// 가족: 초대하기 · 초대 코드 넣기(2026-12-03 두 줄을 하나로)
  Future<void> family(BuildContext context) => popup(context, title: tr('가족'), icon: 'i_heart', (c, set) => [
        muted(tr('같은 아이를 함께 키우는 가족과 결과를 나눠 봐요.')),
        Btn(key: const Key('fam-invite'), tr('가족 초대'), () {
          Navigator.of(c).pop();
          inviteCg(context);
        }, kind: BtnKind.dark),
        Btn(key: const Key('fam-code'), tr('초대 코드 입력'), () {
          Navigator.of(c).pop();
          enterCode(context);
        }, kind: BtnKind.ghost),
      ]);

  @override
  Widget build(BuildContext context) {
    final items = const ShareActions().items(context);
    // 결과 공유는 홈 아이 카드에 있어 여기서는 빼고, 앱 추천만 둔다
    ShareItem? item(String t) => items.where((x) => x.title == t).firstOrNull;
    final rec = item(tr('앱 추천'));
    return Frame(
      top: tabTitle(tr('더보기')),
      body: Fit(ListenableBuilder(
          listenable: Listenable.merge([sync, daily]),
          builder: (context, _) => FutureBuilder<(bool, String?)>(
              future: _info,
              builder: (context, snap) {
                final adOpt = snap.data?.$1 ?? false, ver = snap.data?.$2;
                final rows = <Widget>[
                  SetRow(tr('내 계정'), 'i_lock',
                      value: !sync.signedIn ? tr('로그인') : !sync.verified ? tr('메일 인증이 남았어요') : sync.email,
                      onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const AccountScreen()))),
                  if (notify.supported) SetRow(tr('푸시 알림'), 'i_bulb', value: daily.anyAlarm ? tr('켜짐') : tr('꺼짐'), onTap: () => alarmPopup(context)),
                  // 다른 언어로 잘못 바뀌어도 찾을 수 있게 영어 이름을 함께 적는다
                  SetRow(langCode == 'en' ? 'Language' : '${tr('언어')} · Language', 'i_chat', value: kLangs[langCode], onTap: () => langPopup(context)),
                  // 2026-12-03 덜어내기: 가족 초대·초대 코드 입력 → '가족' 한 줄, 검사 정보·평가·방침·앱 정보 → '앱 정보' 한 줄
                  SetRow(tr('가족'), 'i_heart', onTap: () => family(context)),
                  if (rec != null) SetRow(rec.title, 'i_share', onTap: rec.onTap),
                  // 유럽·영국 등 광고 동의가 필요한 곳에서만 보인다
                  if (adOpt) SetRow(tr('광고 개인정보 설정'), 'i_lock', onTap: ads.showPrivacyOptions),
                  SetRow(tr('앱 정보'), 'i_doc', value: ver, onTap: () => about(context, ver)),
                ];
                return NineBox(nCard,
                    padding: const EdgeInsets.fromLTRB(16, 5, 14, 6),
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                      for (var i = 0; i < rows.length; i++) ...[if (i > 0) Container(height: 1, color: kLine), rows[i]],
                    ]));
              }))),
      // 위험한 동작은 맨 아래 작게, 그 아래 원더휠의 다른 앱(작은 한 줄)
      foot: [
        Center(
            child: GestureDetector(
                key: const Key('more-reset'),
                behavior: HitTestBehavior.opaque,
                onTap: () => reset(context),
                child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    child: FittedBox(fit: BoxFit.scaleDown, child: Text(tr('{0}의 기록 지우기', [store.nm]), maxLines: 1, style: smallMuted.copyWith(decoration: TextDecoration.underline)))))),
        const NyamPromo(),
      ],
    );
  }
}

/// 광고 동의 설정이 필요한 곳인지 · 앱 버전. 한 번만 읽는다(그릴 때마다 다시 읽지 않게).
final Future<(bool, String?)> _info = () async {
  var ad = false;
  String? ver;
  try {
    ad = await ads.privacyOptionsRequired();
  } catch (_) {}
  try {
    ver = (await PackageInfo.fromPlatform()).version;
  } catch (_) {}
  return (ad, ver);
}();

/// 설정 한 줄: 아이콘 · 이름 · 지금 값 · 화살표. 글자가 길면 칸에 맞춰 줄어든다(잘리지 않게).
class SetRow extends StatelessWidget {
  final String title, icon;
  final String? value;
  final VoidCallback? onTap;
  const SetRow(this.title, this.icon, {super.key, this.value, this.onTap});
  @override
  Widget build(BuildContext context) => GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: SizedBox(
            height: 40,
            child: Row(children: [
              Image.asset('assets/ui/$icon.webp', width: 22, height: 22),
              const SizedBox(width: 12),
              Expanded(
                  flex: 3,
                  child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(title, maxLines: 1, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500, color: kFg)))),
              if (value != null && value!.isNotEmpty) ...[
                const SizedBox(width: 10),
                Expanded(
                    flex: 2,
                    child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerRight,
                        child: Text(value!, maxLines: 1, style: const TextStyle(fontSize: 13.5, color: kMuted)))),
              ],
              const SizedBox(width: 8),
              Image.asset('assets/ui/i_tri.webp', width: 12, height: 12),
            ])),
      );
}

/// 원더휠의 다른 앱 '냠냠 미로' 홍보 카드. 안드로이드는 구글 플레이, 아이폰·아이패드는 앱스토어로 연결.
/// 웹은 브라우저가 아이폰·맥이면 앱스토어, 아니면 구글 플레이.
const kNyamPlayId = 'com.wonderwheel.nyamnyammaze';
const kNyamAppStoreId = '6836493972';

String nyamStoreUrl() {
  final apple = defaultTargetPlatform == TargetPlatform.iOS || defaultTargetPlatform == TargetPlatform.macOS;
  return apple
      ? 'https://apps.apple.com/app/id$kNyamAppStoreId'
      : 'https://play.google.com/store/apps/details?id=$kNyamPlayId';
}

class NyamPromo extends StatelessWidget {
  const NyamPromo({super.key});
  @override
  Widget build(BuildContext context) {
    // const 위젯이라 언어를 바꿔도 다시 그려지지 않던 것: 언어(Locale)에 기대게 해서 언어가 바뀌면 다시 그린다
    Localizations.localeOf(context);
    return GestureDetector(
        key: const Key('promo-nyam'),
        behavior: HitTestBehavior.opaque,
        onTap: () => launchUrl(Uri.parse(nyamStoreUrl()), mode: LaunchMode.externalApplication),
        child: NineBox(nSoft,
            padding: const EdgeInsets.fromLTRB(10, 6, 12, 7),
            child: Row(children: [
              ClipRRect(borderRadius: BorderRadius.circular(8), child: Image.asset('assets/img/promo_nyamnyam.webp', width: 30, height: 30)),
              const SizedBox(width: 10),
              Expanded(
                  child: col([
                Text(tr('냠냠 미로'), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: kFg, height: 1.2)),
                Text(tr('원더휠의 다른 앱'), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11.5, color: kMuted, height: 1.2)),
              ], gap: 1)),
              const SizedBox(width: 8),
              Text(tr('받기'), style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: kAccentInk)),
            ])),
      );
  }
}
