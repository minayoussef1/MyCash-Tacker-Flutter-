import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/cupertino.dart';
import '../core/theme/tokens.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:flutter/services.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:record/record.dart';

import 'wheel_pickers.dart';

import '../core/i18n/names.dart';
import '../core/logic/debt_logic.dart';
import '../core/logic/entry_logic.dart';
import '../core/logic/expr.dart';
import '../core/logic/finance.dart';
import '../core/logic/plan_logic.dart';
import '../core/logic/voice_logic.dart';
import '../core/models/cats.dart';
import '../core/models/models.dart';
import '../core/models/data_keys.dart';
import '../core/state/app_state.dart';
import '../core/storage/attach.dart';
import '../core/storage/receipt_image.dart';
import '../core/theme/app_scope.dart';
import '../core/util/format.dart';
import '../core/voice/tts.dart';
import 'app_icons.dart';
import 'category_symbols.dart';
import 'wallet_accounts.dart';
import 'debts_screen.dart';
import 'field_dec.dart';
import 'ios_list.dart';
import 'stack_menu.dart';
import 'voice_composer.dart';
import 'widgets.dart';
import 'cat_picker.dart';
import 'split_sheet.dart';
import 'row_flash.dart';
import 'tx_actions.dart' show saySaved;
import 'kit.dart';
import '../core/theme/palette.dart';
import '../core/theme/sys.dart';
import 'amount_keypad.dart';

/// (211) preType/preCat/preNote/preAmt/preW: تعبئة مسبقة من شيت الإضافة (كرر آخر عملية
/// والأكتر استخدامًا). openTypes: يفتح اختيار النوع الآخر (تحويل/سلفة/دين) أول ما تتفتح.
/// (251) الإضافة بقت شيت زي باقي التطبيق: بتطلع من تحت بمقبض السحب ونفس الحركة
/// وهي نازلة، وبتفتح على ٩٢٪ من الشاشة (مش النص) عشان الفورم الطويلة تفضل
/// بطولها من أول لحظة.
Future<void> openAddScreen(BuildContext c,
    {String? preType,
    String? preCat,
    String? preNote,
    num? preAmt,
    String? preW,
    String? prePayee,
    String? preTags,
    bool focusAmount = false,
    bool openTypes = false,
    bool voice = false}) {
  // (437) مسار الصوت: الفورم بيتفتح صفحة كاملة والتسجيل شغال في الكومبوزر
  // اللي تحته. مش شيت: الشيت بيتسحب لـ٥٥٪ وبيقفل بالسحب، والكومبوزر لازم
  // يفضل ملزوق في قاع الشاشة والفورم بيسكرول تحته. الشيتات التانية زي ما هي.
  if (voice) {
    return Navigator.of(c).push(MaterialPageRoute<void>(
        builder: (_) => const AddScreen(voice: true)));
  }
  // (284) مقبض على حالة الفورم: الشيت هو اللي بيسأل قبل ما يقفل، والحالة
  // هي اللي بتقول إذا كان فيه حاجة اتكتبت.
  final k = GlobalKey<_AddScreenState>();
  return showAppSheet(
      c,
      AddScreen(
          key: k,
          preType: preType,
          preCat: preCat,
          preNote: preNote,
          preAmt: preAmt,
          preW: preW,
          prePayee: prePayee,
          preTags: preTags,
          focusAmount: focusAmount,
          openTypes: openTypes,
          inSheet: true),
      startFull: false,
      // (327) الشيت بخلفية مجمّعة: السطح F2F2F7 والكروت أبيض.
      grouped: true,
      canClose: () => !(k.currentState?.dirty ?? false),
      onBlocked: () => k.currentState?.askLeave());
}

DateTime _day(DateTime d) => DateTime(d.year, d.month, d.day);


/// (325) قرار مينا: أي حاجة بتقرا أندرويد تتشال من شاشة الإضافة.
/// 1) زرار «حفظ العملية» بالعرض الكامل اللي كان تحت اتشال خلاص، والحفظ رجع
///    في الهيدر على اليمين في RTL زي ما هو مرسوم في تصميمه. لازم تفضل true:
///    مفيش زرار تاني في الشاشة بيحفظ.
const bool kHeaderSave = true;
/// 2) شكل زرار الهيدر: false = نص أكسنت عادي (اللي iOS بيعمله فعلًا)،
///    true = كبسولة مليانة زي الرسمة بالحرف. الرجوع للكبسولة سطر واحد.
const bool kHeaderSavePill = false;
/// شاشة الإضافة الكاملة: أنواع، شريط الأيام، فئة، محفظة، تقسيم، قوالب، تسجيل سريع.
class AddScreen extends ConsumerStatefulWidget {
  final String? preType, preCat, preNote, preW;
  final num? preAmt;

  /// (270) تعبئة التاجر والوسوم من الويدجت، وتركيز على المبلغ لو الخانة
  /// هي اللي مطلوبة أول ما الشيت يفتح.
  final String? prePayee, preTags;
  final bool focusAmount;
  final bool openTypes;

  /// (437) الفورم مفتوح من المايك: التسجيل بيبدأ لوحده في الكومبوزر.
  final bool voice;

  /// (251) جوه شيت: من غير PageBackground/Scaffold/SafeArea، ومحتواه عمود
  /// عادي بدل ListView (الشيت هو اللي بيسكرول).
  final bool inSheet;
  const AddScreen(
      {super.key,
      this.preType,
      this.preCat,
      this.preNote,
      this.preAmt,
      this.preW,
      this.prePayee,
      this.preTags,
      this.focusAmount = false,
      this.openTypes = false,
      this.voice = false,
      this.inSheet = false});

  @override
  ConsumerState<AddScreen> createState() => _AddScreenState();
}

