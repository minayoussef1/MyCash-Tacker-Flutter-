import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/legal/legal.dart';
import '../core/theme/app_scope.dart';
import 'ios_list.dart';
import 'legal_screen.dart';
import '../core/theme/tokens.dart';
import 'kit.dart';

/// جسم خطوة الموافقة: ملخص قصير + الوثيقتين + مربع الموافقة.
/// بيستخدم في الأونبوردينج وفي شاشة الموافقة المستقلة (لو الإصدار اتغيّر).
class ConsentBody extends StatefulWidget {
  final ValueChanged<bool>? onChanged;
  final bool initial;
  const ConsentBody({super.key, this.onChanged, this.initial = false});

  @override
  State<ConsentBody> createState() => _ConsentBodyState();
}

class _ConsentBodyState extends State<ConsentBody> {
  late bool _ok = widget.initial;

  String _s(String ar, String en) => AppScope.of(context).tr.isAr ? ar : en;

  void _toggle() {
    HapticFeedback.selectionClick();
    setState(() => _ok = !_ok);
    widget.onChanged?.call(_ok);
  }

  @override
  Widget build(BuildContext context) {
    final a = AppScope.of(context);
    final p = a.pal;
    final acc = a.acc[0];

    Widget bullet(String text) => Padding(
          padding: const EdgeInsets.only(bottom: Sp.x10),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(CupertinoIcons.checkmark_circle_fill, size: 17, color: acc),
              const SizedBox(width: 9),
              Expanded(
                child: Text(text,
                    style: TextStyle(fontSize: Fs.bodyS, height: 1.55, color: p.text)),
              ),
            ],
          ),
        );

    Widget docRow(IconData icon, String label, VoidCallback onTap) => GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: Sp.x14, vertical: 13),
            child: Row(
              children: [
                Icon(icon, size: 18, color: acc),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(label,
                      style: TextStyle(
                          fontSize: Fs.p15_5, fontWeight: FontWeight.w600, color: p.text)),
                ),
                Icon(chevIconOf(context, start: false), size: 15, color: p.mut),
              ],
            ),
          ),
        );

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(_s('الخصوصية والشروط', 'Privacy and terms'),
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: Fs.p26, fontWeight: FontWeight.w800, color: p.text)),
        const SizedBox(height: 10),
        Text(
            _s('قبل ما تبدأ، دي أهم حاجات لازم تعرفها عن بياناتك',
                'Before you start, here is what matters about your data'),
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: Fs.p14_5, height: 1.6, color: p.mut)),
        const SizedBox(height: 20),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(Sp.x14, Sp.x14, Sp.x14, Sp.x6),
          decoration: BoxDecoration(
            color: iosSurfaceOf(p),
            borderRadius: BorderRadius.circular(cardRadiusOf(p)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              bullet(_s('بياناتك بتتخزن على جهازك، ومفيش سيرفر بتاعنا',
                  'Your data stays on your device. There is no server of ours')),
              bullet(_s('النسخة على درايف اختيارية ومشفّرة بكلمة سرك انت',
                  'Drive backup is optional and encrypted with your own password')),
              bullet(_s('الرسائل والصور والصوت بتتعالج على الجهاز بس',
                  'Messages, photos and voice are handled on the device only')),
              bullet(_s('مفيش إعلانات، ومفيش بيع أو مشاركة لبياناتك',
                  'No ads, and your data is never sold or shared')),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Container(
          decoration: BoxDecoration(
            color: iosSurfaceOf(p),
            borderRadius: BorderRadius.circular(cardRadiusOf(p)),
          ),
          child: Column(
            children: [
              docRow(CupertinoIcons.doc_text,
                  (legalPrivacyTitles[a.tr.lang] ?? legalPrivacyTitles['en'])!, () => openPrivacy(context)),
              Divider(height: 1, color: p.line),
              docRow(CupertinoIcons.doc_text,
                  (legalTermsTitles[a.tr.lang] ?? legalTermsTitles['en'])!, () => openTerms(context)),
            ],
          ),
        ),
        const SizedBox(height: 16),
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: _toggle,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  color: _ok ? acc : Colors.transparent,
                  borderRadius: BorderRadius.circular(7),
                  border: Border.all(color: _ok ? acc : p.mut, width: 1.6),
                ),
                child: _ok
                    ? const Icon(CupertinoIcons.checkmark_alt, size: 17, color: Colors.white)
                    : null,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                    _s('أوافقت على شروط الاستخدام وسياسة الخصوصية',
                        'I agree to the Terms of Use and the Privacy Policy'),
                    style: TextStyle(fontSize: Fs.bodyS, height: 1.5, color: p.text)),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// شاشة موافقة مستقلة: بتظهر للمستخدم القديم لو إصدار الوثائق اتغيّر.
class ConsentScreen extends StatefulWidget {
  final Future<void> Function() onAgreed;
  const ConsentScreen({super.key, required this.onAgreed});

  @override
  State<ConsentScreen> createState() => _ConsentScreenState();
}

class _ConsentScreenState extends State<ConsentScreen> {
  bool _ok = false;

  @override
  Widget build(BuildContext context) {
    final a = AppScope.of(context);
    final p = a.pal;
    final acc = a.acc[0];
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(Sp.x24),
          // (310) P2-16: المحتوى من فوق والزرار تحته على طول، مش فراغ في النص
          // وزرار بعيد في آخر الشاشة.
          child: SingleChildScrollView(
            child: Column(
              children: [
                ConsentBody(onChanged: (v) => setState(() => _ok = v)),
                const SizedBox(height: Sp.x16),
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  // (322) CupertinoButton بدل FilledButton — نفس الشكل
                  child: CupertinoButton(
                    padding: EdgeInsets.zero,
                    onPressed: _ok
                        ? () async {
                            await Legal.accept();
                            await widget.onAgreed();
                          }
                        : null,
                    child: Container(
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: _ok ? acc : p.mut.withValues(alpha: .35),
                        borderRadius: BorderRadius.circular(26),
                      ),
                      child: Text(a.tr.isAr ? 'أوافق' : 'I agree',
                          style: TextStyle(
                              fontSize: Fs.title,
                              fontWeight: FontWeight.w700,
                              color: _ok ? Colors.white : p.text.withValues(alpha: .38))),
                    ),
                  ),
                ),
                const SizedBox(height: Sp.x8),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
