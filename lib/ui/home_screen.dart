
import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/logic/debt_logic.dart';
import '../core/logic/finance.dart';
import '../core/logic/daily_questions.dart';
import '../core/notify/reminders.dart';
import '../core/models/cats.dart';
import '../core/models/models.dart';
import '../core/models/data_keys.dart';
import '../core/state/app_state.dart';
import '../core/theme/app_scope.dart';
import '../core/theme/palette.dart';
import '../core/util/memo.dart';
import '../core/util/format.dart';
import '../core/theme/app_icons.dart';
import 'brand_logos.dart';
import 'ill_icons.dart';
import 'ios_list.dart';
import 'app_icons.dart';
import '../core/sms/sms_ask.dart';
import 'renew_soon.dart' show RenewSoon;
import 'sms_ask_row.dart';
import 'kit.dart';
import 'motion.dart';
import 'add_screen.dart';
import 'debts_screen.dart';
import 'today_actions.dart';
import 'voice_card.dart';
import 'tx_detail.dart';
import 'today_card.dart';
import 'wallet_accounts.dart';
import 'wallets_screen.dart';
import 'sms_screen.dart';
import 'sms_home_banner.dart';
import 'sms_sheets.dart';
import '../core/sms/sms_inbox.dart';
import 'reminders_screen.dart';
import '../core/logic/home_prefs.dart';
import '../core/theme/tokens.dart';
import 'home_skin.dart';
import 'plan_screen.dart' show openPlan;
import '../core/perf/frame_stats.dart';
import '../core/theme/display_prefs.dart';
import 'stack_menu.dart' show showAppSheet;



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

/// (472) نسبة تعتيم الخلفية ورا كارت الصوت — ١٨٪: الرئيسية لسه بتتقري.
const double kVoiceScrim = .18;

class HomeScreen extends ConsumerWidget {
  final ValueChanged<int> onGo;

  /// (244) لو محدد: الشاشة بتبني الشكل ده بدل المختار. ده اللي بيستخدمه
  /// المصغّر في شاشة المظهر — يعني المصغّر هو الشاشة نفسها مش رسمة.
  const HomeScreen({super.key, required this.onGo});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // (544) عدّاد البناء: لو أكتر من واحد في الفريم يبقى فيه rebuild كل فريم.
    FrameStats.noteBuild();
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
    // (379) الرصيد الكلي: رقم تاني غير «المتاح». (529bc) مكانه بقى في
    // شريط كارت الرصيد تحت «رصيد النهارده»، مش في الهيدر.
    final total = totalBalance(d, sm);
    final availNow = sm.bal - committedOf(d, L, per, now);

