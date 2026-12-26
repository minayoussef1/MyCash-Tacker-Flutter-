import 'dart:async';

import 'package:flutter/foundation.dart';
import '../storage/drive_auto.dart';
import 'package:path_provider/path_provider.dart';
import 'dart:io';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../theme/display_prefs.dart';

import '../i18n/strings.dart';
import '../logic/budget_alerts.dart';
import '../logic/commit_logic.dart';
import '../logic/finance.dart';
import '../notify/reminders.dart';
import '../notify/low_bal_bg.dart';
import '../notify/widget_sync.dart';
import '../logic/plan_logic.dart';
import '../models/cats.dart';
import '../models/models.dart';
import '../sms/bank_sms.dart';
import '../sms/bill_sms.dart';
import '../sms/sms_inbox.dart';
import '../util/format.dart';
import '../util/memo.dart';
import '../storage/store.dart';

final appProvider = StateNotifierProvider<AppNotifier, AppData>(
  (ref) => AppNotifier(AppData.empty()),
);

/// (275) نوع اللي اتحذف — عشان التراجع يعرف يرجّعه في مكانه بالظبط.
enum UndoKind { tx, wallet, walletMove, bill, rec, gam, sub, img, restore }

/// (283) اللي بيتحفظ عشان التراجع بعد حذف محفظة عليها عمليات: المحفظة نفسها
/// ومكانها، وقيم w/w2 القديمة لكل عملية اتغيّرت.
class WalletDeleteUndo {
  final Wallet w;
  final int index;
  final Map<String, List<String?>> prev;
  const WalletDeleteUndo(this.w, this.index, this.prev);
}

/// (275) عنصر واحد في ستاك التراجع: الحاجة اللي اتشالت + مكانها + جملة تتعرض
/// في شريط التراجع. مفيش نسخة كاملة من البيانات هنا (ماعدا الاسترجاع، لأن
/// العملية نفسها بتستبدل كل حاجة).
class UndoEntry {
  final UndoKind kind;
  final Object? item;
  final int index;

  /// مفتاح الترجمة اللي بيتعرض في الشريط
  final String label;
  const UndoEntry(this.kind, this.item, this.index, this.label);
}

/// الستاك نفسه: عنصر واحد بس في المرة — «آخر حاجة اتعملت» — والشريط بيفضل
/// ظاهر لحد أول إجراء تاني (مش ٤ ثواني زي الـ snackbar).
final ValueNotifier<UndoEntry?> undoEntry = ValueNotifier<UndoEntry?>(null);

/// (484) قد إيه في مساحة زيادة تحت الدوك لازم أي سطح عائم (شريط التراجع،
/// رسالة الانتظار) يقعد فوقها. الكومبوزر في الرئيسية بياخد ٥٦pt فوق الدوك،
/// ولو الشريط قعد فوق الدوك بس، مايك الكومبوزر بيطلع من فوقه زي ما اتشاف
/// على الجهاز. الشل هو اللي بيحدّثها مع التاب، مش أي ودجت أثناء البناء.
final ValueNotifier<double> dockExtraInset = ValueNotifier<double>(0);

class AppNotifier extends StateNotifier<AppData> {
  AppNotifier(super.state) {
    // (432) مفتاح إخفاء المبالغ بيوصل لكل تنسيق رقم من مكان واحد.
    kAmtHidden = state.settings.hide;
    // (435) المحافظ السالبة اللي موجودة وقت الفتح مش «عبور» — مسجّلة من غير
    // إشعار، عشان ما يترنّش كل مرة يفتح التطبيق.
    for (final w in state.wallets) {
      if (walletBalance(w, state.tx) < 0) _negWarned.add(w.id);
    }
    // (379) فحص «المتاح قل» مع فتح التطبيق، مش بس مع التغيير.
    checkLowBal();
  }

  /// وقت التراجع نفسه مش عايزين نمسح العنصر اللي بنستخدمه
  bool _undoing = false;

  // (435) تنبيه المحفظة السالبة: مرة واحدة لكل عبور.
  /// المحافظ اللي اتقال عنها سالبة وهي سالبة دلوقتي. بتتشال أول ما ترجع
  /// صفر أو فوق، فالعبور الجاي بيتقال تاني.
  final Set<String> _negWarned = {};
  /// أسماء اللي عبروا في نفس اللحظة — بيتجمّعوا في إشعار واحد.
  final List<String> _negPending = [];
  Timer? _negT;

  /// بيقارن أرصدة المحافظ قبل وبعد التغيير. اللي كان صفر أو فوق وبقى تحت
  /// الصفر = عبور واحد. صفّ واحد لكل عبور، ومفيش إعادة إطلاق على rebuild
  /// أو على فتح التطبيق، لأن الحالة محفوظة مش محسوبة من الشاشة.
  void _negCrossing(AppData before, AppData after) {
    final was = {for (final w in before.wallets) w.id: walletBalance(w, before.tx)};
    var crossed = false;
    for (final w in after.wallets) {
      final n = walletBalance(w, after.tx);
      final b = was[w.id] ?? 0;
      if (n >= 0) {
        _negWarned.remove(w.id);
        continue;
      }
      if (b < 0 || _negWarned.contains(w.id)) continue;
      _negWarned.add(w.id);
      _negPending.add(walletLabel(w.name, after.settings.lang));
      crossed = true;
    }
    if (crossed) _negNotifySoon(after);
  }

  /// (435) إشعار واحد بعد ٧٠٠ms: استيراد بيحط تلات محافظ تحت الصفر في نفس
  /// الثانية = إشعار واحد بأسمائهم، مش تلاتة.
  void _negNotifySoon(AppData d) {
    _negT?.cancel();
    _negT = Timer(const Duration(milliseconds: 700), () {
      if (_negPending.isEmpty) return;
      final names = List<String>.of(_negPending);
      _negPending.clear();
      final tr = Tr(d.settings.lang);
      final body = tr.t('neg_body').replaceFirst('{names}', names.join(' · '));
      Reminders.showNow(tr.t('neg_title'), body, id: 2);
    });
  }

  void _set(AppData d) {
    final before = state;
    // (432) قبل ما الواجهة تتبني: أي رقم بيتكتب بعد كده بيمر على المفتاح.
    kAmtHidden = d.settings.hide;
    // (435) العبور تحت الصفر بيتحسب هنا: ده المكان الوحيد اللي كل تغيير على
    // البيانات بيعدي منه، فالرصد والتنبيه مش محتاجين مستمعين ولا ويدجت.
    _negCrossing(before, d);
    state = d;
    applyUserCats(d.rest['cats']);
    if (!_undoing) undoEntry.value = null;
    Store.saveSoon(d);
    Reminders.syncSoon(d);
    // (270) ملخص الويدجت بيتحدّث مع أي تغيير
    WidgetSync.syncSoon(d);
    _budgetAlerts(before, d);
    checkLowBal();
  }

