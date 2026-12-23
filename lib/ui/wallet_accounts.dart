import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'ill_icons.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/data/accounts_data.dart';
import '../core/models/cats.dart';
import '../core/models/data_keys.dart';
import '../core/models/models.dart';
import '../core/state/app_state.dart';
import '../core/theme/app_scope.dart';
import '../core/theme/palette.dart';
import 'tick_num.dart';
import '../core/util/format.dart';
import 'stack_menu.dart';
import '../core/theme/tokens.dart';
import 'field_dec.dart';
import 'ios_select.dart';
import 'ios_list.dart';

/// أنواع الحسابات (نفس ترتيب النسخة القديمة: محفظة / بنك / كاش / فيزا)
/// (505) زادت خمسة: ادخار، خزنة، وسيط، قرض، التزام. القرض والالتزام
/// «مستحق عليّا» (موجب) وبيتخصموا في صافي الثروة، ومش بيتصرف منهم.
const kAccKinds = <(String, String, String)>[
  ('wallet', '📱', 'acc_kind_wallet'),
  ('bank', '🏦', 'acc_kind_bank'),
  ('cash', '💵', 'acc_kind_cash'),
  ('visa', '💳', 'acc_kind_visa'),
  ('sav', '💰', 'acc_kind_sav'),
  ('safe', '🔐', 'acc_kind_safe'),
  ('broker', '📈', 'acc_kind_broker'),
  ('loan', '🤝', 'acc_kind_loan'),
  ('liab', '📄', 'acc_kind_liab'),
];

const _facePal = <(String, String)>[
  ('#4f7cff', '#7c5cff'),
  ('#10b981', '#06b6d4'),
  ('#f59e0b', '#ef4444'),
  ('#ec4899', '#8b5cf6'),
];

String accKind(Wallet w) {
  final k = '${w.extra['kind'] ?? ''}';
  if (k.isNotEmpty) return k;
  final n = w.name;
  if (n == kWalCash || w.ico == '💵') return 'cash';
  if (n == kWalBank || w.ico == '🏦') return 'bank';
  if (n == kWalCard || w.ico == '💳') return 'visa';
  if (n.contains(kWalCash) || w.ico == '📱') return 'wallet';
  return '';
}

/// بلد الحساب (مصر لو مش محدد — كل الحسابات القديمة)
String accCc(Wallet w) {
  final c = '${w.extra['cc'] ?? ''}';
  return c.isEmpty ? 'eg' : c;
}

AccCountry accCountryOf(Wallet w) => accCountry(accCc(w));

String accIcon(String kind) {
  for (final k in kAccKinds) {
    if (k.$1 == kind) return k.$2;
  }
  return '👛';
}

/// (401) جليف من أيقونة المحفظة المخزّنة (kAccKinds): البنك مبنى، المحفظة
/// موبايل، الكاش والفيزا كارت. Cupertino ماعندهاش ورقة فلوس، ورموزه المالية
/// بعملة واحدة، فالكاش بياخد كارت محايد بدل ما يقول عملة غلط.
/// محفوظ هنا جنب kAccKinds للاستخدام في أول موك بيطلب أيقونات.
/// (529be) الأيقونة المصوّرة لكل نوع محفظة — نفس لغة المرجع.
IllKind walletIll(String ico) => switch (ico) {
      '🏦' => IllKind.bank,
      '📱' => IllKind.vodafone,
      _ => IllKind.cash,
    };

IconData walletGlyph(String ico) {
  switch (ico) {
    case '🏦':
      return CupertinoIcons.building_2_fill;
    case '📱':
      return CupertinoIcons.device_phone_portrait;
    // (505) الأنواع الخمسة الجديدة — كل واحد رمز مختلف عشان القايمة تتقرا
    // من غير ما تقرا الاسم.
    case '💰':
      return CupertinoIcons.archivebox_fill;
    case '🔐':
      return CupertinoIcons.lock_fill;
    case '📈':
      return CupertinoIcons.chart_pie_fill;
    case '🤝':
      return CupertinoIcons.hand_raised_fill;
    case '📄':
      return CupertinoIcons.doc_text_fill;
    default:
      return CupertinoIcons.creditcard;
  }
}

