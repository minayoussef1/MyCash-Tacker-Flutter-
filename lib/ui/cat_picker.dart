import 'package:flutter/cupertino.dart';
import 'cats_screen.dart';
import 'category_symbols.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/models/cats.dart';
import '../core/models/models.dart';
import '../core/state/app_state.dart';
import '../core/theme/app_scope.dart';
import 'app_icons.dart';
import 'flight.dart';
import '../core/theme/tokens.dart';

// (518) الألوان من `theme/tints.dart` — نفس مصدر cats.dart.
const _fallbackCategoryColor = kCatTintFallback;
Color catColorOf(String c) => catTintOf(c);

Color? _builtinCategoryColor(String id) {
  final value = kCatTints[id];
  return value == null || value == _fallbackCategoryColor ? null : Color(value);
}

/// عنصر واحد في أي قايمة اختيار.
class PickerItem {
  final String id, label, icon;
  final Color color;
  final IconData? categorySymbol;
  final Color? categoryColor;
  const PickerItem(
      {required this.id,
      required this.label,
      required this.icon,
      required this.color,
      this.categorySymbol,
      this.categoryColor});
}

/// قسم في القايمة: عنوان + عناصره.
class PickerSection {
  final String header;
  final List<PickerItem> items;
  const PickerSection(this.header, this.items);
}

/// (248) قايمة اختيار على طريقة iOS: عنوان، مربّع بحث، أقسام مجمّعة على شكل
/// كروت، كل صف فيه مربّع أيقونة ملوّن + الاسم + علامة صح على المختار.
/// البنود والمحافظ بيعدّوا من هنا، فالشكل واحد في الفورم كله.
class IosPickerSheet extends StatefulWidget {
  final String title, searchHint, resultsHeader, emptyText, current;
  final List<PickerSection> sections;
  final bool categoryStyle;
  final ValueChanged<String> onPick;

  /// (530) جوّه شيت كخطوة: الرأس (العنوان + سهم الرجوع) بيجي من الشيت نفسه،
  /// فالمنتقي ما يرسمش عنوان تاني فوقه.
  final bool showTitle;

  /// (292) اختياري: زرار تحت القايمة بيفتح إدارة التصنيفات.
  final String? manageLabel;
  final VoidCallback? onManage;
  const IosPickerSheet(
      {super.key,
      required this.title,
      required this.searchHint,
      required this.resultsHeader,
      required this.emptyText,
      required this.current,
      required this.sections,
      required this.onPick,
      this.categoryStyle = false,
      this.showTitle = true,
      this.manageLabel,
      this.onManage});

  @override
  State<IosPickerSheet> createState() => _IosPickerSheetState();
}

class _IosPickerSheetState extends State<IosPickerSheet> {
  final _q = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _q.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final a = AppScope.of(context);
    final p = a.pal;
    final q = _query.trim().toLowerCase();
    // البحث بيلف على كل الأقسام وبيحوّلهم لقسم واحد «النتايج»
    final hits = q.isEmpty
        ? const <PickerItem>[]
        : [
            for (final s in widget.sections)
              for (final it in s.items)
                if (it.label.toLowerCase().contains(q) ||
                    it.id.toLowerCase().contains(q))
                  it
          ];

