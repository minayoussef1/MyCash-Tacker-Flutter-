
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/logic/commit_logic.dart';
import '../core/logic/debt_logic.dart';
import '../core/logic/finance.dart';
import '../core/logic/daily_questions.dart';
import '../core/logic/plan_logic.dart';
import '../core/models/cats.dart';
import '../core/models/models.dart';
import '../core/state/app_state.dart';
import '../core/theme/app_scope.dart';
import '../core/theme/palette.dart';
import '../core/util/memo.dart';
import '../core/util/format.dart';
import '../core/theme/app_icons.dart';
import 'ios_feedback.dart';
import 'ios_list.dart';
import 'kit.dart';
import 'voice_memory_screen.dart';
import 'add_screen.dart';
import 'today_actions.dart';
import 'today_card.dart';
import 'reminders_screen.dart';
import '../core/theme/tokens.dart';



/// سحب لتحت للتحديث (178): البيانات محلية ومباشرة، فده بيورّي سبينر آيفون
/// وبيستنى لحظة والبروفايدر بيعيد الرسم لوحده لو في جديد.
Future<void> _homeRefresh() =>
    Future<void>.delayed(const Duration(milliseconds: 600));


final _homePeriod = Memo<List<Tx>>();

class HomeScreen extends ConsumerWidget {
  final ValueChanged<int> onGo;

  /// (244) لو محدد: الشاشة بتبني الشكل ده بدل المختار. ده اللي بيستخدمه
  /// المصغّر في شاشة المظهر — يعني المصغّر هو الشاشة نفسها مش رسمة.
  const HomeScreen({super.key, required this.onGo});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final a = AppScope.of(context);
    final t = a.tr.t;
    final p = a.pal;
    final d = ref.watch(appProvider);
    final s = d.settings;
    final cur = s.cur;
    final now = DateTime.now();

    final per = periodOf(s.startDay, now);
    // (289) فلترة الشهر بتتحسب مرة لكل (هوية الحركات + الفترة) بدل كل بناء.
    final L = _homePeriod.of((d.tx, per.si, per.ei), () => [
          for (final x in d.tx)
            if (x.date.compareTo(per.si) >= 0 && x.date.compareTo(per.ei) <= 0) x
        ]);
    final sm = sumsOf(L);
    final plan = PlanData.from(d.rest);
    final unpaid = [for (final b in plan.bills) if (!billPaid(b, L)) b];
    final billsDue = unpaid.fold<num>(0, (v, b) => v + b.amt) +
        gamDueNow(CommitData.from(d.rest).gams, d.tx, now);
    final debtOut = sumRem(openOf('borrow', d.tx));
    final left = daysLeftIn(per, now);
    // (379) الرصيد في الهيدر تحت التاريخ: رقم تاني غير «المتاح»، ومكانه هنا
    // زي الموك. بيحترم العين زي أي رقم.
    final total = totalBalance(d, sm);
    String money(num v) => '${fmtNum(v.round())} $cur'.trim();
    final availNow = sm.bal - debtOut - billsDue;

