import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'ios_list.dart';
import '../core/logic/home_prefs.dart';
import '../core/state/app_state.dart';
import '../core/theme/app_scope.dart';
import '../core/theme/css_color.dart';
import '../core/theme/palette.dart';

const kStkSwatches = [
  '#3b82f6', '#6366f1', '#10b981', '#06b6d4', '#f43f5e', '#f59e0b',
  '#8b5cf6', '#84cc16', '#0ea5e9', '#f472b6', '#14b8a6', '#111827'
];
const kHeroGrads = [
  'linear-gradient(135deg,#8a6cff,#2f6dff)',
  'linear-gradient(135deg,#10b981,#06b6d4)',
  'linear-gradient(135deg,#f43f5e,#fb7185)',
  'linear-gradient(135deg,#f59e0b,#f97316)',
  'linear-gradient(135deg,#0ea5e9,#22d3ee)',
  'linear-gradient(135deg,#84cc16,#22c55e)',
  'linear-gradient(135deg,#111827,#374151)',
  'linear-gradient(135deg,#ec4899,#8b5cf6)',
];
/// أجزاء الكارت اللي اتنفذت لحد دلوقتي (الباقي بيتضاف مع الديون والفواتير)
const kHeroParts = ['pill', 'wave'];

Future<void> showAppSheet(BuildContext context, Widget child) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        final p = AppScope.of(ctx).pal;
        return Padding(
          padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
          child: Container(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 22),
            decoration: BoxDecoration(
              color: p.panel,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // مقبض الورقة على طريقة iOS
                Container(
                  width: 36,
                  height: 5,
                  margin: const EdgeInsets.only(bottom: 14),
                  decoration: BoxDecoration(
                    color: p.mut.withValues(alpha: .35),
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
                Flexible(child: SingleChildScrollView(child: child)),
              ],
            ),
          ),
        );
      },
    );

class MenuRow {
  final String label;
  final IconData icon;
  final VoidCallback onTap;
  final bool red;
  const MenuRow(this.label, this.icon, this.onTap, {this.red = false});
}

/// null في القايمة = فاصل
Future<void> showMenuDialog(
    BuildContext context, Widget? preview, List<MenuRow?> rows) {
  return showDialog<void>(
    context: context,
    barrierColor: Colors.black54,
    builder: (ctx) {
      final p = AppScope.of(ctx).pal;
      return Center(
        child: Material(
          color: Colors.transparent,
          child: SizedBox(
            width: 300,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (preview != null) ...[
                  SizedBox(width: 210, height: 120, child: preview),
                  const SizedBox(height: 14),
                ],
                Container(
                  decoration: BoxDecoration(
                    color: p.panel,
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(color: p.line),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Column(
                    children: [
                      for (final r in rows)
                        if (r == null)
                          Divider(height: 1, color: p.line)
                        else
                          PressScale(
                            onTap: () {
                              Navigator.pop(ctx);
                              r.onTap();
                            },
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 18, vertical: 15),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Text(r.label,
                                        style: TextStyle(
                                            fontWeight: FontWeight.w600,
                                            color: r.red ? Sem.exp : p.text)),
                                  ),
                                  Icon(r.icon,
                                      size: 20, color: r.red ? Sem.exp : p.mut),
                                ],
                              ),
                            ),
                          ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
}

/// قايمة الضغط المطوّل على كارت في الستاك
void showCardMenu(
  BuildContext context,
  WidgetRef ref, {
  required int sid,
  required int idx,
  required String key,
  required String name,
  required Widget preview,
  VoidCallback? onEdit,
  required Map<String, String> swapOptions,
  required List<(String, String)> stackCards,
}) {
  final t = AppScope.of(context).tr.t;
  final n = ref.read(appProvider.notifier);
  showMenuDialog(context, preview, [
    if (onEdit != null) MenuRow('${t('menu_edit')} “$name”', CupertinoIcons.info_circle, onEdit),
    MenuRow('${t('menu_hide')} “$name”', CupertinoIcons.minus_circle,
        () => n.stkHide(sid, key)),
    MenuRow('${t('menu_swap')} “$name”', CupertinoIcons.arrow_left_right, () {
      showAppSheet(
        context,
        _PickList(
          title: t('swap_with'),
          empty: t('no_cards'),
          items: [for (final e in swapOptions.entries) (e.key, e.value)],
          onPick: (k) => n.stkSwap(sid, idx, k),
        ),
      );
    }),
    MenuRow(t('menu_color'), CupertinoIcons.paintbrush, () {
      showAppSheet(
        context,
        ColorPickSheet(
          title: t('menu_color'),
          swatches: kStkSwatches,
          gradient: false,
          onPick: (css) => n.stkSetColor(sid, key, css),
          onDefault: () => n.stkSetColor(sid, key, null),
        ),
      );
    }),
    null,
    MenuRow(t('menu_edit_stack'), CupertinoIcons.square_stack_3d_up, () {
      showAppSheet(
        context,
        _PickList(
          title: t('menu_edit_stack'),
          empty: t('stack_empty'),
          prefix: '⊖ ${t('menu_hide')} ',
          items: stackCards,
          onPick: (k) => n.stkHide(sid, k),
        ),
      );
    }),
    MenuRow(t('menu_reset_cards'), CupertinoIcons.arrow_counterclockwise, n.stkReset),
    null,
    MenuRow(t('menu_hide_stack'), CupertinoIcons.minus,
        () => n.stkHideMany(sid, [for (final c in stackCards) c.$1]),
        red: true),
  ]);
}

/// قايمة الضغط المطوّل على كارت الرصيد
void showHeroMenu(BuildContext context, WidgetRef ref) {
  final t = AppScope.of(context).tr.t;
  final n = ref.read(appProvider.notifier);
  showMenuDialog(context, null, [
    MenuRow(t('menu_color'), CupertinoIcons.paintbrush, () {
      showAppSheet(
        context,
        ColorPickSheet(
          title: t('menu_color'),
          swatches: kHeroGrads,
          gradient: true,
          onPick: n.heroSetCol,
          onDefault: () => n.heroSetCol(''),
        ),
      );
    }),
    MenuRow(t('menu_parts'), CupertinoIcons.square_stack_3d_up, () {
      showAppSheet(context, _HeroPartsSheet(title: t('menu_parts')));
    }),
    null,
    MenuRow(t('menu_reset_all'), CupertinoIcons.minus, n.heroReset, red: true),
  ]);
}

class _PickList extends StatelessWidget {
  final String title, empty;
  final String prefix;
  final List<(String, String)> items;
  final ValueChanged<String> onPick;
  const _PickList({
    required this.title,
    required this.empty,
    required this.items,
    required this.onPick,
    this.prefix = '',
  });

  @override
  Widget build(BuildContext context) {
    final a = AppScope.of(context);
    final p = a.pal;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          child: Text(title,
              style: TextStyle(
                  fontSize: 18, fontWeight: FontWeight.w800, color: p.text)),
        ),
        const SizedBox(height: 12),
        if (items.isEmpty)
          Padding(
            padding: const EdgeInsets.all(16),
            child: Text(empty,
                textAlign: TextAlign.center, style: TextStyle(color: p.mut)),
          ),
        for (final it in items)
          GestureDetector(
            onTap: () {
              Navigator.pop(context);
              onPick(it.$1);
            },
            child: Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
              decoration: BoxDecoration(
                color: p.inp,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: p.line),
              ),
              child: Text('$prefix${it.$2}',
                  style: TextStyle(fontWeight: FontWeight.w600, color: p.text)),
            ),
          ),
      ],
    );
  }
}