  /// (379) تنبيه «المتاح قل»: مرة واحدة عند كل عبور للحد، وبيتصفّر لما
  /// المتاح يرجع فوقه. صفر = مقفول. بيشتغل مع أي تغيير في البيانات وبعند
  /// فتح التطبيق (main بينده [checkLowBal]) — مفيش شغل في الخلفية، فالتنبيه
  /// بيوصل لما التطبيق يشتغل/يرجع للمقدمة، مش والتطبيق مقفول تمامًا.
  void checkLowBal() {
    final th = state.rest['lowBal'] is int ? state.rest['lowBal'] as int : 0;
    final fired = state.rest['lowBalFired'] == true;
    if (th <= 0) {
      if (fired) {
        state = state.copyWith(rest: {...state.rest, 'lowBalFired': false});
        Store.saveSoon(state);
      }
      return;
    }
    final avail = availableNow(state, DateTime.now());
    if (avail >= th) {
      if (fired) {
        state = state.copyWith(rest: {...state.rest, 'lowBalFired': false});
        Store.saveSoon(state);
      }
      return;
    }
    if (fired) return;
    state = state.copyWith(rest: {...state.rest, 'lowBalFired': true});
    Store.saveSoon(state);
    final tr = Tr(state.settings.lang);
    Reminders.showNow(
      tr.t('lowbal_title'),
      tr.t('lowbal_body')
          .replaceFirst('{n}', fmtNum(avail.round()))
          .replaceFirst('{t}', fmtNum(th))
          .replaceAll('{cur}', state.settings.cur),
      id: 24650,
      on: RemPrefs.from(state.rest).on,
    );
  }

  /// تنبيه ميزانية مرة واحدة في الشهر لكل بند: قرب من الحد (٨٠٪) وبعدها تعدّى.
  /// بيتنادى مع أي تغيير في الحركات، فبيغطي الإضافة والصوت والرسائل والمرتب.
  void _budgetAlerts(AppData before, AppData after) {
    if (identical(before.tx, after.tx)) return;
    if (after.rest['budgets'] is! Map) return;
    final scan = scanBudgets(after);
    if (scan.fresh.isEmpty) return;
    state = state.copyWith(rest: {...state.rest, 'budAlerts': scan.store});
    Store.saveSoon(state);
    final tr = Tr(state.settings.lang);
    for (var i = 0; i < scan.fresh.length; i++) {
      Reminders.showNow(budgetAlertTitle(tr),
          budgetAlertBody(tr, scan.fresh[i], state.settings.cur),
          id: 24600 + i, on: RemPrefs.from(state.rest).on);
    }
  }

  void setTheme(String v) =>
      _set(state.copyWith(settings: state.settings.copyWith(theme: v)));
  /// النمط (فاتح/داكن/تلقائي) — دايماً على نسخة الزجاج بعد ما شيلنا مستويات الأداء
  /// استبدال كل البيانات (تبديل الحساب)
  void replaceAll(AppData x) => _set(x);

  /// (402) سحب-لتحت. التطبيق مفيش وراه سيرفر، فالإيماءة مش بتجيب حاجة من
  /// برّه — ومش المفروض نتخيّل حاجة تجيب. اللي بتعمله بجد:
  ///  ١. بتفلّش الكتابة المستنية على الديسك (عشان مفيش شغل معلّق).
  ///  ٢. بتمسح الكاشات المحسوبة.
  ///  ٣. بتبعت الحالة من تاني، فاللي بيتحسب من «دلوقتي» (تاريخ اليوم،
  ///     ميزانية اليوم، الأيام الباقية في الشهر) يتعاد.
  /// مفيش قراءة من الملف هنا بالعمد: القراءة بتستبدل الذاكرة، وملف تالف أو
  /// قديم كان ممكن يمسح شغل لسه في الذاكرة.
  Future<void> pullRefresh() async {
    await Store.flushPending();
    clearAllMemo();
    _set(state.copyWith());
  }

  void setMode(String m) {
    // مفيش مستويات أداء خلاص: النمط دايماً بياخد نسخة الزجاج (سلوك High)
    final th = m == 'auto' ? 'auto' : (m == 'dark' ? 'glass' : 'glasslight');
    setTheme(th);
  }

  /// لون مخصص (لونين): بيتحفظ ويتفعّل
  void setAccCustom(List<String> hex2) => _set(state.copyWith(
      settings: state.settings.copyWith(accent: 'custom', accC: hex2)));

  // (351) التمويه: كاتب واحد بس — بيضبط المفتاح والقوة مع بعض.
  void setBlur(String v) {
    setRest('noBlur', v == 'off');
    if (v != 'off') {
      setRest('blurScale', (v == 'soft' ? kBlurSoft : kBlurStrong).toStringAsFixed(2));
    }
  }

  /// (379) حد تنبيه «المتاح قل»: بيحفظ، بيفحص فورًا، وبيجدول/بيلغي مهمة
  /// الخلفية اليومية عشان التنبيه يوصل والتطبيق مقفول.
  void setLowBal(int v) {
    final val = v < 0 ? 0 : v;
    setRest('lowBal', val);
    LowBalBg.syncSchedule(state);
  }

  void setLang(String v) =>
      _set(state.copyWith(settings: state.settings.copyWith(lang: v)));
  void setAccent(String v) =>
      _set(state.copyWith(settings: state.settings.copyWith(accent: v)));

  void setHide(bool v) =>
      _set(state.copyWith(settings: state.settings.copyWith(hide: v)));
  void setName(String v) =>
      _set(state.copyWith(settings: state.settings.copyWith(name: v)));
  void setCur(String v) =>
      _set(state.copyWith(settings: state.settings.copyWith(cur: v)));
  // (286) اليوم بقى 1..31: مرتب يوم 30 ما كانش يتسجل خالص قبل كده.
  void setStartDay(int v) => _set(state.copyWith(
      settings: state.settings.copyWith(startDay: v.clamp(1, 31).toInt())));
  void setWeekStart(int v) => _set(state.copyWith(
      settings: state.settings.copyWith(weekStart: v.clamp(1, 7).toInt())));
  void setTithe(num v) => _set(state.copyWith(
      settings: state.settings.copyWith(tithe: v.clamp(0, 100))));

  // (565) مينا: «لو قافل الزجاج السائل لازم كمان أقفل البلور». الزجاج والتمويه
  // بقوا مفتاح واحد فعليًا: قفل الزجاج بيقفل التمويه في نفس الحفظ، فمفيش حالة
  // شريط شبه شفاف بين الاتنين. (فتح الزجاج تاني مش بيرجّع التمويه لوحده —
  // المفتاح بيفضل مقفول لحد ما المستخدم يفتحه.)
  void setRest(String k, dynamic v) {
    final m = <String, dynamic>{...state.rest, k: v};
    if (k == 'liquidGlass' && v == false) m['noBlur'] = true;
    _set(state.copyWith(rest: m));
  }
  void addTxs(List<Tx> l) => _set(state.copyWith(tx: [...state.tx, ...l]));