/// (529bc) لون تايل المحفظة في الرئيسية، زي المرجع: كاش أزرق فاتح،
/// ڤودافون أحمر، بنك أزرق، والباقي رمادي محايد.
Color walletTint(String ico) {
  switch (ico) {
    case '🏦':
      return const Color(0xFF2F6FE4);
    case '📱':
      return const Color(0xFFE60000);
    case '💰':
    case '💵':
      return const Color(0xFF2E8FFC);
    case '📈':
      return const Color(0xFF34C759);
    default:
      return const Color(0xFF8E8E93);
  }
}

String accKindName(String kind, String Function(String) t) {
  for (final k in kAccKinds) {
    if (k.$1 == kind) return t(k.$3);
  }
  return t('acc_kind_wallet');
}

String accBrand(Wallet w) {
  final b = '${w.extra['brand'] ?? ''}';
  if (b.isNotEmpty) return b;
  final c = accCountryOf(w);
  return c.brands.isEmpty ? 'visa' : c.brands.first.id;
}

String accBrandName(Wallet w, bool ar) {
  final b = accItemOf(accCountryOf(w).brands, accBrand(w));
  return b == null ? 'Visa' : b.name(ar);
}

String accBankName(Wallet w, bool ar) {
  final b = accItemOf(accCountryOf(w).banks, '${w.extra['bank'] ?? ''}');
  return b == null ? '' : b.name(ar);
}

/// اسم الحساب المعروض: الاسم المخصص لو موجود، وإلا اسم المحفظة/المزوّد
String accLabel(Wallet w) {
  final l = '${w.extra['label'] ?? ''}'.trim();
  if (l.isNotEmpty) return l;
  final c = accCountryOf(w);
  if (accKind(w) == 'wallet') {
    final p = accItemOf(c.wallets, '${w.extra['sub'] ?? ''}');
    if (p != null) return p.name(displayLang != 'en');
  }
  return walletLabel(w.name);
}

/// ألوان وشكل كارت الحساب حسب نوعه (ومن البلد بتاعه)
List<Color> accFace(Wallet w, int idx) {
  final k = accKind(w);
  final c = accCountryOf(w);
  if (k == 'visa' || k == 'bank') {
    final b = accItemOf(c.brands, accBrand(w));
    if (b != null && k == 'visa') return [hexColor(b.c1), hexColor(b.c2)];
    if (k == 'bank') {
      final bank = accItemOf(c.banks, '${w.extra['bank'] ?? ''}');
      if (bank != null) return [hexColor(bank.c1), hexColor(bank.c2)];
      if (b != null) return [hexColor(b.c1), hexColor(b.c2)];
      return [hexColor('#475569'), hexColor('#64748b')];
    }
    if (b != null) return [hexColor(b.c1), hexColor(b.c2)];
    return [hexColor('#1b4fd0'), hexColor('#2f86f0')];
  }
  if (k == 'cash') return [hexColor('#14532d'), hexColor('#15803d')];
  if (k == 'wallet') {
    final p = accItemOf(c.wallets, '${w.extra['sub'] ?? ''}');
    if (p != null) return [hexColor(p.c1), hexColor(p.c2)];
  }
  final pal = _facePal[idx % _facePal.length];
  return [hexColor(pal.$1), hexColor(pal.$2)];
}

/// السطر اللي تحت في الكارت: رصيد الكاش/المحفظة أو البنك وآخر 4 أرقام
String accFoot(Wallet w, String Function(String) t) {
  // (505) القرض والالتزام رقمهم «مستحق عليّا» موجب، مش فلوس معاك.
  if (w.isOwed) return t('acc_owed');
  final k = accKind(w);
  if (k == 'cash') return t('acc_cash_bal');
  if (k == 'wallet') return t('acc_wallet_bal');
  final l4 = '${w.extra['last4'] ?? ''}'.trim();
  final dots = '•••• ${l4.isEmpty ? '••••' : l4}';
  if (k == 'bank') {
    final bn = accBankName(w, displayLang != 'en');
    return bn.isEmpty ? dots : '$bn · $dots';
  }
  return dots;
}

/// كارت الحساب على طريقة Apple Wallet: لما يكون قدام بيبان منه تفاصيل أكتر
class AccountFace extends StatelessWidget {
  final Wallet w;
  final num bal;
  final String cur;
  final int idx;
  final bool expanded;
  const AccountFace({
    super.key,
    required this.w,
    required this.bal,
    required this.cur,
    this.idx = 0,
    this.expanded = false,
  });