    // (242) البلوكات كل واحد widget لوحده، والجسم بيتجمّع منهم حسب الشكل المختار.
    // (mock) الهيدر: اتشالت صورة البروفايل وزرار التراجع بقرار مينا،
    // والجرس فاضل لحد ما يقرر.
    // (529bc) الهيدر زي المرجع: تحية كبيرة على اليمين، التاريخ تحتها مع
    // رمز تقويم صغير، وعلى الشمال زرارين دايريين أبيض بظل خفيف — الجرس
    // والعين. سطر «الرصيد» اتشال من هنا ورقمه بقى «رصيد النهارده» في شريط
    // كارت الرصيد.
    Widget roundBtn(Widget child) => Container(
          width: 46,
          height: 46,
          decoration: BoxDecoration(
            color: Colors.white,
            shape: BoxShape.circle,
            boxShadow: noShadows ? null : [
              BoxShadow(
                color: Colors.black.withValues(alpha: .07),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Center(child: child),
        );

    final header = Padding(
      key: const ValueKey('home-header'),
      padding: const EdgeInsets.only(top: Sp.x4, bottom: Sp.x8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              // (529bc) في العربي العمود لازم يلزق في اليمين: start = يمين
              // في RTL. «end» كانت بتحط الكتلة على الشمال.
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Semantics(
                  header: true,
                  child: Text(
                    s.name.isEmpty
                        ? (now.hour < 12
                            ? t('greet_morning')
                            : t('greet_hello'))
                        : '${now.hour < 12 ? t('greet_morning') : t('greet_hello')}'
                            '${a.tr.isAr ? '، ' : ', '}${s.name}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                        fontSize: Fs.p22,
                        fontWeight: FontWeight.w800,
                        color: p.text),
                  ),
                ),
                const SizedBox(height: 3),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(CupertinoIcons.calendar_today, size: 13, color: p.mut),
                    const SizedBox(width: 4),
                    // (529bc) التاريخ بيتقصّ بأناقة على العرض الضيق بدل ما
                    // الصف يعمل overflow (ظهّرته شاشة ٣٢٠ في التست).
                    Flexible(
                      child: Text(longDate(now, s.lang),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: Fs.p12_5, color: p.mut)),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: Sp.x12),
          // (529bc) زي المرجع: الجرس أقصى الشمال والعين جنبه.
          roundBtn(_EyeCircle(
              bare: true,
              hidden: s.hide,
              onTap: () => ref.read(appProvider.notifier).setHide(!s.hide))),
          const SizedBox(width: Sp.x10),
          roundBtn(const BellButton(bare: true, always: true)),
        ],
      ),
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
    String hhmm(int ms) => clockLabel(ms, ar: a.tr.isAr, lang: a.tr.lang);

    final todayCard = TodayCard(
      onPlanTap: () => openPlan(context),
      daily: daily,
      state: dailyState,
      spentToday: spentToday,
      available: availNow,
      cur: cur,
      hidden: s.hide,
      // (389) نفس سرعة الصرف اللي التوقع بيستخدمها، بالقيمة الأساسية وعلى
      // الأيام اللي عدّت — مش متوسط تالت على ٣٠ يوم.
      runway: runwayDays(availNow, avgVarSpendPerDay(L, per, now)),
      // (392) اللي اتصرف الشهر ده
      monthSpent: sm.expense,
      // (548) صافي الديون في الخلية التالتة، ودوسها بيفتح شاشة الديون.
      debtsNet: debtsNetOf(d.tx),
      onDebtsTap: () => openDebts(context),
      // (529bc) «رصيد النهارده» في شريط الكارت: الرقم اللي كان في الهيدر.
      balance: total,
    );
    final entriesBlock = TodayEntries(
      head: SectionHead(
          title: t('home_recent'), art: const IllIcon(IllKind.clock, size: 28)),
      entries: [
        for (final x in todayTx)
          TodayEntry(
            id: x.id,
            // (484) التحويل بيتكتب في بياناته من غير ملاحظة ومن غير فئة،
            // فالسطر كان بيطلع بالمبلغ والوقت بس من غير عنوان — ده اللي
            // شافه مينا كأنه «صف نصّه اتشال». العنوان بقى الطرفين.
            title: x.type == 'transfer'
                ? _xferTitle(d, x, t)
                : (x.note.isNotEmpty
                    ? x.note
                    : (x.payee.isNotEmpty ? x.payee : x.cat)),
            time: hhmm(x.t),
            amount: baseOrNull(x) ?? x.amt,
            cat: x.cat,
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

    // (383) المحافظ بقت جزء من الرئيسية المسلّمة، مش معاينة: بتترسم بعد
    // الكارت الأزرق على طول، وبس لو فيه محافظ عند المستخدم.
    // (425) الشكل بقى كارت واحد بصفوف بدل الشرائح.
    if (d.wallets.isNotEmpty) {
      final bal = {for (final w in d.wallets) w.id: walletBalance(w, d.tx)};
      // (528) المحافظ المربوطة ببنك: آخر رصيد جه في رسالة (وتاريخه) والفرق
      // اللي اتلقط. الرصيد المحسوب هو الأساسي، والبنك سطر صغير تحته.
      final bank = <String, Map<String, dynamic>>{};
      for (final w in d.wallets) {
        if (SmsInbox.sourceOf(d, w.id) == null) continue;
        final anchor = d.rest['balAnchor'];
        final a1 = anchor is Map ? anchor[w.id] : null;
        if (a1 is! Map) continue;
        final note = SmsInbox.noteOf(d, w.id);
        final amt = a1['amt'];
        final ts = a1['ts'];
        num? diff = note == null ? null : note['diff'] as num?;
        // (528) شبكة أمان: لو مفيش فرق محفوظ (زي محفظة اتعملت من مراجعة
        // أول تشغيل) بنحسبه هنا بنفس معادلة الكابتشر: رصيد الرسالة ناقص
        // الرصيد المتوقع وقت الرسالة. الفرق مينفعش يختفي.
        if (diff == null && amt is num && ts is num) {
          var after = 0.0;
          for (final x in d.tx) {
            if (x.w != w.id) continue;
            if (x.t <= ts) continue;
            after += x.type == 'income' ? x.amt : -x.amt;
          }
          final expected = (bal[w.id] ?? 0) - after;
          final dd = amt - expected;
          if (dd.abs() >= .5) diff = dd;
        }
        bank[w.id] = {'amt': amt, 'ts': ts, 'diff': diff};
      }
      // (549) اقتراح المصدر: صف في آخر الكارت، وبيظهر بس طول ما فيه مرسل
      // متلقط ومش متسجل ومش متجاهَل.
      final asks = SmsAsk.all(d);
      // (529bc) عنوان «حساباتك» وكبسولة «عرض الكل» جوه الكارت نفسه.
      blocks.insert(
          3,
          _walletChipsReal(
            context,
            a,
            p,
            d.wallets,
            bal,
            cur,
            bank,
            tail: asks.isEmpty
                ? null
                : SmsAskRow(who: '${asks.first['s'] ?? ''}'),
            head: SectionHead(
              title: t('home_accounts'),
              art: const IllIcon(IllKind.coins, size: 28),
              trailing: SeeAllPill(
                label: t('see_all'),
                onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                        builder: (_) => const WalletsScreen())),
              ),
            ),
          ));
    }

    // (522) كارت «توقع نهاية الشهر» انتقل لشاشة التقارير — مكانه الطبيعي.

    // (526) كارت تنبيه رسايل البنك: تحت الكارت الأزرق وفوق المحافظ.
    // بيرجع SizedBox.shrink() لو مفيش اقتراح، فمش بيبان غير لما يبقى فيه حاجة.
    // (527) وبيفتح ويقفل من مفتاح المظهر — مش بيظهر دايمًا.
    final hw = HomeWidgets.from(d.rest);
    if (hw.sms) blocks.insert(3, const SmsHomeBanner());

    // (444) كارت السؤال اليومي: أول بلوك بعد الهيرو. السؤال بوقته اتبنى
    // في ٤٣٩ فوق كارت كان متشال من الرئيسية، فمكانش بيظهر في التطبيق خلاص.
    if (hw.daily) blocks.insert(3, const _DailyQCard());

    // (529u) تنبيه الاشتراكات: كان موجود كودجت (`SubsAlert`) بس مش محطوط على
    // الرئيسية خالص، فالمفتاح في المظهر كان بيشتغل على حاجة مش موجودة.
    // مقفول افتراضيًا زي سؤال اليوم (HomeWidgets: subs == true بس).
    // (549) الكارت كان بيتحط فوق كارت الرصيد مباشرة من غير فجوة، فحرفه
    // الأبيض كان بياكل الحرف المتدوّر الأزرق وبيبان كأنه فوق الخلايا
    // التلاتة. الفجوة بقت جزء من الإدخال نفسه.
    // (550) بقى سكشن مجمّع بعنوان هادي فوقه (`RenewSoon`)، والفجوة ١٢ + ٦
    // فوق العنوان عشان ما يلزقش في ظل الكارت الأزرق.
    if (hw.subs) {
      blocks.insertAll(3, [
        const SizedBox(height: Sp.x12),
        const RenewSoon(),
      ]);
    }

    // (522) باب الخطة والجمعيات: سطر «ميزانية الشهر» جوه الكارت الأزرق هو
    // المدخل — بيتداس ويفتح `openPlan`. مفيش صف ولا كارت جديد في الرئيسية.

    // (462) كارت الصوت مثبّت من تحت (المايك هو المرساة) وبيعلى لفوق مع
    // الصفوف — مش بلوك في القايمة بيكبر لتحت. بيترسم فوق القايمة جوه الـStack.
    final voiceOpen = ref.watch(voiceCardOpen);

    // (375) الفيزياء بتيجي من IosScrollBehavior في main.dart — نفس اللي
    // كانت مكتوبة هنا بالحرف، بس في مكان واحد.
    // (468) الكارت بيعرف المساحة المتاحة له من هنا: لما الكيبورد تطلع الشيل
    // بيصغّر الجسم، فالكارت بيقعد فوق الكيبورد على طول بدل ما يفضل مربوط
    // بحركة الدوك (اللي بتبقى مستخبية ورا الكيبورد) ويطلع بره الشاشة.
    return LayoutBuilder(builder: (lctx, cons) {
      // (483) الكيبورد بتتقاس من إنست الكيبورد نفسها، مش من فرق الطول:
      // جوه الشل الطول بيقل بالدوك والإنست أصلًا، فالفرق كان بيطلع أكبر من
      // صفر حتى من غير كيبورد — والكارت كان بينزل ٨pt بس ويقع تحت الدوك.
      final kb = MediaQuery.viewInsetsOf(lctx).bottom;
      // (483) الدوك شريط محجوز: الكارت بيقعد فوقه + فجوة، ومش موجود لما
      // الكيبورد تطلع (بيستخبى وراها).
      final cardBottom = kb > 0 ? Sp.x8 : dockBottomPad(lctx) + Sp.x12;
      final cardRoom = cons.maxHeight - cardBottom - Sp.x8;
      return HomeBackdrop(
        child: Stack(
      children: [
        // (485) القايمة بتقف فوق الكومبوزر مش عند آخر الشاشة: قبل كده
        // الصفوف كانت بتترسم ورا الشريط وهو شبه شفاف، فالمبلغ والوقت
        // بيقروا من خلاله. الحافة بتقفل عند حرف الكومبوزر + فجوة، وآخر
        // صف بيتسحب لفوق لحد ما يبان كامل.
        // (529bd) القايمة بتمتد لآخر الشاشة والمحتوى بيسكرول تحت الكومبوزر:
        // قبل كده كان فيه بادنج بره القايمة، فالكارت كان بيتقطع بحافة أفقية
        // بارزة ويفضل ٧٢pt فراغ ميت قبل الكومبوزر.
        // (533) القص عند حرف الكومبوزر نفسه: الكارت هو اللي بيوصل لحرفه
        // بسطحه، مش شريط بره الكارت (شريط ٤٩٦ كان بيبان لمّا مفيش كارت).
        // الصف الأول كامل بذيوله، والفاصل بينه وبين الصف التاني بيتزح
        // ١٦ لتحت (today_actions) فبيقع تحت حرف الكومبوزر.
        // (544) للقياس: بدون محتوى = القايمة بتتشال، تفضل الخلفية
        // والكومبوزر والدوك بس.
        if (!noHomeContent)
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          bottom: kVoiceComposerH + dockBottomPad(lctx),
          child: ClipRect(
            child: CustomScrollView(
          slivers: [
            CupertinoSliverRefreshControl(onRefresh: () => _homeRefresh(ref)),
            SliverPadding(
              padding: EdgeInsets.fromLTRB(Sp.x16, Sp.x8, Sp.x16,
                  dockBottomPad(lctx) + kVoiceComposerH + Sp.x16),
              sliver: SliverList(
                // (412) اتشال: كان أول ٨ بلوكات بتظهر بتلاشي وانزلاق. آبل
                // مابتدرّجش محتوى أول بناء؛ المحتوى بيظهر مع الشاشة.
                delegate: SliverChildBuilderDelegate(
                  (c, i) => blocks[i],
                  childCount: blocks.length,
                ),
              ),
            ),
          ],
          ),
          ),
        ),
        // (483) الكومبوزر بيختفي والكارت مفتوح: الكارت بيغطي معظمه، بس
        // آخره كان بيبان ١٢pt تحت حرف الكارت على الشريط الرمادي — دايرة
        // المايك الزرقا كانت بتطلع برّه الكارت كأنها ظل زرار الحفظ.
        // (529be) سطح سفلي واحد: ضباب حقيقي من حرف الكومبوزر لآخر الشاشة،
        // فالمحتوى اللي بيمر وراه بيتعفرت ومبيبقاش مقروء، والفراغ بين
        // الكومبوزر والدوك مبقاش شريط قايمة حيّ.
        if (!voiceOpen)
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            // (488) السطح بيمتد ٢٤pt فوق حرف الكومبوزر عشان تلاشي الكارت
            // يبدأ قبل الحرف؛ قبل كده كان بيبدأ تحته فالكارت كان بيتقص بخط.
            // (494) رجع بالحرف لشكل ٤٩٢: شفاف عند حرفه، مصمت عند حرف
            // الكومبوزر. الصف اللي بعده بيتقص من القايمة نفسها (تحت)،
            // مش بتحريك التدرّج — التدرّج اللي طلع فوق الصف الأول كان
            // بيغسله وبيخلي النص الرمادي الوحيد يبان معطّل.
            // (532) التدرّج بيبدأ من حرف سطح الكارت (٦٧٢) مش من فوقه:
            // الشريط اللي بيكمّل الكارت لحد الكومبوزر بنفس لون الكارت، فلو
            // التدرّج فضل بيدخل من ٦٦٤ كان بيعمل خط بفرق درجتين عند ٦٧٢
            // جوه الكارت. دلوقتي الكارت لونه واحد من فوق لتحت.
            height: kVoiceComposerH + dockBottomPad(lctx) + Sp.x16,
            child: IgnorePointer(
              // (488) اتشال الـBackdropFilter: حدّ الضباب كان بيعمل خط
              // أفقي عند حرف الكارت (الضباب بيسحب لون الصفحة اللي تحت
              // الكارت فبيبان فرق ٥ درجات عند الحد). السطح بقى تدرّج
              // مصمت من الشفاف للون الصفحة على ٢٤pt — الكارت بيذوب فيه
              // من غير أي حد، والمحتوى اللي تحته مش مقروء لأن السطح مصمت.
              // (543) سطح ثابت فوق محتوى بيتحرك: حدود بتخليه طبقة متخزّنة
              // بدل ما يتدرّج من أول وجديد كل فريم. نفس البكسلات.
              child: RepaintBoundary(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        p.page.withValues(alpha: 0),
                        p.page,
                        p.page,
                      ],
                      stops: const [0, .133, 1],
                    ),
                  ),
                ),
              ),
            ),
          ),
        if (!voiceOpen)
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
                  // (543) الكومبوزر ثابت فوق قايمة بتتحرك: حدود بتخليه طبقة
                  // متخزّنة بدل ما يتدرّج/يتقص كل فريم. نفس البكسلات.
                  RepaintBoundary(
                    child: _Composer(
                    // (406) المايك بيفتح التقاط الصوت نفسه، مش قائمة ذاكرة
                    // الصوت. القايمة لسه موجودة من الإعدادات.
                    // (437) وبيفتح الفورم والتسجيل شغال في الكومبوزر بتاعه
                    // (الترتيب اللي اتختار)، مش شيت الصوت.
                    // (456) المايك بيفتح كارت صوت صغير على الرئيسية، مش
                    // شاشة الإضافة. «+» هي اللي بتفتح الفورم الفاضي.
                    // (458) الكارت بيترسم جوه الرئيسية تحت كارت الرصيد،
                    // فالمفتاح state مش شيت.
                    onSpeak: () =>
                        ref.read(voiceCardOpen.notifier).state = true,
                    // والكتابة بتفتح شيت الإضافة على المبلغ في التركيز،
                    // مش على شاشة اختيار.
                    onWrite: () => openAddScreen(context, focusAmount: true),
                  )),
              ],
            ),
          ),
        ),
        // (472) تعتيم خفيف ورا الشيت على طريقة iOS: الكارت أبيض وبيقطع صف
        // أبيض في الرئيسية، ومن غير التعتيم مفيش حد بيبان. ١٨٪ بس — الرئيسية
        // لسه بتتقري وراه. لو اتشال: احذف البلوك ده وبس، مفيش أي حاجة تانية
        // بتعتمد عليه.
        if (voiceOpen)
          Positioned.fill(
            // (472) بيطلع بتلاشي ١٨٠ms مع طلوع الكارت، مش نقلة واحدة.
            child: IgnorePointer(
              child: TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: kVoiceScrim),
                duration: Mot.state,
                curve: Curves.easeOutCubic,
                builder: (c, v, _) => ColoredBox(
                  key: const ValueKey('voice-scrim'),
                  color: Colors.black.withValues(alpha: v),
                ),
              ),
            ),
          ),
        // (462) كارت الصوت: المايك مرساة تحت، والكارت بيعلى لفوق.
        if (voiceOpen)
          Positioned(
            left: Sp.x12,
            right: Sp.x12,
            bottom: cardBottom,
            child: VoiceCard(
              maxHeight: cardRoom,
              onClose: () => ref.read(voiceCardOpen.notifier).state = false,
            ),
          ),
      ],
      ),
      );
    });
  }

  /// (484) عنوان سطر التحويل في حركات النهارده: النوع + الطرفين.
  String _xferTitle(AppData d, Tx x, String Function(String) t) {
    String name(String? id) {
      for (final w in d.wallets) {
        if (w.id == id) return walletLabel(w.name);
      }
      return '';
    }

    final a = name(x.w);
    final b = name(x.w2);
    final parts = [
      t('type_transfer'),
      if (a.isNotEmpty) '${t('from')} $a',
      if (b.isNotEmpty) '${t('to')} $b',
    ];
    return parts.join(' · ');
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
      const SizedBox(height: Sp.x12),
      card,
      const SizedBox(height: Sp.x12),
      entries,
    ];
  }
}