  // ---- رسائل البنك والمحفظة (محلي بالكامل، مفيش أي حاجة بتطلع من الجهاز) ----

  void setSmsOn(bool v) => setRest('smsOn', v);

  /// المصادر اللي المستخدم اختارها: اسم المرسل ونوعه.
  void setSmsSources(List<SmsSource> list) =>
      setRest('smsSenders', [for (final s in list) s.toJson()]);

  void addSmsSource(SmsSource s) {
    final list = SmsInbox.sources(state)
        .where((e) => e.name.toLowerCase() != s.name.toLowerCase())
        .toList();
    setSmsSources([...list, s]);
  }

  void delSmsSource(String name) {
    // (306) حذف مصدر رسائل بقى قابل للتراجع.
    final before = state;
    setSmsSources(SmsInbox.sources(state).where((e) => e.name != name).toList());
    undoEntry.value = UndoEntry(UndoKind.restore, before, 0, 'undo_sms_src');
  }

  void setSmsSourceType(String name, String type) => setSmsSources([
        for (final e in SmsInbox.sources(state))
          e.name == name ? SmsSource(e.name, type) : e
      ]);

  void _smsSeenPush(List<String> ids, Set<String> seen) {
    final all = [...seen, ...ids];
    final capped = all.length > SmsInbox.maxSeen
        ? all.sublist(all.length - SmsInbox.maxSeen)
        : all;
    setRest('smsSeen', capped);
  }

  /// بتضيف عناصر للانتظار بعد ما تشيل المكرر.
  /// الحركات بتتعلّم "مقروءة" على طول، والفواتير لأ: لازم المستخدم يأكدها أو يتجاهلها.
  int _smsQueue(List<SmsPending> items, {required bool markSeen}) {
    if (items.isEmpty) return 0;
    final seen = <String>{...SmsInbox.seen(state)};
    final pend = SmsInbox.pending(state);
    final have = {for (final p in pend) p.pid};
    final add = <SmsPending>[];
    for (final it in items) {
      if (seen.contains(it.pid) || have.contains(it.pid)) continue;
      add.add(it);
      have.add(it.pid);
    }
    if (add.isEmpty) return 0;
    final all = [...add, ...pend]..sort((a, b) => b.when.compareTo(a.when));
    setRest('smsPending', [for (final p in all) p.toJson()]);
    if (markSeen) _smsSeenPush([for (final a in add) a.pid], seen);
    return add.length;
  }

  int smsAdd(List<BankSms> items) =>
      _smsQueue([for (final b in items) SmsPending.tx(b)], markSeen: true);

  int smsAddBills(List<BillSms> items) =>
      _smsQueue([for (final b in items) SmsPending.bill(b)], markSeen: false);

  void smsDrop(String pid) => setRest('smsPending',
      [for (final p in SmsInbox.pending(state)) if (p.pid != pid) p.toJson()]);

  /// تجاهل: بيتشال من الانتظار وبيتفتكر عشان ما يرجعش تاني.
  void smsDismiss(String pid) {
    // (306) التجاهل بيمسح الرسالة من الانتظار ويسجّلها كـ«متشافت»، فبقى قابل
    // للتراجع — التراجع بيرجّع الرسالة وقايمة اللي اتشاف.
    final before = state;
    smsDrop(pid);
    _smsSeenPush([pid], SmsInbox.seen(state));
    undoEntry.value = UndoEntry(UndoKind.restore, before, 0, 'undo_sms_dismiss');
  }

  /// تأكيد فاتورة: بقت فاتورة حقيقية في قائمة الفواتير.
  bool smsConfirmBill(String pid) {
    final hit =
        SmsInbox.pending(state).where((p) => p.pid == pid && p.bill != null).toList();
    if (hit.isEmpty) return false;
    billFromSms(hit.first.bill!);
    smsDismiss(pid);
    return true;
  }

  void smsClear() {
    // (306) مسح كل الرسائل المعلّقة بقى قابل للتراجع.
    final before = state;
    setRest('smsPending', const []);
    undoEntry.value = UndoEntry(UndoKind.restore, before, 0, 'undo_sms_clear');
  }

  /// فاتورة جاية من رسالة: بتتضاف مرة واحدة لكل خط، ولو الرسالة اتكررت
  /// بيتحدّث المبلغ والميعاد بدل ما تتحط فاتورة تانية.
  /// بترجع true لو دي أول مرة.
  bool billFromSms(BillSms b) {
    final list = _maps('bills');
    final name = '${b.title} · ${b.line}';
    final json = Bill(b.id, name, b.amount, b.due.day).toJson();
    var found = false;
    final out = <Map<String, dynamic>>[];
    for (final m in list) {
      if ('${m['id']}' == b.id) {
        out.add({...m, ...json});
        found = true;
      } else {
        out.add(m);
      }
    }
    if (!found) out.add(json);
    setRest('bills', out);
    final meta = state.rest['billSms'];
    final map = meta is Map ? Map<String, dynamic>.from(meta) : <String, dynamic>{};
    map[b.id] = {
      'due': isoDay(b.due),
      'days': b.days,
      'amt': b.amount,
      'at': DateTime.now().millisecondsSinceEpoch,
    };
    setRest('billSms', map);
    return !found;
  }

  /// اختيار مصدر رصيد المحفظة (ALEXBANK / VF Cash).
  void setWalletSource(String walletId, String? src) {
    final m = state.rest['walletSrc'];
    final map = m is Map ? Map<String, dynamic>.from(m) : <String, dynamic>{};
    if (src == null || src.isEmpty) {
      map.remove(walletId);
    } else {
      map[walletId] = src;
    }
    setRest('walletSrc', map);
  }

  void _smsAnchor(String walletId, num amt, int ts, String id) {
    final m = state.rest['balAnchor'];
    final map = m is Map ? Map<String, dynamic>.from(m) : <String, dynamic>{};
    map[walletId] = {'amt': amt, 'ts': ts, 'id': id};
    setRest('balAnchor', map);
  }

  void _smsNote(String walletId, num? diff) {
    final m = state.rest['balNote'];
    final map = m is Map ? Map<String, dynamic>.from(m) : <String, dynamic>{};
    if (diff == null) {
      map.remove(walletId);
    } else {
      map[walletId] = {'diff': diff, 'at': DateTime.now().millisecondsSinceEpoch};
    }
    setRest('balNote', map);
  }