    final sectionColor = widget.categoryStyle && p.brightness == Brightness.light
        ? categoryLightHeader
        : p.mut;
    Widget head(String s) => Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(16, 18, 16, 7),
          child: Text(s,
              style: TextStyle(
                  fontSize: Fs.p12_5, fontWeight: FontWeight.w600, color: sectionColor)),
        );

    Widget group(List<PickerItem> items) => Container(
          margin: const EdgeInsets.symmetric(horizontal: Sp.x16),
          decoration: BoxDecoration(
            color: p.panel,
            borderRadius: BorderRadius.circular(Rd.l),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              for (var i = 0; i < items.length; i++) ...[
                if (i > 0)
                  Divider(
                      height: .5,
                      thickness: .5,
                      color: p.line,
                      indent: 60,
                      endIndent: 0),
                _row(items[i]),
              ],
            ],
          ),
        );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.showTitle) ...[
          Center(
            child: Text(widget.title,
                style: TextStyle(
                    fontSize: Fs.title,
                    fontWeight: FontWeight.w800,
                    color: p.text)),
          ),
          const SizedBox(height: 12),
        ],
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: Sp.x16),
          child: Container(
            height: 36,
            decoration: BoxDecoration(
              color: p.inp,
              borderRadius: BorderRadius.circular(Rd.s),
            ),
            child: Row(
              children: [
                const SizedBox(width: 8),
                Icon(CupertinoIcons.search, size: 16, color: p.mut),
                const SizedBox(width: 6),
                Expanded(
                  child: TextField(
                    controller: _q,
                    onChanged: (v) => setState(() => _query = v),
                    style: TextStyle(fontSize: Fs.body, color: p.text),
                    cursorColor: a.acc[0],
                    textAlignVertical: TextAlignVertical.center,
                    decoration: InputDecoration(
                      isDense: true,
                      border: InputBorder.none,
                      hintText: widget.searchHint,
                      hintStyle: TextStyle(fontSize: Fs.body, color: p.mut),
                      contentPadding: const EdgeInsets.symmetric(vertical: 9),
                    ),
                  ),
                ),
                if (_query.isNotEmpty)
                  GestureDetector(
                    onTap: () {
                      _q.clear();
                      setState(() => _query = '');
                    },
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: Sp.x10),
                      child: Icon(CupertinoIcons.clear_circled_solid,
                          size: 16, color: p.mut),
                    ),
                  )
                else
                  const SizedBox(width: 10),
              ],
            ),
          ),
        ),
        // (258) إصلاح: الشيت كله جوّه SingleChildScrollView، فأي Expanded هنا
        // بياخد ارتفاع صفر وبيطلع فاضي تمامًا. القايمة بقت shrinkWrap والشيت
        // نفسه هو اللي بيسكرول.
        ListView(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          padding: const EdgeInsets.only(bottom: Sp.x24),
          children: q.isNotEmpty
              ? [
                  head(widget.resultsHeader),
                  if (hits.isEmpty)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(Sp.x16, Sp.x24, Sp.x16, 0),
                      child: Text(widget.emptyText,
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: Fs.sub, color: p.mut)),
                    )
                  else
                    group(hits),
                ]
              : [
                  for (final s in widget.sections) ...[
                    if (s.header.isNotEmpty) head(s.header),
                    group(s.items),
                  ],
                  if (widget.onManage != null && q.isEmpty) ...[
                    const SizedBox(height: 14),
                    Center(
                      child: GestureDetector(
                        onTap: widget.onManage,
                        child: Text(widget.manageLabel ?? '',
                            style: TextStyle(
                                fontSize: Fs.sub,
                                fontWeight: FontWeight.w700,
                                color: a.acc[0])),
                      ),
                    ),
                  ],
                ],
        ),
      ],
    );
  }

  Widget _row(PickerItem it) {
    final a = AppScope.of(context);
    final p = a.pal;
    final sel = it.id == widget.current;
    final categoryStyle = widget.categoryStyle;
    final chipFill = categoryStyle
        ? categoryChipFill(it.categoryColor, a.acc[0])
        : it.color.withValues(alpha: .18);
    BuildContext? iconCtx;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      // (258) بنمسك مكان الأيقونة قبل ما الشيت يقفل — أيقونة التصنيف
      // بتطير من هنا لخانتها في الشاشة
      onTap: () {
        final box = iconCtx?.findRenderObject() as RenderBox?;
        if (box != null && box.hasSize) {
          lastPickRect = box.localToGlobal(Offset.zero) & box.size;
          lastPickColor = categoryStyle ? chipFill : it.color;
          lastPickIcon = it.icon;
        }
        widget.onPick(it.id);
      },
      child: SizedBox(
        height: 48,
        child: Row(
          children: [
            SizedBox.square(
              dimension: pickerChipSize,
              child: Center(child: Builder(builder: (ic) {
                iconCtx = ic;
                if (categoryStyle) {
                  return CategoryChip(
                    symbol: it.categorySymbol,
                    emoji: it.icon,
                    fill: chipFill,
                    size: pickerChipSize,
                    radius: pickerChipRadius,
                    glyphSize: pickerChipGlyph,
                  );
                }
                return Container(
                  width: pickerChipSize,
                  height: pickerChipSize,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: chipFill,
                    borderRadius: BorderRadius.circular(pickerChipRadius),
                  ),
                  child: Icon(iconOfEmojiOr(it.icon, CupertinoIcons.tag_fill),
                      size: pickerChipGlyph, color: Colors.white),
                );
              })),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(it.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                      fontSize: Fs.bodyL,
                      fontWeight: FontWeight.w500,
                      color: p.text)),
            ),
            if (sel)
              Icon(CupertinoIcons.checkmark_alt, size: 18, color: a.acc[0]),
            const SizedBox(width: 14),
          ],
        ),
      ),
    );
  }
}

