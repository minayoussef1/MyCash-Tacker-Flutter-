import 'package:flutter/cupertino.dart';
import '../core/i18n/names.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show MissingPluginException, PlatformException;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:speech_to_text/speech_to_text.dart';

import '../core/logic/voice_intent.dart';
import '../core/logic/voice_logic.dart';
import '../core/models/cats.dart';
import '../core/sms/bank_sms.dart';
import '../core/sms/sms_detect.dart';
import '../core/sms/sms_inbox.dart';
import '../core/state/app_state.dart';
import '../core/theme/app_scope.dart';
import '../core/theme/palette.dart';
import '../core/util/format.dart';
import 'stack_menu.dart';
import 'widgets.dart';

String smsStamp(DateTime d) {
  String two(int v) => v.toString().padLeft(2, '0');
  return d2a('${d.year}/${two(d.month)}/${two(d.day)} ${two(d.hour)}:${two(d.minute)}');
}

InputDecoration smsDec(AppScope a, String label) => InputDecoration(
      labelText: label,
      labelStyle: TextStyle(color: a.pal.mut),
      filled: true,
      fillColor: a.pal.inp,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: a.pal.line),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: a.pal.line),
      ),
    );

Map<String, dynamic>? _asMap(dynamic v) =>
    v is Map ? Map<String, dynamic>.from(v) : null;

/// "دي كانت إيه؟" لحركة جاية من رسالة.
void showSmsReview(BuildContext c, BankSms b) =>
    showAppSheet(c, SmsReviewSheet(item: b));

/// "أضيف الفاتورة دي؟" لفاتورة جاية من رسالة.
void showSmsBill(BuildContext c, SmsPending it) =>
    showAppSheet(c, SmsBillSheet(item: it));

class SmsReviewSheet extends ConsumerStatefulWidget {
  final BankSms item;
  const SmsReviewSheet({super.key, required this.item});

  @override
  ConsumerState<SmsReviewSheet> createState() => _SmsReviewSheetState();
}

class _SmsReviewSheetState extends ConsumerState<SmsReviewSheet> {
  final SpeechToText _stt = SpeechToText();
  late final TextEditingController _amt;
  late final TextEditingController _note;
  String? _cat;
  bool _catErr = false;
  String? _w;
  bool _remember = true;
  bool _ready = false;
  bool _listening = false;
  String _err = '';

  @override
  void initState() {
    super.initState();
    final d = ref.read(appProvider);
    final b = widget.item;
    _amt = TextEditingController(text: b.total.toStringAsFixed(2));
    _note = TextEditingController();
    // مفيش تصنيف مبدئي: المستخدم هو اللي يختار.
    // المحفظة بتتختار من الرسالة: الحساب المربوط، وبعده المحفظة المربوطة بالمصدر.
    _w = SmsInbox.walletFor(d, b.account) ??
        SmsInbox.walletForSource(d, b.source);
  }

  @override
  void dispose() {
    try {
      _stt.cancel();
    } catch (_) {}
    _amt.dispose();
    _note.dispose();
    super.dispose();
  }

  /// نفس مايك التسجيل الصوتي: بنحوّل الكلام لتصنيف وملاحظة.
  /// المبلغ بيفضل اللي في الرسالة، عشان ما يتغيّرش بالغلط.
  Future<void> _listen() async {
    final t = AppScope.of(context).tr.t;
    if (_listening) {
      try {
        await _stt.stop();
      } catch (_) {}
      if (mounted) setState(() => _listening = false);
      return;
    }
    setState(() {
      _listening = true;
      _err = '';
    });
    try {
      if (!_ready) {
        _ready = await _stt
            .initialize(
              // (260) نفس مايك الشيت الصوتي: من غير BLUETOOTH_CONNECT.
              options: [SpeechConfigOption('android', 'noBluetooth', true)],
              onError: (e) {
                if (mounted) {
                  setState(() {
                    _listening = false;
                    _err = e.errorMsg;
                  });
                }
              },
              onStatus: (s) {
                if ((s == 'done' || s == 'notListening') && mounted) {
                  setState(() => _listening = false);
                }
              },
            )
            // (260) كان 8 ثواني: طلب إذن المايك أول مرة بياخد أطول، فالشيت
            // كان بيقول مش شغال والإذن بيتقبل بعدها.
            .timeout(const Duration(seconds: 60), onTimeout: () => false);
      }
      if (!_ready) {
        if (mounted) {
          setState(() {
            _listening = false;
            _err = t('voice_unavailable');
          });
        }
        return;
      }
      final d = ref.read(appProvider);
      final loc = speechLocale(d.settings.lang);
      if (!mounted) return;
      if (_err.isNotEmpty) setState(() => _err = '');
      await _stt.listen(
        onResult: (r) {
          if (!mounted) return;
          final res = parseVoice(r.recognizedWords, d.wallets, d.settings.lang,
              learned: _asMap(d.rest['vlearn']),
              learnedW: _asMap(d.rest['vlearnW']));
          final cats = widget.item.isIn ? kIncomeCats : kExpenseCats;
          setState(() {
            if (res != null && res.items.isNotEmpty) {
              final it = res.items.first;
              if (cats.any((c) => c.$2 == it.cat)) _cat = it.cat;
              if (it.note.isNotEmpty) _note.text = it.note;
            }
            if (r.finalResult) _listening = false;
          });
        },
        localeId: loc,
      );
    } catch (e) {
      debugPrint('sms voice start failed: $e');
      if (mounted) {
        setState(() {
          _listening = false;
        });
        // (262) الخدمة جوه التطبيق مش ظاهرة: نافذة الصوت بتاعة النظام بدلها.
        if (e is PlatformException && e.code == 'recognizerNotAvailable') {
          _dialogMic();
        }
      }
    }
  }