class _AddScreenState extends ConsumerState<AddScreen> {
  String _type = 'expense';
  /// (417) سبب منع الحفظ، بيتعرض تحت الهيدر.
  String? _inlineErr;
  String _cat = kExpenseCats.first.$2;
  // (530) نوع الفاتورة: بيظهر بس لما البند «فواتير».
  String _bill = '';
  // (530) كيبورد الأرقام بتاع التطبيق: مفتوح/مقفول، ومابيفتحش لوحده.
  bool _pad = false;
  /// (530) خانة الشيت السفلية: الكيبورد بيتحط فيها فيبقى ملزوق في حرف
  /// الشيت، والفورم بيسكرول فوقه ومفيش حاجة بتترسم تحته.
  SheetBottomSlot? _slot;
  /// (530) مفتاح كارت المبلغ: أول ما الكيبورد يفتح بنجيب الكارت في الكادر
  /// زي آيفون، بدل ما المستخدم يكتب ورقمه مش باين.
  final GlobalKey _amtCardKey = GlobalKey();

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _slot = SheetBottomSlot.of(context);
  }

  /// (530) نص المبلغ المعروض: أرقام اللغة زي باقي التطبيق، والمفاتيح
  /// لاتينية زي آيفون — الرقم نفسه ما بيتغيّرش شكله على الشاشة.
  String _amtLabel() {
    final raw = _amt.text.trim();
    if (raw.isEmpty) return fmtNum(0);
    if (digitStyle != 'arabic') return raw;
    return d2a(raw).replaceAll('.', kArDecimal);
  }

  /// (530) يفتح/يقفل الكيبورد في الخانة السفلية.
  void _setPad(bool open) {
    setState(() => _pad = open);
    if (open) {
      // آيفون: الشيت بيكبر لكامل ارتفاعه أول ما الكيبورد يفتح، فالكارت
      // اللي المستخدم داس عليه بيفضل في الكادر من غير أي سكرول زيادة —
      // والسكرول الزيادة كان بيطلّع الهيدر بره الشيت.
      _slot?.snapFull();
    }
    _slot?.notifier.value = open
        ? AmountKeypad(
            initial: _amt.text,
            // الرقم بيظهر في الكارت فوق مع كل ضغطة.
            onChanged: (v) => setState(() => _amt.text = v),
            onDone: (v) {
              setState(() {
                _amt.text = v;
                _pad = false;
              });
              _slot?.notifier.value = null;
            },
          )
        : null;
  }

  /// (258) أيقونة خانة التصنيف: بنقيس مكانها عشان أيقونة المنتقي تطير عليه،
  /// وبنخفيها لحد ما توصل (بدل ما تظهر مرتين في نفس اللحظة).
  String? _w, _w2;
  DateTime _date = _day(DateTime.now());

  /// (324) الصف المفتوح للكتابة دلوقتي: 'amt' | 'note' | 'payee' | 'tags' | 'qk'
  String? _editRow;

  /// (324) «خيارات إضافية»: الحقول اللي مش في تصميم مينا بتتفتح من هنا
  /// عشان السلوك القديم يفضل موجود من غير ما الشاشة تطول.
  bool _more = false;
  DateTime? _due;
  bool _split = false;
  final _amt = TextEditingController();
  // (270) تركيز على المبلغ لما الشيت يتفتح من الويدجت
  final _amtFn = FocusNode();
  final _note = TextEditingController();

  /// (268) التاجر والوسوم والأجزاء على بنود.
  final _payee = TextEditingController();
  final _tags = TextEditingController();
  List<TxPart> _parts = const [];
  final _qk = TextEditingController();
  String? _img, _voice;
  // (552) آخر مبلغ/بند اتحفظوا — الرد الصوتي بيتكلم عنهم.
  num _lastAmt = 0;
  String _lastCat = '';
  bool _imgBusy = false;
  final AudioRecorder _rec = AudioRecorder();
  bool _recOn = false;
  /// (493) عدّاد مدة التسجيل ومرحلة الموجة الحية: تيك كل ٦٠ms.
  final ValueNotifier<int> _recMs = ValueNotifier<int>(0);
  Timer? _recTick;
  final Map<String, TextEditingController> _sp = {};

  // (437) الكومبوزر: النص اللي اتسمع، وبصمة الفورم وقت ما وصل. النص بيفضل
  // معروض لحد ما الفورم يتغيّر (أو يتسجل) — لازم يفضل يقدر يقرا اللي اتسمع.
  String _transcript = '';
  String? _transcriptSnap;
  String? _voiceNote;

  /// (437) الهيدر المثبّت: الفاصل بيظهر لما الفورم يبقى مسكرول تحته، زي
  /// شريط تنقل iOS.
  final ScrollController _sc = ScrollController();
  bool _scrolled = false;

  @override
  void initState() {
    super.initState();
    final d = ref.read(appProvider);
    final last = d.rest['lastW'];
    final spendable = [for (final w in d.wallets) if (!w.isOwed) w];
    if (d.wallets.any((w) => w.id == last)) {
      _w = '$last';
    } else if (spendable.isNotEmpty) {
      _w = spendable.first.id;
    } else if (d.wallets.isNotEmpty) {
      _w = d.wallets.first.id;
    }
    _qk.addListener(() => setState(() {}));
    _sc.addListener(() {
      final on = _sc.hasClients && _sc.offset > 1;
      if (on != _scrolled && mounted) setState(() => _scrolled = on);
    });
    // (271) اقتراح البند بيتحسب مع كل حرف في التاجر
    _payee.addListener(() {
      if (mounted) setState(() {});
    });
    // (211) تعبئة مسبقة: مصروف/دخل بس، والمستخدم بيراجع ويحفظ بنفسه
    final pt = widget.preType;
    if (pt == 'expense' || pt == 'income') {
      _type = pt!;
      final pc = widget.preCat ?? '';
      _cat = pc.isNotEmpty
          ? pc
          : (pt == 'income' ? kIncomeCats.first.$2 : kExpenseCats.first.$2);
      if (widget.preW != null && d.wallets.any((w) => w.id == widget.preW)) {
        _w = widget.preW;
      }
      final pa = widget.preAmt ?? 0;
      if (pa > 0) _amt.text = '${pa == pa.truncate() ? pa.toInt() : pa}';
      _note.text = widget.preNote ?? '';
      // (270) من الويدجت: التاجر والوسوم زي آخر عملية
      if (widget.prePayee != null) _payee.text = widget.prePayee!;
      if (widget.preTags != null) _tags.text = widget.preTags!;
    }
    if (widget.focusAmount) {
      // (324) الخانة بقت صف بيتفتح للكتابة: التركيز التلقائي بيفتح الصف
      _editRow = 'amt';
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _amtFn.requestFocus();
      });
    }
    if (widget.openTypes) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _typePicker();
      });
    }
    // (284) البصمة بعد كل التعبئة المسبقة: الشيت اللي اتفتح من الويدجت بمبلغ
    // جاهز ومحدش لمسه ما بيسألش، لأنه فعليًا ملوش تغييرات.
    _snap = _sig();
  }

  @override
  void dispose() {
    // (530) الكيبورد في خانة الشيت: لازم يتشال مع الشاشة، وإلا فضل معلّق
    // في الشيت اللي بعده.
    _slot?.notifier.value = null;
    // (493) الخروج من الشاشة أثناء التسجيل = كنسل، زي زر الإلغاء بالظبط.
    _stopTick();
    if (_recOn) _rec.cancel();
    _recMs.dispose();
    _amt.dispose();
    _amtFn.dispose();
    _note.dispose();
    _payee.dispose();
    _tags.dispose();
    _rec.dispose();
    _qk.dispose();
    _sc.dispose();
    for (final c in _sp.values) {
      c.dispose();
    }
    super.dispose();
  }

  /// (284) بصمة الفورم: أي حاجة المستخدم غيّرها بعد ما الشيت فتح.
  String _sig() => [
        _amt.text,
        _note.text,
        _payee.text,
        _tags.text,
        _qk.text,
        _cat,
        _type,
        _w ?? '',
        _w2 ?? '',
        isoDay(_date),
        _due == null ? '' : isoDay(_due!),
        _img ?? '',
        _voice ?? '',
        _split ? '1' : '0',
        [for (final p in _parts) '${p.cat}:${p.amt}'].join(','),
        [for (final e in _sp.entries) '${e.key}=${e.value.text}'].join(','),
      ].join('|');

  late String _snap;

  /// فيه حاجة اتكتبت/اتغيّرت من غير حفظ؟
  bool get dirty => _sig() != _snap;

  /// (284) بدل ما الشيت يقفل بالسكوت: نسأل. «سيبها» بتقفل، «كمّل» بتفضل.
  Future<void> askLeave() async {
    final t = AppScope.of(context).tr.t;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => CupertinoAlertDialog(
        title: Text(t('add_leave_t')),
        content: Text(t('add_leave_s')),
        actions: [
          CupertinoDialogAction(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(t('add_stay'))),
          CupertinoDialogAction(
              isDestructiveAction: true,
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(t('add_leave'))),
        ],
      ),
    );
    if (ok == true && mounted) Navigator.of(context).pop();
  }

  // حقل iOS: سطح مستدير بدون حدود، ونص label فوقه خفيف
  // (310) P2-15: نفس عيلة الأيقونات على حقول الملاحظة/التاجر/الوسوم زي صفوف
  // الفئة والمحفظة، فالكارت كله على شبكة واحدة.
  // عنوان قسم بخط iOS الصغير الرمادي
  Future<String?> _askText(String title, String initial) async {
    final a = AppScope.of(context);
    final c = TextEditingController(text: initial);
    final r = await showCupertinoDialog<String>(
      context: context,
      builder: (ctx) => CupertinoAlertDialog(
        title: Text(title, style: TextStyle(color: a.pal.text, fontSize: Fs.title)),
        content: Padding(
          padding: const EdgeInsets.only(top: Sp.x10),
          child: CupertinoTextField(
            controller: c,
            autofocus: true,
            style: TextStyle(color: a.pal.text),
            padding: const EdgeInsets.symmetric(horizontal: Sp.x10, vertical: 9),
            decoration: BoxDecoration(
              color: a.pal.inp,
              borderRadius: BorderRadius.circular(Rd.xs),
            ),
            onSubmitted: (v) => Navigator.pop(ctx, v),
          ),
        ),
        actions: [
          CupertinoDialogAction(
              onPressed: () => Navigator.pop(ctx), child: Text(a.tr.t('cancel'))),
          CupertinoDialogAction(
              isDefaultAction: true,
              onPressed: () => Navigator.pop(ctx, c.text),
              child: Text(a.tr.t('save'))),
        ],
      ),
    );
    c.dispose();
    final v = r?.trim();
    return (v == null || v.isEmpty) ? null : v;
  }

  // ---------- أنواع ----------
  /// (417) هل النوع ده متاح دلوقتي؟ التحويل محتاج محفظتين بعملة واحدة.
  bool _typeEnabled(String k) {
    if (k != 'transfer') return true;
    final ws = ref.read(appProvider).wallets;
    if (ws.length < 2) return false;
    return _sameCurPair(ws) != null;
  }

  bool get _canSave => _blockReason((k) => k) == null;

  /// (417) سبب منع الحفظ. الزر بيتعطّل، والسبب مكتوب عند الفورم.
  String? _blockReason(String Function(String) t) {
    if (_amountNow() <= 0) return t('need_amount');
    final isDebt = _type == 'loan' || _type == 'borrow';
    if (isDebt && _note.text.trim().isEmpty) return t('need_person');
    if (_type == 'transfer' && _w == _w2) return t('diff');
    return null;
  }

  /// (417) فيه قرض/دين مفتوح؟ ده اللي بيفتح «سداد» و«رد».
  bool _repayEnabled(String kind) {
    final ty = kind == 'repay' ? 'loan' : 'borrow';
    return openOf(ty, ref.read(appProvider).tx).isNotEmpty;
  }

  void _repayFlow(String kind) {
    final ty = kind == 'repay' ? 'loan' : 'borrow';
    // (417) العنصر متعطّل في القايمة؛ شبكة أمان.
    if (openOf(ty, ref.read(appProvider).tx).isEmpty) return;
    pickOpenSheet(context, ty, onDone: () {
      if (mounted) Navigator.of(context).pop();
    });
  }

  void _setType(String v) {
    if (v == 'repay' || v == 'payback') {
      _repayFlow(v);
      return;
    }
    final ws = ref.read(appProvider).wallets;
    // (417) القطعة/العنصر متعطّلين؛ شبكة أمان.
    if (v == 'transfer' && ws.length < 2) return;
    // (389) التحويل بين محافظ بنفس العملة بس: المحفظة الأجنبية والجنيه
    // بيتحاسبوا بأرقام مختلفة، فالسحب والإيداع بنفس المبلغ كان بيضيّع فرق
    // السعر. التحويل بعملتين حاجة تانية، مش في الريليز ده.
    if (v == 'transfer' && _sameCurPair(ws) == null) return;
    setState(() {
      _type = v;
      _split = false;
      if (v == 'income') _cat = kIncomeCats.first.$2;
      if (v == 'expense') _cat = kExpenseCats.first.$2;
      if (v == 'transfer') {
        final pair = _sameCurPair(ws)!;
        _w = pair.$1;
        _w2 = pair.$2;
      } else if (_w == null && ws.isNotEmpty) {
        _w = ws.first.id;
      }
    });
  }

  void _typePicker() {
    final a = AppScope.of(context);
    final t = a.tr.t;
    final p = a.pal;
    // (417) العنصر اللي مالوش سكة (مفيش قرض مفتوح، أو محفظتين بعملة
    // واحدة) بيتعطّل باهت وبيسيب مكانه، زي قايمة iOS.
    bool enabled(String ty) {
      if (ty == 'repay' || ty == 'payback') return _repayEnabled(ty);
      if (ty == 'transfer') return _typeEnabled('transfer');
      return true;
    }

    Widget item(String ty) => GestureDetector(
          onTap: enabled(ty)
              ? () {
                  Navigator.pop(context);
                  _setType(ty);
                }
              : null,
          child: Container(
            margin: const EdgeInsets.only(bottom: Sp.x8),
            padding: const EdgeInsets.all(Sp.x14),
            decoration: BoxDecoration(
              color: p.inp,
              borderRadius: BorderRadius.circular(Rd.l),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(t('type_$ty'),
                    style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: enabled(ty) ? p.text : p.mut.withValues(alpha: .45))),
                const SizedBox(height: 2),
                Text(t('type_hint_$ty'),
                    style: TextStyle(fontSize: Fs.small, color: p.mut)),
              ],
            ),
          ),
        );
    showAppSheet(
      context,
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Text(t('other_type'),
                style: TextStyle(
                    fontSize: Fs.title, fontWeight: FontWeight.w800, color: p.text)),
          ),
          const SizedBox(height: 12),
          item('loan'),
          item('repay'),
          item('borrow'),
          item('payback'),
          item('transfer'),
          // (417) سبب تعطّل «تحويل» مكتوب في الشيت نفسه.
          if (!_typeEnabled('transfer'))
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(Sp.x4, Sp.x4, Sp.x4, 0),
              child: Text(
                  ref.read(appProvider).wallets.length < 2
                      ? t('wal_transfer_need2')
                      : t('xfer_need_pair'),
                  style: TextStyle(fontSize: Fs.small, color: p.mut)),
            ),
        ],
      ),
    );
  }

  // ---------- تواريخ ----------
  Future<void> _pickDate() async {
    final r = await pickDateWheel(
      context,
      initial: _date,
      first: DateTime(2000),
      last: DateTime(2100),
    );
    if (r != null) setState(() => _date = _day(r));
  }

  Future<void> _pickDue() async {
    final r = await pickDateWheel(
      context,
      initial: _due ?? _date,
      first: DateTime(2000),
      last: DateTime(2100),
    );
    if (r != null) setState(() => _due = _day(r));
  }

  // ---------- تقسيم الدخل ----------
  void _sumSplit(List<Wallet> ws) {
    num s = 0;
    for (final w in ws) {
      s += parseAmount(_sp[w.id]?.text ?? '') ?? 0;
    }
    _amt.text = s > 0 ? '${s == s.truncate() ? s.toInt() : s}' : '';
  }

  // ---------- قوالب ----------
  void _applyTpl(Tpl x) {
    final ws = ref.read(appProvider).wallets;
    setState(() {
      _type = x.type == 'transfer' ? 'expense' : x.type;
      _cat = x.cat.isNotEmpty
          ? x.cat
          : (_type == 'income' ? kIncomeCats.first.$2 : kExpenseCats.first.$2);
      if (x.w != null && ws.any((w) => w.id == x.w)) _w = x.w;
      if (x.amt > 0) {
        _amt.text = '${x.amt == x.amt.truncate() ? x.amt.toInt() : x.amt}';
      }
      _note.text = x.note;
      _split = false;
    });
  }

  /// (284) الرفض بقى ليه رسالة وطريق: زرار «افتح الإعدادات» جنب الرسالة،
  /// بدل توست عام بيقول «مش قادر أفتح الصورة» من غير سبب.
  void _denied(String key) {
    final t = AppScope.of(context).tr.t;
    // (416) أليرت بزر بيفتح إعدادات النظام، مش توست بيختفي.
    showFailureAlert(
      context,
      title: t(key),
      message: t(key),
      actionLabel: t('open_settings'),
      cancelLabel: t('cancel'),
      onAction: () => openAppSettings(),
    );
  }

  Future<void> _pickImg(bool camera) async {
    setState(() => _imgBusy = true);
    try {
      final p = await ReceiptImage.pick(camera: camera);
      if (p != null && mounted) setState(() => _img = p);
    } catch (e) {
      if (mounted) {
        final code = e is PlatformException ? e.code : '';
        if (code == 'camera_access_denied' ||
            code == 'photo_access_denied' ||
            code == 'camera_access_restricted' ||
            code == 'photo_access_restricted') {
          _denied(camera ? 'cam_denied' : 'gallery_denied');
        } else {
          // (417) فشل الصورة: تنبيه واحد بدل رسالة بتختفي.
          final t = AppScope.of(context).tr.t;
          showFailureAlert(context,
              title: t('att_img_fail'),
              message: t('att_img_fail'),
              actionLabel: t('ok'),
              onAction: () {});
        }
      }
    } finally {
      if (mounted) setState(() => _imgBusy = false);
    }
  }

  void _startTick() {
    _recMs.value = 0;
    _recTick?.cancel();
    _recTick = Timer.periodic(const Duration(milliseconds: 60), (_) {
      if (mounted) _recMs.value += 60;
    });
  }

  void _stopTick() {
    _recTick?.cancel();
    _recTick = null;
  }

  Future<void> _toggleRec() async {
    if (_recOn) {
      final p = await _rec.stop();
      _stopTick();
      if (mounted) setState(() {
        _recOn = false;
        _voice = p;
      });
      return;
    }
    // (284) رفض الميكروفون كان بيرجع بالسكوت والزرار بيبقى ميّت.
    if (!await _rec.hasPermission()) {
      if (mounted) _denied('mic_denied');
      return;
    }
    final path = await newAttachPath('voice', 'm4a');
    await _rec.start(const RecordConfig(encoder: AudioEncoder.aacLc), path: path);
    _startTick();
    if (mounted) setState(() => _recOn = true);
  }

  Future<void> _saveTpl() async {
    final a = AppScope.of(context);
    final name = await _askText(a.tr.t('tpl_name'), '');
    if (name == null) return;
    final list = Tpl.listFrom(ref.read(appProvider).rest['tpl']);
    list.add(Tpl(name, _type, _cat, _w, _amountNow(), _note.text.trim()));
    ref.read(appProvider.notifier).setRest('tpl', [for (final x in list) x.toJson()]);
    // (417) مفيش تأكيد: القالب بيبان في القايمة على طول.
  }

  void _manageTpl() {
    showAppSheet(context, _TplManager(onRename: _askText));
  }

  // ---------- حفظ ----------
  Future<bool> _askTithe(num amt, String? w) async {
    final a = AppScope.of(context);
    final t = a.tr.t;
    final d0 = ref.read(appProvider);
    final rate = d0.settings.tithe;
    // النوع المختار في الإعدادات هو الزرار الأساسي بالنسبة المحفوظة، والنوع التاني
    // بيفضل زرار ثانوي بنسبته المعيارية (عشور 10، زكاة 2.5). المخصص بيتسجل عشور.
    final zFirst = titheKindOf(d0.rest, rate) == 'zakat';
    final oRate = zFirst ? 10 : 2.5;
    final pAmt = double.parse((amt * rate / 100).toStringAsFixed(2));
    final oAmt = double.parse((amt * oRate / 100).toStringAsFixed(2));
    final r = await showIosAlert<String>(
      context,
      title: Text(t('tithe_title'), style: TextStyle(color: a.pal.text, fontSize: Fs.title)),
      content: Text(
        t(zFirst ? 'zakat_q' : 'tithe_q')
            .replaceFirst('{p}', fmtPctNum(rate))
            .replaceFirst('{a}', fmtNum(pAmt)),
        style: TextStyle(color: a.pal.text, height: 1.6),
      ),
      actions: [
        IosAlertAction(t(zFirst ? 'zakat_take' : 'tithe_take'), 'p', bold: true),
        IosAlertAction(t(zFirst ? 'tithe_take' : 'zakat_take'), 'o'),
        IosAlertAction(t('no_thanks'), null),
      ],
    );
    if (r == null) return false;
    final cat = (r == 'p') == zFirst ? kCatZakat : kCatTithe;
    final amtOut = r == 'p' ? pAmt : oAmt;
    final now = DateTime.now();
    ref.read(appProvider.notifier).addTx(Tx(
          id: '${now.millisecondsSinceEpoch}t',
          type: 'expense',
          cat: cat,
          amt: amtOut,
          note: cat,
          date: isoDay(now),
          t: now.millisecondsSinceEpoch,
          w: w,
        ));
    // (410) نجاح من غير رسالة.
    return true;
  }

  String? _lastWarn;
  String? _lastId;

  Future<bool> _commit() async {
    final a = AppScope.of(context);
    final t = a.tr.t;
    final d = ref.read(appProvider);
    final ws = d.wallets;
    final n = ref.read(appProvider.notifier);
    final isSplit = _type == 'income' && _split && ws.length > 1;
    final parts = <(String, num)>[];
    num amount;
    if (isSplit) {
      for (final w in ws) {
        final v = parseAmount(_sp[w.id]?.text ?? '') ?? 0;
        if (v > 0) parts.add((w.id, v));
      }
      amount = parts.fold<num>(0, (x, e) => x + e.$2);
    } else {
      amount = _amountNow();
    }
    if (amount <= 0) {
      setState(() => _inlineErr = t('need_amount'));
      return false;
    }
    final note = _note.text.trim();
    final isDebt = _type == 'loan' || _type == 'borrow';
    if (isDebt && note.isEmpty) {
      setState(() => _inlineErr = t('need_person'));
      return false;
    }
    if (_type == 'transfer' && _w == _w2) {
      setState(() => _inlineErr = t('diff'));
      return false;
    }
    final now = DateTime.now();
    final id = '${now.millisecondsSinceEpoch}';
    final ds = isoDay(_date);
    final Map<String, dynamic> extra =
        _due != null && isDebt ? {'due': isoDay(_due!)} : <String, dynamic>{};
    if (_img != null) extra['img'] = _img;
    if (_voice != null) extra['voice'] = _voice;
    // (268) لو مقسومة على بنود: المبلغ مجموع الأجزاء والبند بند الجزء الأول،
    // والتقارير بتقرا الأجزاء نفسها.
    final partsCat = _parts.isEmpty ? null : _parts.first.cat;
    if (_parts.isNotEmpty) {
      amount = _parts.fold<num>(0, (x, e) => x + e.amt);
    }
    final cat = isDebt
        ? kCatDebts
        : (_type == 'transfer' ? '' : (partsCat ?? _cat));
    // (530) نوع الفاتورة (غاز/كهربا/مياه/نت/تليفون) بيتحفظ مع العملية
    // عشان يتفلتر عليه بعدين.
    if (_bill.isNotEmpty && cat == kCatBills) extra['bill'] = _bill;
    final payee = _type == 'transfer' ? '' : _payee.text.trim();
    final tags = _type == 'transfer'
        ? const <String>[]
        : [
            for (final x in _tags.text.split(RegExp('[,\u060C]')))
              if (x.trim().isNotEmpty) x.trim()
          ];

    // (271) عملة المحفظة وقيمتها الأساسية وقت التسجيل
    final rates = ratesOf(d);
    Tx mk(String sid, num amt, String? w, [String? w2]) {
      final c = _type == 'transfer' ? '' : walletCurOf(d, w);
      final r = c.isEmpty ? 1 : (rates[c] ?? 0);
      return Tx(
        id: sid,
        type: _type,
        cat: cat,
        amt: amt,
        note: _type == 'transfer' ? '' : note,
        date: ds,
        t: now.millisecondsSinceEpoch,
        w: w,
        w2: w2,
        payee: payee,
        tags: tags,
        parts: _type == 'transfer' ? const <TxPart>[] : _parts,
        cur: c,
        amtBase: (c.isEmpty || r <= 0) ? null : amt * r,
        extra: extra,
      );
    }

    String? usedW;
    if (isSplit) {
      n.addTxs([for (var i = 0; i < parts.length; i++) mk('${id}_$i', parts[i].$2, parts[i].$1)]);
      usedW = parts.first.$1;
    } else if (_type == 'transfer') {
      n.addTx(mk(id, amount, _w, _w2));
    } else {
      usedW = ws.isEmpty ? null : _w;
      n.addTx(mk(id, amount, usedW));
    }
    if (usedW != null) n.setRest('lastW', usedW);
    // (252) بنحتفظ بالـ id؛ لمعة السطر بتبدأ لما الشيت يبدأ ينزل (onDone)
    _lastId = isSplit ? '${id}_0' : id;

    if (_type == 'income' && d.settings.tithe > 0) {
      await _askTithe(amount, usedW);
    }
    if (!mounted) return false;
    _lastWarn = budgetWarning(ref.read(appProvider), a.tr, _type, cat);
    // (552) الرد الصوتي بيكلم عن اللي اتحفظ فعلًا.
    _lastAmt = amount;
    _lastCat = cat;
    return true;
  }

  Future<void> _quickSave() async {
    final a = AppScope.of(context);
    final r = qkParse(_qk.text);
    // (417) السطر التحتاني بيقول إن اللي مكتوب مش مفهوم.
    if (r == null) return;
    final d = ref.read(appProvider);
    final last = d.rest['lastW'];
    final w = d.wallets.any((x) => x.id == last)
        ? '$last'
        : (d.wallets.isEmpty ? null : d.wallets.first.id);
    final now = DateTime.now();
    final nid = '${now.millisecondsSinceEpoch}';
    ref.read(appProvider.notifier).addTx(Tx(
          id: nid,
          type: r.type,
          cat: r.cat,
          amt: r.amt,
          note: r.note,
          date: isoDay(now),
          t: now.millisecondsSinceEpoch,
          w: w,
        ));
    lastSavedTx.value = nid;
    // (415) تحذير الميزانية مش "تم الحفظ": ده مال. بيتحوّل لأليرت بدل
    // ما يتشال مع التوست — وكان هيضيع لو اتشال مع رسالة النجاح.
    final warn = budgetWarning(ref.read(appProvider), a.tr, r.type, r.cat);
    Navigator.of(context).pop();
    if (warn != null && mounted) {
      await showIosAlert<void>(
        context,
        title: Text(a.tr.t('saved'), style: TextStyle(color: a.pal.text)),
        content: Text(warn, style: TextStyle(color: a.pal.mut)),
        actions: [IosAlertAction(a.tr.t('ok'), null, bold: true)],
      );
    }
  }

  /// (269) المبلغ زي ما هو في الخانة: تعبير حسابي لو فيه، وإلا رقم عادي.
  num _amountNow() => evalExpr(_amt.text) ?? parseAmount(_amt.text) ?? 0;

  /// (269) زرار «=»: بيحسب التعبير ويحط الناتج مكانه.
  void _solve() {
    final v = evalExpr(_amt.text);
    if (v == null) return;
    setState(() => _amt.text = exprText(v));
  }

  /// (269) شرائح الاقتراح من تاريخه: ضغطة واحدة بتملا الخانة بدل الكتابة.
  Widget _chips(AppScope a, List<String> items, void Function(String) onTap) {
    final p = a.pal;
    return Padding(
      padding: const EdgeInsets.only(bottom: Sp.x2),
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final v in items)
            GestureDetector(
              onTap: () => onTap(v),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: Sp.x12, vertical: 7),
                decoration: BoxDecoration(
                  color: p.text.withValues(alpha: .07),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(v,
                    style: TextStyle(
                        fontSize: Fs.sub,
                        fontWeight: FontWeight.w600,
                        color: p.text)),
              ),
            ),
        ],
      ),
    );
  }

  // ---------- واجهة ----------
  /// (324) شرائح +50/+100/+200/+500: بتضيف على المبلغ اللي مكتوب.
  void _addQuick(int add) {
    final now = evalExpr(_amt.text) ?? parseAmount(_amt.text) ?? 0;
    final v = now + add;
    setState(() {
      _amt.text = v == v.truncate() ? '${v.toInt()}' : '$v';
      _amt.selection = TextSelection.collapsed(offset: _amt.text.length);
    });
  }

  /// (324) الحفظ من الهيدر: نفس مسار _commit + نفس التوست والقفل.
  Future<void> _saveNow() async {
    final a = AppScope.of(context);
    final ok = await _commit();
    // (411) نجاح الحفظ ليه هابتيك، وفشله ليه هابتيك تاني. Flutter مابتعرّضش
    // مولّدات UINotificationFeedbackGenerator، فأقرب حاجة متاحة: lightImpact
    // للنجاح وheavyImpact للفشل — بديل مسمّى، مش نفس بتاع آبل.
    HapticFeedback.lightImpact();
    if (!ok || !mounted) return;
    final warn = _lastWarn;
    lastSavedTx.value = _lastId;
    // (552) مسار الصوت بيرد بالكلام — والمفتاح هو اللي بيقرر.
    final said = widget.voice
        ? await saySaved(context, ref, [
            TtsItem(_type, _lastCat, _lastAmt,
                name: _payee.text.trim().isNotEmpty
                    ? _payee.text.trim()
                    : _note.text.trim())
          ])
        : null;
    if (!mounted) return;
    Navigator.of(context).pop();
    final lines = [if (warn != null) warn, if (said != null) said];
    if (lines.isNotEmpty && mounted) {
      await showIosAlert<void>(
        context,
        title: Text(a.tr.t('saved'), style: TextStyle(color: a.pal.text)),
        content: Text(lines.join('\n'), style: TextStyle(color: a.pal.mut)),
        actions: [IosAlertAction(a.tr.t('ok'), null, bold: true)],
      );
    }
  }

  /// (324) منتقي البند — نفس الشيت اللي كان جوّه الصف بالحرف.
  void _pickCategory() {
    final t = AppScope.of(context).tr.t;
    // (530) جوّه شيت الإضافة: منتقي الفئة خطوة جوّه نفس الشيت، والرأس
    // (العنوان «الفئة» + سهم الرجوع) بيجي من الشيت — عنوان واحد بس.
    final step = SheetStepScope.maybeOf(context);
    if (step != null) {
      final done = Completer<dynamic>();
      step.push(
        t('category'),
        CatPickerSheet(
          current: _cat,
          income: _type == 'income',
          inStep: true,
          onClose: () => step.pop(),
          onPick: (v) {
            setState(() => _cat = v);
            step.pop(v);
          },
        ),
        done,
      );
      return;
    }
    showAppSheet(
      context,
      CatPickerSheet(
        current: _cat,
        income: _type == 'income',
        onPick: (v) {
          Navigator.pop(context);
          setState(() => _cat = v);
        },
      ),
    );
  }

  /// (530) منتقي نوع الفاتورة: غاز، كهربا، مياه، نت، تليفون.
  void _pickBill() {
    final a = AppScope.of(context);
    final t = a.tr.t;
    showAppSheet(
      context,
      Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Center(
          child: Text(t('bill_type'),
              style: TextStyle(
                  fontSize: Fs.title,
                  fontWeight: FontWeight.w800,
                  color: a.pal.text)),
        ),
        const SizedBox(height: 12),
        for (final b in kBillTypes)
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () {
              setState(() => _bill = b);
              Navigator.pop(context);
            },
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: Sp.x14),
              child: Row(children: [
                Expanded(
                  child: Text(t(billKey(b)),
                      style: TextStyle(fontSize: Fs.bodyL, color: a.pal.text)),
                ),
                if (_bill == b)
                  Icon(CupertinoIcons.checkmark_alt, size: 20, color: a.acc[0]),
              ]),
            ),
          ),
      ]),
    );
  }

  /// (389) أول محفظتين بنفس العملة، أو null لو مفيش. التحويل بيخصم من
  /// محفظة ويضيف للتانية بنفس المبلغ، فالاتنين لازم يكونوا بعملة واحدة.
  (String, String)? _sameCurPair(List<Wallet> ws) {
    for (final x in ws) {
      for (final y in ws) {
        if (x.id != y.id && x.cur == y.cur) return (x.id, y.id);
      }
    }
    return null;
  }

  /// (324) منتقي المحفظة — نفس الشيت، وللتحويل «من/إلى».
  /// (389) في التحويل بنعرض المحافظ اللي بنفس عملة الطرف التاني بس، والسطر
  /// اللي تحت بيقول ليه الباقي مش هنا.
  void _pickWallet(List<Wallet> ws, bool first) {
    final other = first ? _w2 : _w;
    final otherCur = walletCurOf(ref.read(appProvider), other);
    final list = _type == 'transfer'
        ? [for (final w in ws) if (w.cur == otherCur) w]
        // (505) القرض والالتزام مش حساب بتصرف منه ولا بتاخد منه دخل —
        // بيظهروا في التحويل بس (عشان تسجل السداد).
        : [for (final w in ws) if (!w.isOwed) w];
    showAppSheet(
      context,
      WalletPickerSheet(
        wallets: list,
        current: first ? _w : _w2,
        onPick: (v) {
          Navigator.pop(context);
          setState(() {
            if (first) {
              _w = v;
            } else {
              _w2 = v;
            }
          });
        },
      ),
    );
  }

  String _walletName(List<Wallet> ws, String? id) {
    final hits = ws.where((w) => w.id == id);
    if (hits.isEmpty) {
      return ws.isEmpty ? '—' : walletLabel(ws.first.name);
    }
    return walletLabel(hits.first.name);
  }

  /// (324) شيت بنود التقسيم.
  void _openSplit() {
    showAppSheet(
      context,
      SplitSheet(
        initial: _parts,
        total: _amountNow(),
        income: _type == 'income',
        onDone: (v) => setState(() {
          _parts = v;
          if (v.isNotEmpty) {
            final sum = v.fold<num>(0, (x, e) => x + e.amt);
            _amt.text = sum == sum.truncate() ? '${sum.toInt()}' : '$sum';
          }
        }),
      ),
    );
  }

  /// (437) ✓ في الكومبوزر: النص بيتحلّل والفورم بيتملّى. الحفظ مش هنا —
  /// «حفظ» في الهيدر هو اللي بيسجل، زي ما كان دايمًا.
  void _voiceDone(String text) {
    final t = AppScope.of(context).tr.t;
    final d = ref.read(appProvider);
    Map<String, dynamic>? asMap(dynamic v) =>
        v is Map ? Map<String, dynamic>.from(v) : null;
    final res = parseVoice(text, d.wallets, d.settings.lang,
        learned: asMap(d.rest['vlearn']), learnedW: asMap(d.rest['vlearnW']));
    const formTypes = {'expense', 'income', 'transfer', 'loan', 'borrow'};
    final bad = res == null ||
        res.items.isEmpty ||
        !formTypes.contains(res.items.first.type);
    if (bad || res.items.any((x) => x.needsPerson)) {
      // الكلام بيفضل معروض، والسطر تحته بيقول إيه اللي ناقص.
      setState(() {
        _transcript = text;
        _transcriptSnap = null;
        _voiceNote = t(!bad ? 'voice_need_person' : 'voice_not_entry');
      });
      return;
    }
    final it = res.items.first;
    final wid = res.w ?? d.rest['lastW']?.toString();
    setState(() {
      _type = it.type;
      if (it.cat.isNotEmpty) _cat = it.cat;
      _amt.text = exprText(it.amt);
      if (it.note.isNotEmpty) _note.text = it.note;
      if (wid != null && d.wallets.any((w) => w.id == wid)) _w = wid;
      if (res.dOff != 0) {
        _date = _day(DateTime.now().add(Duration(days: res.dOff)));
      }
      _transcript = text;
      _voiceNote = null;
      _inlineErr = null;
      _transcriptSnap = _sig();
    });
  }

  @override
  Widget build(BuildContext context) {
    final a = AppScope.of(context);
    final t = a.tr.t;
    final p = a.pal;
    final d = ref.watch(appProvider);
    final ws = d.wallets;
    final cur = d.settings.cur;
    final tpls = Tpl.listFrom(d.rest['tpl']);
    final isMain = _type == 'expense' || _type == 'income';
    final isDebt = _type == 'loan' || _type == 'borrow';
    final isT = _type == 'transfer';
    final spl = _type == 'income' && _split && ws.length > 1;
    final wObj = ws.where((w) => w.id == _w).isEmpty
        ? (ws.isEmpty ? null : ws.first)
        : ws.firstWhere((w) => w.id == _w);
    final qkr = qkParse(_qk.text);
    // (269) الاقتراحات بتتلم من تاريخه: التاجر والوسم اللي بيكتبهم أكتر بيتصدروا
    final payeeHist = <String, int>{};
    for (final x in d.tx) {
      if (x.payee.isEmpty) continue;
      payeeHist[x.payee] = (payeeHist[x.payee] ?? 0) + 1;
    }
    final payeeSugg = payeeHist.keys.toList()
      ..sort((b, c) => (payeeHist[c] ?? 0).compareTo(payeeHist[b] ?? 0));
    final tagHist = <String, int>{};
    for (final x in d.tx) {
      for (final g in x.tags) {
        tagHist[g] = (tagHist[g] ?? 0) + 1;
      }
    }
    final tagHistSorted = tagHist.keys.toList()
      ..sort((b, c) => (tagHist[c] ?? 0).compareTo(tagHist[b] ?? 0));
    final wCur = walletCurOf(d, _w);
    final wRate = wCur.isEmpty ? 1 : (ratesOf(d)[wCur] ?? 0);
    final curTags = _tags.text
        .split(RegExp('[,\u060C]'))
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toSet();
    final tagSugg =
        tagHistSorted.where((v) => !curTags.contains(v)).take(6).toList();

    // (251) جوه الشيت: نفس المحتوى بالحرف في عمود عادي، والشيت بيسكروله.
    // (324) الشكل الجديد: هيدر إلغاء/حفظ، خلفية مجمّعة، وتلات كروت بعنوان
    // صغير فوق كل واحد. كل الحقول والسلوك زي ما هم — اللي اتغيّر هو الشكل.
    final dark = p.text.computeLuminance() > .5;
    // (327) الفاصل: بيبدأ بعد المحتوى اللي في الأول (أيقونة ٣٠ + مسافة ١٠ +
    // حشو الصف ١٤ = ٥٤) على الجهة الأمامية، وبيمتد لآخر الكارت. Divider.indent
    // بتحط الحشو على الشمال بشكل ثابت، وفي RTL ده كان بيعكس الفاصل — فبنرسمه
    // بإيدينا بـ EdgeInsetsDirectional.
    const double sepInset = Sp.x14 + 30 + Sp.x10;
    // sepSymmetric: الفاصل متساوي على الجانبين — لكارت المبلغ بس، زي الرسمة.
    Widget card(List<Widget> rows, {bool sepSymmetric = false}) => Container(
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: iosSurfaceOf(p),
            borderRadius: BorderRadius.circular(cardRadiusOf(p)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var i = 0; i < rows.length; i++) ...[
                if (i > 0)
                  Padding(
                    padding: sepSymmetric
                        ? const EdgeInsets.symmetric(horizontal: Sp.x14)
                        : const EdgeInsetsDirectional.only(start: sepInset),
                    child: Container(
                        height: .5, color: dark ? p.line : kSepLine),
                  ),
                rows[i],
              ],
            ],
          ),
        );

    Widget cap(String text) => Padding(
          padding: const EdgeInsetsDirectional.only(start: 6, top: Sp.x16, bottom: 6),
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: Text(text, style: TextStyle(fontSize: Fs.sub, color: p.mut)),
          ),
        );

    // صف بأيقونة دايرة ملوّنة في الأول (يمين في RTL)، عنوان، قيمة، وسهم
    Widget iconRow(IconData ic, Color col, String label, Widget value,
            {VoidCallback? onTap, bool chev = true, Widget? mark}) =>
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: Sp.x14, vertical: Sp.x10),
            child: Row(
              children: [
                Container(
                  width: Ic.tile,
                  height: Ic.tile,
                  alignment: Alignment.center,
                  // (422) مربّع بحواف مدوّرة زي القايمة والخطة والإعدادات،
                  // بدل دايرة كانت الشكل التاني لنفس الشغل.
                  decoration: BoxDecoration(
                      color: col,
                      borderRadius:
                          BorderRadius.circular(categoryChipRadius)),
                  child: mark ?? Icon(ic, size: Ic.glyph, color: Colors.white),
                ),
                const SizedBox(width: Sp.x10),
                // (507) النص في Flexible: بخط التطبيق الجديد عرض النص كبر،
                // وعلى تكبير ١١٥٪ الصف كان بيفيض ٧٨ بكسل في اتجاه RTL.
                // (514) التسمية بتاخد المساحة الفاضلة كلها (Expanded مش
                // Flexible + Spacer): الاتنين لو كانوا flex متساوي، الفاضي
                // بيتقسم بينهم، فعمود القيمة بيقف على مسافة مختلفة في كل
                // صف حسب طول التسمية — وده اللي كان بيزحف «أكل» عن «كاش».
                // (514) التسمية بتاخد نصيب أكبر (٣:٢) وبيلتف على سطرين بدل
                // ما تتقص — أبل بتلتف، مش بتقص التسمية عشان تسيب مكان للقيمة.
                Expanded(
                  flex: 3,
                  child: Text(label,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                          fontSize: Fs.bodyL, fontWeight: FontWeight.w600, color: p.text)),
                ),
                const SizedBox(width: Sp.x8),
                // (514) عمود القيمة عرضه ثابت ومربوط بحرف الصف، مش بالمساحة
                // الفاضلة — فكل القيم بتبدأ من نفس الخط، مع سهم أو من غيره.
                // (514) العمودين بنسبة ثابتة (١:١) من المساحة الفاضلة، فعمود
                // القيمة مربوط بحرف الصف مهما كان طول التسمية — والقيمة
                // بتقصر لوحدها لو طالت، زي ما أبل بتعمل، مش التسمية.
                Expanded(
                  flex: 2,
                  child: Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: value,
                  ),
                ),
                // (514) مساحة السهم محجوزة في كل صف: اللي معاه سهم يبقى فيه
                // سهم، واللي من غيره يبقى مكانه فاضي. فكل القيم في الكارت
                // بتبدأ من نفس الخط (كانت «الفئة» بتزحف ٢٠ بكسل عن
                // «المحفظة» لأنها من غير سهم).
                const SizedBox(width: Sp.x6),
                SizedBox(
                  width: Ic.chev,
                  child: chev
                      ? Icon(chevIconOf(context, start: false), size: Ic.chev, color: p.mut)
                      : null,
                ),
              ],
            ),
          ),
        );

    Widget val(String txt,
            {Color? c, FontWeight w = FontWeight.w500, double size = Fs.bodyL}) =>
        Text(txt,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.end,
            // (504) زي المرجع: القيمة على الحرف الخلفي رمادية ثانوية،
            // والعنوان هو اللي أسود. اللون الصريح بيكسب لو اتبعت.
            style: TextStyle(fontSize: size, fontWeight: w, color: c ?? p.mut));

    Widget editField(TextEditingController c, String label,
            {FocusNode? fn,
            TextInputType? kb,
            double size = Fs.bodyL,
            TextAlign align = TextAlign.end,
            ValueChanged<String>? onChanged,
            VoidCallback? onDone}) =>
        IosField(
          controller: c,
          focusNode: fn,
          autofocus: true,
          keyboardType: kb,
          textAlign: align,
          // (511) تسمية فوق الحقل، وتجميع حيّ لو الحقل رقمي.
          label: label,
          numFormat: kb != null && kb.index == TextInputType.number.index
              ? NumFormat.money
              : NumFormat.none,
          onChanged: onChanged,
          onSubmitted: (_) {
            setState(() => _editRow = null);
            onDone?.call();
          },
          style: TextStyle(fontSize: size, fontWeight: FontWeight.w800, color: p.text),
          decoration: InputDecoration(
            isDense: true,
            hintText: label,
            hintStyle: TextStyle(color: p.mut, fontWeight: FontWeight.w400),
            border: InputBorder.none,
          ),
        );

    // (325) «حفظ» الهيدر: نص أكسنت عادي، أو كبسولة مليانة لو kHeaderSavePill.
    Widget headerSave() => GestureDetector(
          behavior: HitTestBehavior.opaque,
          // (417) معطّل = مش بيتداس ومش بيلمع: لون باهت ومفيش onTap.
          onTap: _canSave ? _saveNow : null,
          child: kHeaderSavePill
              ? Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: Sp.x16, vertical: Sp.x8),
                  decoration: BoxDecoration(
                    color: accentFill(a.acc[0]),
                    borderRadius: BorderRadius.circular(Rd.m),
                  ),
                  child: Text(t('save'),
                      style: const TextStyle(
                          fontSize: Fs.bodyL,
                          fontWeight: FontWeight.w700,
                          color: Colors.white)),
                )
              : Text(t('save'),
                  style: TextStyle(
                      fontSize: Fs.title,
                      fontWeight: FontWeight.w600,
                      color: _canSave
                          ? accentTextOn(a.pal, a.acc[0])
                          : a.pal.mut.withValues(alpha: .45))),
        );

    // (438) «إلغاء» على الحرف الأمامي زي آبل.
    // (530) بلون الأكسنت مش أحمر: في iOS الأحمر للحذف بس، وإلغاء شيت مش
    // حذف. وباقي شيتات التطبيق (commit_pages وغيرها) بتستخدم الأكسنت،
    // فده كمان بيوحّد الشكل.
    Widget headerCancel() => GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: askLeave,
          child: Text(t('cancel'),
              style: TextStyle(
                  fontSize: Fs.title, color: accentTextOn(p, a.acc[0]))),
        );

    Widget headerRow() {
      final canSolve = isExpr(_amt.text);
      // (325) الجانبين بنفس العرض (Expanded) عشان العنوان يفضل في نص الشاشة
      // بالظبط مهما كان عرض «حفظ» أو «إلغاء»، زي رسمة مينا.
      // (417) سبب التعطيل مكتوب تحت الهيدر، بلون رمادي زي أي نص ثانوي.
      final reason = _inlineErr ?? (_canSave ? null : _blockReason(t));
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
        padding: const EdgeInsets.fromLTRB(Sp.x14, Sp.x2, Sp.x14, Sp.x8),
        child: Row(
          children: [
            // (438) ترتيب آبل: «إلغاء» على الحرف الأمامي و«حفظ» على الخلفي
            // (HIG للشيتات: Cancel على الـleading وDone على الـtrailing).
            // في RTL ده يعني إلغاء يمين وحفظ شمال — عكس رسمة الفورم القديمة،
            // وقرار مينا إن آبل تكسب على الرسمة.
            // FittedBox عشان لو العنوان طويل في لغة تانية والمساحة ضاقت،
            // الجانب يصغّر شوية بدل ما يعمل overflow.
            Expanded(
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: AlignmentDirectional.centerStart,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (kHeaderSave) headerCancel(),
                    ],
                  ),
                ),
              ),
            ),
            Text(t('add_tx'),
                style: TextStyle(
                    fontSize: Fs.navTitle,
                    fontWeight: FontWeight.w800,
                    color: p.text)),
            // (438) شمال في RTL: «حفظ» على الحرف الخلفي.
            Expanded(
              child: Align(
                alignment: AlignmentDirectional.centerEnd,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: AlignmentDirectional.centerEnd,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      headerSave(),
                      // (324) زرار «=» للحساب من النص
                      GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: canSolve ? _solve : null,
                        child: Padding(
                          padding:
                              const EdgeInsetsDirectional.only(start: Sp.x8),
                          child: Text('=',
                              style: TextStyle(
                                  fontSize: Fs.bodyL,
                                  fontWeight: FontWeight.w800,
                                  color:
                                      canSolve ? a.acc[0] : Colors.transparent)),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
          ),
          // (417) سبب التعطيل تحت الهيدر مباشرة، زي أي كابشن ثانوي.
          if (reason != null)
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(Sp.x14, 0, Sp.x14, Sp.x4),
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: Text(reason,
                    style: TextStyle(fontSize: Fs.p11_5, color: a.pal.mut)),
              ),
            ),
        ],
      );
    }

    final kids = <Widget>[
      // ---------- الهيدر ----------
      ValueListenableBuilder<TextEditingValue>(
        valueListenable: _amt,
        builder: (c, v, _) => headerRow(),
      ),

      // ---------- كارت المبلغ ----------
      cap(t('amount')),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: Sp.x14),
        child: card([
          Padding(
            // (530) المفتاح على صف المبلغ نفسه مش على الكارت كله: السكرول
            // بيحرّك اللي لازم بس، والهيدر بيفضل في مكانه.
            key: _amtCardKey,
            padding: const EdgeInsets.fromLTRB(Sp.x14, Sp.x10, Sp.x14, Sp.x10),
            // (530) الرقم والعملة على سطر واحد: «١٢٥٠ ج.م» — العملة نص
            // ثانوي جنب الرقم زي أي حقل مبلغ في iOS، مش شيب لوحده على
            // الحرف التاني. الشيب القديم كان بيتقري «٠.٥» وهو مش كذلك.
            child: Row(
              children: [
                Expanded(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Flexible(
                        child: _editRow == 'amt'
                            ? editField(_amt, t('amount'),
                                fn: _amtFn,
                                kb: const TextInputType.numberWithOptions(
                                    decimal: true),
                                size: 34,
                                align: TextAlign.start)
                            : GestureDetector(
                                key: const ValueKey('add-amount-row'),
                                behavior: HitTestBehavior.opaque,
                                // (530) حقل المبلغ بيفتح كيبورد الأرقام بتاع
                                // التطبيق. مفيش فوكس ومفيش كيبورد جهاز.
                                onTap: spl ? null : () => _setPad(!_pad),
                                child: Text(
                                    // (516) الصفر المعروض برقم اللغة.
                                    // (530) واللي المستخدم بيكتبه بيتعرض
                                    // بأرقام اللغة زي باقي التطبيق.
                                    _amtLabel(),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    textAlign: TextAlign.start,
                                    style: TextStyle(
                                        fontSize: Fs.largeTitle,
                                        fontWeight: FontWeight.w800,
                                        color: p.text)),
                              ),
                      ),
                      // العملة: عرض بس مش زرار — تغيير العملة إعداد،
                      // ومكانه الإعدادات مش شاشة الإضافة.
                      Padding(
                        padding: const EdgeInsetsDirectional.only(
                            start: Sp.x6, bottom: Sp.x6),
                        child: Text(cur,
                            key: const ValueKey('add-cur-chip'),
                            style: TextStyle(
                                fontSize: Fs.title,
                                fontWeight: FontWeight.w600,
                                color: p.mut)),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          // شرائح الجمع السريع
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: Sp.x10, vertical: Sp.x10),
            child: Row(
              children: [
                for (final add in const [50, 100, 200, 500])
                  Expanded(
                    child: GestureDetector(
                      onTap: () => _addQuick(add),
                      child: Container(
                        margin: const EdgeInsets.symmetric(horizontal: Sp.x4),
                        height: 34,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: p.inp,
                          borderRadius: BorderRadius.circular(Rd.pill),
                        ),
                        child: Text('+${fmtNum(add)}',
                            style: TextStyle(
                                fontSize: Fs.bodyS,
                                fontWeight: FontWeight.w600,
                                color: p.mut)),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ], sepSymmetric: true),
      ),

      // ---------- النوع ----------
      // (327) زي رسمة مينا: الشريط جوّه كارت أبيض زي باقي الكروت، عشان
      // الحواف المدوّرة تبان على الخلفية المجمّعة.
      cap(t('add_type')),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: Sp.x14),
        child: card([
          Padding(
            padding: const EdgeInsets.all(Sp.x12),
            child: Container(
              padding: const EdgeInsets.all(Sp.x4),
              decoration: BoxDecoration(
                // (329) في الداكن المسار كان p.panel = #1C1C1E، نفس لون الكارت
                // اللي بقى تحته، فكان بيدوب. #2C2C2E زي شريحة البنود بالظبط.
                color: dark ? const Color(0xFF2C2C2E) : const Color(0xFFEDEDF2),
                borderRadius: BorderRadius.circular(Rd.m),
              ),
              child: Row(
                children: [
                  for (final k in const ['expense', 'income', 'transfer'])
                    Expanded(
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        // (417) «تحويل» بيتعطّل لما مفيش محفظتين بعملة
                        // واحدة: القطعة بتفضل مكانها باهتة ومش بتستجيب،
                        // زي قطعة مقفولة في iOS.
                        onTap: _typeEnabled(k) ? () => _setType(k) : null,
                        child: Container(
                          height: 36,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: _type == k ? (dark ? p.inp : Colors.white) : null,
                            borderRadius: BorderRadius.circular(Rd.xs),
                          ),
                          child: Text(t('type_$k'),
                              style: TextStyle(
                                  // (504) ١٥ زي نوع الصفوف والمرجع.
                                  fontSize: Fs.body,
                                  fontWeight: FontWeight.w600,
                                  color: !_typeEnabled(k)
                                      ? p.mut.withValues(alpha: .45)
                                      : _type == k
                                      ? (_type == 'expense'
                                          ? const Color(0xFFE5484D)
                                          : p.text)
                                      : p.mut)),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ]),
      ),

      // (417) «تحويل» متعطّل: السطر ده بيقول السبب، لأن القطعة الباهتة
      // لوحدها مش بتشرح حاجة.
      if (!_typeEnabled('transfer'))
        Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(Sp.x16, Sp.x6, Sp.x16, 0),
          child: Text(ws.length < 2 ? t('wal_transfer_need2') : t('xfer_need_pair'),
              style: TextStyle(fontSize: Fs.small, color: p.mut)),
        ),

      // ---------- الحساب ----------
      cap(t('sec_account')),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: Sp.x14),
        child: card([
          if (isT) ...[
            iconRow(CupertinoIcons.arrow_right_arrow_left, a.acc[0],
                t('from'), val(_walletName(ws, _w)),
                onTap: () => _pickWallet(ws, true)),
            iconRow(CupertinoIcons.arrow_right_arrow_left, a.acc[0],
                t('to'), val(_walletName(ws, _w2)),
                onTap: () => _pickWallet(ws, false)),
            if (ws.any((w) => w.cur != walletCurOf(d, _w)))
              Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(
                    Sp.x14, Sp.x2, Sp.x14, Sp.x8),
                child: Text(t('xfer_same_cur'),
                    style: TextStyle(fontSize: Fs.small, color: p.mut)),
              ),
          ] else ...[
            // (422) الصف كان بيرسم عربية برتقالي ثابتة مهما كان القسم.
            // دلوقتي بيرسم رمز القسم المختار ولونه، زي القايمة بالظبط.
            iconRow(
              catGlyph(_cat) ?? CupertinoIcons.tag_fill,
              _cat.isEmpty ? Sys.grayLight : catColorOf(_cat),
              t('category'),
              mark: _cat.isEmpty
                  ? null
                  : CatMark(_cat, size: Ic.glyph, color: Colors.white),
              val(_cat.isEmpty ? t('pick_cat') : catLabel(_cat)),
              chev: false,
              onTap: _pickCategory,
            ),
            // (530) نوع الفاتورة: صف تاني بيظهر بس في «فواتير».
            if (_cat == kCatBills)
              iconRow(
                CupertinoIcons.doc_plaintext,
                const Color(0xFF7D7D82),
                t('bill_type'),
                val(_bill.isEmpty ? t('bill_pick') : t(billKey(_bill))),
                onTap: _pickBill,
              ),
            if (ws.isNotEmpty && !spl)
              // (422) رمز المحفظة المختارة نفسها بدل كارت ثابت.
              iconRow(
                walletGlyph(wObj?.ico ?? ''),
                const Color(0xFFA2845E),
                t('wallet'),
                val(wObj == null ? '' : walletLabel(wObj.name)),
                onTap: () => _pickWallet(ws, true),
              ),
          ],
        ]),
      ),

      // ---------- التاريخ والملاحظة ----------
      cap(t('sec_date_note')),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: Sp.x14),
        child: card([
          iconRow(
            CupertinoIcons.calendar,
            Sys.blueDark,
            t('date'),
            // (514) تاريخ قصير للصف: «اليوم»/«أمس»/«٢٠ ديسمبر» — بيدخل من
            // غير قص، زي صفوف التاريخ عند أبل.
            val(shortDateIn(_date, d.settings.lang)),
            onTap: _pickDate,
          ),
          iconRow(
            CupertinoIcons.pencil,
            Sys.purpleLight,
            t(isDebt ? 'person' : 'note'),
            _editRow == 'note'
                ? editField(_note, t(isDebt ? 'person' : 'note'))
                : val(_note.text.trim().isEmpty ? '—' : _note.text),
            onTap: () => setState(() => _editRow = 'note'),
            chev: false,
          ),
          // (493) الملاحظة الصوتية نزلت هنا تحت صف الملاحظة على طول، بنفس
          // شروطها القديمة (مع «خيارات إضافية» بس، ومش للديون ولا التحويلات).
          if (_more && !isDebt && _type != 'transfer')
            iconRow(
              _recOn
                  ? CupertinoIcons.stop_circle_fill
                  : (_voice == null
                      ? CupertinoIcons.mic_fill
                      : CupertinoIcons.play_circle_fill),
              _voice != null && !_recOn ? a.acc[0] : const Color(0xFFE5484D),
              _recOn ? t('att_stop') : t('att_voice'),
              _recOn
                  ? _RecLive(ms: _recMs, accent: a.acc[0])
                  : (_voice == null
                      ? val('—')
                      : Row(mainAxisSize: MainAxisSize.min, children: [
                          Text(t('att_done'),
                              style: TextStyle(
                                  fontSize: Fs.sub,
                                  fontWeight: FontWeight.w600,
                                  color: a.acc[0])),
                          const SizedBox(width: Sp.x8),
                          _RecDelete(onTap: () {
                            _stopTick();
                            setState(() {
                              _voice = null;
                              _recMs.value = 0;
                            });
                          }),
                        ])),
              onTap: _recOn
                  ? _toggleRec
                  : () {
                      if (_voice == null) {
                        _toggleRec();
                      } else {
                        playVoiceFile(_voice!);
                      }
                    },
              chev: false,
            ),
          iconRow(
            _more ? CupertinoIcons.chevron_up : CupertinoIcons.chevron_down,
            a.acc[0],
            t('add_more'),
            const SizedBox.shrink(),
            onTap: () => setState(() => _more = !_more),
            chev: false,
          ),
        ]),
      ),

      // (428) خيارات إضافية في كارت لوحدها، من غير عنوان: الصف نفسه هو
      // اللي بيفتحها، فالتكرار كان بيقول نفس الكلام مرتين.
      if (_more)
        Padding(
          padding: const EdgeInsets.fromLTRB(Sp.x14, Sp.x10, Sp.x14, 0),
          child: card([
            if (_more && _type == 'income' && ws.length > 1)
              iconRow(
                CupertinoIcons.arrow_branch,
                Sys.incomeLight,
                t('split'),
                IosSwitch(
                    value: _split,
                    onChanged: (v) => setState(() {
                          _split = v;
                          if (!v) _amt.clear();
                        })),
                chev: false,
              ),
            if (_more && isMain)
              iconRow(
                CupertinoIcons.square_split_1x2,
                const Color(0xFF5E5CE6),
                t('split_cats'),
                val(
                    _parts.isEmpty
                        ? t('split_none')
                        : t('split_n').replaceFirst('{n}', d2a(_parts.length)),
                    c: _parts.isEmpty ? p.mut : a.acc[0]),
                chev: false,
                onTap: _openSplit,
              ),
          if (_more && isMain)
            iconRow(
              CupertinoIcons.person,
              a.acc[0],
              t('payee'),
              _editRow == 'payee'
                  ? editField(_payee, t('payee'))
                  : val(_payee.text.trim().isEmpty ? '—' : _payee.text),
              onTap: () => setState(() => _editRow = 'payee'),
              chev: false,
            ),
          if (_more && isMain && payeeSugg.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(Sp.x14, 0, Sp.x14, Sp.x8),
              child: _chips(a, payeeSugg.take(6).toList(), (v) {
                setState(() {
                  _payee.text = v;
                  _payee.selection = TextSelection.collapsed(offset: v.length);
                });
              }),
            ),
          if (_more && isMain)
            iconRow(
              CupertinoIcons.tag,
              Sys.incomeLight,
              t('tags'),
              _editRow == 'tags'
                  ? editField(_tags, t('tags'))
                  : val(_tags.text.trim().isEmpty ? '—' : _tags.text),
              onTap: () => setState(() => _editRow = 'tags'),
              chev: false,
            ),
          if (_more && isMain && tagSugg.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(Sp.x14, 0, Sp.x14, Sp.x8),
              child: _chips(a, tagSugg, (v) {
                setState(() {
                  final txt = _tags.text.trim();
                  _tags.text = txt.isEmpty ? v : '$txt${t('sep_comma')}$v';
                  _tags.selection =
                      TextSelection.collapsed(offset: _tags.text.length);
                });
              }),
            ),
          // تسجيل سريع: نفس السلوك القديم
          if (_more)
          iconRow(
            CupertinoIcons.bolt_fill,
            Sys.warningLight,
            t('quick'),
            _editRow == 'qk'
                ? editField(_qk, t('quick_hint'), onDone: _quickSave)
                : val(_qk.text.trim().isEmpty ? t('quick_hint') : _qk.text),
            onTap: () => setState(() => _editRow = 'qk'),
            chev: false,
          ),
          if (_more && (qkr != null || _qk.text.trim().isNotEmpty))
            Padding(
              padding: const EdgeInsets.fromLTRB(Sp.x14, 0, Sp.x14, Sp.x10),
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: Text(
                  qkr != null
                      ? '${t('type_${qkr.type}')} • ${catLabel(qkr.cat)} • ${fmtNum(qkr.amt)} $cur'
                      : t('need_amount'),
                  style: TextStyle(
                      fontSize: Fs.small,
                      color: qkr != null ? accentTextOn(a.pal, a.acc[0]) : p.mut),
                ),
              ),
            ),
          if (_more && isDebt)
            iconRow(
              CupertinoIcons.calendar_badge_plus,
              Sys.blueDark,
              t(_type == 'borrow' ? 'due_borrow' : 'due_loan'),
              val(_due == null ? '—' : isoDay(_due!)),
              onTap: _pickDue,
            ),
          if (_more && !isDebt && _type != 'transfer')
            iconRow(
              CupertinoIcons.camera_fill,
              a.acc[0],
              t('att_camera'),
              val(_imgBusy ? t('img_busy') : (_img == null ? '—' : t('att_done')),
                  c: _img == null ? p.mut : a.acc[0]),
              onTap: _imgBusy ? null : () => _pickImg(true),
              chev: false,
            ),
          if (_more && !isDebt && _type != 'transfer')
            iconRow(
              CupertinoIcons.photo_on_rectangle,
              a.acc[0],
              t('att_gallery'),
              val(_img == null ? '—' : t('att_done'), c: a.acc[0]),
              onTap: _imgBusy ? null : () => _pickImg(false),
              chev: false,
            ),
          // (326) حفظ الفورم كقالب: كان شريحة تحت الفورم، بقى صف هنا
          // بقرار مينا. تصرف فوري مش بيفتح شاشة، فمن غير شيفرون.
          if (_more && !isT)
            iconRow(
              CupertinoIcons.bookmark,
              a.acc[0],
              t('tpl_save'),
              const SizedBox.shrink(),
              onTap: _saveTpl,
              chev: false,
            ),
          ]),
        ),

      // (271) تنبيه عملة المحفظة
      if (wCur.isNotEmpty)
        Padding(
          padding: const EdgeInsets.fromLTRB(Sp.x18, Sp.x6, Sp.x18, 0),
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: Text(
              wRate > 0
                  ? t('fx_hint')
                      .replaceFirst('{c}', wCur)
                      .replaceFirst('{r}', fmtNum(wRate))
                      .replaceFirst('{base}', d.settings.cur)
                  : t('fx_missing').replaceFirst('{c}', wCur),
              style: TextStyle(
                  fontSize: Fs.p12_5, color: wRate > 0 ? p.mut : const Color(0xFFFF9F0A)),
            ),
          ),
        ),

      // بنود التقسيم على المحافظ
      if (spl)
        Padding(
          padding: const EdgeInsets.fromLTRB(Sp.x14, Sp.x10, Sp.x14, 0),
          child: card([
            for (final w in ws)
              Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: Sp.x14, vertical: Sp.x6),
                child: Row(
                  children: [
                    Icon(walletGlyph(w.ico), size: Fs.titleL, color: p.text),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(walletLabel(w.name),
                          style: TextStyle(
                              fontWeight: FontWeight.w600, color: p.text)),
                    ),
                    SizedBox(
                      width: 110,
                      child: IosField(
                        controller: _sp.putIfAbsent(w.id, () => TextEditingController()),
                        keyboardType:
                            const TextInputType.numberWithOptions(decimal: true),
                        onChanged: (_) => _sumSplit(ws),
                        textAlign: TextAlign.center,
                        style: TextStyle(color: p.text, fontWeight: FontWeight.w700),
                        decoration: InputDecoration(
                          isDense: true,
                          hintText: fmtNum(0),
                          hintStyle: TextStyle(color: p.mut),
                          filled: true,
                          fillColor: p.inp,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(Rd.m),
                            borderSide: BorderSide(color: p.line),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(Rd.m),
                            borderSide: BorderSide(color: p.line),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          ]),
        ),

      // (326) قوالب محفوظة: آخر حاجة في الفورم. لو مفيش قوالب محفوظة
      // البلوك مابيتعرضش خالص، فالشاشة بتخلص على آخر صف في الكارت.
      if (!isT && tpls.isNotEmpty)
        Padding(
          padding: const EdgeInsets.fromLTRB(Sp.x14, 0, Sp.x14, Sp.x6),
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final x in tpls)
                GestureDetector(
                  onTap: () => _applyTpl(x),
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: Sp.x12, vertical: Sp.x8),
                    decoration: BoxDecoration(
                      color: iosSurfaceOf(p),
                      borderRadius: BorderRadius.circular(Rd.l),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(CupertinoIcons.star_fill,
                            size: Fs.sub, color: a.acc[0]),
                        const SizedBox(width: 6),
                        Text(x.name,
                            style:
                                TextStyle(fontWeight: FontWeight.w600, color: p.text)),
                      ],
                    ),
                  ),
                ),
              if (tpls.isNotEmpty)
                GestureDetector(
                  onTap: _manageTpl,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: Sp.x12, vertical: Sp.x8),
                    decoration: BoxDecoration(
                      color: iosSurfaceOf(p),
                      borderRadius: BorderRadius.circular(Rd.l),
                    ),
                    child: Icon(CupertinoIcons.gear_alt_fill,
                        size: Fs.title, color: p.mut),
                  ),
                ),
            ],
          ),
        ),

      // (325) زرار «حفظ العملية» بالعرض الكامل اتشال بقرار مينا — كان أكبر
      // علامة أندرويد في الشاشة، والحفظ بقى في الهيدر. الشرائح والقوالب بقت
      // آخر حاجة، فالسفلية هنا بس هي اللي بتفصلها عن حرف الشيت (22 تحت في
      // الشيت نفسه).
      const SizedBox(height: Sp.x24),
    ];
    if (widget.inSheet) {
      return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch, children: kids);
    }
    final mq = MediaQuery.of(context);
    // (437) النص المعروض: بيفضل لحد ما الفورم يتغيّر. لو التحليل ملقاش
    // عملية (snap = null) بيفضل معروض مع السبب لحد تسجيل جديد.
    final showTranscript = _transcript.isNotEmpty &&
        (_transcriptSnap == null || _sig() == _transcriptSnap);
    // (437) الصفحة بتقفل بزر الرجوع كمان، مش بالسحب بس: لو فيه حاجة اتكتبت
    // بنسأل الأول زي الشيت بالحرف، عشان الرجوع ما يضيّعش الفورم.
    return PopScope(
      canPop: !dirty,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) askLeave();
      },
      child: PageBackground(
        child: Scaffold(
          backgroundColor: Colors.transparent,
          // (437) الهيدر والكومبوزر في العمود، والفورم بينهم: الهيدر مثبّت
          // و«حفظ» بيفضل ظاهر، والفورم بيخلص فوق الشريط بالظبط — مفيش محتوى
          // بيدخل تحت الشريطين ولا بيدخل في الفراغ اللي بينهم، ومفيش رقم
          // حشو ثابت: الشريط بيكبر فالفورم بيقصر معاه.
          body: SafeArea(
            bottom: false,
            child: Column(
              children: [
                // (437) الهيدر بسطح الصفحة: المحتوى بيتقص عند حرفه السفلي،
                // فمفيش صف مقطوع باين تحته، والفاصل بيظهر لما يكون فيه
                // محتوى مسكرول.
                Container(
                  color: p.page,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      kids.first,
                      if (_scrolled)
                        Container(
                            height: .5, color: dark ? p.line : kSepLine),
                    ],
                  ),
                ),
                Expanded(
                  child: ListView(
                    key: const Key('addFormScroll'),
                    controller: _sc,
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,
                    // (310) P2-01: حشو الصفحة 14 زي باقي الشاشات
                    padding: const EdgeInsets.fromLTRB(
                        Sp.x14, Sp.x8, Sp.x14, Sp.x8),
                    children: kids.sublist(1),
                  ),
                ),
                Padding(
                  padding: EdgeInsets.fromLTRB(
                      Sp.x16, Sp.x8, Sp.x16, Sp.x8 + mq.padding.bottom),
                  child: VoiceComposer(
                    autoStart: widget.voice,
                    heard: showTranscript ? _transcript : null,
                    note: showTranscript ? _voiceNote : null,
                    // (446) مربعات العمليات تحت النص قبل ✓ — نفس المحلل اللي
                    // _voiceDone بيستخدمه، فالمربعات بتقول اللي هيتحفظ فعلًا.
                    items: (txt) {
                      final d = ref.read(appProvider);
                      Map<String, dynamic>? asMap(dynamic v) =>
                          v is Map ? Map<String, dynamic>.from(v) : null;
                      final r = parseVoice(txt, d.wallets, d.settings.lang,
                          learned: asMap(d.rest['vlearn']),
                          learnedW: asMap(d.rest['vlearnW']));
                      return r?.items ?? const <VoiceItem>[];
                    },
                    onDone: _voiceDone,
                    onCancel: () => setState(() {
                      _transcript = '';
                      _transcriptSnap = null;
                      _voiceNote = null;
                    }),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// إدارة القوالب: تعديل الاسم والحذف
class _TplManager extends ConsumerWidget {
  final Future<String?> Function(String title, String initial) onRename;
  const _TplManager({required this.onRename});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final a = AppScope.of(context);
    final t = a.tr.t;
    final p = a.pal;
    final list = Tpl.listFrom(ref.watch(appProvider).rest['tpl']);
    final n = ref.read(appProvider.notifier);
    void put(List<Tpl> l) => n.setRest('tpl', [for (final x in l) x.toJson()]);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          child: Text(t('tpl_manage'),
              style: TextStyle(fontSize: Fs.title, fontWeight: FontWeight.w800, color: p.text)),
        ),
        const SizedBox(height: 12),
        if (list.isEmpty)
          Padding(
            padding: const EdgeInsets.all(Sp.x16),
            child: Text(t('tpl_empty'),
                textAlign: TextAlign.center, style: TextStyle(color: p.mut)),
          ),
        for (var i = 0; i < list.length; i++)
          Container(
            margin: const EdgeInsets.only(bottom: Sp.x8),
            padding: const EdgeInsets.symmetric(horizontal: Sp.x14, vertical: Sp.x6),
            decoration: BoxDecoration(
              color: p.inp,
              borderRadius: BorderRadius.circular(Rd.l),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Row(
                    children: [
                      Icon(CupertinoIcons.star_fill, size: Fs.sub, color: a.acc[0]),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(list[i].name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                                fontWeight: FontWeight.w600, color: p.text)),
                      ),
                    ],
                  ),
                ),
                CupertinoButton(
                  padding: EdgeInsets.zero,
                  minimumSize: const Size(44, 44),
                  child: Icon(CupertinoIcons.pencil, size: 20, color: p.mut),
                  onPressed: () async {
                    final nn = await onRename(t('tpl_rename'), list[i].name);
                    if (nn == null) return;
                    final l = [...list];
                    l[i] = l[i].rename(nn);
                    put(l);
                  },
                ),
                CupertinoButton(
                  padding: EdgeInsets.zero,
                  minimumSize: const Size(44, 44),
                  child: const Icon(CupertinoIcons.trash, size: 20, color: Sys.expenseLight),
                  onPressed: () => put([...list]..removeAt(i)),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

/// (493) مؤشر الموجة الحية + عدّاد المدة أثناء التسجيل.
class _RecLive extends StatelessWidget {
  final ValueNotifier<int> ms;
  final Color accent;
  const _RecLive({required this.ms, required this.accent});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int>(
      valueListenable: ms,
      builder: (c, v, _) {
        final secs = v ~/ 1000;
        final label =
            '${(secs ~/ 60).toString().padLeft(1, '0')}:${(secs % 60).toString().padLeft(2, '0')}';
        // ٥ أعمدة، ارتفاعها بيتحرك مع الوقت زي موجات الصوت.
        final phase = v / 260.0;
        return Row(mainAxisSize: MainAxisSize.min, children: [
          for (var i = 0; i < 5; i++)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 1),
              child: Container(
                width: 3,
                height: 4 + 10 * (0.5 + 0.5 * math.sin(phase + i * 1.1)),
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: .75),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
          const SizedBox(width: Sp.x8),
          Text(label,
              style: TextStyle(
                  fontSize: Fs.sub,
                  fontWeight: FontWeight.w600,
                  color: accent)),
        ]);
      },
    );
  }
}

/// (493) حذف الملاحظة الصوتية من الصف.
class _RecDelete extends StatelessWidget {
  final VoidCallback onTap;
  const _RecDelete({required this.onTap});
  @override
  Widget build(BuildContext context) {
    final p = AppScope.of(context).pal;
    return Semantics(
      button: true,
      label: AppScope.of(context).tr.t('delete'),
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: Sp.x4, vertical: Sp.x2),
          child: Icon(CupertinoIcons.xmark_circle_fill,
              size: 18, color: p.mut.withValues(alpha: .8)),
        ),
      ),
    );
  }
}
