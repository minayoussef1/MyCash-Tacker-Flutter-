import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:speech_to_text/speech_recognition_result.dart';
import 'package:speech_to_text/speech_to_text.dart';

import '../core/logic/plan_logic.dart';
import '../core/logic/voice_logic.dart';
import '../core/models/cats.dart';
import '../core/models/models.dart';
import '../core/state/app_state.dart';
import '../core/theme/app_scope.dart';
import '../core/theme/palette.dart';
import '../core/util/format.dart';
import 'add_screen.dart';
import 'stack_menu.dart';
import 'widgets.dart';

/// اختيار طريقة الإضافة (زي الدوك القديم): صوتي أو يدوي
void showAddChooser(BuildContext context) {
  final a = AppScope.of(context);
  final t = a.tr.t;
  final p = a.pal;
  Widget tile(String icon, String label, VoidCallback f) => Expanded(
        child: GestureDetector(
          onTap: f,
          child: Container(
            height: 120,
            decoration: BoxDecoration(
              color: p.inp,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(icon, style: const TextStyle(fontSize: 38)),
                const SizedBox(height: 8),
                Text(label, style: TextStyle(fontWeight: FontWeight.w800, color: p.text)),
              ],
            ),
          ),
        ),
      );
  showAppSheet(
    context,
    Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          child: Text(t('chooser_title'),
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: p.text)),
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            tile('🎙️', t('chooser_voice'), () {
              Navigator.pop(context);
              showAppSheet(context, const VoiceSheet());
            }),
            const SizedBox(width: 12),
            tile('✍️', t('chooser_manual'), () {
              Navigator.pop(context);
              openAddScreen(context);
            }),
          ],
        ),
      ],
    ),
  );
}

/// تسجيل صوتي: بتتكلم، بيتحلل لعمليات، تراجعها وتعدّل التصنيف/المحفظة (وبيتعلّم منك) وتحفظ.
class VoiceSheet extends ConsumerStatefulWidget {
  const VoiceSheet({super.key});

  @override
  ConsumerState<VoiceSheet> createState() => _VoiceSheetState();
}

Map<String, dynamic>? _asMap(dynamic v) => v is Map ? Map<String, dynamic>.from(v) : null;

class _VoiceSheetState extends ConsumerState<VoiceSheet> {
  final SpeechToText _stt = SpeechToText();
  final _tc = TextEditingController();
  bool _ready = false, _listening = false, _walManual = false;
  String _err = '';
  String? _wOverride;
  VoiceResult? _res;

  @override
  void dispose() {
    try {
      _stt.cancel();
    } catch (_) {}
    _tc.dispose();
    super.dispose();
  }

  void _reparse() {
    final d = ref.read(appProvider);
    _res = parseVoice(_tc.text, d.wallets, d.settings.lang,
        learned: _asMap(d.rest['vlearn']), learnedW: _asMap(d.rest['vlearnW']));
    _wOverride = null;
    _walManual = false;
  }