  /// ربط رقم حساب بمحفظة عشان الرسائل الجاية تختارها لوحدها.
  void smsMap(String? account, String walletId) {
    if (account == null || account.isEmpty || walletId.isEmpty) return;
    final m = state.rest['smsAcct'];
    final map = m is Map ? Map<String, dynamic>.from(m) : <String, dynamic>{};
    map[account] = walletId;
    setRest('smsAcct', map);
  }

  /// تحويل رسالة معلّقة لمعاملة عادية بعد ما المستخدم يأكدها.
  void smsCommit(String id, {
    required String cat,
    String note = '',
    String? walletId,
    num? amount,
  }) {
    final hit = SmsInbox.pending(state)
        .where((p) => p.kind == 'tx' && p.tx != null && p.tx!.id == id)
        .toList();
    if (hit.isEmpty) return;
    final item = hit.first;
    final b = item.tx!;
    final expected = walletId == null ? null : SmsInbox.bankBalance(state, walletId);
    final now = DateTime.now();
    addTx(Tx(
      id: '${now.millisecondsSinceEpoch}',
      type: b.txType,
      cat: cat,
      amt: amount ?? b.amount,
      note: note.isEmpty ? (b.party ?? '') : note,
      date: isoDay(b.when),
      t: b.when.millisecondsSinceEpoch,
      w: walletId,
      extra: {'sms': b.id},
    ));
    if (walletId != null) {
      smsMap(b.account, walletId);
      // بنربط المحفظة بالمصدر أول مرة بس، عشان ما نكسرش ربط قديم بمصدر تاني.
      if (SmsInbox.sourceOf(state, walletId) == null) {
        setWalletSource(walletId, b.source);
      }
    }
    if (walletId != null && b.balance != null) {
      final diff = b.balance! - (expected ?? b.balance!);
      _smsNote(walletId, diff.abs() < .5 ? null : diff);
      _smsAnchor(walletId, b.balance!, b.when.millisecondsSinceEpoch, b.id);
    }
    smsDismiss(item.pid);
  }

  // ---- (292) تصنيفات المستخدم: إضافة، تعديل، حذف ----
  /// الفئات المدمجة بتفضل زي ما هي؛ اللي هنا بيتزاد عليها.
  /// بنقرا من rest مباشرة مش من الكاش العام، عشان أي نسخة AppData تبقى
  /// مستقلة (اختبارات، استرجاع نسخة، شاشة تانية).
  List<CatDef> get cats => _catsIn(state.rest['cats']);

  static List<CatDef> _catsIn(dynamic v) {
    if (v is! List) return const [];
    final out = <CatDef>[];
    for (final e in v) {
      if (e is! Map) continue;
      final c = CatDef.fromJson(Map<String, dynamic>.from(e));
      if (c.name.isNotEmpty) out.add(c);
    }
    return out;
  }

  void _saveCats(List<CatDef> list) =>
      setRest('cats', [for (final c in list) c.toJson()]);

  /// (500) ترتيب الفئات من وضع التعديل — بيتحفظ بنفس ترتيب القايمة.
  void reorderCats(List<CatDef> list) => _saveCats(list);

  /// بيضيف فئة جديدة أو بيستبدل اللي بنفس الاسم.
  void saveCat(CatDef c) {
    final name = c.name.trim();
    if (name.isEmpty) return;
    final out = [for (final x in cats) if (x.name != name) x, c];
    _saveCats(out);
  }

  /// تعديل فئة موجودة. لو الاسم اتغيّر، كل حاجة بتشاور على الاسم القديم
  /// بتتغيّر معاه في نفس الحفظ: الحركات، أجزاء الحركة، الميزانيات.
  void editCat(String oldName, CatDef next) {
    final name = next.name.trim();
    if (name.isEmpty) return;
    final out = [for (final x in cats) if (x.name != oldName) x, next];
    final renaming = name != oldName;
    List<Tx> tx = state.tx;
    Map<String, dynamic> rest = Map<String, dynamic>.from(state.rest);
    if (renaming) {
      tx = [
        for (final t in tx)
          if (t.cat == oldName || t.parts.any((p) => p.cat == oldName))
            t.copyWith(
              cat: t.cat == oldName ? name : t.cat,
              parts: [
                for (final p in t.parts)
                  p.cat == oldName
                      ? TxPart(cat: name, amt: p.amt, note: p.note)
                      : p
              ],
            )
          else
            t
      ];
      final b = rest['budgets'];
      if (b is Map && b.containsKey(oldName)) {
        final m = Map<String, dynamic>.from(b);
        m[name] = m.remove(oldName);
        rest['budgets'] = m;
      }
    }
    rest['cats'] = [for (final c in out) c.toJson()];
    _set(state.copyWith(tx: tx, rest: rest));
  }

  /// حذف فئة. الحركات اللي عليها بتتنقل لفئة تانية، أو تفضل من غير تصنيف.
  void deleteCat(String name, {String moveTo = ''}) {
    // (306) حذف تصنيف بيعيد كتابة كل حركة عليه ويمسح ميزانيته: بقى قابل للتراجع.
    final before = state;
    final out = [for (final x in cats) if (x.name != name) x];
    final tx = [
      for (final t in state.tx)
        if (t.cat == name || t.parts.any((p) => p.cat == name))
          t.copyWith(
            cat: t.cat == name ? moveTo : t.cat,
            parts: [
              for (final p in t.parts)
                p.cat == name ? TxPart(cat: moveTo, amt: p.amt, note: p.note) : p
            ],
          )
        else
          t
    ];
    final rest = Map<String, dynamic>.from(state.rest);
    final b = rest['budgets'];
    if (b is Map) {
      final m = Map<String, dynamic>.from(b);
      final v = m.remove(name);
      if (v != null && moveTo.isNotEmpty) m[moveTo] = v;
      rest['budgets'] = m;
    }
    rest['cats'] = [for (final c in out) c.toJson()];
    _set(state.copyWith(tx: tx, rest: rest));
    undoEntry.value = UndoEntry(UndoKind.restore, before, 0, 'undo_cat');
  }

  // ---- الخطة: ميزانيات، فواتير، أهداف ----
  void setBudget(String cat, num? v) {
    final cur = state.rest['budgets'];
    final m = cur is Map ? Map<String, dynamic>.from(cur) : <String, dynamic>{};
    if (v == null || v <= 0) {
      m.remove(cat);
    } else {
      m[cat] = v;
    }
    setRest('budgets', m);
  }

  /// (246) ودجات الرئيسية: مفتاح لكل ودج، بيتحفظ مع باقي الإعدادات
  void setHomeWidget(String k, bool v) {
    final cur = state.rest['homeWidgets'];
    final m = cur is Map ? Map<String, dynamic>.from(cur) : <String, dynamic>{};
    m[k] = v;
    setRest('homeWidgets', m);
  }

  List<Map<String, dynamic>> _maps(String k) {
    final v = state.rest[k];
    return v is List
        ? [for (final e in v) if (e is Map) Map<String, dynamic>.from(e)]
        : <Map<String, dynamic>>[];
  }