  @override
  Widget build(BuildContext context) {
    final a = AppScope.of(context);
    final t = a.tr.t;
    final k = accKind(w);
    final card = k == 'visa' || k == 'bank';
    final pal = accFace(w, idx);
    final bankN = accBankName(w, a.tr.isAr);
    final kindLine =
        accKindName(k, t) + ((k == 'wallet' || bankN.isEmpty) ? '' : ' · $bankN');
    return AnimatedContainer(
      duration: Mot.appear,
      padding: const EdgeInsets.all(Sp.x16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(Rd.xxl),
        gradient: LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: pal,
        ),
        boxShadow: expanded
            ? [
                BoxShadow(
                  color: pal.last.withValues(alpha: .35),
                  blurRadius: 18,
                  offset: const Offset(0, 8),
                )
              ]
            : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Icon(walletGlyph(w.ico), size: Fs.big, color: Colors.white),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(accLabel(w),
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                            fontSize: Fs.bodyL)),
                    if (expanded)
                      Text(kindLine,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                              color: Colors.white.withValues(alpha: .8),
                              fontSize: Fs.cap,
                              fontWeight: FontWeight.w600)),
                  ],
                ),
              ),
              if (card)
                Text(accBrandName(w, a.tr.isAr),
                    style: TextStyle(
                        color: Colors.white.withValues(alpha: .9),
                        fontWeight: FontWeight.w800,
                        fontSize: Fs.small,
                        fontStyle: FontStyle.italic))
              // (529f) القلم اتشال: الكارت نفسه بيفتح شيت التعديل، فالقلم
              // كان إشارة تانية لنفس الباب. آبل مش بتحط جليف تعديل على
              // كارت بيتداس أصلاً.

            ],
          ),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: AlignmentDirectional.centerStart,
            child: TickNum(
                // (505) القرض والالتزام بيتخزنوا «مستحق عليّا» موجب، والكارت
                // بيعرضهم بالسالب عشان الرقم ما يتقريش كفلوس معاك.
                value: w.isOwed ? -bal : bal,
                cur: cur,
                style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                    fontSize: expanded ? 30 : 26)),
          ),
          Text(accFoot(w, t),
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                  color: Colors.white.withValues(alpha: .8),
                  fontSize: Fs.small,
                  fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}

/// شيت إضافة/تعديل حساب: النوع بيغيّر الخيارات الظاهرة
/// (489) kind: النوع اللي بيتقدّم في شيت الإضافة. «بنك مش في القائمة» في
/// شاشة رسائل البنك بيفتحه بـ'bank'، فالمستخدم بيلاقي النوع متحدد له.
Future<void> openAccountSheet(BuildContext context,
        {Wallet? edit, num? bal, String? kind}) =>
    // (505) الشيت بيفتح على قد محتواه: على ٥٥٪ كان آخر زرار (إضافة المحفظة)
    // بيقع تحت السكرول على أي شاشة حقيقية.
    showAppSheet(context, _AccountSheet(edit: edit, bal: bal ?? 0, kind: kind),
        fitContent: true,
        // (506) اسم الرجوع في خطوة المنتقي: «‹ محفظة جديدة» / «‹ تعديل المحفظة».
        sheetTitle: AppScope.of(context).tr.t(edit == null ? 'acc_new' : 'acc_edit'));

class _AccountSheet extends ConsumerStatefulWidget {
  final Wallet? edit;
  final num bal;
  final String? kind;
  const _AccountSheet({this.edit, required this.bal, this.kind});

  @override
  ConsumerState<_AccountSheet> createState() => _AccountSheetState();
}

class _AccountSheetState extends ConsumerState<_AccountSheet> {
  late String _kind;
  late String _brand;
  late String _sub;
  late String _bank;
  late AccCountry _c;
  late final TextEditingController _label;
  late final TextEditingController _last4;
  late final TextEditingController _balC;
  late final TextEditingController _name;
  late final FocusNode _nameFn;
  bool _nameTouched = false;

  /// (283) خطوة تانية جوه نفس الشيت: لو المحفظة عليها عمليات بنسأل تنقلها فين
  /// بدل ما نحذفها بالسكوت ونعمل عمليات معلّقة في الهوا.
  int _delStep = 0;