// =====================================================================
// تصميم جديد مطابق للتطبيق القديم (v15)
// =====================================================================








/// (336) كارت الهيرو زي الموك: تسمية + شريحة العدّاد + شرايط رأسية + الرقم
/// + السطر التحتي + فاصل + صف (حلقة النسبة / شريحة المحفظة).
/// (444) التاب المفتوح في الشل. الكارت بيسأل عنه عشان التايمر يشتغل
/// والرئيسية هي الظاهرة بس، مش وهو في تاب تاني.
final ValueNotifier<int> homeTabIndex = ValueNotifier<int>(0);

/// (444) الساعة اللي الكارت بيقرا منها. الاختبار بيحطها عشان يشوف السؤال
/// بيظهر لما وقته يعدّي والتطبيق مفتوح.
DateTime Function() homeNow = DateTime.now;

/// كارت السؤال اليومي (182): مرة واحدة في اليوم على الرئيسية —
/// «آه، سجّلها» بتسجل العملية بالمبلغ والبند، «لأ» بتخفي السؤال للنهارده بس.
/// (444) رجع على الرئيسية بعد ما كان متشال من ٢٤٤ (كان مش في موك)، وبقى
/// بيعيد السؤال كل ٢٠ ثانية بدل ما يستنى بناء الشاشة.
class _DailyQCard extends ConsumerStatefulWidget {
  const _DailyQCard();