  void addBill(Bill b) => setRest('bills', [..._maps('bills'), b.toJson()]);
  void delBill(String id) {
    final l = _maps('bills');
    final i = l.indexWhere((m) => '${m['id']}' == id);
    if (i < 0) return;
    setRest('bills', [for (final m in l) if ('${m['id']}' != id) m]);
    undoEntry.value = UndoEntry(UndoKind.bill, l[i], i, 'undo_bill');
  }

  void addGoal(Goal g) => setRest('goals', [..._maps('goals'), g.toJson()]);
  void updateGoal(String id, String name, num target) => setRest('goals', [
        for (final m in _maps('goals'))
          '${m['id']}' == id ? {...m, 'name': name, 'target': target} : m
      ]);

  /// مسح هدف: اللي اتدخّر بيرجع لرصيدك (عملية سحب)
  void delGoal(Goal g, num saved) {
    // (306) مسح الهدف بيرجّع اللي اتدخّر كعملية سحب: بقى قابل للتراجع.
    final before = state;
    final now = DateTime.now();
    final goals = [for (final m in _maps('goals')) if ('${m['id']}' != g.id) m];
    final tx = saved > 0
        ? [
            ...state.tx,
            Tx(
              id: '${now.millisecondsSinceEpoch}',
              type: 'unsave',
              amt: saved,
              note: g.name,
              goal: g.id,
              date: isoDay(now),
              t: now.millisecondsSinceEpoch,
            ),
          ]
        : state.tx;
    _set(state.copyWith(tx: tx, rest: {...state.rest, 'goals': goals}));
    undoEntry.value = UndoEntry(UndoKind.restore, before, 0, 'undo_goal');
  }

  void goalMove(Goal g, num amt, bool deposit) {
    final now = DateTime.now();
    addTx(Tx(
      id: '${now.millisecondsSinceEpoch}',
      type: deposit ? 'save' : 'unsave',
      amt: amt,
      note: g.name,
      goal: g.id,
      date: isoDay(now),
      t: now.millisecondsSinceEpoch,
    ));
  }

  void payBill(Bill b, {String? img}) {
    final now = DateTime.now();
    addTx(Tx(
      id: '${now.millisecondsSinceEpoch}',
      type: 'expense',
      cat: 'فواتير',
      amt: b.amt,
      note: b.name,
      bill: b.id,
      date: isoDay(now),
      t: now.millisecondsSinceEpoch,
      extra: img == null ? const {} : {'img': img},
    ));
  }

  /// بيربط صورة إيصال بعملية موجودة (زي فاتورة اتدفعت قبل كده).
  void setTxImg(String id, String path) => _set(state.copyWith(tx: [
        for (final x in state.tx)
          x.id == id
              ? Tx(
                  id: x.id,
                  type: x.type,
                  cat: x.cat,
                  amt: x.amt,
                  note: x.note,
                  date: x.date,
                  t: x.t,
                  w: x.w,
                  w2: x.w2,
                  ref: x.ref,
                  bill: x.bill,
                  goal: x.goal,
                  extra: {...x.extra, 'img': path},
                )
              : x
      ]));

  /// سداد/استرداد مربوط بالسلفة أو الدين الأصلي (ref)
  void addRepay(Tx loan, num amt) {
    final now = DateTime.now();
    addTx(Tx(
      id: '${now.millisecondsSinceEpoch}',
      type: loan.type == 'borrow' ? 'payback' : 'repay',
      cat: 'الديون',
      amt: amt,
      note: loan.note,
      date: isoDay(now),
      t: now.millisecondsSinceEpoch,
      w: loan.w,
      ref: loan.id,
    ));
  }

  // ---- الالتزامات: عمليات متكررة، جمعيات، اشتراكات ----
  Tx _withAmt(Tx t, num a) => Tx(
        id: t.id, type: t.type, cat: t.cat, amt: a, note: t.note, date: t.date,
        t: t.t, w: t.w, w2: t.w2, ref: t.ref, bill: t.bill, goal: t.goal, extra: t.extra,
      );