  @override
  void initState() {
    super.initState();
    final w = widget.edit;
    final d = ref.read(appProvider);
    _c = w != null
        ? accCountryOf(w)
        : accCountryForCur(d.settings.cur);
    _kind = w == null ? (widget.kind ?? 'wallet') : accKind(w);
    if (_kind.isEmpty) _kind = 'wallet';
    _brand = w == null
        ? (_c.brands.isEmpty ? 'visa' : _c.brands.first.id)
        : accBrand(w);
    _sub = '${w?.extra['sub'] ?? (_c.wallets.isEmpty ? 'other' : _c.wallets.first.id)}';
    _bank = '${w?.extra['bank'] ?? ''}';
    _label = TextEditingController(text: '${w?.extra['label'] ?? ''}');
    _last4 = TextEditingController(text: '${w?.extra['last4'] ?? ''}');
    _balC = TextEditingController(
        text: '${widget.bal == widget.bal.truncate() ? widget.bal.toInt() : widget.bal}');
    _name = TextEditingController(text: _sub == 'other' ? (w?.name ?? '') : '');
    // (511) الخطأ بيظهر بعد ما الحقل يتلمس ويتساب (blur) أو عند محاولة الحفظ.
    _nameFn = FocusNode()
      ..addListener(() {
        if (!_nameFn.hasFocus && mounted) setState(() => _nameTouched = true);
      });
  }

  @override
  void dispose() {
    _label.dispose();
    _last4.dispose();
    _balC.dispose();
    _nameFn.dispose();
    _name.dispose();
    super.dispose();
  }