    // (242) البلوكات كل واحد widget لوحده، والجسم بيتجمّع منهم حسب الشكل المختار.
    // (mock) الهيدر: اتشالت صورة البروفايل وزرار التراجع بقرار مينا،
    // والجرس فاضل لحد ما يقرر.
    final header = Row(
      key: const ValueKey('home-header'),
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${now.hour < 12 ? t('greet_morning') : t('greet_hello')}${a.tr.isAr ? '، ' : ', '}'
                '${s.name.isEmpty ? t('friend') : s.name}',
                style: TextStyle(
                    fontSize: Fs.title, fontWeight: FontWeight.w800, color: p.text),
              ),
              Text(longDate(now, s.lang),
                  style: TextStyle(fontSize: Fs.p11_5, color: p.mut)),
              const SizedBox(height: 2),
              Row(
                children: [
                  Text(
                      '${t('balance_line')} ${s.hide ? '••••' : money(total)}',
                      style: TextStyle(
                          fontSize: Fs.small,
                          fontWeight: FontWeight.w700,
                          color: p.text)),
                  if (homeProposalPreview == 12) ...[
                    const SizedBox(width: Sp.x4),
                    chev(context, size: 12),
                  ],
                ],
              ),
              if (homeProposalPreview == 10)
                Padding(
                  padding: const EdgeInsets.only(top: Sp.x2),
                  child: Text(_walletsLine,
                      maxLines: 1,
                      style: TextStyle(fontSize: Fs.p10_5, color: p.mut)),
                ),
            ],
          ),
        ),
        Row(mainAxisSize: MainAxisSize.min, children: [
          // (378) العين بقت في الهيدر جنب التحية زي الموك، مش جوّه الكارت.
          _EyeCircle(
              hidden: s.hide,
              onTap: () => ref.read(appProvider.notifier).setHide(!s.hide)),
          const SizedBox(width: 8),
          const BellButton(),
        ]),
      ],
    );



    // (243) الشكل ٢٣: أربع بطاقات أرقام فوق بدل الهيرو — نفس الأرقام





    // (379) الرئيسية عن النهارده: الرقم اليومي، حركات النهارده، وسطر الشهر.
    final (daily, dailyState) = dailyAllowance(availNow, left);
    final todayTx = [
      for (final x in L)
        if (x.date == isoDay(now)) x
    ]..sort((x, y) => x.t.compareTo(y.t));
    final spentToday = todayTx.fold<num>(
        0, (v, x) => v + (x.type == 'expense' ? (baseOrNull(x) ?? x.amt) : 0));
    // (379) الوقت من مساعد واحد: t بالملي ثانية، مش دقايق من نص الليل.
    String hhmm(int ms) => clockLabel(ms, ar: a.tr.isAr);

    final todayCard = TodayCard(
      daily: daily,
      state: dailyState,
      spentToday: spentToday,
      available: availNow,
      cur: cur,
      hidden: s.hide,
      runway: runwayDays(availNow, avgDailySpend(d.tx, now)),
    );
    final entriesBlock = TodayEntries(
      entries: [
        for (final x in todayTx)
          TodayEntry(
            id: x.id,
            title: x.note.isNotEmpty
                ? x.note
                : (x.payee.isNotEmpty ? x.payee : x.cat),
            time: hhmm(x.t),
            amount: baseOrNull(x) ?? x.amt,
          )
      ],
      cur: cur,
      hidden: s.hide,
    );
    final monthLine = sm.income <= 0
        ? null
        : Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(children: [
                Text(t('today_month'),
                    style: TextStyle(fontSize: Fs.small, color: p.mut)),
                const Spacer(),
                Text(
                    '${s.hide ? '••••' : fmtNum(sm.expense.round())} '
                    '${t('today_of')} '
                    '${s.hide ? '••••' : fmtNum(sm.income.round())}',
                    style: TextStyle(
                        fontSize: Fs.small,
                        fontWeight: FontWeight.w600,
                        color: p.text)),
              ]),
              const SizedBox(height: Sp.x6),
              ClipRRect(
                borderRadius: BorderRadius.circular(2),
                child: LinearProgressIndicator(
                  value: (sm.expense / sm.income).clamp(0.0, 1.0).toDouble(),
                  minHeight: 3,
                  backgroundColor: p.line,
                  valueColor: AlwaysStoppedAnimation<Color>(a.acc[0]),
                ),
              ),
            ],
          );

    // (276) البلوكات بتتبني كسولة واحدة واحدة مع السكرول، مش القايمة كلها مرة واحدة
    final blocks = _blocks(
      header: header,
      card: todayCard,
      entries: entriesBlock,
    );

    // (383) شرائح المحافظ بقت جزء من الرئيسية المسلّمة، مش معاينة: بتترسم
    // بعد الكارت الأزرق على طول، وبس لو فيه محافظ عند المستخدم.
    if (d.wallets.isNotEmpty) {
      final bal = {for (final w in d.wallets) w.id: walletBalance(w, d.tx)};
      blocks.insert(3, _walletChipsReal(context, a, p, d.wallets, bal, cur));
    }

    // (384) كارت الشهر: رقم حقيقي — المتاح آخر الشهر، ونفس الرقم لو صرف
    // أقل بـ٢٠٪ (٢٠٪ من دخل الشهر، وهو اللي بيطلع أرقام الموك بالحرف:
    // ٤٩٨ + ٢٨٤ = ٧٨٢ على دخل ١٤٢٠). بيتشاف بس لو فيه دخل الشهر ده.
    if (sm.income > 0 && availNow > 0) {
      const pct = 20;
      final alt = availNow + sm.income * pct / 100;
      blocks.insert(
        d.wallets.isEmpty ? 3 : 4,
        _proposalCard(context, a, p,
            icon: CupertinoIcons.calendar,
            title: t('month_left_title').replaceFirst(
                '{left}', '${fmtNum(availNow.round())} $cur'),
            sub: t('month_left_sub')
                .replaceFirst('{pct}', '$pct')
                .replaceFirst('{alt}', '${fmtNum(alt.round())} $cur'),
            tap: false),
      );
    }

    // (379) معاينة الشكل المقترح: صفر = مفيش تغيير. ١ = سطر هادي تحت
    // الحركات. ٢ = نفس السطر + كارت انتباه فوق الحركات. الهارنس بيظبطه
    // عشان ياخد ستيلز للشكل قبل ما نوصّل أي حاجة.
    if (homeProposalPreview > 0) {
      final ei = blocks.indexOf(entriesBlock);
      if (ei >= 0) {
        if (homeProposalPreview == 2) {
          blocks.insert(ei, _proposalCards(context, a, p, 6).first);
        }
        if (homeProposalPreview >= 5 && homeProposalPreview <= 6 ||
            homeProposalPreview >= 20) {
          final cards = _proposalCards(context, a, p, 5);
          for (var k = cards.length - 1; k >= 0; k--) {
            blocks.insert(ei + 1, cards[k]);
          }
        } else if (homeProposalPreview == 4) {
          blocks.insert(ei + 1, _proposalFigure(a, p));
        } else if (homeProposalPreview == 3) {
          // ٣ = نفس السطر في وسط الفراغ، في الجزء العلوي منه.
          blocks.insert(ei + 1, _proposalLine(a, p, centered: true));
        } else if (homeProposalPreview <= 3) {
          blocks.insert(homeProposalPreview > 1 ? ei + 2 : ei + 1,
              _proposalLine(a, p));
        }
      }
    }

    // (375) الفيزياء بتيجي من IosScrollBehavior في main.dart — نفس اللي
    // كانت مكتوبة هنا بالحرف، بس في مكان واحد.
    return Stack(
      children: [
        CustomScrollView(
          slivers: [
            CupertinoSliverRefreshControl(onRefresh: _homeRefresh),
            SliverPadding(
              padding: EdgeInsets.fromLTRB(
                  Sp.x16, Sp.x8, Sp.x16, dockBottomPad(context) + 104),
              sliver: SliverList(
                delegate: SliverChildBuilderDelegate(
                  (c, i) => i < 8
                      ? FadeSlideIn(index: i, child: blocks[i])
                      : blocks[i],
                  childCount: blocks.length,
                ),
              ),
            ),
          ],
        ),
        // (379) الشريط السفلي: سطر الشهر فوق إجراءين متساويين، فوق الدوك.
        Positioned(
          left: 0,
          right: 0,
          bottom: dockBottomPad(context),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(Sp.x16, 0, Sp.x16, Sp.x8),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (monthLine != null) ...[
                  monthLine,
                  const SizedBox(height: Sp.x12),
                ],
                if (homeProposalPreview >= 20 && homeProposalPreview <= 22)
                  _barVariant(context, a, p, homeProposalPreview)
                else
                  TodayActions(
                    onSpeak: () => openVoiceMemory(context),
                    onWrite: () => openAddScreen(context),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  /// (379) جسم الرئيسية: هيدر، الكارت اليومي، حركات النهارده. سطر الشهر
  /// والإجراءين مش هنا — دول شريط ثابت فوق الدوك.
  List<Widget> _blocks({
    required Widget header,
    required Widget card,
    required Widget entries,
  }) {
    return [
      header,
      const SizedBox(height: Sp.x14),
      card,
      const SizedBox(height: Sp.x16),
      entries,
    ];
  }
}

// =====================================================================
// تصميم جديد مطابق للتطبيق القديم (v15)
// =====================================================================








/// (336) كارت الهيرو زي الموك: تسمية + شريحة العدّاد + شرايط رأسية + الرقم
/// + السطر التحتي + فاصل + صف (حلقة النسبة / شريحة المحفظة).
/// كارت السؤال اليومي (182): مرة واحدة في اليوم على الرئيسية —
/// «آه، سجّلها» بتسجل العملية بالمبلغ والبند، «لأ» بتخفي السؤال للنهارده بس.
// (244) مش مركّبة على الرئيسية خلاص (مش في أي موك) — الكود باقي عشان
// ترجع بسهولة لو حبّها في شاشة تانية.
// ignore: unused_element
class _DailyQCard extends ConsumerWidget {
  const _DailyQCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final a = AppScope.of(context);
    final t = a.tr.t;
    final p = a.pal;
    final d = ref.watch(appProvider);
    final today = isoDay(DateTime.now());
    DailyQ? q;
    for (final x in dailyQuestions(d)) {
      if (x.on && x.lastDone != today) {
        q = x;
        break;
      }
    }
    if (q == null) return const SizedBox.shrink();
    final qq = q;
    final cur = d.settings.cur;

    void answer(bool yes) {
      final n = ref.read(appProvider.notifier);
      final now = DateTime.now();
      if (yes) {
        n.addTx(Tx(
          id: '${now.millisecondsSinceEpoch}',
          type: 'expense',
          cat: qq.cat,
          amt: qq.amt,
          note: qq.q,
          date: isoDay(now),
          t: now.millisecondsSinceEpoch,
          extra: {'dailyQ': qq.id},
        ));
        toast(context, t('dq_logged'), icon: CupertinoIcons.checkmark);
      }
      n.setRest(
          'dailyQs',
          dailyQsToJson([
            for (final x in dailyQuestions(d))
              x.id == qq.id ? x.copyWith(lastDone: today) : x,
          ]));
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: Sp.x8),
      child: IosCard(
        child: Column(
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 44,
                  height: 44,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: const Color(0xFFA56E3C),
                    borderRadius: BorderRadius.circular(Rd.m),
                  ),
                  child: Text(catIcon(qq.cat), style: const TextStyle(fontSize: Fs.p22)),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(qq.q,
                          style: TextStyle(
                              fontSize: Fs.bodyL,
                              fontWeight: FontWeight.w700,
                              color: p.text)),
                      const SizedBox(height: 3),
                      Text(
                        t('dq_will_log')
                            .replaceFirst('{a}', '${fmtNum(qq.amt)} $cur')
                            .replaceFirst('{c}', qq.cat),
                        style: TextStyle(fontSize: Fs.p12_5, height: 1.4, color: p.mut),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                    child: primaryBtn(a, t('dq_yes'), () => answer(true))),
                const SizedBox(width: 10),
                Expanded(
                    child: primaryBtn(a, t('dq_no'), () => answer(false),
                        primary: false)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// (378) زرار إظهار/إخفاء الأرقام: دايرة ٤٠ في الهيدر جنب التحية، ومساحة
/// دوسها ٤٤. كانت جوّه كارت الهيرو جنب الرصيد.
class _EyeCircle extends StatelessWidget {
  final bool hidden;
  final VoidCallback onTap;
  const _EyeCircle({required this.hidden, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final a = AppScope.of(context);
    final p = a.pal;
    // (378) عقدة واحدة بالاسم وبفعل الدوس: Semantics صريحة حوالين TapArea،
    // بدل ما الاسم يفضل في عقدة والدوس في عقدة تانية جنب التحية.
    return Semantics(
      container: true,
      button: true,
      excludeSemantics: true,
      label: hidden ? a.tr.t('a11y_show_amounts') : a.tr.t('a11y_hide_amounts'),
      onTap: onTap,
      child: TapArea(
      onTap: onTap,
      child: TapScale(
        scale: .90,
        child: Container(
          width: 40,
          height: 40,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: iosSurfaceOf(p),
            shape: BoxShape.circle,
            border: Border.all(color: p.line),
          ),
          child: MockEyeIcon(size: 17, color: p.text, closed: hidden),
        ),
      ),
      ),
    );
  }
}


/// (379) معاينة: سطر واحد هادي — أصغر حاجة على الشاشة وفيها رقم له وفعل.
int homeProposalPreview = 0;

Widget _proposalLine(AppScope a, Pal p, {bool centered = false}) => Padding(
      padding: EdgeInsets.only(top: centered ? 92 : Sp.x10),
      child: Text(
        'بمعدلك ده هتوصل لآخر الشهر وفاضل معاك ${fmtNum(498)} ج.م',
        textAlign: centered ? TextAlign.center : TextAlign.start,
        style: TextStyle(fontSize: Fs.sub, height: 1.3, color: p.mut),
      ),
    );

/// (379) معاينة ٤: نفس الحقيقة في صورة «رقم + سطر» — الرقم بحجم مقروء
/// (أصغر بكتير من ٥٦٠ اللي على الكارت) والسطر تحته، الاتنين في النص.
Widget _proposalFigure(AppScope a, Pal p) => Padding(
      padding: const EdgeInsets.only(top: 92),
      child: Column(
        children: [
          Text('${fmtNum(498)} ج.م',
              textAlign: TextAlign.center,
              style: TextStyle(
                  fontSize: Fs.p22,
                  height: 1.1,
                  fontWeight: FontWeight.w600,
                  color: p.text)),
          const SizedBox(height: Sp.x6),
          Text('بمعدلك ده هتوصل لآخر الشهر وفاضل معاك',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: Fs.sub, height: 1.3, color: p.mut)),
        ],
      ),
    );

/// (379) معاينة: كارت انتباه بشكل iOS — مستطيل مدوّر على الخلفية المجمّعة،
/// أيقونة في مربع صبغة عند حرف البداية، سطر عريض، سطر رمادي، وسهم لو
/// الضغط بيعمل حاجة.
Widget _proposalCard(BuildContext c, AppScope a, Pal p,
        {required IconData icon,
        required String title,
        required String sub,
        bool tap = true}) =>
    Container(
      margin: const EdgeInsets.only(bottom: Sp.x12),
      padding: const EdgeInsets.fromLTRB(Sp.x14, Sp.x12, Sp.x12, Sp.x12),
      decoration: BoxDecoration(
        color: p.panel,
        borderRadius: BorderRadius.circular(Rd.l),
        border: Border.all(color: p.line),
      ),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: a.acc[0].withValues(alpha: .14),
              borderRadius: BorderRadius.circular(Rd.s),
            ),
            child: Icon(icon, size: 17, color: a.acc[0]),
          ),
          const SizedBox(width: Sp.x10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                        fontSize: Fs.body,
                        height: 1.25,
                        fontWeight: FontWeight.w700,
                        color: p.text)),
                const SizedBox(height: 2),
                Text(sub,
                    maxLines: 2,
                    style: TextStyle(
                        fontSize: Fs.sub, height: 1.3, color: p.mut)),
              ],
            ),
          ),
          if (tap) ...[
            const SizedBox(width: Sp.x6),
            chev(c, size: 14),
          ],
        ],
      ),
    );

