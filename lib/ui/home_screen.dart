
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/logic/finance.dart';
import '../core/logic/home_logic.dart';
import '../core/logic/daily_questions.dart';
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
import 'tx_detail.dart';
import 'today_card.dart';
import 'reminders_screen.dart';
import '../core/theme/tokens.dart';



/// سحب لتحت للتحديث (178 / 402). التطبيق مفيش وراه سيرفر، فالسحب مش بيجيب
/// حاجة من الشبكة: [AppNotifier.pullRefresh] بيفلّش الكتابة المستنية، بيمسح
/// الكاشات، وبيبعت الحالة من تاني فاللي بيتحسب من «دلوقتي» يتعاد. السبينر
/// بيقعد أقل مدة آيفون عشان الإيماءة تتقري — والبيانات بتتحدّث في نفس اللحظة،
/// مش بعد السبينر.
Future<void> _homeRefresh(WidgetRef ref) async {
  final work = ref.read(appProvider.notifier).pullRefresh();
  await Future.wait<void>(
      [work, Future<void>.delayed(Mot.refreshMin)]);
}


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
    // (389) الالتزامات من تعريف واحد (committedOf) بيتنادي هنا وفي التوقع،
    // فالمتاح وتوقع آخر الشهر على نفس الأساس.
    final left = daysLeftIn(per, now);
    // (379) الرصيد في الهيدر تحت التاريخ: رقم تاني غير «المتاح»، ومكانه هنا
    // زي الموك. بيحترم العين زي أي رقم.
    final total = totalBalance(d, sm);
    String money(num v) => '${fmtNum(v.round())} $cur'.trim();
    final availNow = sm.bal - committedOf(d, L, per, now);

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
              Semantics(
                header: true,
                child: Text(
                  '${now.hour < 12 ? t('greet_morning') : t('greet_hello')}${a.tr.isAr ? '، ' : ', '}'
                  '${s.name.isEmpty ? t('friend') : s.name}',
                  style: TextStyle(
                      fontSize: Fs.title, fontWeight: FontWeight.w800, color: p.text),
                ),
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

                ],
              ),
            ],
          ),
        ),
        // (392) كبسولة واحدة فيها الجرس والعين بينهم خط رفيع، زي المرجع.
        Container(
          height: 48,
          padding: const EdgeInsets.symmetric(horizontal: Sp.x2),
          decoration: BoxDecoration(
            color: iosSurfaceOf(p),
            borderRadius: BorderRadius.circular(Rd.xxl),
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            _EyeCircle(
                bare: true,
                hidden: s.hide,
                onTap: () => ref.read(appProvider.notifier).setHide(!s.hide)),
            Container(width: 1, height: 22, color: p.line),
            const BellButton(bare: true),
          ]),
        ),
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
      // (389) نفس سرعة الصرف اللي التوقع بيستخدمها، بالقيمة الأساسية وعلى
      // الأيام اللي عدّت — مش متوسط تالت على ٣٠ يوم.
      runway: runwayDays(availNow, avgVarSpendPerDay(L, per, now)),
      // (392) ميزانية الشهر جوه الكارت
      monthSpent: sm.expense,
      monthIncome: sm.income,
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
            type: x.type,
            // (402) الشيفرون اتشال، بس الصف لسه بيفتح العملية.
            onTap: () => openTxDetail(context, x, cur),
          )
      ],
      cur: cur,
      hidden: s.hide,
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
    // (386) كارت الشهر ما يكررش رقم الكارت الأزرق: الرقم اللي فوق هو
    // «المتاح»، فالكارت ده بيقول التوقع على سرعة الصرف الحالية — Forecast.end
    // — وسطر الـ٢٠٪ محسوب على نفس الأساس عشان السطرين فكرة واحدة.
    final fc = forecast(d, per, L, left, sm.bal, now);
    if (fc.kind == 'ok' && fc.end > 0) {
      const pct = 20;
      final alt = fc.end + sm.income * pct / 100;
      blocks.insert(
        d.wallets.isEmpty ? 3 : 4,
        _proposalCard(context, a, p,
            icon: CupertinoIcons.calendar,
            // العنوان المركّب: تسمية معتمدة + الرقم. جملة fc_ok كاملة
            // طويلة على سطر واحد في الكارت (كانت بتتقطع بـ«...»).
            title:
                '${t('fc_title')}: ${fmtNum(fc.end.round())} $cur',
            sub: t('month_left_sub')
                .replaceFirst('{pct}', '$pct')
                .replaceFirst('{alt}', '${fmtNum(alt.round())} $cur'),
            tap: false),
      );
    }

    // (375) الفيزياء بتيجي من IosScrollBehavior في main.dart — نفس اللي
    // كانت مكتوبة هنا بالحرف، بس في مكان واحد.
    return Stack(
      children: [
        CustomScrollView(
          slivers: [
            CupertinoSliverRefreshControl(onRefresh: () => _homeRefresh(ref)),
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
                // (392) الكومبوزر زي المرجع: كبسولة بيضا، دايرة زرقا بأيقونة
                  // موجة في الطرف، حقل رمادي جواها، وطيّارة ورقة في الطرف التاني.
                  _Composer(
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
  /// (392) bare = من غير دايرته، جوه كبسولة الهيدر.
  final bool bare;
  const _EyeCircle(
      {required this.hidden, required this.onTap, this.bare = false});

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
          width: bare ? 44 : 40,
          height: bare ? 44 : 40,
          alignment: Alignment.center,
          decoration: bare ? null : BoxDecoration(
            color: iosSurfaceOf(p),
            shape: BoxShape.circle,
          ),
          child: MockEyeIcon(size: 17, color: p.text, closed: hidden),
        ),
      ),
      ),
    );
  }
}