  // (529n) حقول الشيت بيضاء على سطح رمادي (bordered:false = سطح الكارت)،
  // زي الفورم المجمّعة في آبل — مش صناديق رمادية على سطح أبيض.
  /// (529n) كارت واحد للحقول: خلفية بيضاء، زوايا مدوّرة، وخط شعرة بين كل
  /// صف والتاني. أي SizedBox بين الحقول بيتشال لأن الفاصل هو اللي بيفصل.
  Widget _formCard(AppScope a, List<Widget> rows) {
    final clean = rows.where((w) => w is! SizedBox).toList();
    final kids = <Widget>[];
    for (var i = 0; i < clean.length; i++) {
      if (i > 0) {
        kids.add(Divider(
            height: .5,
            thickness: .5,
            indent: Sp.x14,
            endIndent: Sp.x14,
            color: a.pal.line.withValues(alpha: .5)));
      }
      kids.add(clean[i]);
    }
    return Container(
      decoration: BoxDecoration(
        color: iosSurfaceOf(a.pal),
        borderRadius: BorderRadius.circular(Rd.m),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(children: kids),
    );
  }

  InputDecoration _dec(AppScope a, String label, {String? hint}) =>
      fieldDec(a, label, hint: hint, dense: true, bordered: false);

  // (505) الحشو الأفقي ٨ بدل ١٤: على ٣٦٠ نقطة تلات شيبس لازم يدخلوا في صف
  // واحد (زي رسمة مينا). بالحشو القديم كان أوسع شيب ١٢١ نقطة فالصف كان
  // بياخد اتنين بس والتالت ينزل لوحده.
  Widget _chip(AppScope a, String label, bool on, VoidCallback f) => GestureDetector(
        onTap: f,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: Sp.x8, vertical: 9),
          decoration: BoxDecoration(
            color: on ? a.acc[0].withValues(alpha: .16) : a.pal.inp,
            borderRadius: BorderRadius.circular(Rd.l),
            border: Border.all(color: on ? a.acc[0] : a.pal.line),
          ),
          child: Text(label,
              style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: on ? a.acc[0] : a.pal.text)),
        ),
      );

  /// (283) الخطوة التانية: المحفظة عليها عمليات. اختار محفظة تتنقل لها،
  /// أو سيبها في السجل من غير محفظة. الاتنين قابلين للتراجع من الشريط.
  Widget _delPanel(AppScope a, String Function(String) t, Pal p, Wallet edit) {
    final d = ref.watch(appProvider);
    final n = ref.read(appProvider.notifier).walletTxCount(edit.id);
    final others = [for (final w in d.wallets) if (w.id != edit.id) w];
    void go(String to) {
      Navigator.pop(context);
      final nt = ref.read(appProvider.notifier);
      if (to.isEmpty) {
        nt.deleteWalletKeep(edit.id);
      } else {
        nt.deleteWalletMove(edit.id, to);
      }
    }

    return Container(
      padding: const EdgeInsets.fromLTRB(Sp.x12, Sp.x12, Sp.x12, Sp.x12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(Rd.l),
        border: Border.all(color: Sem.exp),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            t('wal_del_has').replaceFirst('{n}', d2a(n)),
            style: TextStyle(
                fontSize: Fs.bodyS, fontWeight: FontWeight.w700, color: p.text),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final w in others)
                _chip(a, walletLabel(w.name), false, () => go(w.id)),
            ],
          ),
          const SizedBox(height: 10),
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => go(''),
            child: Text(t('wal_del_keep'),
                style: const TextStyle(
                    fontSize: Fs.p13_5,
                    fontWeight: FontWeight.w700,
                    color: Sem.exp)),
          ),
          const SizedBox(height: 8),
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => setState(() => _delStep = 0),
            child: Text(t('cancel'),
                style: TextStyle(fontSize: Fs.p13_5, color: p.mut)),
          ),
        ],
      ),
    );
  }

  String _defName() {
    switch (_kind) {
      case 'bank':
        return kWalBank;
      case 'visa':
        return kWalCard;
      case 'cash':
        return kWalCash;
      default:
        if (_sub == 'other') {
          final n = _name.text.trim();
          return n.isEmpty ? kWalDefault : n;
        }
        final p = accItemOf(_c.wallets, _sub);
        return p == null ? kWalDefault : p.nameAr;
    }
  }

  /// (417) اسم محفظة مكرر: زر الإضافة بيتعطّل، والسبب تحت الخانة.
  bool get _canSave {
    final name = _name.text.trim().isEmpty ? _defName() : _name.text.trim();
    if (widget.edit != null) return true;
    return !ref.read(appProvider).wallets.any((w) => w.name == name);
  }

  void _save() {
    final n = ref.read(appProvider.notifier);
    final label = _label.text.trim();
    // التعديل ما يغيّرش اسم الحساب القديم غير لو كتب اسم مخصص
    final name = label.isNotEmpty ? label : (widget.edit?.name ?? _defName());
    final v = parseAmount(_balC.text) ?? 0;
    final ex = <String, dynamic>{...(widget.edit?.extra ?? const <String, dynamic>{})};
    ex['kind'] = _kind;
    ex['cc'] = _c.code;
    if (_kind == 'visa' || _kind == 'bank') {
      ex['brand'] = _brand;
    } else {
      ex.remove('brand');
    }
    if ((_kind == 'bank' || _kind == 'visa') && _bank.isNotEmpty) {
      ex['bank'] = _bank;
    } else {
      ex.remove('bank');
    }
    if (_kind == 'wallet') {
      ex['sub'] = _sub;
    } else {
      ex.remove('sub');
    }
    final l4 = _last4.text.replaceAll(RegExp(r'\D'), '');
    if ((_kind == 'bank' || _kind == 'visa') && l4.isNotEmpty) {
      ex['last4'] = l4;
    } else {
      ex.remove('last4');
    }
    if (label.isEmpty) {
      ex.remove('label');
    } else {
      ex['label'] = label;
    }

    if (widget.edit == null) {
      // (417) الزر متعطّل أصلًا؛ شبكة أمان.
      if (ref.read(appProvider).wallets.any((w) => w.name == name)) return;
      n.addWallet(Wallet(
        id: 'w${DateTime.now().millisecondsSinceEpoch}',
        name: name,
        ico: accIcon(_kind),
        open: v,
        extra: ex,
      ));
    } else {
      final w = widget.edit!;
      n.updateWallet(Wallet(
        id: w.id,
        name: name,
        ico: accIcon(_kind),
        open: w.open + (v - widget.bal),
        extra: ex,
      ));
    }
    Navigator.pop(context);
  }

  /// (511) رسالة خطأ الاسم: مطلوب، أو مكرر.
  String? _nameErr(AppScope a) {
    if (_sub != 'other') return null;
    final v = _name.text.trim();
    if (v.isEmpty) return _nameTouched ? a.tr.t('acc_name_req') : null;
    if (widget.edit == null && !_canSave) return a.tr.t('wal_exists');
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final a = AppScope.of(context);
    final t = a.tr.t;
    final p = a.pal;
    final edit = widget.edit;
    final card = _kind == 'visa' || _kind == 'bank';
    // (283) خطوة الحذف بتحل محل الفورم كله: الشيت مش طويل كفاية إن اللوحة
    // تبان تحته، وكانت بتتقص.
    if (_delStep == 1 && edit != null) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(Sp.x4, Sp.x6, Sp.x4, Sp.x6),
        child: _delPanel(a, t, p, edit),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // (529n) شريط الشيت زي آبل: «إلغاء» على الطرف، العنوان في النص،
        // و«إضافة» على الطرف التاني — بدل زرار أزرق كبير تحت الفورم.
        SizedBox(
          height: 44,
          child: Row(children: [
            GestureDetector(
              key: const ValueKey('acc-cancel'),
              behavior: HitTestBehavior.opaque,
              onTap: () => Navigator.pop(context),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: Sp.x4),
                child: Text(t('cancel'),
                    style: TextStyle(fontSize: Fs.body, color: a.acc[0])),
              ),
            ),
            Expanded(
              child: Text(edit == null ? t('acc_new') : t('acc_edit'),
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                      fontSize: Fs.bodyL,
                      fontWeight: FontWeight.w700,
                      color: p.text)),
            ),
            GestureDetector(
              key: const ValueKey('acc-save'),
              behavior: HitTestBehavior.opaque,
              onTap: _canSave ? _save : null,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: Sp.x4),
                child: Text(edit == null ? t('acc_add') : t('save'),
                    style: TextStyle(
                        fontSize: Fs.body,
                        fontWeight: FontWeight.w600,
                        color: _canSave ? a.acc[0] : p.mut.withValues(alpha: .5))),
              ),
            ),
          ]),
        ),
        const SizedBox(height: 6),
        // (524) سطر الشرح بيتحاذى مع حرف الشاشة.
        Text(t('acc_kind_hint'),
            style: TextStyle(fontSize: Fs.small, color: p.mut)),
        const SizedBox(height: 12),
        // (529n) كل حقول الفورم في كارت واحد بفواصل رفيعة زي آبل.
        _formCard(a, [
        // (505) النوع بقى سطر واحد بيفتح منتقي بأيقونات وأسماء.
        IosSelectField<String>(
          decoration: _dec(a, t('acc_kind')),
          title: t('acc_kind'),
          items: [
            // (529n) من غير إيموجي في الـUI: القايمة نص بس، والأيقونة
            // بتترسم في مكانها (صف الحساب والكارت) من مجموعة أيقوناتنا.
            for (final k in kAccKinds) IosSelectItem(k.$1, t(k.$3)),
          ],
          current: _kind,
          onChanged: (v) => setState(() => _kind = v),
        ),
        const SizedBox(height: 14),
        IosSelectField<String>(
          decoration: _dec(a, t('acc_country')),
          title: t('acc_country'),
          items: [
            for (final c in kAccCountries)
              // (529n) البلد نص + رمز العملة، من غير علم إيموجي.
              IosSelectItem(c.code, '${c.name(a.tr.isAr)} · ${c.cur}'),
          ],
          current: _c.code,
          onChanged: (v) {
            final c = accCountry(v);
            setState(() {
              _c = c;
              if (!c.brands.any((b) => b.id == _brand)) {
                _brand = c.brands.isEmpty ? '' : c.brands.first.id;
              }
              if (!c.wallets.any((x) => x.id == _sub)) {
                _sub = c.wallets.isEmpty ? 'other' : c.wallets.first.id;
              }
              if (!c.banks.any((b) => b.id == _bank)) _bank = '';
            });
          },
        ),
        // (505) المسافات: ١٢ بين كل بلوك، و٨ بين عنوان القسم وأول صف شيبس،
        // و٨ بين صفوف الشيبس. كانت ١٤/١٠/٢ فبقت مش متناسقة.
        const SizedBox(height: 12),
        if (_kind == 'wallet') ...[
          // (529n) المزوّد بقى صف بيفتح قايمة زي آبل، مش شيبس.
          IosSelectField<String>(
            decoration: _dec(a, t('acc_provider')),
            title: t('acc_provider'),
            items: [
              for (final pr in _c.wallets)
                IosSelectItem(pr.id, pr.name(a.tr.isAr)),
              IosSelectItem('other', t('acc_provider_other')),
            ],
            current: _sub,
            onChanged: (v) => setState(() => _sub = v),
          ),
          if (_sub == 'other') ...[
            const SizedBox(height: 12),
            IosField(
              controller: _name,
              focusNode: _nameFn,
              style: TextStyle(color: p.text),
              // (511) تسمية فوق الحقل، والخطأ عند الـblur أو عند محاولة الحفظ.
              label: t('acc_name'),
              error: _nameErr(a),
              decoration: _dec(a, t('acc_name')),
            ),
          ],
        ],
        if (card) ...[
          // (529n) البنك/الشبكة كمان صف وقايمة.
          IosSelectField<String>(
            decoration: _dec(a, t('acc_brand')),
            title: t('acc_brand'),
            items: [
              for (final b in _c.brands) IosSelectItem(b.id, b.name(a.tr.isAr)),
            ],
            current: _brand,
            onChanged: (v) => setState(() => _brand = v),
          ),
          const SizedBox(height: 10),
          IosSelectField<String>(
            decoration: _dec(a, t('acc_bank')),
            title: t('acc_bank'),
            items: [
              IosSelectItem('', t('acc_bank_none')),
              for (final b in _c.banks) IosSelectItem(b.id, b.name(a.tr.isAr)),
            ],
            current: _bank,
            onChanged: (v) => setState(() => _bank = v),
          ),
          const SizedBox(height: 10),
          IosField(
            controller: _last4,
            keyboardType: TextInputType.number,
            // (513) آخر ٤ أرقام: سلسلة أرقام، مش مبلغ.
            numFormat: NumFormat.digits,
            maxLength: 4,
            style: TextStyle(color: p.text),
            decoration: _dec(a, t('acc_last4'), hint: '••••'),
          ),
        ],
        const SizedBox(height: 12),
        IosField(
          controller: _label,
          onChanged: (_) => setState(() {}),
          style: TextStyle(color: p.text),
          decoration: _dec(a, t('acc_label')),
        ),
        // (417) الاسم مكرر: السطر ده بيقول ليه زرار الإضافة باهت.
        if (widget.edit == null && !_canSave)
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(Sp.x4, Sp.x6, Sp.x4, 0),
            child: Text(t('wal_exists'),
                style: TextStyle(fontSize: Fs.small, color: p.mut)),
          ),
        const SizedBox(height: 12),
        IosField(
          controller: _balC,
          // (529n) حقل المبلغ في فورم آبل: من غير زرار مسح ✕ ظاهر — المبلغ
          // بيتحدد ويتمسح بالكتابة، والـ✕ العايم كان بيبان كأنه كنترول تاني.
          showClear: false,
          keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true),
          style: TextStyle(color: p.text, fontWeight: FontWeight.w800, fontSize: Fs.p18),
          numFormat: NumFormat.money,
          decoration: _dec(a, t('acc_balance'), hint: '0'),
        ),
        ]),
        // (529n) الزرار الأزرق الكبير اتشال: الحفظ بقى في شريط الشيت فوق.
        if (edit != null && ref.watch(appProvider).wallets.length > 1) ...[
          const SizedBox(height: 10),
          if (_delStep == 0)
            GestureDetector(
              // (275) الحذف بقى بسؤال زي باقي الحاجات، وبعدها شريط تراجع —
              // قبل كده كان بيمسح المحفظة على طول من غير أي سؤال.
              // (283) ولو عليها عمليات، بنسأل الأول تتنقل فين.
              onTap: () async {
                final n = ref.read(appProvider.notifier).walletTxCount(edit.id);
                if (n > 0) {
                  setState(() => _delStep = 1);
                  return;
                }
                final ok = await showDialog<bool>(
                  context: context,
                  builder: (ctx) => CupertinoAlertDialog(
                    content: Text(t('wal_del_q').replaceFirst('{n}', edit.name),
                        style: TextStyle(color: a.pal.text)),
                    actions: [
                      CupertinoDialogAction(
                          onPressed: () => Navigator.pop(ctx, false),
                          child: Text(t('cancel'))),
                      CupertinoDialogAction(
                          isDestructiveAction: true,
                          onPressed: () => Navigator.pop(ctx, true),
                          child: Text(t('delete'))),
                    ],
                  ),
                );
                if (ok != true) return;
                if (!context.mounted) return;
                Navigator.pop(context);
                ref.read(appProvider.notifier).deleteWallet(edit.id);
              },
              // (529n) صف أحمر بعرض الكارت زي آبل، من غير أيقونة سلة ولا حد.
              child: Container(
                height: 50,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: iosSurfaceOf(p),
                  borderRadius: BorderRadius.circular(Rd.m),
                ),
                child: Text(t('wal_delete'),
                    style: const TextStyle(
                        color: Sem.exp, fontWeight: FontWeight.w500)),
              ),
            )
          else
            _delPanel(a, t, p, edit),
        ],
      ],
    );
  }
}