/// آخر بنود استخدمها من نفس النوع، الأحدث الأول، من غير تكرار.
List<String> _recentsOf(AppData d, bool income) {
  final want = income ? 'income' : 'expense';
  final list = [...d.tx]..sort((a, b) => b.t.compareTo(a.t));
  final out = <String>[];
  for (final x in list) {
    if (x.type != want || x.cat.isEmpty) continue;
    if (out.contains(x.cat)) continue;
    out.add(x.cat);
    if (out.length == 3) break;
  }
  return out;
}

PickerItem _catItem(String id) {
  for (final custom in userCats) {
    if (custom.name == id) {
      final fill = explicitCategoryColor(custom.color);
      return PickerItem(
        id: id,
        label: catLabel(id),
        icon: custom.icon,
        color: fill ?? catColorOf(id),
        categoryColor: fill,
      );
    }
  }
  return PickerItem(
    id: id,
    label: catLabel(id),
    icon: catIcon(id),
    color: catColorOf(id),
    categorySymbol: builtinCategorySymbols[id],
    categoryColor: _builtinCategoryColor(id),
  );
}

/// منتقي البند: «الأخيرة» من سجله، وبعدها نوع العملية اللي بيضيفها، وبعده التاني.
class CatPickerSheet extends ConsumerWidget {
  final String current;
  final bool income;
  final ValueChanged<String> onPick;

  /// (530) الخطوة جوّه شيت الإضافة: الرأس في الشيت، والقفل عن طريقه.
  final bool inStep;
  final VoidCallback? onClose;
  const CatPickerSheet(
      {super.key,
      required this.current,
      required this.income,
      required this.onPick,
      this.inStep = false,
      this.onClose});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppScope.of(context).tr.t;
    final d = ref.watch(appProvider);
    final exp = [for (final c in kExpenseCats) c.$2];
    final inc = [for (final c in kIncomeCats) c.$2];
    final first = income ? inc : exp;
    final second = income ? exp : inc;
    final rec = _recentsOf(d, income);
    final kind = income ? 'income' : 'expense';
    // (530) قاعدة مينا: أي بند يظهر مرة واحدة على الشاشة. اللي في «الأخيرة»
    // بيتشال من القوايم اللي تحتها، فمفيش فئة مكرّرة ولا علامتين صح.
    final inRec = rec.toSet();
    final mine = [
      for (final c in userCats)
        if ((c.type.isEmpty || c.type == kind) && !inRec.contains(c.name))
          c.name
    ];
    final firstList = [for (final c in first) if (!inRec.contains(c)) c];
    final secondList = [for (final c in second) if (!inRec.contains(c)) c];
    return IosPickerSheet(
      title: t('category'),
      showTitle: !inStep,
      categoryStyle: true,
      searchHint: t('cat_search'),
      resultsHeader: t('cat_results'),
      emptyText: t('cat_none'),
      current: current,
      onPick: onPick,
      manageLabel: t('cat_manage_short'),
      onManage: () {
        if (onClose != null) {
          onClose!();
        } else {
          Navigator.of(context).pop();
        }
        openCats(context);
      },
      sections: [
        if (mine.isNotEmpty)
          PickerSection(t('cat_mine'), [for (final c in mine) _catItem(c)]),
        if (rec.isNotEmpty)
          PickerSection(t('cat_recent'), [for (final c in rec) _catItem(c)]),
        if (firstList.isNotEmpty)
          PickerSection(t(income ? 'type_income' : 'type_expense'),
              [for (final c in firstList) _catItem(c)]),
        if (secondList.isNotEmpty)
          PickerSection(t(income ? 'type_expense' : 'type_income'),
              [for (final c in secondList) _catItem(c)]),
      ],
    );
  }
}

/// منتقي المحفظة — نفس القايمة بالظبط، بأيقونة المحفظة واسمها.
class WalletPickerSheet extends ConsumerWidget {
  final List<Wallet> wallets;
  final String? current;
  final ValueChanged<String> onPick;
  const WalletPickerSheet(
      {super.key,
      required this.wallets,
      required this.current,
      required this.onPick});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final a = AppScope.of(context);
    final t = a.tr.t;
    return IosPickerSheet(
      title: t('wallet'),
      searchHint: t('wal_search'),
      resultsHeader: t('cat_results'),
      emptyText: t('wal_none'),
      current: current ?? '',
      onPick: onPick,
      sections: [
        // قسم واحد بس، فمفيش عنوان — عنوان الشيت نفسه «محفظة»
        PickerSection('', [
          for (final w in wallets)
            PickerItem(
                id: w.id,
                label: walletLabel(w.name),
                icon: w.ico,
                color: a.acc[0]),
        ]),
      ],
    );
  }
}