  Future<void> _dialogMic() async {
    final a = AppScope.of(context);
    final t = a.tr.t;
    final d = ref.read(appProvider);
    try {
      final txt = await VoiceIntent.recognize(
          lang: speechLocale(d.settings.lang),
          prompt: t('voice_dialog_prompt'));
      if (!mounted || txt == null) return;
      final res = parseVoice(txt, d.wallets, d.settings.lang,
          learned: _asMap(d.rest['vlearn']), learnedW: _asMap(d.rest['vlearnW']));
      final cats = widget.item.isIn ? kIncomeCats : kExpenseCats;
      setState(() {
        if (res != null && res.items.isNotEmpty) {
          final it = res.items.first;
          if (cats.any((c) => c.$2 == it.cat)) _cat = it.cat;
          if (it.note.isNotEmpty) _note.text = it.note;
        }
      });
    } on PlatformException catch (e) {
      debugPrint('sms voice dialog failed: $e');
      if (mounted) {
        setState(() => _err =
            e.code == 'no_activity' ? t('voice_no_dialog') : t('voice_unavailable'));
      }
    } on MissingPluginException catch (e) {
      debugPrint('sms voice dialog bridge missing: $e');
      if (mounted) setState(() => _err = t('voice_unavailable'));
    }
  }

  void _save() {
    final amt = parseAmount(_amt.text);
    if (amt == null || amt <= 0) return;
    if (_cat == null) {
      setState(() => _catErr = true);
      return;
    }
    final b = widget.item;
    final n = ref.read(appProvider.notifier);
    final txt = _note.text.trim();
    final note = txt.isNotEmpty
        ? txt
        : (b.fee != null
            ? '${fmtNum(b.fee!)} ${AppScope.of(context).tr.t('sms_fee')}'
            : '');
    n.smsCommit(b.id, cat: _cat!, note: note, walletId: _w, amount: amt);
    if (_remember && _w != null && b.account != null) n.smsMap(b.account!, _w!);
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final a = AppScope.of(context);
    final t = a.tr.t;
    final p = a.pal;
    final d = ref.watch(appProvider);
    final b = widget.item;
    final cats = b.isIn ? kIncomeCats : kExpenseCats;
    final head = b.isIn
        ? '${t('sms_in')}${b.party == null ? '' : ' · ${b.party}'}'
        : '${t('sms_out')}${b.terminal == null ? '' : ' · ${b.terminal}'}';
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          child: Text(b.kind == 'atm' ? t('sms_atm_q') : t('sms_what'),
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: p.text)),
        ),
        const SizedBox(height: 6),
        Center(
          child: Text('$head · ${smsStamp(b.when)}',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12.5, color: p.mut)),
        ),
        if (!SmsRoute.sameCur(b.currency, d.settings.cur)) ...[
          const SizedBox(height: 4),
          Center(
            child: Text('${t('sms_cur_note')}: ${b.currency}',
                style: const TextStyle(
                    fontSize: 12.5, fontWeight: FontWeight.w700, color: Color(0xFFFF9500))),
          ),
        ],
        if (b.guess) ...[
          const SizedBox(height: 4),
          Center(
            child: Text(t('sms_look'),
                style: const TextStyle(
                    fontSize: 12.5, fontWeight: FontWeight.w700, color: Color(0xFFFF9500))),
          ),
        ],
        if (b.fee != null) ...[
          const SizedBox(height: 4),
          Center(
            child: Text('${fmtNum(b.amount)} + ${fmtNum(b.fee!)} ${t('sms_fee')}',
                style: TextStyle(fontSize: 12, color: p.mut)),
          ),
        ],
        if (b.balance != null) ...[
          const SizedBox(height: 4),
          Center(
            child: Text('${t('sms_bal')} ${fmtNum(b.balance!)} ${d.settings.cur}',
                style: TextStyle(fontSize: 12, color: p.mut)),
          ),
        ],
        const SizedBox(height: 14),
        TextField(
          controller: _amt,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: p.text),
          decoration: smsDec(a, t('sms_amount')),
        ),
        const SizedBox(height: 14),
        Text(t('sms_cat'), style: TextStyle(fontWeight: FontWeight.w700, color: p.mut)),
        const SizedBox(height: 8),
        Seg<String>(
          value: _cat ?? '',
          onChanged: (v) => setState(() {
            _cat = v;
            _catErr = false;
          }),
          items: [for (final c in cats) (c.$2, '${c.$1} ${catLabel(c.$2)}')],
        ),
        if (_catErr) ...[
          const SizedBox(height: 6),
          Text(t('sms_pick_cat_first'),
              style: TextStyle(fontSize: 12, color: Sem.exp)),
        ],
        const SizedBox(height: 14),
        if (d.wallets.isNotEmpty) ...[
          Text(t('sms_wallet'),
              style: TextStyle(fontWeight: FontWeight.w700, color: p.mut)),
          const SizedBox(height: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              color: p.inp,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: p.line),
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                value: _w,
                hint: Text(t('sms_pick_wallet'),
                    style: TextStyle(color: p.mut, fontSize: 14)),
                isDense: true,
                isExpanded: true,
                dropdownColor: p.panel,
                style: TextStyle(color: p.text, fontSize: 15),
                items: [
                  for (final w in d.wallets)
                    DropdownMenuItem(
                        value: w.id,
                        child: Text('${w.ico} ${walletLabel(w.name)}')),
                ],
                onChanged: (v) => setState(() => _w = v),
              ),
            ),
          ),
          if (b.account != null) ...[
            const SizedBox(height: 6),
            GestureDetector(
              onTap: () => setState(() => _remember = !_remember),
              child: Row(
                children: [
                  Icon(
                      _remember
                          ? CupertinoIcons.checkmark_square_fill
                          : CupertinoIcons.square,
                      size: 20,
                      color: _remember ? a.acc[0] : p.mut),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text('${t('sms_remember')} ${b.account}',
                        style: TextStyle(fontSize: 12, color: p.mut)),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 12),
        ],
        TextField(
          controller: _note,
          style: TextStyle(color: p.text),
          decoration: smsDec(a, t('sms_note')),
        ),
        const SizedBox(height: 8),
        GestureDetector(
          onTap: _listen,
          child: Container(
            height: 46,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: _listening ? a.acc[0] : p.inp,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: p.line),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(_listening ? CupertinoIcons.stop : CupertinoIcons.mic,
                    size: 18, color: _listening ? Colors.white : p.text),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                      _listening ? t('voice_listening') : t('sms_voice'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: _listening ? Colors.white : p.text)),
                ),
              ],
            ),
          ),
        ),
        if (_err.isNotEmpty) ...[
          const SizedBox(height: 6),
          Text(_err, style: TextStyle(fontSize: 11.5, color: Sem.exp)),
        ],
        const SizedBox(height: 14),
        GestureDetector(
          onTap: _save,
          child: Container(
            height: 52,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: a.acc[0],
              borderRadius: BorderRadius.circular(14),
            ),
            child: Text(t('sms_save'),
                style: const TextStyle(
                    fontWeight: FontWeight.w800, fontSize: 16, color: Colors.white)),
          ),
        ),
        const SizedBox(height: 4),
        TextButton(
          onPressed: () {
            ref.read(appProvider.notifier).smsDismiss(b.id);
            Navigator.pop(context);
          },
          child: Text(t('sms_skip'), style: TextStyle(color: p.mut)),
        ),
      ],
    );
  }
}

