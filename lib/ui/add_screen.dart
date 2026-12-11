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
import '../core/theme/display_prefs.dart';
import '../core/util/format.dart';
import 'debts_screen.dart';
import 'ios_list.dart';
import 'stack_menu.dart';
import 'widgets.dart';
import '../core/i18n/names.dart';
import 'ios_feedback.dart';
import 'cat_picker.dart';
import 'flight.dart';
import 'save_morph.dart';
import 'split_sheet.dart';
import 'row_flash.dart';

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
      canClose: () => !(k.currentState?.dirty ?? false),
      onBlocked: () => k.currentState?.askLeave());
}

DateTime _day(DateTime d) => DateTime(d.year, d.month, d.day);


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
  final GlobalKey _catIconKey = GlobalKey();
  bool _catIconHidden = false;
  String? _w, _w2;
  DateTime _date = _day(DateTime.now());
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
  InputDecoration _dec(AppScope a, String label, {String? hint, String? suffix}) =>
      InputDecoration(
        labelText: label,
        hintText: hint,
        suffixText: suffix,
        labelStyle: TextStyle(color: a.pal.mut, fontWeight: FontWeight.w600),
        hintStyle: TextStyle(color: a.pal.mut, fontSize: Fs.sub),
        filled: true,
        fillColor: iosSurfaceOf(a.pal),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(Rd.l),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(Rd.l),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(Rd.l),
          borderSide: BorderSide(color: a.acc[0], width: 1.5),
        ),
      );

  // عنوان قسم بخط iOS الصغير الرمادي
  Widget _secTitle(AppScope a, String text) => Padding(
        padding: const EdgeInsets.fromLTRB(6, 6, 6, 8),
        child: Text(text,
            style: TextStyle(
                fontSize: Fs.sub, fontWeight: FontWeight.w600, color: a.pal.mut, letterSpacing: .2)),
      );

  Future<String?> _askText(String title, String initial) async {
    final a = AppScope.of(context);
    final c = TextEditingController(text: initial);
    final r = await showCupertinoDialog<String>(
      context: context,
      builder: (ctx) => CupertinoAlertDialog(
        title: Text(title, style: TextStyle(color: a.pal.text, fontSize: Fs.title)),
        content: Padding(
          padding: const EdgeInsets.only(top: 10),
          child: CupertinoTextField(
            controller: c,
            autofocus: true,
            style: TextStyle(color: a.pal.text),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
            decoration: BoxDecoration(
              color: a.pal.inp,
              borderRadius: BorderRadius.circular(Rd.xs),
              border: Border.all(color: a.pal.line, width: .5),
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
    setState(() {
      _type = v;
      _split = false;
      if (v == 'income') _cat = kIncomeCats.first.$2;
      if (v == 'expense') _cat = kExpenseCats.first.$2;
      if (v == 'transfer') {
        _w = ws[0].id;
        _w2 = ws[1].id;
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
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: p.inp,
              borderRadius: BorderRadius.circular(Rd.l),
              border: Border.all(color: p.line),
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
      padding: const EdgeInsets.only(bottom: 2),
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final v in items)
            GestureDetector(
              onTap: () => onTap(v),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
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
  Widget _row(AppScope a, Widget leading, String label, Widget trailing,
      {VoidCallback? onTap}) {
    final p = a.pal;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Row(
          children: [
            SizedBox(width: 30, child: Center(child: leading)),
            const SizedBox(width: 10),
            Expanded(
              child: Text(label,
                  style: TextStyle(fontWeight: FontWeight.w600, color: p.text)),
            ),
            trailing,
          ],
        ),
      ),
    );
  }

  Widget _drop(AppScope a, String label, List<Wallet> ws, String? v,
          ValueChanged<String> f) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: InputDecorator(
          decoration: _dec(a, label),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: v,
              isDense: true,
              isExpanded: true,
              dropdownColor: a.pal.panel,
              style: TextStyle(color: a.pal.text, fontSize: Fs.body),
              items: [
                for (final w in ws)
                  DropdownMenuItem(value: w.id, child: Text('${w.ico} ${walletLabel(w.name)}')),
              ],
              onChanged: (x) => f(x ?? v ?? ws.first.id),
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
    // (271) أكتر بند اتسجل لنفس التاجر: اقتراح بس، مش بيتطبق لوحده
    final payeeNow = _payee.text.trim();
    String? payeeCat;
    if (payeeNow.isNotEmpty) {
      final cnt = <String, int>{};
      for (final x in d.tx) {
        if (x.type != _type || x.payee != payeeNow || x.cat.isEmpty) continue;
        cnt[x.cat] = (cnt[x.cat] ?? 0) + 1;
      }
      if (cnt.isNotEmpty) {
        final keys = cnt.keys.toList()
          ..sort((b, c) => cnt[c]!.compareTo(cnt[b]!));
        if (keys.first != _cat) payeeCat = keys.first;
      }
    }
    final wCur = walletCurOf(d, _w);
    final wRate = wCur.isEmpty ? 1 : (ratesOf(d)[wCur] ?? 0);
    final curTags = _tags.text
        .split(RegExp(r'[,،]'))
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toSet();
    final tagSugg =
        tagHistSorted.where((v) => !curTags.contains(v)).take(6).toList();
    final catIconStr = cats.where((c) => c.$2 == _cat).isEmpty
        ? '🏷️'
        : cats.firstWhere((c) => c.$2 == _cat).$1;

    // (251) جوه الشيت: نفس المحتوى بالحرف في عمود عادي، والشيت بيسكروله.
    final kids = <Widget>[
              IosSubHeader(title: t('add_tx')),

              // قوالب
              if (tpls.isNotEmpty && !isT)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final x in tpls)
                        GestureDetector(
                          onTap: () => _applyTpl(x),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                            decoration: BoxDecoration(
                              color: p.inp,
                              borderRadius: BorderRadius.circular(Rd.l),
                              border: Border.all(color: p.line),
                            ),
                            child: Text('⭐ ${x.name}',
                                style: TextStyle(fontWeight: FontWeight.w600, color: p.text)),
                          ),
                        ),
                      GestureDetector(
                        onTap: _manageTpl,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          decoration: BoxDecoration(
                            color: p.inp,
                            borderRadius: BorderRadius.circular(Rd.l),
                            border: Border.all(color: p.line),
                          ),
                          child: const Text('⚙️'),
                        ),
                      ),
                    ],
                  ),
                ),

              // النوع
              IosSegment<String>(
                value: isMain ? _type : '',
                onChanged: _setType,
                items: [('expense', t('type_expense')), ('income', t('type_income'))],
              ),
              GestureDetector(
                onTap: _typePicker,
                child: Container(
                  margin: const EdgeInsets.only(top: 10, bottom: 12),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  decoration: BoxDecoration(
                    color: isMain ? p.inp : a.acc[0].withValues(alpha: .18),
                    borderRadius: BorderRadius.circular(Rd.l),
                    border: Border.all(color: isMain ? p.line : a.acc[0]),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(isMain ? t('other_type') : t('type_$_type'),
                            style: TextStyle(fontWeight: FontWeight.w600, color: p.text)),
                      ),
                      Icon(Icons.chevron_left_rounded, color: p.mut),
                    ],
                  ),
                ),
              ),

              // شريط الأيام
              SizedBox(
                height: 70,
                child: Row(
                  children: [
                    Expanded(
                      child: ListView.builder(
                        scrollDirection: Axis.horizontal,
                        itemCount: 30,
                        itemBuilder: (ctx, i) {
                          final day = _day(DateTime.now().subtract(Duration(days: i)));
                          final sel = day == _date;
                          final wd = wdNames(a.tr.lang, short: true)[day.weekday - 1];
                          return GestureDetector(
                            onTap: () => setState(() => _date = day),
                            child: Container(
                              width: 54,
                              margin: const EdgeInsetsDirectional.only(end: 8),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(Rd.xl),
                                gradient: sel ? LinearGradient(colors: a.acc) : null,
                                color: sel ? null : p.inp,
                                border: Border.all(color: sel ? Colors.transparent : p.line),
                              ),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(wd,
                                      style: TextStyle(
                                          fontSize: Fs.cap,
                                          fontWeight: FontWeight.w600,
                                          color: sel ? Colors.white70 : p.mut)),
                                  const SizedBox(height: 2),
                                  Text(d2a(day.day),
                                      style: TextStyle(
                                          fontSize: Fs.titleL,
                                          fontWeight: FontWeight.w800,
                                          color: sel ? Colors.white : p.text)),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                    GestureDetector(
                      onTap: _pickDate,
                      child: Container(
                        width: 48,
                        height: 62,
                        margin: const EdgeInsetsDirectional.only(start: 4),
                        decoration: BoxDecoration(
                          color: p.inp,
                          borderRadius: BorderRadius.circular(Rd.xl),
                          border: Border.all(color: p.line),
                        ),
                        child: Icon(Icons.calendar_month_rounded, color: a.acc[0]),
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(4, 6, 4, 12),
                child: Text(longDate(_date, d.settings.lang),
                    style: TextStyle(fontSize: Fs.small, color: p.mut)),
              ),

              // المبلغ
              // (269) لو الخانة فيها عملية حسابية بيظهر جنبها زرار «=»
              ValueListenableBuilder<TextEditingValue>(
                valueListenable: _amt,
                builder: (c, v, _) {
                  final has = isExpr(v.text);
                  // (293) معاينة الناتج تحت الخانة وهو بيكتب، قبل ما يدوس «=».
                  final prev = has ? evalExpr(v.text) : null;
                  final field = Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _amt,
                          focusNode: _amtFn,
                          readOnly: spl,
                          keyboardType:
                              const TextInputType.numberWithOptions(decimal: true),
                          style: TextStyle(
                              fontSize: 26,
                              fontWeight: FontWeight.w800,
                              color: p.text),
                          decoration: _dec(a, t('amount'), suffix: cur),
                        ),
                      ),
                      if (has) ...[
                        const SizedBox(width: 8),
                        GestureDetector(
                          onTap: _solve,
                          child: Container(
                            width: 52,
                            height: 52,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: a.acc[0],
                              borderRadius: BorderRadius.circular(Rd.l),
                            ),
                            child: const Text('=',
                                style: TextStyle(
                                    fontSize: Fs.big,
                                    fontWeight: FontWeight.w800,
                                    color: Colors.white)),
                          ),
                        ),
                      ],
                    ],
                  );
                  if (prev == null) return field;
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      field,
                      Padding(
                        padding: const EdgeInsetsDirectional.only(top: 4, start: 4),
                        child: Text('= ${exprText(prev)} $cur',
                            style: TextStyle(
                                fontSize: Fs.sub,
                                fontWeight: FontWeight.w700,
                                color: p.mut)),
                      ),
                    ],
                  );
                },
              ),
              // (271) المحفظة بعملة غير الأساسية: بنوضّح السعر اللي بيتحسب بيه
              if (wCur.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.fromLTRB(4, 6, 4, 0),
                  child: Text(
                    wRate > 0
                        ? t('fx_hint')
                            .replaceFirst('{c}', wCur)
                            .replaceFirst('{r}', fmtNum(wRate))
                            .replaceFirst('{base}', d.settings.cur)
                        : t('fx_missing').replaceFirst('{c}', wCur),
                    style: TextStyle(
                        fontSize: 12.5,
                        color: wRate > 0 ? p.mut : const Color(0xFFFF9F0A)),
                  ),
                ),
              const SizedBox(height: 12),

              _secTitle(a, t('sec_details')),
              if (isT) ...[
                _drop(a, t('from'), ws, _w, (v) => setState(() => _w = v)),
                _drop(a, t('to'), ws, _w2, (v) => setState(() => _w2 = v)),
              ] else
                IosCard(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                  child: Column(
                    children: [
                      if (isMain)
                        _row(
                          a,
                          Opacity(
                            opacity: _catIconHidden ? 0 : 1,
                            child: KeyedSubtree(
                              key: _catIconKey,
                              child: Text(catIconStr,
                                  style: const TextStyle(fontSize: Fs.titleL)),
                            ),
                          ),
                          t('category'),
                          Text(_cat.isEmpty ? t('pick_cat') : catLabel(_cat),
                              style: TextStyle(color: a.acc[0], fontWeight: FontWeight.w700)),
                          // (248) منتقي البند بقى قايمة iOS مجمّعة (cat_picker)
                          onTap: () => showAppSheet(
                            context,
                            CatPickerSheet(
                              current: _cat,
                              income: _type == 'income',
                              onPick: (v) {
                                Navigator.pop(context);
                                final from = lastPickRect;
                                final col = lastPickColor;
                                final ico = lastPickIcon;
                                setState(() {
                                  _cat = v;
                                  _catIconHidden = !noAnim && from != null;
                                });
                                if (from == null || noAnim) return;
                                // (258) الأيقونة بتطلع من الصف وتقفل في الخانة
                                Future.delayed(
                                    const Duration(milliseconds: 40), () {
                                  if (!mounted) return;
                                  final box = _catIconKey.currentContext
                                      ?.findRenderObject() as RenderBox?;
                                  if (box == null || !box.hasSize) {
                                    setState(() => _catIconHidden = false);
                                    return;
                                  }
                                  flyItem(
                                    context,
                                    from: from,
                                    to: box.localToGlobal(Offset.zero) &
                                        box.size,
                                    arc: 34,
                                    child: Container(
                                      width: 34,
                                      height: 34,
                                      alignment: Alignment.center,
                                      decoration: BoxDecoration(
                                        color: (col ?? a.acc[0])
                                            .withValues(alpha: .18),
                                        borderRadius: BorderRadius.circular(9),
                                      ),
                                      child: Text(ico ?? '',
                                          style: const TextStyle(fontSize: 18)),
                                    ),
                                    onLand: () {
                                      if (mounted) {
                                        setState(() => _catIconHidden = false);
                                      }
                                    },
                                  );
                                });
                              },
                            ),
                          ),
                        ),
                      // (271) اقتراح البند المعتاد للتاجر: بيتعرض بس، وبيتطبق
                      // لما يدوس عليه
                      if (isMain && payeeCat != null)
                        _row(
                          a,
                          Icon(Icons.auto_awesome, size: 18, color: a.acc[0]),
                          t('cat_suggest'),
                          Text(catLabel(payeeCat),
                              style: TextStyle(
                                  color: a.acc[0], fontWeight: FontWeight.w700)),
                          onTap: () => setState(() => _cat = payeeCat!),
                        ),
                      if (ws.isNotEmpty && !spl)
                        _row(
                          a,
                          Icon(Icons.account_balance_wallet_rounded, size: 20, color: p.mut),
                          t('wallet'),
                          Text(wObj == null ? '' : '${wObj.ico} ${walletLabel(wObj.name)}',
                              style: TextStyle(color: a.acc[0], fontWeight: FontWeight.w700)),
                          // (248) منتقي المحفظة بقى نفس قايمة البنود بالظبط
                          onTap: () => showAppSheet(
                            context,
                            WalletPickerSheet(
                              wallets: ws,
                              current: _w,
                              onPick: (v) {
                                Navigator.pop(context);
                                setState(() => _w = v);
                              },
                            ),
                          ),
                        ),
                      if (_type == 'income' && ws.length > 1)
                        _row(
                          a,
                          Icon(Icons.call_split_rounded, size: 20, color: p.mut),
                          t('split'),
                          IosSwitch(value: _split, onChanged: (v) => setState(() {
                              _split = v;
                              if (!v) _amt.clear();
                            }),
                          ),
                        ),
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: TextField(
                          controller: _note,
                          style: TextStyle(color: p.text),
                          decoration: _dec(
                            a,
                            isDebt ? t('person') : t('note'),
                            hint: isDebt ? t('person_ex') : null,
                          ),
                        ),
                      ),
                      // (268) التاجر والوسوم اختياريين، والتقسيم على بنود.
                      // مش بنعرضهم في التحويل ولا في الديون.
                      if (isMain) ...[
                        if (payeeSugg.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: 8, bottom: 6),
                            child: _chips(a, payeeSugg.take(6).toList(), (v) {
                              setState(() {
                                _payee.text = v;
                                _payee.selection = TextSelection.collapsed(
                                    offset: v.length);
                              });
                            }),
                          ),
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          child: TextField(
                            controller: _payee,
                            style: TextStyle(color: p.text),
                            decoration:
                                _dec(a, t('payee'), hint: t('payee_hint')),
                          ),
                        ),
                        if (tagSugg.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: 8, bottom: 6),
                            child: _chips(a, tagSugg, (v) {
                              setState(() {
                                final txt = _tags.text.trim();
                                _tags.text = txt.isEmpty ? v : '$txt، $v';
                                _tags.selection = TextSelection.collapsed(
                                    offset: _tags.text.length);
                              });
                            }),
                          ),
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          child: TextField(
                            controller: _tags,
                            style: TextStyle(color: p.text),
                            decoration:
                                _dec(a, t('tags'), hint: t('tags_hint')),
                          ),
                        ),
                        _row(
                          a,
                          Icon(Icons.call_split_rounded, size: 20, color: p.mut),
                          t('split_cats'),
                          Text(
                              _parts.isEmpty
                                  ? t('split_none')
                                  : t('split_n')
                                      .replaceFirst('{n}', d2a(_parts.length)),
                              style: TextStyle(
                                  color: _parts.isEmpty ? p.mut : a.acc[0],
                                  fontWeight: FontWeight.w700)),
                          onTap: () => showAppSheet(
                            context,
                            SplitSheet(
                              initial: _parts,
                              total: _amountNow(),
                              income: _type == 'income',
                              onDone: (v) => setState(() {
                                _parts = v;
                                if (v.isNotEmpty) {
                                  final sum =
                                      v.fold<num>(0, (x, e) => x + e.amt);
                                  _amt.text = sum == sum.truncate()
                                      ? '${sum.toInt()}'
                                      : '$sum';
                                }
                              }),
                            ),
                          ),
                        ),
                      ],
                      if (!isDebt && _type != 'transfer')
                        _row(
                          a,
                          Icon(Icons.photo_camera_rounded, size: 20, color: p.mut),
                          t('att_camera'),
                          Text(
                              _imgBusy
                                  ? t('img_busy')
                                  : (_img == null ? '—' : t('att_done')),
                              style: TextStyle(
                                  color: _img == null ? p.mut : a.acc[0],
                                  fontWeight: FontWeight.w700)),
                          onTap: _imgBusy ? null : () => _pickImg(true),
                        ),
                      if (!isDebt && _type != 'transfer')
                        _row(
                          a,
                          Icon(Icons.photo_library_rounded, size: 20, color: p.mut),
                          t('att_gallery'),
                          Text(_img == null ? '—' : t('att_done'),
                              style: TextStyle(color: a.acc[0], fontWeight: FontWeight.w700)),
                          onTap: _imgBusy ? null : () => _pickImg(false),
                        ),
                      if (!isDebt && _type != 'transfer')
                        _row(
                          a,
                          Icon(_recOn ? Icons.stop_circle_rounded : Icons.mic_rounded,
                              size: 20, color: _recOn ? a.acc[0] : p.mut),
                          _recOn ? t('att_stop') : t('att_voice'),
                          Text(_voice == null ? '—' : t('att_done'),
                              style: TextStyle(color: a.acc[0], fontWeight: FontWeight.w700)),
                          onTap: _toggleRec,
                        ),
                      if (isDebt)
                        _row(
                          a,
                          Icon(Icons.event_rounded, size: 20, color: p.mut),
                          _type == 'borrow' ? t('due_borrow') : t('due_loan'),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(_due == null ? '—' : isoDay(_due!),
                                  style: TextStyle(color: a.acc[0], fontWeight: FontWeight.w700)),
                              if (_due != null)
                                GestureDetector(
                                  onTap: () => setState(() => _due = null),
                                  child: Padding(
                                    padding: const EdgeInsets.all(6),
                                    child: Icon(Icons.close_rounded, size: 18, color: p.mut),
                                  ),
                                ),
                            ],
                          ),
                          onTap: _pickDue,
                        ),
                    ],
                  ),
                ),

              if (spl) ...[
                const SizedBox(height: 10),
                IosCard(
                  padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
                  child: Column(
                    children: [
                      for (final w in ws)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 5),
                          child: Row(
                            children: [
                              Text(w.ico, style: const TextStyle(fontSize: Fs.titleL)),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(walletLabel(w.name),
                                    style: TextStyle(fontWeight: FontWeight.w600, color: p.text)),
                              ),
                              SizedBox(
                                width: 110,
                                child: TextField(
                                  controller: _sp.putIfAbsent(w.id, () => TextEditingController()),
                                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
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
                    ],
                  ),
                ),
              ],

              const SizedBox(height: 16),
              SaveMorphButton(
                label: t('save'),
                color: a.acc[0],
                onCommit: _commit,
                onDone: () {
                  final warn = _lastWarn;
                  lastSavedTx.value = _lastId;
                  Navigator.of(context).pop();
                  toast(context, warn ?? t('saved'));
                },
              ),
              if (!isT)
                GestureDetector(
                  onTap: _saveTpl,
                  child: Container(
                    margin: const EdgeInsets.only(top: 10),
                    height: 46,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: p.inp,
                      borderRadius: BorderRadius.circular(Rd.l),
                      border: Border.all(color: p.line),
                    ),
                    child: Text('⭐ ${t('tpl_save')}',
                        style: TextStyle(fontWeight: FontWeight.w700, color: p.text)),
                  ),
                ),

              // تسجيل سريع
              const SizedBox(height: 18),
              IosCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(t('quick'),
                        style: TextStyle(fontWeight: FontWeight.w700, color: p.mut)),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _qk,
                            style: TextStyle(color: p.text),
                            onSubmitted: (_) => _quickSave(),
                            decoration: _dec(a, t('quick_hint')),
                          ),
                        ),
                        const SizedBox(width: 8),
                        GestureDetector(
                          onTap: _quickSave,
                          child: Container(
                            width: 52,
                            height: 52,
                            decoration: BoxDecoration(
                              color: a.acc[0],
                              borderRadius: BorderRadius.circular(Rd.l),
                            ),
                            child: const Icon(Icons.bolt_rounded, color: Colors.white),
                          ),
                        ),
                      ],
                    ),
                    if (qkr != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Text(
                          '${t('type_${qkr.type}')} • ${catLabel(qkr.cat)} • ${fmtNum(qkr.amt)} $cur',
                          style: TextStyle(fontSize: Fs.small, color: a.acc[0]),
                        ),
                      ),
                  ],
                ),
              ),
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
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 40),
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
            padding: const EdgeInsets.all(16),
            child: Text(t('tpl_empty'),
                textAlign: TextAlign.center, style: TextStyle(color: p.mut)),
          ),
        for (var i = 0; i < list.length; i++)
          Container(
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            decoration: BoxDecoration(
              color: p.inp,
              borderRadius: BorderRadius.circular(Rd.l),
              border: Border.all(color: p.line),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text('⭐ ${list[i].name}',
                      style: TextStyle(fontWeight: FontWeight.w600, color: p.text)),
                ),
                IconButton(
                  icon: Icon(Icons.edit_rounded, size: 20, color: p.mut),
                  onPressed: () async {
                    final nn = await onRename(t('tpl_rename'), list[i].name);
                    if (nn == null) return;
                    final l = [...list];
                    l[i] = l[i].rename(nn);
                    put(l);
                  },
                ),
                IconButton(
                  icon: const Icon(Icons.delete_outline_rounded, size: 20, color: Color(0xFFEF4444)),
                  onPressed: () => put([...list]..removeAt(i)),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
