import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'category_symbols.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/models/cats.dart';
import '../core/models/models.dart';
import '../core/state/app_state.dart';
import '../core/theme/app_scope.dart';
import '../core/theme/palette.dart';
import '../core/theme/tokens.dart';
import '../core/util/format.dart';
import 'cat_picker.dart';
import 'ios_list.dart';
import 'ios_nav_bar.dart';
import 'stack_menu.dart';
import 'widgets.dart';
import '../core/theme/sys.dart';

/// (292) تصنيفات المستخدم: إضافة وتعديل وحذف. المدمجة بتفضل زي ما هي،
/// واللي بيتحفظ في rest['cats'] هو اللي المستخدم عمله.
void openCats(BuildContext c) => Navigator.of(c)
    .push(MaterialPageRoute<void>(builder: (_) => const CatsScreen()));

/// (310) التصنيفات الجاهزة من غير تكرار الاسم (المصروف والدخل فيهم «أخرى»)
final List<(String, String)> _builtinOnce = () {
  final seen = <String>{};
  return [
    for (final c in [...kExpenseCats, ...kIncomeCats])
      if (seen.add(c.$2)) c
  ];
}();

class CatsScreen extends ConsumerStatefulWidget {
  const CatsScreen({super.key});

  @override
  ConsumerState<CatsScreen> createState() => _CatsScreenState();
}

class _CatsScreenState extends ConsumerState<CatsScreen> {
  /// (500) وضع التعديل: بيظهر زرار «تعديل» في الشريط، وفي الوضع ده كل صف
  /// بياخد دايرة حمرا للحذف ومقبض سحب للترتيب — نفس وضع التعديل في iOS.
  bool _editing = false;