  Future<void> _toggle() async {
    final a = AppScope.of(context);
    final t = a.tr.t;
    if (_listening) {
      try {
        await _stt.stop();
      } catch (_) {}
      if (mounted) setState(() => _listening = false);
      return;
    }
    // رد فعل فوري: بنلمس الشكل قبل أي await، عشان لو حصل تعليق في المحرّك
    // المستخدم يشوف إن الزرار اشتغل
    setState(() {
      _listening = true;
      _err = '';
    });
    try {
      if (!_ready) {
        _ready = await _stt
            .initialize(
              debugLogging: true,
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
            .timeout(const Duration(seconds: 8), onTimeout: () => false);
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
      // بنبعت اللغة على طول زي نسخة الـ HTML (vLang): ar-EG / en-US.
      // مش بنسأل locales() خالص — النداء ده في speech_to_text 7.0.0 ممكن
      // ما يرجعش أبدًا على أجهزة معينة (البثّ المرتّب مش بيرد، أو
      // checkRecognitionSupport بيرجع خطأ من غير ما يبعت نتيجة)، ووقتها
      // الزرار كان بيبقى ميّت تمامًا.
      final lang = ref.read(appProvider).settings.lang;
      final loc = lang == 'en' ? 'en-US' : 'ar-EG';
      if (!mounted) return;
      await _stt.listen(
        onResult: (SpeechRecognitionResult r) {
          if (!mounted) return;
          setState(() {
            _tc.text = r.recognizedWords;
            _reparse();
          });
          // حفظ تلقائي بدون تأكيد (من إعدادات ذاكرة الصوت)
          if (r.finalResult && ref.read(appProvider).rest['voiceAuto'] == true) {
            final res = _res;
            if (res != null && res.items.isNotEmpty && !res.items.any((x) => x.needsPerson)) {
              _save();
            }
          }
        },
        localeId: loc,
        listenFor: const Duration(seconds: 40),
        pauseFor: const Duration(seconds: 4),
        listenOptions: SpeechListenOptions(
          partialResults: true,
          cancelOnError: true,
          listenMode: ListenMode.dictation,
        ),
      );
    } catch (_) {
      if (mounted) {
        setState(() {
          _listening = false;
          _err = t('voice_unavailable');
        });
      }
    }
  }

  void _removeAt(int i) {
    final r = _res;
    if (r == null) return;
    setState(() {
      _res = VoiceResult([...r.items]..removeAt(i), r.w, r.dOff);
    });
  }

  void _editItem(int i) {
    final r = _res;
    if (r == null) return;
    final it = r.items[i];
    if (it.type == 'loan' || it.type == 'borrow') return;
    showAppSheet(
      context,
      _ItemEdit(
        item: it,
        onApply: (type, cat) {
          final items = [...r.items];
          items[i] = it.copyWith(type: type, cat: cat, manual: true);
          setState(() => _res = VoiceResult(items, r.w, r.dOff));
        },
      ),
    );
  }

  void _save() {
    final a = AppScope.of(context);
    final t = a.tr.t;
    final r = _res;
    if (r == null || r.items.isEmpty) return;
    final d = ref.read(appProvider);
    final n = ref.read(appProvider.notifier);
    final sm = ScaffoldMessenger.of(context);
    if (r.items.any((x) => x.needsPerson)) {
      sm.showSnackBar(SnackBar(content: Text(t('voice_need_person'))));
      return;
    }
    final last = d.rest['lastW'];
    final w = _wOverride ??
        r.w ??
        (d.wallets.any((x) => x.id == last)
            ? '$last'
            : (d.wallets.isEmpty ? null : d.wallets.first.id));
    final day = DateTime.now().add(Duration(days: r.dOff));
    final base = DateTime.now().millisecondsSinceEpoch;
    final txs = <Tx>[
      for (var i = 0; i < r.items.length; i++)
        Tx(
          id: '${base}v$i',
          type: r.items[i].type,
          cat: r.items[i].cat,
          amt: r.items[i].amt,
          note: r.items[i].note,
          date: isoDay(day),
          t: base + i,
          w: w,
        ),
    ];
    n.addTxs(txs);
    if (w != null) n.setRest('lastW', w);

    // ذاكرة الصوت: بنتعلّم من اللي عدّلته بإيدك
    final vl = _asMap(d.rest['vlearn']) ?? <String, dynamic>{};
    final vw = _asMap(d.rest['vlearnW']) ?? <String, dynamic>{};
    var learnedAny = false, learnedWal = false;
    for (final it in r.items) {
      if (it.type == 'loan' || it.type == 'borrow') continue;
      for (final word in learnableWords(it.note)) {
        if (it.manual) {
          vl[word] = {'cat': it.cat, 'type': it.type};
          learnedAny = true;
        }
        if (_walManual && w != null) {
          vw[word] = w;
          learnedWal = true;
        }
      }
    }
    if (learnedAny) n.setRest('vlearn', vl);
    if (learnedWal) n.setRest('vlearnW', vw);

    String? warn;
    for (final x in r.items) {
      warn ??= budgetWarning(ref.read(appProvider), a.tr, x.type, x.cat);
    }
    Navigator.pop(context);
    sm.showSnackBar(SnackBar(
        content: Text(warn ?? t('voice_saved').replaceFirst('{n}', '${txs.length}'))));
  }

  @override
  Widget build(BuildContext context) {
    final a = AppScope.of(context);
    final t = a.tr.t;
    final p = a.pal;
    final d = ref.watch(appProvider);
    final cur = d.settings.cur;
    final r = _res;
    final items = r?.items ?? const <VoiceItem>[];
    final curW = _wOverride ?? r?.w;
    String? wname;
    if (curW != null) {
      for (final w in d.wallets) {
        if (w.id == curW) wname = '${w.ico} ${walletLabel(w.name)}';
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          child: Text(t('voice_title'),
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: p.text)),
        ),
        const SizedBox(height: 14),
        Center(
          child: GestureDetector(
            onTap: _toggle,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              width: _listening ? 96 : 84,
              height: _listening ? 96 : 84,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                    colors: _listening ? const [Color(0xFFF43F5E), Color(0xFFFB7185)] : a.acc),
                boxShadow: _listening
                    ? [BoxShadow(color: const Color(0xFFF43F5E).withValues(alpha: .45), blurRadius: 28)]
                    : null,
              ),
              child: Icon(_listening ? Icons.stop_rounded : Icons.mic_rounded,
                  color: Colors.white, size: 40),
            ),
          ),
        ),
        const SizedBox(height: 10),
        Center(
          child: Text(
            _err.isNotEmpty ? _err : (_listening ? t('voice_listening') : t('voice_tap')),
            textAlign: TextAlign.center,
            style: TextStyle(color: _err.isNotEmpty ? Sem.exp : p.mut, fontSize: 13),
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _tc,
          minLines: 2,
          maxLines: 4,
          onChanged: (_) => setState(_reparse),
          style: TextStyle(color: p.text),
          decoration: InputDecoration(
            hintText: t('voice_text_hint'),
            hintStyle: TextStyle(color: p.mut, fontSize: 13),
            filled: true,
            fillColor: p.inp,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(color: p.line),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(color: p.line),
            ),
          ),
        ),
        const SizedBox(height: 10),
        if (_tc.text.trim().isNotEmpty && items.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Text(t('voice_none'),
                textAlign: TextAlign.center, style: TextStyle(color: p.mut, fontSize: 13)),
          ),
        if (items.isNotEmpty) ...[
          Row(
            children: [
              Text(t('voice_found').replaceFirst('{n}', '${items.length}'),
                  style: TextStyle(fontWeight: FontWeight.w700, color: p.mut)),
              const Spacer(),
              if (r!.dOff != 0)
                Text('📅 ${t(r.dOff == -1 ? 'voice_yesterday' : 'voice_2days')}  ',
                    style: TextStyle(fontSize: 12, color: p.mut)),
              if (wname != null) Text(wname, style: TextStyle(fontSize: 12, color: p.mut)),
            ],
          ),
          const SizedBox(height: 8),
          for (var i = 0; i < items.length; i++)
            GestureDetector(
              onTap: () => _editItem(i),
              child: Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: p.inp,
                  borderRadius: BorderRadius.circular(14),
                  border: items[i].needsPerson ? Border.all(color: Sem.exp) : null,
                ),
                child: Row(
                  children: [
                    Text(catIcon(items[i].cat), style: const TextStyle(fontSize: 22)),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                              items[i].needsPerson
                                  ? t('voice_need_person')
                                  : (items[i].note.isNotEmpty ? items[i].note : catLabel(items[i].cat)),
                              style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: items[i].needsPerson ? Sem.exp : p.text)),
                          Text('${t('type_${items[i].type}')} • ${catLabel(items[i].cat)}',
                              style: TextStyle(fontSize: 12, color: p.mut)),
                        ],
                      ),
                    ),
                    Text(
                      '${signOf(items[i].type) > 0 ? '+' : '-'}${fmtNum(items[i].amt)} $cur'.trim(),
                      style: TextStyle(
                          fontWeight: FontWeight.w800,
                          color: signOf(items[i].type) > 0 ? Sem.inc : Sem.exp),
                    ),
                    IconButton(
                      onPressed: () => _removeAt(i),
                      icon: Icon(Icons.close_rounded, size: 18, color: p.mut),
                    ),
                  ],
                ),
              ),
            ),
          if (d.wallets.length > 1) ...[
            const SizedBox(height: 4),
            Seg<String>(
              value: curW ?? '',
              onChanged: (v) => setState(() {
                _wOverride = v;
                _walManual = true;
              }),
              items: [for (final w in d.wallets) (w.id, '${w.ico} ${walletLabel(w.name)}')],
            ),
            const SizedBox(height: 10),
          ],
          const SizedBox(height: 4),
          GestureDetector(
            onTap: _save,
            child: Container(
              height: 50,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                gradient: LinearGradient(colors: a.acc),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Text(t('voice_save').replaceFirst('{n}', '${items.length}'),
                  style: const TextStyle(
                      color: Colors.white, fontWeight: FontWeight.w800, fontSize: 16)),
            ),
          ),
        ],
        const SizedBox(height: 12),
        Text(t('voice_examples'),
            style: TextStyle(fontSize: 11, color: p.mut, height: 1.7),
            textAlign: TextAlign.center),
      ],
    );
  }
}

