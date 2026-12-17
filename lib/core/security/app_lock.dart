import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:local_auth/local_auth.dart';

import '../models/models.dart';
import '../state/app_state.dart';
import '../theme/app_icons.dart';
import '../theme/app_scope.dart';
import '../theme/display_prefs.dart';
import '../../ui/ios_list.dart';
import '../theme/tokens.dart';
import '../../ui/stack_menu.dart';

/// وضع القفل للحساب الحالي: none | pin | bio
String lockMode(AppData d) => '${d.rest['lockMode'] ?? 'none'}';
bool lockOn(AppData d) => lockMode(d) != 'none';

/// طول الـ PIN المحفوظ: 4 (الافتراضي، وأي PIN قديم) أو 6. بيتخزن في rest['pinLen'].
int pinLength(AppData d) => '${d.rest['pinLen'] ?? '4'}' == '6' ? 6 : 4;

String _hash(String pin, String salt) =>
    sha256.convert(utf8.encode('$salt:$pin')).toString();

void savePin(AppNotifier n, String pin) {
  final r = Random.secure();
  final salt = List.generate(16, (_) => r.nextInt(256).toRadixString(16).padLeft(2, '0')).join();
  n.setRest('pinS', salt);
  n.setRest('pinH', _hash(pin, salt));
  n.setRest('pinLen', pin.length == 6 ? '6' : '4');
}

bool checkPin(AppData d, String pin) {
  final s = d.rest['pinS'], h = d.rest['pinH'];
  if (s is! String || h is! String) return false;
  return _hash(pin, s) == h;
}

final LocalAuthentication _auth = LocalAuthentication();

Future<bool> bioSupported() async {
  try {
    return await _auth.isDeviceSupported();
  } catch (_) {
    return false;
  }
}

/// البصمة أو الوش، ولو فشلوا الجهاز بيقبل قفله بتاعه (biometricOnly: false).
/// بيرجع null لو نجح، وغير كده بيرجع سبب الفشل الحقيقي.
Future<String?> bioAuth(String reason) async {
  try {
    final ok = await _auth.authenticate(
      localizedReason: reason,
      options: const AuthenticationOptions(biometricOnly: false, stickyAuth: true),
    );
    return ok ? null : 'cancelled';
  } catch (e) {
    return e.toString();
  }
}

/// نافذة إدخال PIN. بترجع الرقم أو null لو اتلغت.
Future<String?> askPin(BuildContext context, String title, {int length = 4}) {
  return showDialog<String>(
    context: context,
    builder: (c) => Dialog(
      child: Padding(
        padding: const EdgeInsets.all(Sp.x16),
        child: PinPad(title: title, length: length, onComplete: (v) => Navigator.pop(c, v)),
      ),
    ),
  );
}

class PinPad extends StatefulWidget {
  final String title;
  final String? error;
  final int length;
  final ValueChanged<String> onComplete;
  const PinPad(
      {super.key,
      required this.title,
      this.error,
      this.length = 4,
      required this.onComplete});

  @override
  State<PinPad> createState() => _PinPadState();
}

class _PinPadState extends State<PinPad> {
  String _v = '';

  void _key(String k) {
    if (k == '<') {
      setState(() => _v = _v.isEmpty ? '' : _v.substring(0, _v.length - 1));
      return;
    }
    if (_v.length >= widget.length) return;
    setState(() => _v += k);
    if (_v.length == widget.length) {
      final v = _v;
      Future.delayed(const Duration(milliseconds: 120), () {
        if (!mounted) return;
        setState(() => _v = '');
        widget.onComplete(v);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final a = AppScope.of(context);
    final p = a.pal;
    final acc = a.acc[0];

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(widget.title,
            style: TextStyle(fontSize: Fs.titleL, fontWeight: FontWeight.w800, color: p.text)),
        const SizedBox(height: 18),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (var i = 0; i < widget.length; i++)
              Container(
                margin: const EdgeInsets.symmetric(horizontal: Sp.x8),
                width: 16,
                height: 16,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: i < _v.length ? acc : Colors.transparent,
                  border: Border.all(color: acc, width: 2),
                ),
              ),
          ],
        ),
        SizedBox(
          height: 26,
          child: Center(
            child: widget.error == null
                ? null
                : Text(widget.error!, style: const TextStyle(color: Color(0xFFE5484D))),
          ),
        ),
        const SizedBox(height: 6),
        PinKeys(onKey: _key),
      ],
    );
  }
}

