import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mycash/core/i18n/strings.dart';
import 'package:mycash/core/models/cats.dart';
import 'package:mycash/core/models/models.dart';
import 'package:mycash/core/state/app_state.dart';
import 'package:mycash/core/theme/app_scope.dart';
import 'package:mycash/core/theme/palette.dart';
import 'package:mycash/ui/cat_picker.dart';
import 'package:mycash/ui/app_icons.dart';
import 'package:mycash/ui/category_symbols.dart';

const _accent = Color(0xFF4F7CFF);
const _orange = Color(0xFFCE8509);

Widget _host(Widget screen) => ProviderScope(
      overrides: [
        appProvider.overrideWith((_) => AppNotifier(AppData.empty()))
      ],
      child: MaterialApp(
        builder: (_, child) => AppScope(
          pal: Pal.light,
          tr: const Tr('en'),
          acc: const [_accent, _accent],
          perf: Perf.high,
          child: child!,
        ),
        home: Scaffold(body: SingleChildScrollView(child: screen)),
      ),
    );

void main() {
  tearDown(() => applyUserCats(null));

  test('all built-in categories have explicit Cupertino symbols', () {
    for (final (_, id) in [...kExpenseCats, ...kIncomeCats]) {
      expect(builtinCategorySymbols.containsKey(id), isTrue, reason: id);
    }
    expect(builtinCategorySymbols['مرتب'], CupertinoIcons.briefcase_fill);
    expect(builtinCategorySymbols['شغل إضافي'], CupertinoIcons.desktopcomputer);
    expect(builtinCategorySymbols['هدية'], CupertinoIcons.gift_fill);
    expect(builtinCategorySymbols['أخرى'], CupertinoIcons.ellipsis);
  });

  test('chip fills meet their contrast target against white after quantizing',
      () {
    for (final item in [
      for (final colors in kAccents.values) ...colors,
      '#FFFFFF',
      '#F59E0B',
      '#94A3B8',
    ]) {
      final base = explicitCategoryColor(item)!;
      for (final fill in [
        categoryChipFill(base, _accent),
        categoryChipFill(null, base)
      ]) {
        expect(1.05 / (fill.computeLuminance() + .05), greaterThanOrEqualTo(3));
        if (1.05 / (base.computeLuminance() + .05) >= 3) expect(fill, base);
      }
    }
    expect(categoryChipFill(null, _accent), _accent);
    expect(categoryChipFill(explicitCategoryColor('F59E0B'), _accent), _orange);
    expect(categoryChipFill(explicitCategoryColor('94A3B8'), _accent),
        isNot(_accent));
  });

  testWidgets('the picker draws each custom category as its symbol, not its emoji',
      (t) async {
    const colored = CatDef(name: 'Project bonus', icon: '⭐', color: 'F59E0B');
    const uncolored = CatDef(name: 'Volunteer', icon: '🧩');
    applyUserCats([colored.toJson(), uncolored.toJson()]);
    await t.pumpWidget(
        _host(CatPickerSheet(current: 'مرتب', income: true, onPick: (_) {})));
    final amber = find.ancestor(
        of: find.byIcon(CupertinoIcons.star_fill), matching: find.byType(CategoryChip));
    final blue = find.ancestor(
        of: find.byIcon(iconOfEmojiOr('🧩', CupertinoIcons.tag_fill)),
        matching: find.byType(CategoryChip));
    expect(find.text('⭐'), findsNothing);
    expect(find.text('🧩'), findsNothing);
    expect(amber, findsOneWidget);
    expect(blue, findsOneWidget);
    expect(t.getSize(amber), const Size.square(pickerChipSize));
    expect(t.widget<CategoryChip>(amber).fill, _orange);
    expect(t.widget<CategoryChip>(blue).fill, _accent);
    expect(t.widget<CategoryChip>(amber).symbol, isNull);
    expect(t.widget<CategoryChip>(blue).symbol, isNull);
    expect(catIcon(colored.name), '⭐');
    expect(colored.toJson().containsKey('symbol'), isFalse);
    expect(CatDef.fromJson(colored.toJson()).icon, '⭐');
  });

  testWidgets('salary picker chip has a white briefcase on the accent',
      (t) async {
    await t.pumpWidget(
        _host(CatPickerSheet(current: 'مرتب', income: true, onPick: (_) {})));
    final icon = find.byIcon(CupertinoIcons.briefcase_fill);
    final chip = find.ancestor(of: icon, matching: find.byType(CategoryChip));
    expect(t.widget<Icon>(icon).color, Colors.white);
    expect(t.widget<CategoryChip>(chip).fill, _accent);
    expect(t.getSize(chip), const Size.square(pickerChipSize));
    final decoration = t
        .widget<DecoratedBox>(
            find.descendant(of: chip, matching: find.byType(DecoratedBox)))
        .decoration as BoxDecoration;
    expect(decoration.borderRadius,
        BorderRadius.circular(pickerChipRadius));
  });

  testWidgets('wallet picker draws the wallet as a symbol, not its emoji',
      (t) async {
    await t.pumpWidget(_host(WalletPickerSheet(
        wallets: const [Wallet(id: 'wallet', name: 'Wallet', ico: '💼')],
        current: 'wallet',
        onPick: (_) {})));
    expect(find.byType(CategoryChip), findsNothing);
    expect(find.text('💼'), findsNothing);
    expect(find.byIcon(CupertinoIcons.briefcase_fill), findsOneWidget);
  });
}