/// تأكيد فاتورة: "أضيف الفاتورة دي؟" — مفيش حاجة بتتسجل لوحدها.
class SmsBillSheet extends ConsumerWidget {
  final SmsPending item;
  const SmsBillSheet({super.key, required this.item});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final a = AppScope.of(context);
    final t = a.tr.t;
    final p = a.pal;
    final b = item.bill!;
    final cur = ref.watch(appProvider).settings.cur;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          child: Text(t('sms_bill_q'),
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: p.text)),
        ),
        const SizedBox(height: 10),
        Center(
          child: Text('${b.title} · ${b.line}',
              style: TextStyle(fontSize: 13, color: p.mut)),
        ),
        Center(
          child: Text('${fmtNum(b.amount)} $cur',
              style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800, color: p.text)),
        ),
        Center(
          child: Text('${t('sms_bill_due')} ${smsStamp(b.due)}',
              style: TextStyle(fontSize: 12, color: p.mut)),
        ),
        const SizedBox(height: 16),
        GestureDetector(
          onTap: () {
            ref.read(appProvider.notifier).smsConfirmBill(item.pid);
            Navigator.pop(context);
          },
          child: Container(
            height: 52,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: a.acc[0],
              borderRadius: BorderRadius.circular(14),
            ),
            child: Text(t('sms_bill_add'),
                style: const TextStyle(
                    fontWeight: FontWeight.w800, fontSize: 16, color: Colors.white)),
          ),
        ),
        const SizedBox(height: 4),
        TextButton(
          onPressed: () {
            ref.read(appProvider.notifier).smsDismiss(item.pid);
            Navigator.pop(context);
          },
          child: Text(t('sms_skip'), style: TextStyle(color: p.mut)),
        ),
      ],
    );
  }
}