/// لوحة أرقام PIN (مشتركة بين نافذة الإدخال وشيت إعداد الـ PIN).
/// بترجع '0'..'9' أو '<' للمسح.
class PinKeys extends StatelessWidget {
  final ValueChanged<String> onKey;
  const PinKeys({super.key, required this.onKey});

  @override
  Widget build(BuildContext context) {
    // (322) مفيش InkWell: لمحة لون هادية بدل موجة المادة، من غير هاپتك،
    // وبتتحرك صفر لما noAnim شغال.
    Widget kb(String k, {IconData? icon}) => _PinKey(k: k, icon: icon, onKey: onKey);
    Widget line(List<Widget> c) => Row(children: c);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        line([kb('1'), kb('2'), kb('3')]),
        line([kb('4'), kb('5'), kb('6')]),
        line([kb('7'), kb('8'), kb('9')]),
        line([const Expanded(child: SizedBox(height: 62)), kb('0'), kb('<', icon: CupertinoIcons.delete_left_fill)]),
      ],
    );
  }
}

/// بوابة القفل: بتغلف الشاشة الرئيسية، وبتقفل لو القفل مفعّل
/// عند البداية، أو بعد أكتر من 30 ثانية في الخلفية (زي القديم).
/// (269) مدة القفل التلقائي بالثواني بعد ما التطبيق يروح للخلفية.
/// 0 = فورًا، 30 = الافتراضي، -1 = مفيش قفل تلقائي (القفل اليدوي بس).
int lockDelaySec(AppData d) {
  final v = d.rest['lockDelay'];
  if (v is num) return v.toInt();
  return 30;
}

class LockGate extends ConsumerStatefulWidget {
  final Widget child;
  const LockGate({super.key, required this.child});

  @override
  ConsumerState<LockGate> createState() => _LockGateState();
}

