import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mycash/core/i18n/strings.dart';
import 'package:mycash/core/logic/finance.dart';
import 'package:mycash/core/models/models.dart';
import 'package:mycash/core/state/app_state.dart';
import 'package:mycash/core/theme/app_scope.dart';
import 'package:mycash/core/theme/palette.dart';
import 'package:mycash/ui/home_extras.dart';

void main() {
  testWidgets('Recent operations has 36 logical pixels of group spacing',
      (t) async {
    const precedingCard = ValueKey('preceding-card');
    await t.pumpWidget(MaterialApp(
      home: Scaffold(
        body: AppScope(
          pal: Pal.light,
          tr: const Tr('ar'),
          acc: const [Colors.blue, Colors.indigo],
          perf: Perf.high,
          child: Column(children: [
            const SizedBox(key: precedingCard, height: 70),
            HomeOps(
                title: 'آخر العمليات',
                allLabel: 'الكل',
                onAll: () {},
                rows: const SizedBox(height: 40)),
          ]),
        ),
      ),
    ));
    final title = find.text('آخر العمليات');
    final heading = find.ancestor(of: title, matching: find.byType(Row)).first;
    expect(
        t.getTopLeft(heading).dy -
            t.getBottomLeft(find.byKey(precedingCard)).dy,
        36.0);
  });
  testWidgets(
      'Quick Look keeps a single working Plan link and the separate tip',
      (t) async {
    const tr = Tr('ar');
    var opens = 0;
    await t.pumpWidget(ProviderScope(
      overrides: [
        appProvider.overrideWith((_) => AppNotifier(AppData.empty()))
      ],
      child: MaterialApp(
          home: Scaffold(
              body: AppScope(
        pal: Pal.light,
        tr: tr,
        acc: const [Colors.blue, Colors.indigo],
        perf: Perf.high,
        child: SingleChildScrollView(
            child: HomeQuickRows(
          per: periodOf(1, DateTime(2026, 12, 16)),
          L: const [],
          left: 15,
          hero: 0,
          s: sumsOf(const []),
          avail: 0,
          tithe: 0,
          onPlan: () => opens++,
        )),
      ))),
    ));
    final link = find.text(tr.t('plan_cta'));
    expect(link, findsOneWidget);
    expect(find.text('خطط شهرك'), findsNothing);
    expect(find.text(tr.t('tip_title')), findsOneWidget);
    await t.tap(link);
    await t.pump();
    expect(opens, 1);
  });
}
