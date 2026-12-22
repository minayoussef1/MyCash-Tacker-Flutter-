import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/state/app_state.dart';
import '../core/theme/app_scope.dart';
import '../core/theme/palette.dart';
import '../core/theme/tokens.dart';
import 'app_icons.dart';
import 'ios_list.dart';
import 'sms_review_screen.dart';

/// جولة أول مرة: ٤ خطوات زي النسخة القديمة. بتتفتح لوحدها أول مرة،
/// وفيها صف في الإعدادات لو حبّ يشوفها تاني.
Future<void> showTour(BuildContext context) => Navigator.of(context).push<void>(
      PageRouteBuilder<void>(
        opaque: false,
        pageBuilder: (c, a, s) => const TourScreen(),
        transitionsBuilder: (c, a, s, child) => FadeTransition(opacity: a, child: child),
      ),
    );

class TourScreen extends ConsumerStatefulWidget {
  const TourScreen({super.key});

  @override
  ConsumerState<TourScreen> createState() => _TourScreenState();
}

class _TourScreenState extends ConsumerState<TourScreen> {
  int _i = 0;

  static const _steps = <(String, String, String)>[
    ('👋', 'tour_1_t', 'tour_1_b'),
    ('⚡', 'tour_2_t', 'tour_2_b'),
    ('🎯', 'tour_3_t', 'tour_3_b'),
    ('🤝', 'tour_4_t', 'tour_4_b'),
  ];

  void _done() {
    final n = ref.read(appProvider.notifier);
    n.setRest('tourDone', true);
    final first = ref.read(appProvider).rest['smsIntro'] != true;
    Navigator.of(context).pop();
    // (527) سؤال واحد بعد الجولة عن رسايل البنك — مرة واحدة في العمر.
    if (first) {
      n.setRest('smsIntro', true);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        Navigator.of(context).push(MaterialPageRoute<void>(
            builder: (_) => const SmsReviewScreen()));
      });
    }
  }

  void _next() {
    if (_i >= _steps.length - 1) {
      _done();
      return;
    }
    setState(() => _i++);
  }

  @override
  Widget build(BuildContext context) {
    final a = AppScope.of(context);
    final t = a.tr.t;
    final p = a.pal;
    final step = _steps[_i];
    final last = _i == _steps.length - 1;

    return Material(
      color: Colors.black.withValues(alpha: .58),
      child: SafeArea(
        child: Column(
          children: [
            Align(
              alignment: AlignmentDirectional.topEnd,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(Sp.x8, Sp.x8, Sp.x8, 0),
                // (322) مفيش زرار مادة: نفس اللمسة على نفس النص، بـPressScale
                child: PressDim(
                  onTap: _done,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: Sp.x8, vertical: Sp.x6),
                    child: Text(t('tour_skip'),
                        style: const TextStyle(color: Colors.white70, fontSize: Fs.body)),
                  ),
                ),
              ),
            ),
            const Spacer(),
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 22),
              padding: const EdgeInsets.fromLTRB(22, 26, 22, 22),
              decoration: BoxDecoration(
                color: p.panel,
                borderRadius: BorderRadius.circular(28),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(iconOfEmojiOr(step.$1, CupertinoIcons.sparkles),
                      size: Fs.p62, color: a.acc[0]),
                  const SizedBox(height: 10),
                  Text(
                    t(step.$2),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        fontSize: Fs.p21, fontWeight: FontWeight.w800, color: p.text),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    t(step.$3),
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: Fs.body, height: 1.7, color: p.mut),
                  ),
                  const SizedBox(height: 18),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      for (int i = 0; i < _steps.length; i++)
                        AnimatedContainer(
                          duration: Mot.state,
                          margin: const EdgeInsets.symmetric(horizontal: Sp.x3),
                          width: i == _i ? 18 : 6,
                          height: 6,
                          decoration: BoxDecoration(
                            color: i == _i ? a.acc[0] : p.mut.withValues(alpha: .35),
                            borderRadius: BorderRadius.circular(3),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  PressDim(
                    onTap: _next,
                    child: Container(
                      height: 50,
                      width: double.infinity,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: accentFill(a.acc[0]),
                        borderRadius: BorderRadius.circular(Rd.xl),
                      ),
                      child: Text(
                        last ? t('tour_start') : t('tour_next'),
                        style: const TextStyle(
                            fontSize: Fs.bodyL, fontWeight: FontWeight.w700, color: Colors.white),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const Spacer(),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }
}