  @override
  ConsumerState<_DailyQCard> createState() => _DailyQCardState();
}

class _DailyQCardState extends ConsumerState<_DailyQCard>
    with WidgetsBindingObserver {
  late DateTime _now = _clock();
  Timer? _tick;

  DateTime _clock() => homeNow();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    homeTabIndex.addListener(_onTab);
    _arm();
  }

  @override
  void dispose() {
    _tick?.cancel();
    homeTabIndex.removeListener(_onTab);
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  void _onTab() {
    _arm();
    if (mounted) setState(() => _now = _clock());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState st) {
    if (st == AppLifecycleState.resumed) {
      _arm();
      if (mounted) setState(() => _now = _clock());
    } else {
      _tick?.cancel();
      _tick = null;
    }
  }

  /// (444) تايمر ٢٠ ثانية بيشتغل بس والرئيسية هي التاب المفتوح والتطبيق
  /// قدام. أسوأ حالة: الكارت بيظهر بعد ٢٠ ثانية من وقته، مش لدقيقة كاملة.
  void _arm() {
    _tick?.cancel();
    _tick = null;
    if (homeTabIndex.value != 0) return;
    _tick = Timer.periodic(const Duration(seconds: 20), (_) {
      if (!mounted) return;
      setState(() => _now = _clock());
    });
  }

  /// (492) زرار نص في صف الأكشن: نص بلون الأكسنت، ٤٤ لمس، ونص المسافة.
  Widget _dqAction(AppScope a, String label, VoidCallback onTap) => Expanded(
        child: PressDim(
          onTap: onTap,
          child: SizedBox(
            height: 50,
            child: Center(
              child: Text(label,
                  style: TextStyle(
                      fontSize: Fs.body,
                      fontWeight: FontWeight.w500,
                      color: a.acc[0])),
            ),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final a = AppScope.of(context);
    final t = a.tr.t;
    final p = a.pal;
    final d = ref.watch(appProvider);
    final today = isoDay(_now);
    // (439) السؤال ما بيظهرش قبل وقته. الوقت الافتراضي هو وقت التذكير اليومي.
    final q = pendingQuestion(d, _now, RemPrefs.from(d.rest).time);
    if (q == null) return const SizedBox.shrink();
    final qq = q;
    final cur = d.settings.cur;

    // (530) «نعم» بقى بيفتح الإضافة والقيم جاهزة للمراجعة، مش بيسجّل على
    // طول. «تخطّي» بيخفي السؤال لبكرة. التسجيل بيحصل من شاشة الإضافة نفسها.
    void markDone() {
      final n = ref.read(appProvider.notifier);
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
                  child: Icon(catGlyph(qq.cat) ?? CupertinoIcons.tag_fill, size: Fs.p22, color: Colors.white),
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
                            .replaceFirst('{a}', amtText(qq.amt, cur))
                            .replaceFirst('{c}', qq.cat),
                        style: TextStyle(fontSize: Fs.p12_5, height: 1.4, color: p.mut),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            // (492) حوار آبل جوه كارت: خط hairline أفقي، وتحته صف أكشن من
            // زرارين نص متساويين بلون الأكسنت، من غير أي خلفية مليانة،
            // ومساحة لمس ٤٤ لكل واحد. «لأ» على اليمين و«أيوه» على الشمال.
            const SizedBox(height: Sp.x12),
            Container(height: .5, color: p.line),
            Row(
              children: [
                _dqAction(a, t('dq_no'), () => markDone()),
                Container(width: .5, height: 22, color: p.line),
                _dqAction(a, t('dq_yes'), () {
                  markDone();
                  showAppSheet(
                    context,
                    AddScreen(
                      inSheet: true,
                      preType: 'expense',
                      preCat: qq.cat,
                      preAmt: qq.amt,
                      preNote: qq.q,
                    ),
                  );
                }),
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
Widget _walletChipsReal(BuildContext c, AppScope a, Pal p, List<Wallet> ws,
    Map<String, num> bal, String cur, Map<String, Map<String, dynamic>> bank,
    {Widget? head,
    // (549) صف زيادة في آخر الكارت (اقتراح مصدر) — بيتشال لوحده لما يخلص.
    Widget? tail}) {
  if (ws.isEmpty) return const SizedBox.shrink();
  // (425) كارت محافظ واحد، صف لكل محفظة — الشكل اللي اتختار من المعاينات.
  // بدل شرائح جنب بعض: رمز المحفظة واسمها في الأول، المبلغ في الآخر، خط شعرة
  // بين الصفوف، وسهم في آخر كل صف. مفيش سكرول ومفيش تحديد.
  final rows = <Widget>[];
  for (var i = 0; i < ws.length; i++) {
    final w = ws[i];
    final last = i == ws.length - 1;
    final wc = w.cur.isEmpty ? cur : w.cur;
    rows.add(GestureDetector(
      behavior: HitTestBehavior.opaque,
      // (425) السهم بيفتح شاشة المحافظ — نفس الوجهة اللي الإعدادات والخطة
      // بيفتحوها، مش وجهة جديدة.
      onTap: () => Navigator.of(c).push(
          MaterialPageRoute<void>(builder: (_) => const WalletsScreen())),
      child: Column(
        children: [
      Container(
      // (491) minHeight ٤٤ مش height: عند ١٣٠٪ سطر المحفظة بقى سطرين
      // (الاسم + غطّي العجز) و٤٤ الثابتة كانت بتعمل overflow.
      constraints: const BoxConstraints(minHeight: 44),
      padding: const EdgeInsets.symmetric(horizontal: Sp.x16, vertical: Sp.x4),
      decoration: const BoxDecoration(),
      child: Row(
        children: [
          // (529bc) زي المرجع: تايل ملوّن فاتح لكل محفظة والرمز بلونها.
          // (529bf) لوجو البنك الحقيقي لو عنده واحد، وإلا الأيقونة المرسومة.
          Builder(builder: (_) {
            final logo = brandAssetForName(w.name);
            if (logo != null) {
              return ClipRRect(
                borderRadius: BorderRadius.circular(Rd.xs),
                child: Image.asset(logo,
                    width: 30,
                    height: 30,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => Container(
                          width: 30,
                          height: 30,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: illTile(walletIll(w.ico)),
                            borderRadius: BorderRadius.circular(Rd.m),
                          ),
                          child: IllIcon(walletIll(w.ico), size: 18),
                        )),
              );
            }
            return Container(
              width: 30,
              height: 30,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: illTile(walletIll(w.ico)),
                borderRadius: BorderRadius.circular(Rd.xs),
              ),
              child: IllIcon(walletIll(w.ico), size: 18),
            );
          }),
          const SizedBox(width: Sp.x12),
          Expanded(
            // (492) صف المحفظة سطر واحد زي إخواته: الاسم بس. سطر «غطّي
            // العجز» خرج من الكارت (كان بيكرّر نفس المبلغ في نفس الصف
            // وبيطوّل الصف عن إخواته) — الإجراء مكانه شاشة المحافظ.
            child: Text(w.name.isEmpty ? a.tr.t('wallet') : w.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                    fontSize: Fs.bodyL,
                    fontWeight: FontWeight.w500,
                    color: p.text)),
          ),
          // (413) الرصيد بيكتب نفسه لما يتغيّر.
          // (435) تحت الصفر: الرقم نفسه بأحمر المصروف وبوزن أتقل، ويفضل
          // أحمر لحد ما المحفظة ترجع صفر أو فوق — الحالة مشتقة من الرصيد،
          // فبترجع في نفس الفريم اللي بتتغطى فيه.
          AnimNum(
              value: bal[w.id] ?? 0,
              builder: (ctx, v) => Text(amtText(v, wc),
                  maxLines: 1,
                  style: TextStyle(
                      fontSize: Fs.bodyL,
                      fontWeight: v < 0 ? FontWeight.w700 : FontWeight.w600,
                      color: v < 0 ? expText(p) : p.text))),
          const SizedBox(width: 4),
          Icon(disclosureIcon(c), size: 13, color: p.mut),
        ],
      ),
      ),
          if (bank[w.id] != null) _bankLine(c, a, p, bank[w.id]!, wc),
          // (487ب) فاصل شعرة رمادية (~٩٪ أسود) بيبدأ بعد التايل وبيوصل
          // لحرف حشو الكارت — كان خط أسود على عرض الصف كله.
          if (!last)
            Padding(
              padding: const EdgeInsetsDirectional.only(
                  start: Sp.x16 + 30 + Sp.x12, end: Sp.x16),
              child: Container(
                height: 1 / MediaQuery.of(c).devicePixelRatio,
                color: Colors.black.withValues(alpha: .09),
              ),
            ),
        ],
      ),
    ));
  }

  return Padding(
    // (529bc) فجوة المرجع تحت الكارت الأزرق: ١٦ مش ١٢، وصفر تحت الكارت.
    // (490) الحشو الأفقي اتشال: القايمة بتحط ١٦ أصلًا، فكان الكارت الأبيض
    // بيبقى ٣٢ من الجناب والكارت الأزرق ١٦ — مينا شافها «صندوق أصغر».
    padding: const EdgeInsets.only(top: Sp.x12),
    child: Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: Skin.surface,
        borderRadius: BorderRadius.circular(Rd.xxl),
        boxShadow: cardShadowOf(p),
      ),
      child: Column(children: [
        if (head != null)
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(
                Sp.x16, Sp.x16, Sp.x16, Sp.x8),
            child: head,
          ),
        ...rows,
        if (tail != null) tail,
        // (490) آخر صف على ١٦ من حرف الكارت السفلي — نفس كل الكروت.
        const SizedBox(height: Sp.x16),
      ]),
    ),
  );
}

/// (491) أول محفظة واحدة تكفي تغطية عجز [w]، أو null لو مفيش.
/// (435) كانت بتحسب جوه صف الإجراء؛ (491) الصف خرج من كارت الحسابات،
/// والحساب نفسه بقى مشترك بين سطر المحفظة وشاشة المحافظ.
Wallet? coverFor(List<Wallet> ws, Map<String, num> bal, Wallet w) {
  final deficit = -(bal[w.id] ?? 0);
  if (deficit <= 0) return null;
  for (final x in ws) {
    if (x.id == w.id) continue;
    // (491) نفس العملة بس: تحويل من عملة تانية مش بيغطي العجز فعلًا.
    if (x.cur != w.cur) continue;
    if ((bal[x.id] ?? 0) >= deficit) return x;
  }
  return null;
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
              Icon(iconOfEmojiOr(ico, CupertinoIcons.creditcard),
                  size: Fs.titleL, color: p.text),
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
                child: Text(AppScope.of(context).tr.t('hero_wallets'),
                    style: TextStyle(
                        fontSize: Fs.title,
                        fontWeight: FontWeight.w800,
                        color: p.text)),
              ),
              Text(kPreviewAmount,
                  style: TextStyle(
                      fontSize: Fs.body,
                      fontWeight: FontWeight.w700,
                      color: p.text)),
            ],
          ),
          const SizedBox(height: Sp.x12),
          row('🏦', kPreviewBank, kPreviewBankAmount),
          row('📱', kWalVodafone, kPreviewVodafoneAmount),
          row('💵', kWalCash, kPreviewCashAmount),
        ],
      ),
    );
  }
}