class _LockGateState extends ConsumerState<LockGate> with WidgetsBindingObserver {
  bool _locked = false;
  bool _authBusy = false;
  DateTime? _hiddenAt;
  String _err = '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _locked = lockOn(ref.read(appProvider));
    if (_locked) WidgetsBinding.instance.addPostFrameCallback((_) => _tryBio());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState st) {
    if (_authBusy) return;
    if (st == AppLifecycleState.paused || st == AppLifecycleState.hidden) {
      _hiddenAt ??= DateTime.now();
    } else if (st == AppLifecycleState.resumed) {
      final h = _hiddenAt;
      _hiddenAt = null;
      // (269) المدة بقت إعداد في شاشة القفل بدل ما تكون ٣٠ ثانية ثابتة
      final d = ref.read(appProvider);
      final delay = lockDelaySec(d);
      if (h != null &&
          delay >= 0 &&
          lockOn(d) &&
          DateTime.now().difference(h).inSeconds >= delay) {
        setState(() {
          _locked = true;
          _err = '';
        });
        _tryBio();
      }
    }
  }

  void _unlock() => setState(() {
        _locked = false;
        _err = '';
      });

  Future<void> _tryBio() async {
    if (!mounted || _authBusy) return;
    if (lockMode(ref.read(appProvider)) != 'bio') return;
    final t = AppScope.of(context).tr.t;
    _authBusy = true;
    final err = await bioAuth(t('lock_bio_reason'));
    _authBusy = false;
    if (!mounted) return;
    if (err == null) {
      _unlock();
    } else {
      setState(() => _err = '${t('lock_bio_fail')} ($err)');
    }
  }

  void _onPin(String pin, String wrong) {
    if (checkPin(ref.read(appProvider), pin)) {
      _unlock();
    } else {
      setState(() => _err = wrong);
    }
  }

  Future<void> _forgot(BuildContext c, String Function(String) t) async {
    final ok = await showCupertinoDialog<bool>(
      context: c,
      builder: (d) => CupertinoAlertDialog(
        content: Text(t('lock_forgot_msg')),
        actions: [
          CupertinoDialogAction(onPressed: () => Navigator.pop(d, false), child: Text(t('lock_cancel'))),
          CupertinoDialogAction(
              isDestructiveAction: true,
              onPressed: () => Navigator.pop(d, true),
              child: Text(t('lock_delete'))),
        ],
      ),
    );
    if (ok == true) {
      ref.read(appProvider.notifier).replaceAll(AppData.empty());
      _unlock();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_locked) return widget.child;
    final a = AppScope.of(context);
    final t = a.tr.t;
    final p = a.pal;
    final bio = lockMode(ref.watch(appProvider)) == 'bio';
    final pinLen = pinLength(ref.watch(appProvider));
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(Sp.x24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(CupertinoIcons.lock_fill, size: 48, color: a.acc[0]),
                const SizedBox(height: 12),
                if (!bio)
                  PinPad(
                    title: t('lock_enter_pin'),
                    length: pinLen,
                    error: _err.isEmpty ? null : _err,
                    onComplete: (v) => _onPin(v, t('lock_wrong')),
                  ),
                if (bio) ...[
                  Text(t('lock_title'),
                      style: TextStyle(fontSize: Fs.titleL, fontWeight: FontWeight.w800, color: p.text)),
                  const SizedBox(height: 16),
                  // (322) CupertinoButton بإطار بدل زرار المادة المحدد
                  CupertinoButton(
                    padding: EdgeInsets.zero,
                    minimumSize: Size.zero,
                    onPressed: _tryBio,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: Sp.x16, vertical: Sp.x8),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(Rd.m),
                        border: Border.all(color: p.line),
                      ),
                      child: Row(mainAxisSize: MainAxisSize.min, children: [
                        const FingerprintIcon(size: 18),
                        const SizedBox(width: 8),
                        Text(t('lock_bio_btn')),
                      ]),
                    ),
                  ),
                  SizedBox(
                    height: 30,
                    child: Center(
                      child: Text(_err, style: const TextStyle(color: Color(0xFFE5484D))),
                    ),
                  ),
                ],
                CupertinoButton(
          padding: EdgeInsets.zero,
          minimumSize: Size.zero,
                  onPressed: () => _forgot(context, t),
                  child: Text(t('lock_forgot')),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// (417) فشل قفل/بصمة: تنبيه واحد بزر واحد بدل رسالة بتختفي.
void lockFail(BuildContext c, String m) => showFailureAlert(
      c,
      title: m,
      message: m,
      actionLabel: AppScope.of(c).tr.t('ok'),
      onAction: () {},
    );

/// إعداد PIN جديد: شيت كامل (أيقونة قفل + إدخال + تأكيد، و4 أو 6 أرقام).
/// بيرجع true لو اتحفظ.
Future<bool> setNewPin(BuildContext c, AppNotifier n, String Function(String) t) async {
  // (322) راوت التطبيق (bare): الشيت عنده سطحه وارتفاعه، فالتغيير راوت بس.
  // SafeArea هنا هي اللي كانت useSafeArea: true.
  final r = await showAppSheet<String>(
    c,
    const SafeArea(top: true, bottom: true, child: PinSetupSheet()),
    bare: true,
  );
  if (r == null) return false;
  savePin(n, r);
  n.setRest('lockMode', 'pin');
  return true;
}

class PinSetupSheet extends StatefulWidget {
  const PinSetupSheet({super.key});

  @override
  State<PinSetupSheet> createState() => _PinSetupSheetState();
}

class _PinSetupSheetState extends State<PinSetupSheet> {
  int _len = 4;
  String _v = '';
  String? _first; // الإدخال الأول (لحد ما نأكده)
  String _err = '';
  bool _menu = false;
  bool _busy = false;

  void _key(String k) {
    if (_busy) return;
    if (k == '<') {
      if (_v.isNotEmpty) setState(() => _v = _v.substring(0, _v.length - 1));
      return;
    }
    if (_v.length >= _len) return;
    setState(() {
      _v += k;
      _err = '';
    });
    if (_v.length != _len) return;
    _busy = true;
    Future.delayed(const Duration(milliseconds: 120), () {
      if (!mounted) return;
      _busy = false;
      final v = _v;
      final first = _first;
      if (first == null) {
        setState(() {
          _first = v;
          _v = '';
        });
      } else if (v == first) {
        Navigator.pop(context, v);
      } else {
        final t = AppScope.of(context).tr.t;
        setState(() {
          _first = null;
          _v = '';
          _err = t('lock_mismatch');
        });
      }
    });
  }

  void _pickLen(int n) {
    setState(() {
      _len = n;
      _v = '';
      _menu = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final a = AppScope.of(context);
    final t = a.tr.t;
    final p = a.pal;
    final acc = a.acc[0];
    final confirm = _first != null;
    // (225) كل قايمة في التطبيق بقت زجاج لما المفتاح شغال — دي قايمة طول الـPIN.
    // (233) قايمة طول الـPIN قايمة، فباقية زجاج مع kGlassMenus.
    final glassOn = kGlassMenus && glassUiOn(context);
    // على الزجاج الكبسولة محتاجة لون: p.inp في الفاتح = F2F2F7 = نفس لون الصفحة
    // بالظبط، فكانت الكبسولة بتختفي (في القايمة المصمتة كمان).
    final pillBg = glassOn
        ? (p.brightness == Brightness.dark ? p.inp : const Color(0x0F000000))
        : p.inp;

    Widget pill(int n, String label) => GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => _pickLen(n),
          child: Container(
            height: 50,
            margin: const EdgeInsets.only(bottom: Sp.x8),
            decoration: BoxDecoration(color: pillBg, borderRadius: BorderRadius.circular(25)),
            child: Stack(
              alignment: Alignment.center,
              children: [
                Text(label, style: TextStyle(fontSize: Fs.title, fontWeight: FontWeight.w500, color: p.text)),
                if (_len == n)
                  PositionedDirectional(
                    end: 16,
                    child: Icon(CupertinoIcons.checkmark_alt, size: 20, color: acc),
                  ),
              ],
            ),
          ),
        );

    return SizedBox.expand(
      // (226) سطح الشيت الزجاجي بدل Material مصمت بلون الصفحة.
      child: GlassSheetSurface(
        radius: 26,
        child: Material(
          type: MaterialType.transparency,
          child: Stack(
            children: [
              Positioned.fill(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(Sp.x16, Sp.x16, Sp.x16, 0),
                      child: Align(
                        alignment: AlignmentDirectional.topEnd,
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () => Navigator.pop(context),
                          child: Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(color: p.panel, shape: BoxShape.circle),
                            child: Icon(CupertinoIcons.xmark, size: 18, color: p.text),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Icon(CupertinoIcons.lock, size: 56, color: acc),
                    const SizedBox(height: 28),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: Sp.x28),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(t(confirm ? 'lock_confirm_title' : 'lock_set_title'),
                              style: TextStyle(fontSize: Fs.titleL, fontWeight: FontWeight.w800, color: p.text)),
                          const SizedBox(height: 8),
                          Text(t(confirm ? 'lock_confirm_body' : 'lock_set_body'),
                              style: TextStyle(fontSize: Fs.bodyL, height: 1.45, color: p.mut)),
                          const SizedBox(height: 28),
                          Row(
                            children: [
                              for (var i = 0; i < _len; i++)
                                Container(
                                  margin: const EdgeInsetsDirectional.only(end: 22),
                                  width: 16,
                                  height: 16,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: i < _v.length ? p.text : Colors.transparent,
                                    border: Border.all(color: i < _v.length ? p.text : p.mut, width: 1.5),
                                  ),
                                ),
                            ],
                          ),
                          SizedBox(
                            height: 30,
                            child: Align(
                              alignment: AlignmentDirectional.centerStart,
                              child: _err.isEmpty
                                  ? null
                                  : Text(_err, style: const TextStyle(color: Color(0xFFE5484D))),
                            ),
                          ),
                          const SizedBox(height: 6),
                          if (!confirm)
                            GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onTap: () => setState(() => _menu = true),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(vertical: Sp.x8),
                                child: Text(t('lock_options'),
                                    style: TextStyle(fontSize: Fs.bodyL, fontWeight: FontWeight.w500, color: acc)),
                              ),
                            ),
                        ],
                      ),
                    ),
                    const Spacer(),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(Sp.x24, 0, Sp.x24, Sp.x16),
                      child: PinKeys(onKey: _key),
                    ),
                  ],
                ),
              ),
              if (_menu) ...[
                Positioned.fill(
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => setState(() => _menu = false),
                    child: const ColoredBox(color: Color(0x33000000)),
                  ),
                ),
                Align(
                  alignment: const Alignment(0, -0.1),
                  child: SizedBox(
                    width: 300,
                    // (225) نفس لوح القوايم الزجاجي. على خلفية لون واحد مفيش
                    // حاجة تنكسر، فالمكسب هنا الحرف والسبيكولار بس — بس
                    // الاتساق هو المطلوب: كل قايمة في التطبيق زجاج.
                    child: GlassMenuPanel(
                      glass: glassOn,
                      radius: 26,
                      solid: p.page,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(Sp.x12, Sp.x12, Sp.x12, Sp.x4),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [pill(4, t('lock_len4')), pill(6, t('lock_len6'))],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

Future<void> chooseLock(BuildContext context, WidgetRef ref, String m) async {
  final t = AppScope.of(context).tr.t;
  final n = ref.read(appProvider.notifier);
  final cur = lockMode(ref.read(appProvider));
  if (m == cur) return;

  // أي تغيير من PIN لازم يتأكد بالـ PIN الأول
  if (cur == 'pin') {
    final pin = await askPin(context, t('lock_enter_pin'),
        length: pinLength(ref.read(appProvider)));
    if (pin == null) return;
    if (!checkPin(ref.read(appProvider), pin)) {
      lockFail(context, t('lock_wrong'));
      return;
    }
  }
  // إلغاء القفل من البصمة لازم بصمة الأول
  if (cur == 'bio' && m == 'none') {
    final e = await bioAuth(t('lock_bio_reason'));
    if (e != null) {
      lockFail(context, '${t('lock_bio_fail')} ($e)');
      return;
    }
  }

  if (m == 'none') {
    n.setRest('lockMode', 'none');
    n.setRest('pinH', null);
    n.setRest('pinS', null);
    n.setRest('pinLen', null);
    return;
  }
  if (m == 'bio') {
    if (!await bioSupported()) {
      lockFail(context, t('lock_bio_unsupported'));
      return;
    }
    final e = await bioAuth(t('lock_bio_reason'));
    if (e != null) {
      lockFail(context, '${t('lock_bio_fail')} ($e)');
      return;
    }
    n.setRest('pinH', null);
    n.setRest('pinS', null);
    n.setRest('pinLen', null);
    n.setRest('lockMode', 'bio');
    return;
  }
  await setNewPin(context, n, t);
}

/// (322) مفتاح واحد في لوحة الـPIN: نفس المقاس بالحرف (62 عالي، حافة 40)،
/// بلمحة لون ٦٪ وقت الضغط بدل موجة InkWell، ومن غير أي هاپتك.
class _PinKey extends StatefulWidget {
  final String k;
  final IconData? icon;
  final ValueChanged<String> onKey;
  const _PinKey({required this.k, this.icon, required this.onKey});

  @override
  State<_PinKey> createState() => _PinKeyState();
}

class _PinKeyState extends State<_PinKey> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final p = AppScope.of(context).pal;
    return Expanded(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => setState(() => _down = true),
        onTapUp: (_) => setState(() => _down = false),
        onTapCancel: () => setState(() => _down = false),
        onTap: () => widget.onKey(widget.k),
        child: AnimatedContainer(
          duration: noAnim ? Duration.zero : const Duration(milliseconds: 110),
          height: 62,
          decoration: BoxDecoration(
            color: _down ? p.text.withValues(alpha: .06) : Colors.transparent,
            borderRadius: BorderRadius.circular(40),
          ),
          child: Center(
            child: widget.icon != null
                ? Icon(widget.icon, color: p.text)
                : Text(widget.k,
                    style: TextStyle(
                        fontSize: Fs.p26, fontWeight: FontWeight.w700, color: p.text)),
          ),
        ),
      ),
    );
  }
}