  /// بيسجّل العمليات المتكررة المستحقة لحد النهارده (بيتشغّل عند فتح التطبيق وعند الإضافة)
  void runRecurring() {
    final today = isoDay(DateTime.now());
    final recs = _maps('rec');
    if (recs.isEmpty) return;
    final firstW = state.wallets.isEmpty ? null : state.wallets.first.id;
    final newTx = <Tx>[];
    var seq = 0;
    final base = DateTime.now().millisecondsSinceEpoch;
    for (final r in recs) {
      // كل N يوم من تاريخ بداية (المرتب كل أسبوعين)
      final ev = r['every'] is num ? (r['every'] as num).toInt() : 0;
      if (ev > 0) {
        final amt = r['amt'] is num ? r['amt'] as num : (num.tryParse('${r['amt']}') ?? 0);
        if (amt <= 0) continue;
        final from = '${r['from'] ?? ''}';
        final lastDay = '${r['lastDay'] ?? ''}';
        final parsed = DateTime.tryParse(lastDay.isNotEmpty ? lastDay : from);
        if (parsed == null) continue;
        var dt = lastDay.isNotEmpty
            ? DateTime(parsed.year, parsed.month, parsed.day + ev)
            : DateTime(parsed.year, parsed.month, parsed.day);
        final wid = '${r['w'] ?? ''}';
        final w = state.wallets.any((x) => x.id == wid) ? wid : firstW;
        var guard = 0;
        while (guard++ < 400) {
          final ds = isoDay(dt);
          if (ds.compareTo(today) > 0) break;
          newTx.add(Tx(
            id: '$base${seq++}',
            type: '${r['type'] ?? 'expense'}',
            cat: '${r['cat'] ?? ''}',
            amt: amt,
            note: '${r['name'] ?? ''}',
            date: ds,
            t: base + seq,
            w: w,
            extra: {'rec': '${r['id']}'},
          ));
          r['lastDay'] = ds;
          dt = DateTime(dt.year, dt.month, dt.day + ev);
        }
        continue;
      }
      // أيام الأسبوع: بيوم محدد من كل أسبوع (مثلاً الشغل كل يوم ما عدا الجمعة)
      final daysRaw = r['days'];
      if (daysRaw is List && daysRaw.isNotEmpty) {
        final days = <int>{};
        for (final x in daysRaw) {
          final wd = x is num ? x.toInt() : (int.tryParse('$x') ?? 0);
          if (wd >= 1 && wd <= 7) days.add(wd);
        }
        if (days.isEmpty) continue;
        final amt = r['amt'] is num ? r['amt'] as num : (num.tryParse('${r['amt']}') ?? 0);
        if (amt <= 0) continue;
        final from = '${r['from'] ?? ''}';
        final lastDay = '${r['lastDay'] ?? ''}';
        final parsed = DateTime.tryParse(lastDay.isNotEmpty ? lastDay : from);
        if (parsed == null) continue;
        var dt = lastDay.isNotEmpty
            ? DateTime(parsed.year, parsed.month, parsed.day + 1)
            : parsed;
        final wid = '${r['w'] ?? ''}';
        final w = state.wallets.any((x) => x.id == wid) ? wid : firstW;
        var guard = 0;
        while (guard++ < 400) {
          final ds = isoDay(dt);
          if (ds.compareTo(today) > 0) break;
          if (days.contains(dt.weekday)) {
            newTx.add(Tx(
              id: '$base${seq++}',
              type: '${r['type'] ?? 'expense'}',
              cat: '${r['cat'] ?? ''}',
              amt: amt,
              note: '${r['name'] ?? ''}',
              date: ds,
              t: base + seq,
              w: w,
              extra: {'rec': '${r['id']}'},
            ));
            r['lastDay'] = ds;
          }
          dt = DateTime(dt.year, dt.month, dt.day + 1);
        }
        continue;
      }
      var y = 0, m = 0;
      final last = '${r['last'] ?? ''}';
      final src = last.isNotEmpty ? last : '${r['start'] ?? ''}';
      final p = src.split('-');
      if (p.length < 2) continue;
      y = int.tryParse(p[0]) ?? 0;
      m = int.tryParse(p[1]) ?? 0;
      if (y == 0 || m == 0) continue;
      if (last.isNotEmpty) {
        m++;
        if (m > 12) {
          m = 1;
          y++;
        }
      }
      final day = (r['day'] is num ? (r['day'] as num).toInt() : int.tryParse('${r['day']}') ?? 1);
      final amt = r['amt'] is num ? r['amt'] as num : (num.tryParse('${r['amt']}') ?? 0);
      final wid = '${r['w'] ?? ''}';
      final w = state.wallets.any((x) => x.id == wid) ? wid : firstW;
      for (var g = 0; g < 60; g++) {
        final dim = DateTime(y, m + 1, 0).day;
        final ds = isoOf(y, m, day < dim ? day : dim);
        if (ds.compareTo(today) > 0) break;
        newTx.add(Tx(
          id: '$base${seq++}',
          type: '${r['type'] ?? 'expense'}',
          cat: '${r['cat'] ?? ''}',
          amt: amt,
          note: '${r['name'] ?? ''}',
          date: ds,
          t: base + seq,
          w: w,
          extra: {'rec': '${r['id']}'},
        ));
        r['last'] = '$y-${m.toString().padLeft(2, '0')}';
        m++;
        if (m > 12) {
          m = 1;
          y++;
        }
      }
    }
    if (newTx.isEmpty) return;
    _set(state.copyWith(tx: [...state.tx, ...newTx], rest: {...state.rest, 'rec': recs}));
  }

  void addRec(RecItem r) {
    setRest('rec', [..._maps('rec'), r.toJson()]);
    runRecurring();
  }

  void delRec(String id) {
    final l = _maps('rec');
    final i = l.indexWhere((m) => '${m['id']}' == id);
    if (i < 0) return;
    setRest('rec', [for (final m in l) if ('${m['id']}' != id) m]);
    undoEntry.value = UndoEntry(UndoKind.rec, l[i], i, 'undo_rec');
  }

  void updateRec(String id, num amt, int day, bool applyNow) {
    final recs = [
      for (final m in _maps('rec')) '${m['id']}' == id ? {...m, 'amt': amt, 'day': day} : m
    ];
    var tx = state.tx;
    if (applyNow) {
      final cm = isoDay(DateTime.now()).substring(0, 7);
      tx = [
        for (final t in state.tx)
          (t.extra['rec'] == id && t.date.startsWith(cm)) ? _withAmt(t, amt) : t
      ];
    }
    _set(state.copyWith(tx: tx, rest: {...state.rest, 'rec': recs}));
  }

  /// تعديل عملية يومية: المبلغ + أيام الأسبوع (1 = الاتنين ... 7 = الحد)
  void updateRecDays(String id, num amt, List<int> days) {
    final recs = [
      for (final m in _maps('rec'))
        '${m['id']}' == id ? {...m, 'amt': amt, 'days': days} : m
    ];
    _set(state.copyWith(rest: {...state.rest, 'rec': recs}));
  }

  void addGam(Gam g) => setRest('gams', [..._maps('gams'), g.toJson()]);
  void delGam(String id) {
    final l = _maps('gams');
    final i = l.indexWhere((m) => '${m['id']}' == id);
    if (i < 0) return;
    setRest('gams', [for (final m in l) if ('${m['id']}' != id) m]);
    undoEntry.value = UndoEntry(UndoKind.gam, l[i], i, 'undo_gam');
  }

  void gamPayNow(Gam g, String ym, String? w, String note) {
    final now = DateTime.now();
    addTx(Tx(
      id: '${now.millisecondsSinceEpoch}', type: 'save', amt: g.pay, note: '$note ${g.name}',
      date: isoDay(now), t: now.millisecondsSinceEpoch, w: w,
      extra: {'gam': g.id, 'gm': ym},
    ));
  }

  void gamCollect(Gam g, num amt, String? w, String note) {
    final now = DateTime.now();
    addTx(Tx(
      id: '${now.millisecondsSinceEpoch}', type: 'unsave', amt: amt, note: '$note ${g.name}',
      date: isoDay(now), t: now.millisecondsSinceEpoch, w: w,
      extra: {'gam': g.id},
    ));
  }

  void addSub(Sub s) => setRest('subs', [..._maps('subs'), s.toJson()]);
  void updateSub(Sub s) => setRest('subs', [
        for (final m in _maps('subs')) '${m['id']}' == s.id ? {...m, ...s.toJson()} : m
      ]);
  void delSub(String id) {
    final l = _maps('subs');
    final i = l.indexWhere((m) => '${m['id']}' == id);
    if (i < 0) return;
    setRest('subs', [for (final m in l) if ('${m['id']}' != id) m]);
    undoEntry.value = UndoEntry(UndoKind.sub, l[i], i, 'undo_sub');
  }

  void subPay(Sub x) {
    final now = DateTime.now();
    final today = isoDay(now);
    final w = state.wallets.isEmpty ? null : state.wallets.first.id;
    var nx = addCycle(x.next, x.cycle, x.day);
    var g = 0;
    while (nx.compareTo(today) <= 0 && g++ < 400) {
      nx = addCycle(nx, x.cycle, x.day);
    }
    final subs = [
      for (final m in _maps('subs')) '${m['id']}' == x.id ? {...m, 'next': nx} : m
    ];
    _set(state.copyWith(
      tx: [
        ...state.tx,
        Tx(
          id: '${now.millisecondsSinceEpoch}', type: 'expense', cat: x.cat, amt: x.amt,
          note: x.name, date: today, t: now.millisecondsSinceEpoch, w: w,
          extra: {'sub': x.id},
        ),
      ],
      rest: {...state.rest, 'subs': subs},
    ));
  }

