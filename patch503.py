import re
p = 'lib/ui/plan_screen.dart'
s = open(p).read()

old = "import 'commit_pages.dart';"
new = "import 'category_symbols.dart';\nimport 'cat_picker.dart' show catColorOf;\nimport 'commit_pages.dart';"
assert old in s
s = s.replace(old, new, 1)

old2 = """      body = Column(children: [
        for (final c in kExpenseCats)
          _BudgetRow(
            key: ValueKey('bud-${c.$2}'),
            icon: c.$1,
            cat: c.$2,
            spent: by[c.$2] ?? 0,
            limit: plan.budgets[c.$2],
            cur: cur,
          ),
      ]);"""
new2 = """      body = Column(children: [
        for (final c in kExpenseCats)
          _BudgetRow(
            key: ValueKey('bud-${c.$2}'),
            icon: c.$1,
            cat: c.$2,
            spent: by[c.$2] ?? 0,
            limit: plan.budgets[c.$2],
            cur: cur,
            daysLeft: daysLeftIn(per, DateTime.now()),
          ),
      ]);"""
assert old2 in s
s = s.replace(old2, new2, 1)

old3 = """  final String icon, cat, cur;
  final num spent;
  final num? limit;
  const _BudgetRow({
    super.key,
    required this.icon,
    required this.cat,
    required this.spent,
    required this.limit,
    required this.cur,
  });"""
new3 = """  final String icon, cat, cur;
  final num spent;
  final num? limit;

  /// (503) فاضل كام يوم في الشهر المالي — بيتكتب تحت اسم الفئة زي المرجع.
  final int daysLeft;
  const _BudgetRow({
    super.key,
    required this.icon,
    required this.cat,
    required this.spent,
    required this.limit,
    required this.cur,
    required this.daysLeft,
  });"""
assert old3 in s
s = s.replace(old3, new3, 1)

old4 = """    final lim = widget.limit;
    final r = (lim != null && lim > 0) ? widget.spent / lim : 0.0;
    return Container(
      margin: const EdgeInsets.only(bottom: Sp.x8),
      padding: const EdgeInsets.all(Sp.x12),
      decoration: BoxDecoration(
        color: iosSurfaceOf(p),
        borderRadius: BorderRadius.circular(cardRadiusLgOf(p)),
      ),
      child: Row(
        children: [
          Text(widget.icon, style: const TextStyle(fontSize: Fs.p22)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(catLabel(widget.cat),
                    style: TextStyle(fontWeight: FontWeight.w700, color: p.text)),
                Text(
                    '${a.tr.t('spent')} ${fmtNum(widget.spent)} ${widget.cur}${lim != null ? ' · ${(r * 100).round()}%' : ''}',
                    style: TextStyle(fontSize: Fs.small, color: p.mut)),
                if (lim != null) ...[
                  const SizedBox(height: 6),
                  _AnimatedBar(r.toDouble()),
                ],
              ],
            ),
          ),
          const SizedBox(width: 10),
          SizedBox(
            width: 100,
            child: IosField(
              controller: _c,
              focusNode: _f,
              textAlign: TextAlign.center,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              onSubmitted: (_) => _save(),
              style: TextStyle(color: p.text, fontWeight: FontWeight.w700),
              decoration: _dec(a, '', hint: a.tr.t('no_limit')),
            ),
          ),
        ],
      ),
    );"""
new4 = """    final lim = widget.limit;
    final hasLimit = lim != null && lim > 0;
    final r = hasLimit ? widget.spent / lim : 0.0;
    final over = hasLimit && widget.spent > lim;
    final t = a.tr.t;
    final tint = over ? const Color(0xFFEF4444) : const Color(0xFF22C55E);
    final sub = '${t('bud_monthly')} · '
        '${t('bud_days_left').replaceAll('{n}', d2a(widget.daysLeft))}';
    final field = SizedBox(
      width: 96,
      child: IosField(
        controller: _c,
        focusNode: _f,
        textAlign: TextAlign.center,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        onSubmitted: (_) => _save(),
        style: TextStyle(color: p.text, fontWeight: FontWeight.w700),
        decoration: _dec(a, '', hint: a.tr.t('no_limit')),
      ),
    );
    final footer = hasLimit
        ? t('bud_spent_of')
            .replaceAll('{a}', fmtNum(widget.spent))
            .replaceAll('{b}', fmtNum(lim))
            .replaceAll('{cur}', widget.cur)
        : '${t('spent')} ${fmtNum(widget.spent)} ${widget.cur}';
    return Container(
      margin: const EdgeInsets.only(bottom: Sp.x8),
      padding: const EdgeInsets.all(Sp.x12),
      decoration: BoxDecoration(
        color: iosSurfaceOf(p),
        borderRadius: BorderRadius.circular(cardRadiusLgOf(p)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              // (503) البادج: نفس شريحة الفئة الملوّنة اللي في الرئيسية
              // والسجل — مربّع ٤٠ بحواف ١٢٫٥ ورمز أبيض ١٩.
              Container(
                width: 40,
                height: 40,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: catColorOf(widget.cat),
                  borderRadius: BorderRadius.circular(12.5),
                ),
                child: Icon(categorySymbolOf(widget.cat),
                    size: 19, color: Colors.white),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(catLabel(widget.cat),
                        style: TextStyle(
                            fontSize: Fs.body,
                            fontWeight: FontWeight.w600,
                            color: p.text)),
                    const SizedBox(height: 2),
                    Text(sub,
                        style: TextStyle(fontSize: Fs.small, color: p.mut)),
                  ],
                ),
              ),
              if (hasLimit) ...[
                const SizedBox(width: 8),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: Sp.x8, vertical: 3),
                  decoration: BoxDecoration(
                    color: tint.withValues(alpha: .15),
                    borderRadius: BorderRadius.circular(Rd.pill),
                  ),
                  child: Text(over ? t('bud_over') : t('bud_on_track'),
                      style: TextStyle(
                          fontSize: Fs.small,
                          fontWeight: FontWeight.w600,
                          color: tint)),
                ),
              ],
            ],
          ),
          if (hasLimit) ...[
            const SizedBox(height: Sp.x10),
            _AnimatedBar(r.toDouble()),
            const SizedBox(height: Sp.x6),
          ] else
            const SizedBox(height: Sp.x8),
          Row(
            children: [
              Expanded(
                child: Text(footer,
                    style: TextStyle(fontSize: Fs.small, color: p.mut)),
              ),
              field,
            ],
          ),
        ],
      ),
    );"""
assert old4 in s
s = s.replace(old4, new4, 1)
open(p, 'w').write(s)
print('plan patched')