/// (392) الكومبوزر زي المرجع اللي مينا بعته: كبسولة بيضا فيها دايرة زرقا
/// بأيقونة موجة في الطرف، حقل رمادي مدوّر جواها فيه النص الإرشادي، وطيّارة
/// ورقة في الطرف التاني. دايرة الصوت هدفها ٤٤ (٤٨ مع الهوامش)، والحقل
/// والطيّارة بيفتحوا شاشة الإضافة — التقسيم زي ما هو مطلوب: نص وكتابة.
/// (410) دايرة المايك: 44dp مرسومة، هدف لمس 48، ورد فعل لمس زي تابات
/// الدوك بالظبط (0.94 في 120ms + هابتيك اختيار). مفيش تشكيل تحت الصباع:
/// مفيش حاجة في iOS بتتلوّى، والحاجة اللي بتتلوّى في مكانها هي الرد
/// القياسي — تصغير خفيف وتغميق خفيف.
class _MicButton extends StatefulWidget {
  final VoidCallback onTap;
  final Color color;
  const _MicButton({required this.onTap, required this.color});
  @override
  State<_MicButton> createState() => _MicButtonState();
}

class _MicButtonState extends State<_MicButton> {
  bool _down = false;

  void _set(bool v) {
    if (_down == v) return;
    setState(() => _down = v);
  }