List<Widget> _proposalCards(BuildContext c, AppScope a, Pal p, int mode) {
  final all = <Widget>[
    _proposalCard(c, a, p,
        icon: CupertinoIcons.chat_bubble_text_fill,
        title: 'رسالة من البنك: ١٨٠ ج.م اتخصمت',
        sub: 'تتسجل عملية؟'),
    _proposalCard(c, a, p,
        icon: CupertinoIcons.calendar,
        title: 'هيفضل معاك ٤٩٨ ج.م آخر الشهر',
        sub: 'لو صرفت أقل بـ ٢٠٪ هيبقى معاك ٧٨٢ ج.م',
        tap: false),
    // (379) النصيحة شريط رفيع مش كارت: سطر واحد، من غير مربع أيقونة
    // ومن غير سهم — أهدى من الكارتين بدرجة واضحة.
    Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: Sp.x12),
      padding: const EdgeInsets.symmetric(horizontal: Sp.x12, vertical: Sp.x10),
      decoration: BoxDecoration(
        color: p.text.withValues(alpha: .04),
        borderRadius: BorderRadius.circular(Rd.s),
      ),
      child: Text(
        'القهوة: ٣٢٠ ج.م الشهر ده، وفر ١٦٠ لو نصها في البيت',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(fontSize: Fs.sub, height: 1.3, color: p.mut),
      ),
    ),
  ];
  return mode == 6 ? [all.first] : all;
}

