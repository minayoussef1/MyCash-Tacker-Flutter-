import 'package:flutter/cupertino.dart';
import '../core/theme/tokens.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:flutter/services.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:record/record.dart';

import 'wheel_pickers.dart';

import '../core/logic/debt_logic.dart';
import '../core/logic/entry_logic.dart';
import '../core/logic/expr.dart';
import '../core/logic/finance.dart';
import '../core/logic/plan_logic.dart';
import '../core/models/cats.dart';
import '../core/models/models.dart';
import '../core/state/app_state.dart';
import '../core/storage/attach.dart';
import '../core/storage/receipt_image.dart';
import '../core/theme/app_scope.dart';
import '../core/util/format.dart';
import 'debts_screen.dart';
import 'field_dec.dart';
import 'ios_list.dart';
import 'stack_menu.dart';
import 'widgets.dart';
import 'ios_feedback.dart';
import 'cat_picker.dart';
import 'split_sheet.dart';
import 'row_flash.dart';
import 'kit.dart';
import '../core/theme/palette.dart';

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
    bool openTypes = false}) {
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
      startFull: true,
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
/// 3) شرائح البنود: لما true بتحط البند، ولما false بتسيب الشكل بس من غير
///    أي تصرف.
const bool kChipsPickCategory = true;

/// (328) ألوان شرائح البنود: systemGray6 في الفاتح بكلام #1C1C1E، وفي الداكن
/// #2C2C2E بكلام أبيض — لازم يبانوا على سطح الكارت (أبيض / #1C1C1E).
const Color chipLiteBg = Color(0xFFEFEFF4);
const Color chipLiteFg = Color(0xFF1C1C1E);
const Color chipDarkBg = Color(0xFF2C2C2E);

/// شاشة الإضافة الكاملة: أنواع، شريط الأيام، فئة، محفظة، تقسيم، قوالب، تسجيل سريع.
class AddScreen extends ConsumerStatefulWidget {
  final String? preType, preCat, preNote, preW;
  final num? preAmt;

  /// (270) تعبئة التاجر والوسوم من الويدجت، وتركيز على المبلغ لو الخانة
  /// هي اللي مطلوبة أول ما الشيت يفتح.
  final String? prePayee, preTags;
  final bool focusAmount;
  final bool openTypes;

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
      this.inSheet = false});

  @override
  ConsumerState<AddScreen> createState() => _AddScreenState();
}

class _AddScreenState extends ConsumerState<AddScreen> {
  String _type = 'expense';
  String _cat = kExpenseCats.first.$2;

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
  bool _imgBusy = false;
  final AudioRecorder _rec = AudioRecorder();
  bool _recOn = false;
  final Map<String, TextEditingController> _sp = {};

  @override
  void initState() {
    super.initState();
    final d = ref.read(appProvider);
    final last = d.rest['lastW'];
    if (d.wallets.any((w) => w.id == last)) {
      _w = '$last';
    } else if (d.wallets.isNotEmpty) {
      _w = d.wallets.first.id;
    }
    _qk.addListener(() => setState(() {}));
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
    _amt.dispose();
    _amtFn.dispose();
    _note.dispose();
    _payee.dispose();
    _tags.dispose();
    _rec.dispose();
    _qk.dispose();
    for (final c in _sp.values) {
      c.dispose();
    }
    super.dispose();
  }