class _HeroPartsSheet extends ConsumerWidget {
  final String title;
  const _HeroPartsSheet({required this.title});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final a = AppScope.of(context);
    final p = a.pal;
    final prefs = HomePrefs.from(ref.watch(appProvider).rest);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          child: Text(title,
              style: TextStyle(
                  fontSize: 18, fontWeight: FontWeight.w800, color: p.text)),
        ),
        const SizedBox(height: 12),
        for (final k in kHeroParts)
          GestureDetector(
            onTap: () => ref.read(appProvider.notifier).heroToggle(k),
            child: Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
              decoration: BoxDecoration(
                color: p.inp,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: p.line),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(a.tr.t('part_$k'),
                        style: TextStyle(
                            fontWeight: FontWeight.w600, color: p.text)),
                  ),
                  Icon(
                    prefs.heroShows(k)
                        ? CupertinoIcons.checkmark_square_fill
                        : CupertinoIcons.square,
                    color: prefs.heroShows(k) ? a.acc[0] : p.mut,
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

/// ألوان جاهزة + لون مخصص (hex) + الافتراضي
class ColorPickSheet extends StatefulWidget {
  final String title;
  final List<String> swatches;
  final bool gradient;
  final ValueChanged<String> onPick;
  final VoidCallback onDefault;
  const ColorPickSheet({
    super.key,
    required this.title,
    required this.swatches,
    required this.gradient,
    required this.onPick,
    required this.onDefault,
  });

  @override
  State<ColorPickSheet> createState() => _ColorPickSheetState();
}

class _ColorPickSheetState extends State<ColorPickSheet> {
  final _c = TextEditingController();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  void _pick(String css) {
    Navigator.pop(context);
    widget.onPick(css);
  }

  @override
  Widget build(BuildContext context) {
    final a = AppScope.of(context);
    final p = a.pal;
    final t = a.tr.t;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          child: Text(widget.title,
              style: TextStyle(
                  fontSize: 18, fontWeight: FontWeight.w800, color: p.text)),
        ),
        const SizedBox(height: 14),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          alignment: WrapAlignment.center,
          children: [
            for (final s in widget.swatches)
              GestureDetector(
                onTap: () => _pick(s),
                child: Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white70, width: 2),
                    gradient: widget.gradient
                        ? LinearGradient(colors: parseCssGradient(s) ?? [Colors.grey, Colors.grey])
                        : null,
                    color: widget.gradient ? null : parseCssColor(s),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _c,
                style: TextStyle(color: p.text),
                decoration: InputDecoration(
                  hintText: t('custom_color'),
                  hintStyle: TextStyle(color: p.mut, fontSize: 13),
                  filled: true,
                  fillColor: p.inp,
                  isDense: true,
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
            ),
            const SizedBox(width: 8),
            GestureDetector(
              onTap: () {
                final h = normalizeHex(_c.text);
                if (h == null) return;
                _pick(widget.gradient ? cssGradientOf(h) : h);
              },
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  gradient: LinearGradient(colors: a.acc),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Text(t('apply'),
                    style: const TextStyle(
                        color: Colors.white, fontWeight: FontWeight.w700)),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        GestureDetector(
          onTap: () {
            Navigator.pop(context);
            widget.onDefault();
          },
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 13),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: p.inp,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: p.line),
            ),
            child: Text(t('default'),
                style: TextStyle(fontWeight: FontWeight.w700, color: p.text)),
          ),
        ),
      ],
    );
  }
}