  @override
  Widget build(BuildContext context) {
    final c = _down
        ? Color.lerp(widget.color, const Color(0xFF000000), .10)!
        : widget.color;
    return GestureDetector(
      onTap: widget.onTap,
      onTapDown: (_) {
        _set(true);
        HapticFeedback.selectionClick();
      },
      onTapUp: (_) => _set(false),
      onTapCancel: () => _set(false),
      behavior: HitTestBehavior.opaque,
      // (393) الدايره المرسومة ٤٤ زي المرجع، وهدف اللمس ٤٨: أندرويد
      // بيطلب ٤٨dp، والكبسولة ٥٦ فالمساحة موجودة من غير ما الشكل يتغيّر.
      child: SizedBox(
        width: 48,
        height: 48,
        child: Center(
          child: AnimatedScale(
            scale: _down && !noAnim ? 0.94 : 1.0,
            duration: Mot.press,
            curve: Curves.easeOut,
            child: AnimatedContainer(
              duration: Mot.press,
              curve: Curves.easeOut,
              width: 32,
              height: 32,
              alignment: Alignment.center,
              decoration: BoxDecoration(color: c, shape: BoxShape.circle),
              child: const Icon(CupertinoIcons.waveform,
                  size: 22, color: Colors.white),
            ),
          ),
        ),
      ),
    );
  }
}