/// (379) معاينة ٤: نفس الحقيقة في صورة «رقم + سطر» — الرقم بحجم مقروء
/// (أصغر بكتير من ٥٦٠ اللي على الكارت) والسطر تحته، الاتنين في النص.

/// (379) معاينة: أرقام المحافظ في الموك — لازم تجمع ١٣٬٠٨٠ اللي فوق.
const _walletsLine = 'بنك 9,000 · فودافون كاش 3,080 · كاش 1,000';

/// (383) شرائح المحافظ بقت بيانات حقيقية بدل أرقام الموك: كل محفظة واسمها
/// ورصيدها من walletBalance. لو مفيش محافظ الشرايط مش بتترسم خالص.
Widget _walletChipsReal(BuildContext c, AppScope a, Pal p, List<Wallet> ws,
    Map<String, num> bal, String cur) {
  if (ws.isEmpty) return const SizedBox.shrink();
  Widget chip(String name, String amount) => Expanded(
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: Sp.x3),
          padding: const EdgeInsets.symmetric(horizontal: Sp.x10, vertical: Sp.x8),
          decoration: BoxDecoration(
            color: p.panel,
            borderRadius: BorderRadius.circular(Rd.s),
            border: Border.all(color: p.line),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: Fs.p10_5, color: p.mut)),
              const SizedBox(height: 1),
              Text(amount,
                  maxLines: 1,
                  style: TextStyle(
                      fontSize: Fs.sub,
                      fontWeight: FontWeight.w700,
                      color: p.text)),
            ],
          ),
        ),
      );
  return Padding(
    padding: const EdgeInsets.only(top: Sp.x12, bottom: Sp.x12),
    child: Row(
      children: [
        for (final w in ws)
          chip(w.name.isEmpty ? 'محفظة' : w.name, fmtNum(bal[w.id] ?? 0)),
      ],
    ),
  );
}