  /// (286) مسح كل البيانات: التطبيق يرجع فاضي زي أول مرة، وقابل للتراجع في
  /// نفس الجلسة زي أي إجراء تاني. القفل (pinS/pinH/lockMode) بيتشال مع rest،
  /// والباسورد بتاع درايف بيتشال من التخزين الآمن، وملفات الإيصالات والتسجيلات
  /// بتتمسح من الدوكيومنتس عشان ما تفضلش أوراق يتيمة.
  Future<void> wipeAll() async {
    final before = state;
    _set(AppData.empty());
    undoEntry.value = UndoEntry(UndoKind.restore, before, 0, 'undo_wipe');
    try {
      await DriveAuto.clearPass();
      await DriveAuto.clearHint();
    } catch (_) {}
    try {
      final d = await getApplicationDocumentsDirectory();
      for (final sub in const ['receipts', 'voice']) {
        final dir = Directory('${d.path}/$sub');
        if (await dir.exists()) await dir.delete(recursive: true);
      }
    } catch (_) {}
  }

  /// استرجاع بيانات (من نسخة احتياطية أو من التطبيق القديم). مستوى الأداء بيفضل بتاع الجهاز ده.
  void restoreData(AppData x) {
    final keep = state.settings.perf;
    // إعدادات القفل (PIN/بصمة) بتفضل زي ما هي على الجهاز ده:
    // استرجاع نسخة قديمة ما يقفلش التطبيق برقم نسيناه.
    final rest = Map<String, dynamic>.from(x.rest);
    for (final k in const ['lockMode', 'pinS', 'pinH', 'pinLen']) {
      if (state.rest.containsKey(k)) {
        rest[k] = state.rest[k];
      } else {
        rest.remove(k);
      }
    }
    // (275) الاسترجاع نفسه بيتسجل في ستاك التراجع كنسخة كاملة من اللي كان:
    // ده أخطر إجراء في التطبيق، لازم يقدر يرجّعه.
    final before = state;
    _set(AppData(
      settings: x.settings.copyWith(perf: keep),
      tx: x.tx,
      wallets: x.wallets,
      rest: rest,
    ));
    undoEntry.value = UndoEntry(UndoKind.restore, before, 0, 'undo_restore');
    runRecurring();
  }

  // ---- محافظ ----
  void addWallet(Wallet w) => _set(state.copyWith(wallets: [...state.wallets, w]));
  void updateWallet(Wallet w) => _set(state.copyWith(
      wallets: [for (final x in state.wallets) x.id == w.id ? w : x]));
  /// (283) عدد العمليات اللي بتشاور على المحفظة دي (كمصدر أو كهدف تحويل).
  int walletTxCount(String id) =>
      state.tx.where((t) => t.w == id || t.w2 == id).length;

  /// حذف محفظة فاضية: نفس سلوك 275، من غير أي لمس للعمليات.
  void deleteWallet(String id) {
    final i = state.wallets.indexWhere((x) => x.id == id);
    if (i < 0) return;
    final w = state.wallets[i];
    _set(state.copyWith(
        wallets: [for (final x in state.wallets) if (x.id != id) x]));
    undoEntry.value = UndoEntry(UndoKind.wallet, w, i, 'undo_wallet');
  }

  /// (283) حذف محفظة عليها عمليات: العمليات تتنقل لمحفظة تانية.
  /// التراجع بيرجّع المحفظة ومعاها معرّفات العمليات زي ما كانت.
  void deleteWalletMove(String id, String toId) =>
      _deleteWalletWith(id, toId, 'undo_wallet_back');

  /// (283) حذف محفظة والعمليات تفضل في السجل بس: معرّف المحفظة بيبقى فاضي،
  /// فبتبان في مجاميع الفترة ومش بتتنسب لأي محفظة.
  void deleteWalletKeep(String id) =>
      _deleteWalletWith(id, '', 'undo_wallet_back');

  void _deleteWalletWith(String id, String toId, String label) {
    final i = state.wallets.indexWhere((x) => x.id == id);
    if (i < 0) return;
    final w = state.wallets[i];
    final prev = <String, List<String?>>{};
    final tx = <Tx>[];
    for (final t in state.tx) {
      if (t.w != id && t.w2 != id) {
        tx.add(t);
        continue;
      }
      prev[t.id] = [t.w, t.w2];
      tx.add(t.withWallets(t.w == id ? toId : t.w, t.w2 == id ? toId : t.w2));
    }
    _set(state.copyWith(
        wallets: [for (final x in state.wallets) if (x.id != id) x], tx: tx));
    undoEntry.value = UndoEntry(
        UndoKind.walletMove, WalletDeleteUndo(w, i, prev), i, label);
  }

  // ---- تخصيص الرئيسية (محفوظ في rest بنفس شكل النسخة القديمة) ----
  void _putRest(String k, dynamic v) =>
      _set(state.copyWith(rest: {...state.rest, k: v}));

  Map<String, dynamic> _stk() {
    final v = state.rest['stk'];
    final m = v is Map ? Map<String, dynamic>.from(v) : <String, dynamic>{};
    for (final k in ['hid', 'sw', 'col']) {
      final x = m[k];
      m[k] = x is Map ? Map<String, dynamic>.from(x) : <String, dynamic>{};
    }
    return m;
  }

  void stkHide(int sid, String key) {
    final m = _stk();
    (m['hid'] as Map)['$sid:$key'] = 1;
    _putRest('stk', m);
  }

  void stkHideMany(int sid, Iterable<String> keys) {
    final m = _stk();
    for (final k in keys) {
      (m['hid'] as Map)['$sid:$k'] = 1;
    }
    _putRest('stk', m);
  }

  void stkSetColor(int sid, String key, String? css) {
    final m = _stk();
    if (css == null || css.isEmpty) {
      (m['col'] as Map).remove('$sid:$key');
    } else {
      (m['col'] as Map)['$sid:$key'] = css;
    }
    _putRest('stk', m);
  }

  void stkSwap(int sid, int idx, String key) {
    final m = _stk();
    (m['sw'] as Map)['$sid:$idx'] = key;
    _putRest('stk', m);
  }

  void stkReset() => _putRest('stk', {'hid': {}, 'sw': {}});

  Map<String, dynamic> _hero() {
    final v = state.rest['heroPrefs'];
    final m = v is Map ? Map<String, dynamic>.from(v) : <String, dynamic>{};
    final h = m['hide'];
    m['hide'] = h is Map ? Map<String, dynamic>.from(h) : <String, dynamic>{};
    m['col'] = '${m['col'] ?? ''}';
    return m;
  }

