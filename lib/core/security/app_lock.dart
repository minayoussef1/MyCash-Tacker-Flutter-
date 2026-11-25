import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:local_auth/local_auth.dart';

import '../models/models.dart';
import '../state/app_state.dart';
import '../theme/app_scope.dart';

/// وضع القفل للحساب الحالي: none | pin | bio
String lockMode(AppData d) => '${d.rest['lockMode'] ?? 'none'}';
bool lockOn(AppData d) => lockMode(d) != 'none';

String _hash(String pin, String salt) =>
    sha256.convert(utf8.encode('$salt:$pin')).toString();

void savePin(AppNotifier n, String pin) {
  final r = Random.secure();
  final salt = List.generate(16, (_) => r.nextInt(256).toRadixString(16).padLeft(2, '0')).join();
  n.setRest('pinS', salt);
  n.setRest('pinH', _hash(pin, salt));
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
Future<String?> askPin(BuildContext context, String title) {
  return showDialog<String>(
    context: context,
    builder: (c) => Dialog(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: PinPad(title: title, onComplete: (v) => Navigator.pop(c, v)),
      ),
    ),
  );
}

class PinPad extends StatefulWidget {
  final String title;
  final String? error;
  final ValueChanged<String> onComplete;
  const PinPad({super.key, required this.title, this.error, required this.onComplete});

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
    if (_v.length >= 4) return;
    setState(() => _v += k);
    if (_v.length == 4) {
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

    Widget kb(String k, {IconData? icon}) => Expanded(
          child: InkWell(
            borderRadius: BorderRadius.circular(40),
            onTap: () => _key(k),
            child: SizedBox(
              height: 62,
              child: Center(
                child: icon != null
                    ? Icon(icon, color: p.text)
                    : Text(k, style: TextStyle(fontSize: 26, fontWeight: FontWeight.w700, color: p.text)),
              ),
            ),
          ),
        );

    Widget line(List<Widget> c) => Row(children: c);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(widget.title,
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: p.text)),
        const SizedBox(height: 18),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (var i = 0; i < 4; i++)
              Container(
                margin: const EdgeInsets.symmetric(horizontal: 8),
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
        line([kb('1'), kb('2'), kb('3')]),
        line([kb('4'), kb('5'), kb('6')]),
        line([kb('7'), kb('8'), kb('9')]),
        line([const Expanded(child: SizedBox(height: 62)), kb('0'), kb('<', icon: Icons.backspace_outlined)]),
      ],
    );
  }
}

/// بوابة القفل: بتغلف الشاشة الرئيسية، وبتقفل لو القفل مفعّل
/// عند البداية، أو بعد أكتر من 30 ثانية في الخلفية (زي القديم).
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
      if (h != null && lockOn(ref.read(appProvider)) && DateTime.now().difference(h).inSeconds > 30) {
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
    final ok = await showDialog<bool>(
      context: c,
      builder: (d) => AlertDialog(
        content: Text(t('lock_forgot_msg')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(d, false), child: Text(t('lock_cancel'))),
          TextButton(onPressed: () => Navigator.pop(d, true), child: Text(t('lock_delete'))),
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
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.lock_rounded, size: 48, color: a.acc[0]),
                const SizedBox(height: 12),
                if (!bio)
                  PinPad(
                    title: t('lock_enter_pin'),
                    error: _err.isEmpty ? null : _err,
                    onComplete: (v) => _onPin(v, t('lock_wrong')),
                  ),
                if (bio) ...[
                  Text(t('lock_title'),
                      style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: p.text)),
                  const SizedBox(height: 16),
                  OutlinedButton.icon(
                    onPressed: _tryBio,
                    icon: const Icon(Icons.fingerprint),
                    label: Text(t('lock_bio_btn')),
                  ),
                  SizedBox(
                    height: 30,
                    child: Center(
                      child: Text(_err, style: const TextStyle(color: Color(0xFFE5484D))),
                    ),
                  ),
                ],
                TextButton(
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

void lockMsg(BuildContext c, String m) =>
    ScaffoldMessenger.of(c).showSnackBar(SnackBar(content: Text(m)));

/// إعداد PIN جديد (مرتين). بيرجع true لو اتحفظ.
Future<bool> setNewPin(BuildContext c, AppNotifier n, String Function(String) t) async {
  final p1 = await askPin(c, t('lock_new_pin'));
  if (p1 == null) return false;
  final p2 = await askPin(c, t('lock_repeat_pin'));
  if (p2 == null) return false;
  if (p1 != p2) {
    lockMsg(c, t('lock_mismatch'));
    return false;
  }
  savePin(n, p1);
  n.setRest('lockMode', 'pin');
  return true;
}

Future<void> chooseLock(BuildContext context, WidgetRef ref, String m) async {
  final t = AppScope.of(context).tr.t;
  final n = ref.read(appProvider.notifier);
  final cur = lockMode(ref.read(appProvider));
  if (m == cur) return;

  // أي تغيير من PIN لازم يتأكد بالـ PIN الأول
  if (cur == 'pin') {
    final pin = await askPin(context, t('lock_enter_pin'));
    if (pin == null) return;
    if (!checkPin(ref.read(appProvider), pin)) {
      lockMsg(context, t('lock_wrong'));
      return;
    }
  }
  // إلغاء القفل من البصمة لازم بصمة الأول
  if (cur == 'bio' && m == 'none') {
    final e = await bioAuth(t('lock_bio_reason'));
    if (e != null) {
      lockMsg(context, '${t('lock_bio_fail')} ($e)');
      return;
    }
  }

  if (m == 'none') {
    n.setRest('lockMode', 'none');
    n.setRest('pinH', null);
    n.setRest('pinS', null);
    return;
  }
  if (m == 'bio') {
    if (!await bioSupported()) {
      lockMsg(context, t('lock_bio_unsupported'));
      return;
    }
    final e = await bioAuth(t('lock_bio_reason'));
    if (e != null) {
      lockMsg(context, '${t('lock_bio_fail')} ($e)');
      return;
    }
    n.setRest('pinH', null);
    n.setRest('pinS', null);
    n.setRest('lockMode', 'bio');
    return;
  }
  await setNewPin(context, n, t);
}