  @override
  Widget build(BuildContext context) {
    final a = AppScope.of(context);
    final t = a.tr.t;
    final p = a.pal;
    final d = ref.watch(appProvider);
    final mine = userCats;
    return PageBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: IosNavPage(
          title: t('cat_manage'),
          actions: [
            // (500) زرار نصّي في الشريط زي iOS: «تعديل» / «تم». النص بياخد
            // خط التطبيق من الـDefaultTextStyle (زرار Cupertino بيقلبه لخط
            // النظام، وده بيكسر العربي في الهارنس).
            Semantics(
              button: true,
              child: PressHighlight(
                onTap: mine.isEmpty && !_editing
                    ? null
                    : () => setState(() => _editing = !_editing),
                child: SizedBox(
                  height: 50,
                  child: Padding(
                    padding:
                        const EdgeInsets.symmetric(horizontal: Sp.x12),
                    child: Center(
                      child: Text(
                        _editing ? t('edit_done') : t('edit'),
                        style: TextStyle(
                            fontSize: Fs.title,
                            fontWeight: FontWeight.w400,
                            color:
                                mine.isEmpty && !_editing ? p.mut : a.acc[0]),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
          padding: const EdgeInsets.fromLTRB(Sp.x14, Sp.x10, Sp.x14, Sp.x30),
          children: [
            // (500) عنوان القسم فوق قايمة المستخدم، و«تصنيف جديد» بقى آخر
            // صف جوه القسم — مش مجموعة لوحده فوق. ده مكان صف الإضافة في
            // iOS: آخر صف في القسم اللي بيضيف له.
            IosGroupHeader(title: t('cat_mine')),
            if (_editing)
              _editGroup(context, a, p, t, mine)
            else
              IosGroup(rows: [
                for (final c in mine)
                  IosRow(
                    // (363) نفس مصدر الرمز اللي الشيت بيستخدمه، ومفيش
                    // إيموجي مخزّن في القايمة.
                    icon: categorySymbolOf(c.name),
                    color: _colorOf(c),
                    label: catLabel(c.name),
                    value: _kindLabel(t, c.type),
                    showChevron: false,
                    onTap: () => _edit(context, c),
                  ),
                IosRow(
                  icon: CupertinoIcons.add_circled,
                  color: Sys.incomeLight,
                  label: t('cat_add'),
                  showChevron: false,
                  onTap: () => _edit(context, null),
                ),
              ]),
            // (359) الشرح بقى footer تحت القسم: 13pt، لون ثانوي، ومحاذاة
            // البداية — زي أي شرح قسم في iOS، مش كارت في وسط الشاشة.
            // (500) والقسم الفاضي شرحه «لسه مفيش تصنيفات» بدل الشرح العام.
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(
                  Sp.x14, Sp.x6, Sp.x14, Sp.x12),
              child: Text(mine.isEmpty ? t('cat_none_yet') : t('cat_manage_sub'),
                  textAlign: TextAlign.start,
                  style: TextStyle(fontSize: Fs.sub, color: p.mut, height: 1.6)),
            ),
            // (310) P2-05: عنوان مجموعة مش عنوان شاشة (كان بيسحب سهم رجوع)
            IosGroupHeader(title: t('cat_builtin')),
            IosCard(
              // (359) شبكة بأعمدة متساوية (٣) زي شبكات iOS: كل صف بيبدأ من
              // نفس المكان مهما كان عدد عناصره، بدل Wrap بيوسّط كل صف لوحده.
              child: LayoutBuilder(builder: (c2, cons) {
                const n = 3;
                final cellW = (cons.maxWidth - Sp.x8 * (n - 1)) / n;
                return Wrap(
                  spacing: Sp.x8,
                  runSpacing: Sp.x8,
                  children: [
                    // (310) P2-04: «أخرى» موجودة في المصروف والدخل — مرة واحدة
                    for (final c in _builtinOnce)
                      SizedBox(
                        width: cellW,
                        child: _presetChip(
                            a, p, catLabel(c.$2), categorySymbolOf(c.$2)),
                      ),
                  ],
                );
              }),
            ),
            _usage(context, d, p, t),
          ],
        ),
      ),
    );
  }

  /// (500) وضع التعديل: صف لكل فئة بدايرة حمرا للحذف على البداية، وأيقونة
  /// الفئة، والاسم، ومقبض سحب على الطرف التاني. صف «تصنيف جديد» بيختفي
  /// في الوضع ده، والسحب بيعيد ترتيب الفئات ويتحفظ.
  Widget _editGroup(BuildContext context, AppScope a, Pal p,
      String Function(String) t, List<CatDef> mine) {
    final n = ref.read(appProvider.notifier);
    final dark = p.brightness == Brightness.dark;
    final surface = dark ? const Color(0xFF1C1C1E) : Colors.white;
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(Rd.m),
      ),
      child: ReorderableListView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        buildDefaultDragHandles: false,
        padding: EdgeInsets.zero,
        itemCount: mine.length,
        onReorder: (from, to) {
          final list = [...mine];
          if (to > from) to -= 1;
          list.insert(to, list.removeAt(from));
          n.reorderCats(list);
        },
        itemBuilder: (c, i) {
          final cat = mine[i];
          return Container(
            key: ValueKey('cat|${cat.name}'),
            decoration: BoxDecoration(
              color: surface,
              border: i == 0
                  ? null
                  : Border(top: BorderSide(color: p.line, width: .5)),
            ),
            padding: const EdgeInsetsDirectional.only(
                start: Sp.x8, end: Sp.x10, top: 7.5, bottom: 7.5),
            child: Row(
              children: [
                CupertinoButton(
                  padding: EdgeInsets.zero,
                  minimumSize: const Size(44, 44),
                  pressedOpacity: .4,
                  onPressed: () => showAppSheet(
                      context, CatDeleteSheet(name: cat.name)),
                  child: const Icon(CupertinoIcons.minus_circle_fill,
                      size: 22, color: Sys.expenseLight),
                ),
                Container(
                  width: Ic.tile,
                  height: Ic.tile,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                      color: _colorOf(cat),
                      borderRadius: BorderRadius.circular(Rd.xs)),
                  child: Icon(categorySymbolOf(cat.name),
                      size: Ic.glyph, color: Colors.white),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(catLabel(cat.name),
                      style: TextStyle(
                          fontSize: Fs.body,
                          fontWeight: FontWeight.w500,
                          color: p.text)),
                ),
                ReorderableDragStartListener(
                  index: i,
                  child: Padding(
                    padding: const EdgeInsetsDirectional.only(start: Sp.x8),
                    child: Icon(CupertinoIcons.bars,
                        size: 20, color: p.mut),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  /// (359) نفس شكل شريحة التصنيف في شيت «عملية جديدة»: systemGray6 في الفاتح
  /// و#2C2C2E في الداكن، كبسولة، ونص في النص.
  Widget _presetChip(AppScope a, Pal p, String label,
      [IconData? symbol]) {
    final dark = p.brightness == Brightness.dark;
    return Container(
      height: 34,
      alignment: Alignment.center,
      padding: const EdgeInsets.symmetric(horizontal: Sp.x8),
      decoration: BoxDecoration(
        color: dark ? const Color(0xFF2C2C2E) : const Color(0xFFEFEFF4),
        borderRadius: BorderRadius.circular(Rd.pill),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        if (symbol != null) ...[
          Icon(symbol, size: 14, color: p.mut),
          const SizedBox(width: Sp.x6),
        ],
        Flexible(
          child: Text(label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                  fontSize: Fs.small,
                  color: dark ? Colors.white : const Color(0xFF1C1C1E))),
        ),
      ]),
    );
  }

  /// (292) لون التصنيف اللي المستخدم اختاره، وإلا لون المدمج، وإلا الرمادي.
  Color _colorOf(CatDef c) {
    final v = int.tryParse(c.color.replaceAll('#', ''), radix: 16);
    if (v != null) return Color(0xFF000000 | v);
    return catColorOf(c.name);
  }

  String _kindLabel(String Function(String) t, String type) => switch (type) {
        'expense' => t('type_expense'),
        'income' => t('type_income'),
        _ => t('cat_kind_both'),
      };

  Widget _usage(BuildContext _ctx, AppData d, Pal p, String Function(String) t) {
    final n = d.tx.length;
    // (311) P3-03: «بتتطبق على 0 حركة» مش جملة — السطر بيختفي وهو فاضي
    if (n == 0) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: Sp.x18),
      child: Text(
        t('cat_usage').replaceAll(
            '{n}',
            AppScope.of(_ctx).tr.isAr
                ? arCount(n, t('u_tx_one'), t('u_tx_two'), t('u_tx_few'),
                    t('u_tx_many'))
                : '${d2a(n)} ${n == 1 ? t('u_tx_one') : t('u_tx_few')}'),
        textAlign: TextAlign.center,
        style: TextStyle(fontSize: Fs.small, color: p.mut),
      ),
    );
  }

  void _edit(BuildContext context, CatDef? old) =>
      showAppSheet(context, CatEditSheet(original: old));
}

/// شيت الإضافة والتعديل: اسم، أيقونة، لون، نوع، وحذف لو الفئة موجودة.
class CatEditSheet extends ConsumerStatefulWidget {
  final CatDef? original;
  const CatEditSheet({super.key, this.original});

  @override
  ConsumerState<CatEditSheet> createState() => _CatEditSheetState();
}

class _CatEditSheetState extends ConsumerState<CatEditSheet> {
  late final TextEditingController _name =
      TextEditingController(text: widget.original?.name ?? '');
  /// (363) الرمز بقى تلقائي من الاسم، فالحقل مش بيتعرض ولا بيتغيّر. بنحفظ
  /// اللي كان موجود زي ما هو عشان الداتا القديمة تفضل تقرا.
  late final String _icon = widget.original?.icon ?? '';
  late String _color = widget.original?.color ?? '';
  late String _type = widget.original?.type ?? '';

  static const _colors = [
    '22C55E', '818CF8', 'F59E0B', 'EC4899', 'EF4444', '06B6D4',
    'A3E635', '94A3B8', '8B5CF6', '0EA5E9',
  ];

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final a = AppScope.of(context);
    final t = a.tr.t;
    final p = a.pal;
    final old = widget.original;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          child: Text(old == null ? t('cat_add') : t('cat_edit'),
              style: TextStyle(
                  fontSize: Fs.title, fontWeight: FontWeight.w800, color: p.text)),
        ),
        const SizedBox(height: Sp.x14),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: Sp.x16),
          child: Container(
            height: 40,
            padding: const EdgeInsets.symmetric(horizontal: Sp.x12),
            decoration: BoxDecoration(
              color: p.inp,
              borderRadius: BorderRadius.circular(Rd.s),
            ),
            child: Row(children: [
              Expanded(
                child: TextField(
                  controller: _name,
                  style: TextStyle(fontSize: Fs.body, color: p.text),
                  cursorColor: a.acc[0],
                  textAlignVertical: TextAlignVertical.center,
                  decoration: InputDecoration(
                    isDense: true,
                    border: InputBorder.none,
                    hintText: t('cat_name'),
                    hintStyle: TextStyle(fontSize: Fs.body, color: p.mut),
                  ),
                ),
              ),
            ]),
          ),
        ),
        const SizedBox(height: Sp.x14),
        _label(p, t('cat_color')),
        SizedBox(
          height: 40,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: Sp.x16),
            children: [
              for (final c in _colors)
                GestureDetector(
                  onTap: () => setState(() => _color = c),
                  child: Container(
                    width: 30,
                    height: 30,
                    margin: const EdgeInsetsDirectional.only(end: Sp.x8),
                    decoration: BoxDecoration(
                      color: Color(int.parse('FF$c', radix: 16)),
                      shape: BoxShape.circle,
                      border: Border.all(
                          color: _color == c ? p.text : Colors.transparent,
                          width: 2),
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: Sp.x14),
        _label(p, t('cat_kind')),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: Sp.x16),
          child: Seg<String>(
            value: _type,
            onChanged: (v) => setState(() => _type = v),
            items: [
              ('expense', t('type_expense')),
              ('income', t('type_income')),
              ('', t('cat_kind_both')),
            ],
          ),
        ),
        const SizedBox(height: Sp.x18),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: Sp.x16),
          child: PressDim(
            // (417) معطّل = لون باهت ومفيش استجابة.
            onTap: _canSave ? _save : null,
            child: Container(
              height: 46,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: _canSave
                    ? accentFill(a.acc[0])
                    : accentFill(a.acc[0]).withValues(alpha: .35),
                borderRadius: BorderRadius.circular(Rd.l),
              ),
              child: Text(t('save'),
                  style: const TextStyle(
                      fontSize: Fs.bodyL,
                      fontWeight: FontWeight.w800,
                      color: Colors.white)),
            ),
          ),
        ),
        // (417) سبب التعطيل تحت الخانة، بالنص الموجود أصلًا.
        if (!_canSave && _name.text.trim().isNotEmpty) ...[
          const SizedBox(height: Sp.x8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: Sp.x16),
            // (524) سبب التعطيل بيتحاذى مع حرف الخانة، مش في النص.
            child: Text(t('cat_name_taken'),
                style: TextStyle(fontSize: Fs.p11_5, color: p.mut)),
          ),
        ],
        if (old != null) ...[
          const SizedBox(height: Sp.x10),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: Sp.x16),
            child: PressDim(
              onTap: () {
                Navigator.pop(context);
                showAppSheet(context, CatDeleteSheet(name: old.name));
              },
              child: Container(
                height: 50,
                alignment: Alignment.center,
                child: Text(t('cat_del'),
                    style: const TextStyle(
                        fontSize: Fs.body, fontWeight: FontWeight.w700, color: Sys.expenseLight)),
              ),
            ),
          ),
        ],
        const SizedBox(height: Sp.x20),
      ],
    );
  }

  Widget _label(Pal p, String s) => Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(Sp.x16, 0, Sp.x16, Sp.x8),
        child: Text(s,
            style: TextStyle(
                fontSize: Fs.small, fontWeight: FontWeight.w600, color: p.mut)),
      );

  /// (417) اسم مكرر أو فاضي: زر الحفظ بيتعطّل، والسبب مكتوب تحت الخانة.
  bool get _canSave {
    final name = _name.text.trim();
    if (name.isEmpty) return false;
    return !userCats.any(
        (c) => c.name == name && c.name != (widget.original?.name ?? ''));
  }

  void _save() {
    final n = ref.read(appProvider.notifier);
    final name = _name.text.trim();
    if (name.isEmpty) return;
    final taken = userCats.any((c) =>
        c.name == name && c.name != (widget.original?.name ?? ''));
    // (417) الزر متعطّل أصلًا في الحالة دي؛ دي شبكة أمان.
    if (taken) return;
    final next = CatDef(name: name, icon: _icon, color: _color, type: _type);
    if (widget.original == null) {
      n.saveCat(next);
    } else {
      n.editCat(widget.original!.name, next);
    }
    Navigator.pop(context);
  }
}