/// (379) معاينة ١٣: شيت المحافظ.
class WalletSheetMock extends StatelessWidget {
  const WalletSheetMock({super.key});
  @override
  Widget build(BuildContext context) {
    final p = AppScope.of(context).pal;
    Widget row(String ico, String name, String amount) => Container(
          margin: const EdgeInsets.only(bottom: Sp.x8),
          padding: const EdgeInsets.symmetric(horizontal: Sp.x12, vertical: Sp.x12),
          decoration: BoxDecoration(
            color: p.panel,
            borderRadius: BorderRadius.circular(Rd.l),
            border: Border.all(color: p.line),
          ),
          child: Row(
            children: [
              Text(ico, style: const TextStyle(fontSize: Fs.titleL)),
              const SizedBox(width: Sp.x10),
              Expanded(
                child: Text(name,
                    style: TextStyle(
                        fontSize: Fs.body,
                        fontWeight: FontWeight.w600,
                        color: p.text)),
              ),
              Text(amount,
                  style: TextStyle(
                      fontSize: Fs.body,
                      fontWeight: FontWeight.w700,
                      color: p.text)),
            ],
          ),
        );
    return Container(
      padding: const EdgeInsets.fromLTRB(Sp.x16, Sp.x10, Sp.x16, Sp.x16),
      decoration: BoxDecoration(
        color: p.page,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 36,
            height: 4,
            decoration: BoxDecoration(
                color: p.line, borderRadius: BorderRadius.circular(2)),
          ),
          const SizedBox(height: Sp.x14),
          Row(
            children: [
              Expanded(
                child: Text('المحافظ',
                    style: TextStyle(
                        fontSize: Fs.title,
                        fontWeight: FontWeight.w800,
                        color: p.text)),
              ),
              Text('13,080 ج.م',
                  style: TextStyle(
                      fontSize: Fs.body,
                      fontWeight: FontWeight.w700,
                      color: p.text)),
            ],
          ),
          const SizedBox(height: Sp.x12),
          row('🏦', 'بنك', '9,000 ج.م'),
          row('📱', 'فودافون كاش', '3,080 ج.م'),
          row('💵', 'كاش', '1,000 ج.م'),
        ],
      ),
    );
  }
}