/// تعديل عملية في المراجعة: النوع والتصنيف (بيتعلّم منها)
class _ItemEdit extends StatefulWidget {
  final VoiceItem item;
  final void Function(String type, String cat) onApply;
  const _ItemEdit({required this.item, required this.onApply});

  @override
  State<_ItemEdit> createState() => _ItemEditState();
}

class _ItemEditState extends State<_ItemEdit> {
  late String _type = widget.item.type == 'income' ? 'income' : 'expense';
  late String _cat = widget.item.cat;

  @override
  Widget build(BuildContext context) {
    final a = AppScope.of(context);
    final t = a.tr.t;
    final p = a.pal;
    final cats = _type == 'income' ? kIncomeCats : kExpenseCats;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          child: Text(widget.item.note.isNotEmpty ? widget.item.note : t('category'),
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: p.text)),
        ),
        const SizedBox(height: 14),
        Seg<String>(
          value: _type,
          onChanged: (v) => setState(() {
            _type = v;
            _cat = (v == 'income' ? kIncomeCats : kExpenseCats).first.$2;
          }),
          items: [('expense', t('type_expense')), ('income', t('type_income'))],
        ),
        const SizedBox(height: 12),
        Seg<String>(
          value: _cat,
          onChanged: (v) => setState(() => _cat = v),
          items: [for (final c in cats) (c.$2, '${c.$1} ${catLabel(c.$2)}')],
        ),
        const SizedBox(height: 16),
        GestureDetector(
          onTap: () {
            widget.onApply(_type, _cat);
            Navigator.pop(context);
          },
          child: Container(
            height: 48,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              gradient: LinearGradient(colors: a.acc),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Text(t('ok'),
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 16)),
          ),
        ),
        const SizedBox(height: 6),
        Center(child: Text(t('vm_learn_hint'), style: TextStyle(fontSize: 12, color: p.mut))),
      ],
    );
  }
}