  void heroSetCol(String css) {
    final m = _hero();
    m['col'] = css;
    _putRest('heroPrefs', m);
  }

  void heroToggle(String part) {
    final m = _hero();
    final h = m['hide'] as Map;
    h[part] = h[part] == true ? false : true;
    _putRest('heroPrefs', m);
  }

  void heroReset() => _putRest('heroPrefs', {'col': '', 'hide': {}});

  /// تجميع الديون والسلف حسب الشخص (الافتراضي شغال)
  void setDebtGroup(bool v) => _putRest('debtGroup', v);

  // ---- (243) شكل الشاشة الرئيسية والكروت ----
  /// مفتاح الشكل (strip / quiet / dash). بيتحفظ في rest زي أي إعداد،
  /// فبيرجع زي ما هو بعد إعادة التشغيل، والتغيير فوري من غير restart.

  /// الكروت مكدسة (false) ولا عادية (true) — نفس الحفظ والفورية.
  void setDeckFlat(bool v) => setRest('deckFlat', v);

  /// سداد/استرداد كذا بند مرة واحدة (كل بند بمتبقيه)، بمعرفات مختلفة
  void addRepayMany(List<Tx> loans, List<num> rems) {
    final now = DateTime.now();
    final ms = now.millisecondsSinceEpoch;
    final out = <Tx>[];
    for (var i = 0; i < loans.length; i++) {
      final l = loans[i];
      if (rems[i] <= 0.001) continue;
      out.add(Tx(
        id: '${ms + i}',
        type: l.type == 'borrow' ? 'payback' : 'repay',
        cat: 'الديون',
        amt: rems[i],
        note: l.note,
        date: isoDay(now),
        t: ms + i,
        w: l.w,
        ref: l.id,
      ));
    }
    if (out.isEmpty) return;
    _set(state.copyWith(tx: [...state.tx, ...out]));
  }

  void addTx(Tx t) => _set(state.copyWith(tx: [...state.tx, t]));

  /// (439) دمج إجابات الإشعارات: السجل والسؤال المعلّم بيتكتبوا مرة واحدة.
  void applyDqMerge(List<Tx> tx, List<Map<String, dynamic>> qs) => _set(
      state.copyWith(tx: tx, rest: {...state.rest, 'dailyQs': qs}));
  void deleteTx(String id) {
    final i = state.tx.indexWhere((t) => t.id == id);
    if (i < 0) return;
    final t = state.tx[i];
    _set(state.copyWith(tx: [for (final x in state.tx) if (x.id != id) x]));
    undoEntry.value = UndoEntry(UndoKind.tx, t, i, 'undo_tx');
  }

  /// (276) حذف آخر عملية (الأحدث بالوقت) من غير أي شغل في الواجهة:
  /// البحث كان بيتعمل reduce جوه build زرار التراجع على كل rebuild.
  void deleteNewestTx() {
    if (state.tx.isEmpty) return;
    var last = state.tx.first;
    for (final t in state.tx) {
      if (t.t >= last.t) last = t;
    }
    deleteTx(last.id);
  }

  /// (275) التراجع: بيرجّع الحاجة اللي اتشالت في نفس مكانها، وبيمسح الشريط.
  void undoLast() {
    final u = undoEntry.value;
    if (u == null) return;
    undoEntry.value = null;
    _undoing = true;
    try {
      switch (u.kind) {
        case UndoKind.tx:
          final l = [...state.tx];
          l.insert(u.index.clamp(0, l.length), u.item as Tx);
          _set(state.copyWith(tx: l));
        case UndoKind.wallet:
          final l = [...state.wallets];
          l.insert(u.index.clamp(0, l.length), u.item as Wallet);
          _set(state.copyWith(wallets: l));
        case UndoKind.walletMove:
          final u2 = u.item as WalletDeleteUndo;
          final l = [...state.wallets];
          l.insert(u2.index.clamp(0, l.length), u2.w);
          _set(state.copyWith(
            wallets: l,
            tx: [
              for (final t in state.tx)
                if (u2.prev.containsKey(t.id))
                  t.withWallets(u2.prev[t.id]![0], u2.prev[t.id]![1])
                else
                  t
            ],
          ));
        case UndoKind.img:
          final t = u.item as Tx;
          final l = [...state.tx];
          final at = l.indexWhere((x) => x.id == t.id);
          if (at >= 0) {
            l[at] = t;
          } else {
            l.insert(u.index.clamp(0, l.length), t);
          }
          _set(state.copyWith(tx: l));
        case UndoKind.bill:
        case UndoKind.rec:
        case UndoKind.gam:
        case UndoKind.sub:
          final k = switch (u.kind) {
            UndoKind.bill => 'bills',
            UndoKind.rec => 'rec',
            UndoKind.gam => 'gams',
            _ => 'subs',
          };
          final l = [..._maps(k)];
          l.insert(u.index.clamp(0, l.length),
              Map<String, dynamic>.from(u.item as Map));
          setRest(k, l);
        case UndoKind.restore:
          _set(u.item as AppData);
      }
    } finally {
      _undoing = false;
      undoEntry.value = null;
    }
  }

  /// تعديل معاملة موجودة: بيستبدل اللي ليها نفس الـ id (مرحلة 166).
  void updateTx(Tx t) => _set(state.copyWith(
      tx: [for (final x in state.tx) if (x.id == t.id) t else x]));

  /// يمسح صورة الإيصال بس من العملية (شاشة الإيصالات)
  void clearTxImg(String id) {
    final i = state.tx.indexWhere((t) => t.id == id);
    final old = i < 0 ? null : state.tx[i];
    _clearTxImgNow(id);
    if (old != null) {
      undoEntry.value = UndoEntry(UndoKind.img, old, i, 'undo_img');
    }
  }

  void _clearTxImgNow(String id) => _set(state.copyWith(tx: [
        for (final t in state.tx)
          if (t.id != id)
            t
          else
            Tx(
              id: t.id,
              type: t.type,
              cat: t.cat,
              note: t.note,
              date: t.date,
              amt: t.amt,
              t: t.t,
              w: t.w,
              w2: t.w2,
              ref: t.ref,
              bill: t.bill,
              goal: t.goal,
              extra: {...t.extra}..remove('img'),
            )
      ]));

  // أدوات اختبار المرحلة 0 (هتتشال بعدين)
  void addTestTx() {
    final now = DateTime.now();
    final t = Tx(
      id: 'test${now.millisecondsSinceEpoch}',
      type: 'expense',
      cat: 'أكل',
      amt: 50,
      note: 'test',
      date: now.toIso8601String().substring(0, 10),
      t: now.millisecondsSinceEpoch,
    );
    _set(state.copyWith(tx: [...state.tx, t]));
  }

  void clearTestTx() => _set(state.copyWith(
      tx: [for (final t in state.tx) if (!t.id.startsWith('test')) t]));
}