/// (379) معاينة: ثلاث صور لشريط الإجراءات السفلي بدل الزرارين.
Widget _barVariant(BuildContext c, AppScope a, Pal p, int mode) {
  // ١) حقل واحد فيه المايك في طرفه — زي Messages/Spotlight.
  if (mode == 20) {
    return Container(
      height: 44,
      padding: const EdgeInsetsDirectional.fromSTEB(Sp.x16, 0, Sp.x6, 0),
      decoration: BoxDecoration(
        color: p.panel,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: p.line),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text('اكتب أو اتكلم…',
                style: TextStyle(fontSize: Fs.body, color: p.mut)),
          ),
          Container(
            width: 34,
            height: 34,
            alignment: Alignment.center,
            decoration: BoxDecoration(
                color: a.acc[0], shape: BoxShape.circle),
            child: const Icon(CupertinoIcons.mic_fill,
                size: 17, color: Colors.white),
          ),
        ],
      ),
    );
  }
  // ٢) فعل أساسي واحد + لينك نصي تحته.
  if (mode == 21) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: double.infinity,
          height: 48,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: a.acc[0],
              borderRadius: BorderRadius.circular(Rd.l),
            ),
            child: Center(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(CupertinoIcons.mic_fill,
                      size: 17, color: Colors.white),
                  const SizedBox(width: Sp.x8),
                  Text('اتكلم',
                      style: TextStyle(
                          fontSize: Fs.body,
                          fontWeight: FontWeight.w700,
                          color: Colors.white)),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: Sp.x8),
        Text('أو اكتب العملية',
            style: TextStyle(fontSize: Fs.sub, color: a.acc[0])),
      ],
    );
  }
  // ٣) تولبار رفيع بأيقونتين صغيرتين.
  return Container(
    height: 40,
    decoration: BoxDecoration(
      color: p.panel,
      borderRadius: BorderRadius.circular(Rd.m),
      border: Border.all(color: p.line),
    ),
    child: Row(
      children: [
        Expanded(
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(CupertinoIcons.mic, size: 18, color: a.acc[0]),
              const SizedBox(width: Sp.x6),
              Text('اتكلم',
                  style: TextStyle(fontSize: Fs.sub, color: p.text)),
            ],
          ),
        ),
        Container(width: 1, height: 20, color: p.line),
        Expanded(
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(CupertinoIcons.pencil, size: 18, color: a.acc[0]),
              const SizedBox(width: Sp.x6),
              Text('اكتب',
                  style: TextStyle(fontSize: Fs.sub, color: p.text)),
            ],
          ),
        ),
      ],
    ),
  );
}