/// (379) معاينة ٤: نفس الحقيقة في صورة «رقم + سطر» — الرقم بحجم مقروء
/// (أصغر بكتير من ٥٦٠ اللي على الكارت) والسطر تحته، الاتنين في النص.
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
        // (402) مربّع مستقل على الرئيسية، فبيرتفع بتوكن الظل الواحد.
        // (الكروت المجمّعة جوه القوايم لأ — الفاصل هو اللي بيفصلها.)
        boxShadow: cardShadowOf(p),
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

/// (383) شرائح المحافظ بقت بيانات حقيقية بدل أرقام الموك: كل محفظة واسمها
/// ورصيدها من walletBalance. لو مفيش محافظ الشرايط مش بتترسم خالص.
Widget _walletChipsReal(BuildContext c, AppScope a, Pal p, List<Wallet> ws,
    Map<String, num> bal, String cur) {
  if (ws.isEmpty) return const SizedBox.shrink();
  Widget chip(String name, String amount) => Container(
          margin: const EdgeInsets.symmetric(horizontal: Sp.x3),
          padding: const EdgeInsets.symmetric(horizontal: Sp.x10, vertical: Sp.x8),
          decoration: BoxDecoration(
            color: p.panel,
            borderRadius: BorderRadius.circular(Rd.s),
            // (402) شريحة محفظة = مربّع مستقل على الصفحة، فبترتفع بتوكن
            // الظل الواحد. الكارت الأزرق لأ — اتشال ظله عمدًا.
            boxShadow: cardShadowOf(p),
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
      );
  // (384) لحد ٣ محافظ بيتقاسموا العرض بالتساوي زي الموك. أكتر من كده
  // بيتزحلقوا أفقيًا بعرض ثابت بدل ما كل واحد يتعصر لنص اسمه.
  final many = ws.length > 3;
  final row = Row(
    children: [
      for (final w in ws)
        many
            ? SizedBox(
                width: 104,
                child: chip(
                    w.name.isEmpty ? 'محفظة' : w.name, fmtNum(bal[w.id] ?? 0)))
            : Expanded(
                child: chip(
                    w.name.isEmpty ? 'محفظة' : w.name, fmtNum(bal[w.id] ?? 0))),
    ],
  );
  return Padding(
    padding: const EdgeInsets.only(top: Sp.x12, bottom: Sp.x12),
    child: many
        ? SingleChildScrollView(
            scrollDirection: Axis.horizontal, child: row)
        : row,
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


/// (392) الكومبوزر زي المرجع اللي مينا بعته: كبسولة بيضا فيها دايرة زرقا
/// بأيقونة موجة في الطرف، حقل رمادي مدوّر جواها فيه النص الإرشادي، وطيّارة
/// ورقة في الطرف التاني. دايرة الصوت هدفها ٤٤ (٤٨ مع الهوامش)، والحقل
/// والطيّارة بيفتحوا شاشة الإضافة — التقسيم زي ما هو مطلوب: نص وكتابة.
class _Composer extends StatelessWidget {
  final VoidCallback onSpeak, onWrite;
  const _Composer({required this.onSpeak, required this.onWrite});

  @override
  Widget build(BuildContext context) {
    final a = AppScope.of(context);
    final p = a.pal;
    final t = a.tr.t;
    return Container(
      height: 56,
      padding: const EdgeInsets.symmetric(horizontal: Sp.x6),
      decoration: BoxDecoration(
        color: iosSurfaceOf(p),
        borderRadius: BorderRadius.circular(28),
        // (402) الكومبوزر مربّع مستقل على الصفحة، زي الشرائح.
        boxShadow: cardShadowOf(p),
      ),
      child: Row(
        children: [
          // (392) مفيش طيّارة ورقة: مفيش حاجة بتتبعت. الحقل بيفتح الإضافة
          // والدايرة بتبدأ الصوت، والاتنين جوه الكبسولة.
          Expanded(
            child: Semantics(
              button: true,
              label: t('today_write'),
              child: GestureDetector(
                onTap: onWrite,
                behavior: HitTestBehavior.opaque,
                child: Container(
                  height: 44,
                  padding:
                      const EdgeInsetsDirectional.fromSTEB(Sp.x14, 0, Sp.x14, 0),
                  decoration: BoxDecoration(
                    color: p.inp,
                    borderRadius: BorderRadius.circular(22),
                  ),
                  child: Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: Text(t('bar_hint'),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: Fs.body, color: p.mut)),
                  ),
                ),
              ),
            ),
          ),
          // (402) ٢ بدل ٦: دايرة المايك كانت أبعد ٤ نقط عن ٣٩٢.
          const SizedBox(width: Sp.x2),
          Semantics(
            button: true,
            label: t('today_speak'),
            child: GestureDetector(
              onTap: onSpeak,
              behavior: HitTestBehavior.opaque,
              // (393) الدايره المرسومة ٤٤ زي المرجع، وهدف اللمس ٤٨: أندرويد
              // بيطلب ٤٨dp، والكبسولة ٥٦ فالمساحة موجودة من غير ما الشكل يتغيّر.
              child: SizedBox(
                width: 48,
                height: 48,
                child: Center(
                  child: Container(
                    width: 44,
                    height: 44,
                    alignment: Alignment.center,
                    decoration:
                        BoxDecoration(color: a.acc[0], shape: BoxShape.circle),
                    child: const Icon(CupertinoIcons.waveform,
                        size: 22, color: Colors.white),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