  void _toast(String m) =>
      toast(context, m);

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
  void _repayFlow(String kind) {
    final a = AppScope.of(context);
    final ty = kind == 'repay' ? 'loan' : 'borrow';
    if (openOf(ty, ref.read(appProvider).tx).isEmpty) {
      _toast(a.tr.t(kind == 'repay' ? 'no_open_loan' : 'no_open_debt'));
      return;
    }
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
    if (v == 'transfer' && ws.length < 2) {
      _toast(AppScope.of(context).tr.t('need2'));
      return;
    }
    // (389) التحويل بين محافظ بنفس العملة بس: المحفظة الأجنبية والجنيه
    // بيتحاسبوا بأرقام مختلفة، فالسحب والإيداع بنفس المبلغ كان بيضيّع فرق
    // السعر. التحويل بعملتين حاجة تانية، مش في الريليز ده.
    if (v == 'transfer' && _sameCurPair(ws) == null) {
      _toast(AppScope.of(context).tr.t('xfer_need_pair'));
      return;
    }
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
    Widget item(String ty) => GestureDetector(
          onTap: () {
            Navigator.pop(context);
            _setType(ty);
          },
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
                    style: TextStyle(fontWeight: FontWeight.w700, color: p.text)),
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
    toastRetry(context, t(key), () => openAppSettings(),
        retryLabel: t('open_settings'));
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
          final t = AppScope.of(context).tr.t;
          toast(context, t('att_img_fail'));
        }
      }
    } finally {
      if (mounted) setState(() => _imgBusy = false);
    }
  }

  Future<void> _toggleRec() async {
    if (_recOn) {
      final p = await _rec.stop();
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
    if (mounted) setState(() => _recOn = true);
  }

  Future<void> _saveTpl() async {
    final a = AppScope.of(context);
    final name = await _askText(a.tr.t('tpl_name'), '');
    if (name == null) return;
    final list = Tpl.listFrom(ref.read(appProvider).rest['tpl']);
    list.add(Tpl(name, _type, _cat, _w, _amountNow(), _note.text.trim()));
    ref.read(appProvider.notifier).setRest('tpl', [for (final x in list) x.toJson()]);
    _toast(a.tr.t('tpl_saved'));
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
    final cat = (r == 'p') == zFirst ? 'زكاة' : 'عشور';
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
    _toast(t('tithe_taken'));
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
      _toast(t('need_amount'));
      return false;
    }
    final note = _note.text.trim();
    final isDebt = _type == 'loan' || _type == 'borrow';
    if (isDebt && note.isEmpty) {
      _toast(t('need_person'));
      return false;
    }
    if (_type == 'transfer' && _w == _w2) {
      _toast(t('diff'));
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
        ? 'الديون'
        : (_type == 'transfer' ? '' : (partsCat ?? _cat));
    final payee = _type == 'transfer' ? '' : _payee.text.trim();
    final tags = _type == 'transfer'
        ? const <String>[]
        : [
            for (final x in _tags.text.split(RegExp(r'[,،]')))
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
    return true;
  }

  void _quickSave() {
    final a = AppScope.of(context);
    final r = qkParse(_qk.text);
    if (r == null) {
      _toast(a.tr.t('need_amount'));
      return;
    }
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
    final warn = budgetWarning(ref.read(appProvider), a.tr, r.type, r.cat);
    Navigator.of(context).pop();
    toast(context, warn ?? a.tr.t('quick_done'));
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
    if (!ok || !mounted) return;
    final warn = _lastWarn;
    lastSavedTx.value = _lastId;
    Navigator.of(context).pop();
    toast(context, warn ?? a.tr.t('saved'));
  }

  /// (324) منتقي البند — نفس الشيت اللي كان جوّه الصف بالحرف.
  void _pickCategory() {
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
        : ws;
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
      return ws.isEmpty ? '—' : '${ws.first.ico} ${walletLabel(ws.first.name)}';
    }
    return '${hits.first.ico} ${walletLabel(hits.first.name)}';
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
    final cats = _type == 'income' ? kIncomeCats : kExpenseCats;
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
        .split(RegExp(r'[,،]'))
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
            {VoidCallback? onTap, bool chev = true}) =>
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: Sp.x14, vertical: Sp.x10),
            child: Row(
              children: [
                Container(
                  width: 30,
                  height: 30,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(color: col, shape: BoxShape.circle),
                  child: Icon(ic, size: 17, color: Colors.white),
                ),
                const SizedBox(width: Sp.x10),
                Text(label,
                    style: TextStyle(
                        fontSize: Fs.bodyL, fontWeight: FontWeight.w600, color: p.text)),
                const SizedBox(width: Sp.x8),
                Expanded(
                  child: Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: value,
                  ),
                ),
                if (chev) ...[
                  const SizedBox(width: Sp.x6),
                  Icon(chevIconOf(context, start: false), size: 15, color: p.mut),
                ],
              ],
            ),
          ),
        );

    Widget val(String txt,
            {Color? c, FontWeight w = FontWeight.w500, double size = Fs.bodyL}) =>
        Text(txt,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.end,
            style: TextStyle(fontSize: size, fontWeight: w, color: c ?? p.text));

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
          onTap: _saveNow,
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
                      color: accentTextOn(a.pal, a.acc[0]))),
        );

    Widget headerRow() {
      final canSolve = isExpr(_amt.text);
      // (325) الجانبين بنفس العرض (Expanded) عشان العنوان يفضل في نص الشاشة
      // بالظبط مهما كان عرض «حفظ» أو «إلغاء»، زي رسمة مينا.
      return Padding(
        padding: const EdgeInsets.fromLTRB(Sp.x14, Sp.x2, Sp.x14, Sp.x8),
        child: Row(
          children: [
            // يمين في RTL: «حفظ» وبعده «=» جنبه.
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
                      if (kHeaderSave) headerSave(),
                      // (324) زرار «=» للحساب من النص: رمادي/شفاف لما مفيش
                      // حاجة تتحسب، ومش بيتشال عشان مكانه مايتحركش.
                      GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: canSolve ? _solve : null,
                        child: Padding(
                          padding: const EdgeInsetsDirectional.only(start: Sp.x8),
                          child: Text('=',
                              style: TextStyle(
                                  fontSize: Fs.bodyL,
                                  fontWeight: FontWeight.w800,
                                  color: canSolve ? a.acc[0] : Colors.transparent)),
                        ),
                      ),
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
            // شمال في RTL: «إلغاء» أحمر ملزوق في الحرف
            Expanded(
              child: Align(
                alignment: AlignmentDirectional.centerEnd,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: AlignmentDirectional.centerEnd,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: askLeave,
                    child: Text(t('cancel'),
                        style: const TextStyle(
                            fontSize: Fs.title, color: Color(0xFFFF3B30))),
                  ),
                ),
              ),
            ),
          ],
        ),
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
            padding: const EdgeInsets.fromLTRB(Sp.x14, Sp.x10, Sp.x14, Sp.x10),
            child: _editRow == 'amt'
                ? Center(
                    child: SizedBox(
                      width: 190,
                      child: editField(_amt, t('amount'),
                          fn: _amtFn,
                          kb: const TextInputType.numberWithOptions(decimal: true),
                          size: 34,
                          align: TextAlign.center),
                    ),
                  )
                : GestureDetector(
                    key: const ValueKey('add-amount-row'),
                    behavior: HitTestBehavior.opaque,
                    onTap: spl ? null : () => setState(() => _editRow = 'amt'),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(_amt.text.trim().isEmpty ? '0' : _amt.text,
                            style: TextStyle(
                                fontSize: Fs.largeTitle,
                                fontWeight: FontWeight.w800,
                                color: p.text)),
                        const SizedBox(width: Sp.x8),
                        Text(cur,
                            style: TextStyle(
                                fontSize: Fs.titleL,
                                fontWeight: FontWeight.w700,
                                color: p.text)),
                        const SizedBox(width: Sp.x8),
                        Container(
                          width: 26,
                          height: 26,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: p.inp,
                            borderRadius: BorderRadius.circular(Rd.xs),
                          ),
                          child: const Text('💵', style: TextStyle(fontSize: Fs.body)),
                        ),
                      ],
                    ),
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
                        child: Text('+$add',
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
                        onTap: () => _setType(k),
                        child: Container(
                          height: 36,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: _type == k ? (dark ? p.inp : Colors.white) : null,
                            borderRadius: BorderRadius.circular(Rd.xs),
                          ),
                          child: Text(t('type_$k'),
                              style: TextStyle(
                                  fontSize: Fs.bodyS,
                                  fontWeight: FontWeight.w600,
                                  color: _type == k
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
            iconRow(
              CupertinoIcons.cart_fill,
              const Color(0xFFFF9500),
              t('category'),
              val(_cat.isEmpty ? t('pick_cat') : catLabel(_cat)),
              onTap: _pickCategory,
            ),
            if (ws.isNotEmpty && !spl)
              iconRow(
                CupertinoIcons.creditcard_fill,
                const Color(0xFFA2845E),
                t('wallet'),
                val(wObj == null ? '' : walletLabel(wObj.name)),
                onTap: () => _pickWallet(ws, true),
              ),
            if (_more && _type == 'income' && ws.length > 1)
              iconRow(
                CupertinoIcons.arrow_branch,
                const Color(0xFF34C759),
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
                onTap: _openSplit,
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
            const Color(0xFF0A84FF),
            t('date'),
            val(longDate(_date, d.settings.lang)),
            onTap: _pickDate,
          ),
          iconRow(
            CupertinoIcons.pencil,
            const Color(0xFFAF52DE),
            t(isDebt ? 'person' : 'note'),
            _editRow == 'note'
                ? editField(_note, t(isDebt ? 'person' : 'note'))
                : val(_note.text.trim().isEmpty ? '—' : _note.text),
            onTap: () => setState(() => _editRow = 'note'),
            chev: false,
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
          iconRow(
            _more ? CupertinoIcons.chevron_up : CupertinoIcons.chevron_down,
            a.acc[0],
            t('add_more'),
            const SizedBox.shrink(),
            onTap: () => setState(() => _more = !_more),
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
              const Color(0xFF34C759),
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
                  _tags.text = txt.isEmpty ? v : '$txt، $v';
                  _tags.selection =
                      TextSelection.collapsed(offset: _tags.text.length);
                });
              }),
            ),
          // تسجيل سريع: نفس السلوك القديم
          if (_more)
          iconRow(
            CupertinoIcons.bolt_fill,
            const Color(0xFFFF9500),
            t('quick'),
            _editRow == 'qk'
                ? editField(_qk, t('quick_hint'), onDone: _quickSave)
                : val(_qk.text.trim().isEmpty ? t('quick_hint') : _qk.text),
            onTap: () => setState(() => _editRow = 'qk'),
            chev: false,
          ),
          if (_more && qkr != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(Sp.x14, 0, Sp.x14, Sp.x10),
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: Text(
                  '${t('type_${qkr.type}')} • ${catLabel(qkr.cat)} • ${fmtNum(qkr.amt)} $cur',
                  style: TextStyle(
                      fontSize: Fs.small,
                      color: accentTextOn(a.pal, a.acc[0])),
                ),
              ),
            ),
          if (_more && isDebt)
            iconRow(
              CupertinoIcons.calendar_badge_plus,
              const Color(0xFF0A84FF),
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
          if (_more && !isDebt && _type != 'transfer')
            iconRow(
              _recOn ? CupertinoIcons.stop_circle_fill : CupertinoIcons.mic_fill,
              const Color(0xFFE5484D),
              t(_recOn ? 'att_stop' : 'att_voice'),
              val(_voice == null ? '—' : t('att_done'), c: a.acc[0]),
              onTap: _toggleRec,
              chev: false,
            ),
          // (326) حفظ الفورم كقالب: كان شريحة تحت شرائح البنود، بقى صف هنا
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
                    Text(w.ico, style: const TextStyle(fontSize: Fs.titleL)),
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
                          hintText: '0',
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

      // ---------- شرائح البنود (إيموجي) ----------
      // (328) الشرائح جوّه كارت أبيض زي باقي الفورم: نفس الحواف ونفس هوامش
      // الكروت، والسكرول بيتقص عند حرف الكارت (مش حرف الشاشة) عشان الشريحة
      // اللي بره تبان مقطوعة عند الحافة فتعرف إن فيه سكرول.
      const SizedBox(height: Sp.x14),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: Sp.x14),
        child: Container(
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: iosSurfaceOf(p),
            borderRadius: BorderRadius.circular(cardRadiusOf(p)),
          ),
          child: SizedBox(
            height: 38 + Sp.x12 * 2,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(
                  horizontal: Sp.x12, vertical: Sp.x12),
              children: [
                for (final c in cats)
                  GestureDetector(
                    onTap:
                        kChipsPickCategory ? () => setState(() => _cat = c.$2) : null,
                    child: Container(
                      margin: c == cats.last
                          ? null
                          : const EdgeInsetsDirectional.only(end: Sp.x6),
                      padding: const EdgeInsets.symmetric(horizontal: Sp.x12),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        // (328) المختار: أكسنت مليان وكلام أبيض. غيره:
                        // systemGray6 الفاتح (#EFEFF4) بكلام #1C1C1E، وفي
                        // الداكن #2C2C2E بكلام أبيض — الاتنين بيقروا على سطح
                        // الكارت (أبيض / #1C1C1E).
                        color: _cat == c.$2 ? a.acc[0] : (dark ? chipDarkBg : chipLiteBg),
                        borderRadius: BorderRadius.circular(Rd.pill),
                      ),
                      child: Text('${c.$1} ${catLabel(c.$2)}',
                          style: TextStyle(
                              fontSize: Fs.bodyS,
                              fontWeight: FontWeight.w600,
                              color: _cat == c.$2
                                  ? Colors.white
                                  : (dark ? Colors.white : chipLiteFg))),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),

      // (326) قوالب محفوظة: تحت شرائح البنود. لو مفيش قوالب محفوظة البلوك
      // مابيتعرضش خالص، فالشاشة بتخلص على شرائح البنود.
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
                    child: Text('⭐ ${x.name}',
                        style: TextStyle(fontWeight: FontWeight.w600, color: p.text)),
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
                    child: const Text('⚙️'),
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
    return PageBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          child: ListView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            // (310) P2-01: حشو الصفحة 14 زي باقي الشاشات
            padding: const EdgeInsets.fromLTRB(Sp.x14, Sp.x8, Sp.x14, 40),
            children: kids,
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
                  child: Text('⭐ ${list[i].name}',
                      style: TextStyle(fontWeight: FontWeight.w600, color: p.text)),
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
                  child: const Icon(CupertinoIcons.trash, size: 20, color: Color(0xFFEF4444)),
                  onPressed: () => put([...list]..removeAt(i)),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