/// حذف فئة: بيقول كام حركة عليها، وبيسأل الحركات تروح فين.
class CatDeleteSheet extends ConsumerStatefulWidget {
  final String name;
  const CatDeleteSheet({super.key, required this.name});

  @override
  ConsumerState<CatDeleteSheet> createState() => _CatDeleteSheetState();
}

class _CatDeleteSheetState extends ConsumerState<CatDeleteSheet> {
  String _moveTo = '';

  @override
  Widget build(BuildContext context) {
    final a = AppScope.of(context);
    final t = a.tr.t;
    final p = a.pal;
    final d = ref.watch(appProvider);
    final n = ref.read(appProvider.notifier);
    final used = d.tx.where((x) => x.cat == widget.name).length;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: Sp.x16),
          child: Text(
            t('cat_del_q')
                .replaceAll('{n}', catLabel(widget.name))
                .replaceAll('{c}', d2a(used)),
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: Fs.body, color: p.text, height: 1.6),
          ),
        ),
        const SizedBox(height: Sp.x16),
        IosGroup(rows: [
          IosRow(
            icon: CupertinoIcons.arrow_right_arrow_left,
            color: p.mut,
            label: t('cat_del_move'),
            value: _moveTo.isEmpty ? t('cat_del_none') : catLabel(_moveTo),
            showChevron: false,
            onTap: () => showAppSheet(
              context,
              CatPickerSheet(
                current: _moveTo,
                income: false,
                onPick: (c) {
                  Navigator.of(context).pop();
                  setState(() => _moveTo = c);
                },
              ),
            ),
          ),
        ]),
        const SizedBox(height: Sp.x16),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: Sp.x16),
          child: PressDim(
            onTap: () {
              n.deleteCat(widget.name, moveTo: _moveTo);
              Navigator.pop(context);
            },
            child: Container(
              height: 46,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: Sys.expenseLight,
                borderRadius: BorderRadius.circular(Rd.l),
              ),
              child: Text(t('cat_del_go'),
                  style: const TextStyle(
                      fontSize: Fs.bodyL,
                      fontWeight: FontWeight.w800,
                      color: Colors.white)),
            ),
          ),
        ),
        const SizedBox(height: Sp.x20),
      ],
    );
  }
}