class _Composer extends StatelessWidget {
  final VoidCallback onSpeak, onWrite;
  const _Composer({required this.onSpeak, required this.onWrite});

  @override
  Widget build(BuildContext context) {
    final a = AppScope.of(context);
    final p = a.pal;
    final t = a.tr.t;
    // (427) الشكل اللي اتختار: كبسولة واحدة، والحقل والمايك جوّاها — مش
    // كبسولة حاوية وحقل جواها ودايرة جنبه. الحقل بيفتح الإضافة زي ما كان،
    // والمايك بيفتح شيت الصوت زي ما كان.
    // (427) ٤٨ مش ٤٤: هدف لمس المايك لازم ٤٨ (حارس 392)، فالكبسولة
    // بقت ٤٨ ودايرة المايك ٣٢ جوّاها — ٤ نقط فرق في الارتفاع مش باينة،
    // والهدف زي ما كان.
    return Container(
      key: const ValueKey('home-composer'),
      height: 48,
      padding: const EdgeInsetsDirectional.fromSTEB(Sp.x14, 0, Sp.x6, 0),
      decoration: BoxDecoration(
        color: p.inp,
        borderRadius: BorderRadius.circular(Rd.xxl),
      ),
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              button: true,
              label: t('today_write'),
              child: PressHighlight(
                onTap: onWrite,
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
          Semantics(
            button: true,
            label: t('today_speak'),
            child: _MicButton(onTap: onSpeak, color: a.acc[0]),
          ),
        ],
      ),
    );
  }
}

