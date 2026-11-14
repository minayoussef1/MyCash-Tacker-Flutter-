# SPEC: My Cash (Flutter)
نسخة Flutter من تطبيق مصروفاتي (My Cash: Tracker). المصدر: index.html القديم (يُستخدم كمرجع للشكل والمنطق).

## قواعد عامة
- عربي (مصري) + إنجليزي، RTL تلقائي. الترجمة في lib/core/i18n/strings.dart (مفتاح لكل نص).
- الأداء أولاً: Perf low/mid/high. low = بدون blur ولا ظلال ولا بقع خلفية. mid = blur 8. high = blur 18 + sheen.
- كل شاشة جديدة: استخدم AppScope.of(context) للألوان (pal) والترجمة (tr) واللون المميز (acc)، وGlassCard للكروت.
- ما نستخدمش مكتبات كتير. بدون code generation (لا build_runner).
- التخزين: ملف JSON واحد (mycash.json) بنفس شكل نسخة HTML القديمة، فنقدر نستورد النسخة الاحتياطية القديمة. أي حقل ملوش موديل بعد بيتحفظ في AppData.rest.

## الثيمات (theme)
glass (زجاجي غامق، الافتراضي) | glasslight | dark | light | auto. الألوان في lib/core/theme/palette.dart.
لون التمييز: accent (اسم من kAccents) أو custom + accC [لون1, لون2].
ألوان معنوية: دخل #22c55e، مصروف #ef4444، سلفة #8b5cf6، استرداد #06b6d4.

## الموديلات (lib/core/models/models.dart)
- Tx: id, type, cat, amt, note, date (yyyy-mm-dd), t (ms), w, w2 (محافظ/تحويل), ref, bill, goal.
- أنواع المعاملة: expense, income, loan, repay, borrow, payback, save, unsave, transfer.
  إشارة الرصيد: income/repay/borrow/unsave = +، expense/loan/payback/save = −.
- Wallet: id, name, ico, open (رصيد افتتاحي).
- Settings: name, theme, lang, cur, accent, accC, startDay, tithe, perf, hide, done.
- لسه بدون موديل (في rest): budgets, bills, goals, rec, sal, rem, pin, salt, lock, ...

## الفئات الافتراضية
مصروف: أكل 🍽️، مواصلات 🚌، فواتير 🧾، تسوق 🛒، صحة ❤️، ترفيه 🎮، تعليم 🎓، أخرى ⋯
دخل: مرتب 💼، شغل إضافي 💻، هدية 🎁، أخرى ⋯

## التنقل
4 تابات + زرار + في النص: الرئيسية (home)، التقارير (rep)، [+]، السجل (log)، الإعدادات (set).
الرجوع خطوة خطوة بزرار أندرويد.