/// (528) سطر البنك تحت الرصيد المحسوب: «البنك: 13,500 ج.م — رسالة ٢٠ ديسمبر»،
/// وتحته تنبيه الفرق لما يبقى فيه فرق. مفيش أي حاجة لما الفرق = ٠.
/// الرقم هنا للعرض بس — مش بيدخل الدفتر ولا بيعدّل المحفظة من نفسه.
Widget _bankLine(
    BuildContext context, AppScope a, Pal p, Map<String, dynamic> info, String cur) {
  final t = a.tr.t;
  final amt = info['amt'];
  final ts = info['ts'];
  final diff = info['diff'];
  if (amt is! num) return const SizedBox.shrink();
  final when = ts is num
      ? smsStamp(DateTime.fromMillisecondsSinceEpoch(ts.toInt()))
      : '';
  return Padding(
    padding: const EdgeInsetsDirectional.only(
        start: Sp.x16 + 30 + Sp.x12, end: Sp.x16, bottom: Sp.x16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          t('w_bank_line')
              .replaceFirst('{a}', amtText(amt, cur))
              .replaceFirst('{d}', when),
          style: TextStyle(fontSize: Fs.small, color: p.mut),
        ),
        if (diff is num && diff.abs() > 0) ...[
          const SizedBox(height: Sp.x3),
          // (529j) الفرق بيفتح رسائل البنك — من هنا بيتظبط الرقم.
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => openBankSms(context),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  t('w_bank_gap').replaceFirst('{a}', amtText(diff.abs(), cur)),
                  style: const TextStyle(
                      fontSize: Fs.small,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFFB07A00)),
                ),
                const SizedBox(width: Sp.x4),
                Icon(disclosureIcon(context),
                    size: 11, color: const Color(0xFFB07A00)),
              ],
            ),
          ),
        ],
      ],
    ),
  );
}
