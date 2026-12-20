import '../models/models.dart';
import '../state/app_state.dart';
import '../sms/bank_sms.dart';
import '../sms/sms_detect.dart';
import 'notif_bridge.dart';
import 'notif_sources.dart';

/// مسار الإشعارات: بيقرا إشعارات تطبيقات البنوك والمحافظ اللي المستخدم
/// سمح بالوصول ليها، وبيحوّلها لاقتراح في قائمة الانتظار.
/// نفس قاعدة الرسائل: مفيش تسجيل تلقائي. الاقتراح بيتعرض في كارت على الرئيسية
/// والمستخدم هو اللي بيأكد أو يعدّل.
class NotifCapture {
  static const String restKey = 'notifOn';
  static DateTime? _last;

  static bool isOn(AppData d) => d.rest[restKey] == true;

  /// قفل المراقبة بيمسح اللي اتخزن على طول (الجانب الأندرويدي بيمسح بنفسه).
  static void setOn(AppNotifier n, bool v) {
    n.setRest(restKey, v);
    if (!v) {
      NotifBridge.clear();
    }
  }

  /// بيوصّل الاختيار الحالي للخدمة، عشان تقرر وهي شغالة في الخلفية.
  /// بيتنادى بعد أي تغيير في الاختيار، وفي كل sync (لو التطبيق اتفتح على
  /// بيانات مسترجعة مثلاً).
  static Future<void> pushConfig(AppData d) =>
      NotifBridge.configure(isOn(d), NotifSources.selected(d));

  /// الخدمة مفعّلة في النظام فعلًا؟
  static Future<bool> granted() => NotifBridge.available();

  /// سحب الإشعارات الجديدة وتحويلها لاقتراحات. بيرجع عدد الاقتراحات المضافة.
  static Future<int> sync(AppData d, AppNotifier n, {bool force = false}) async {
    // الاختيار بيتوصّل للخدمة الأول حتى لو المراقبة مقفولة: القفل بيمسح
    // اللي اتخزن، والفتح بيخلي الخدمة تعرف تطبيقاته.
    await pushConfig(d);
    if (!force && !isOn(d)) return 0;
    final now = DateTime.now();
    if (!force &&
        _last != null &&
        now.difference(_last!) < const Duration(seconds: 20)) {
      return 0;
    }
    _last = now;
    if (!await NotifBridge.available()) return 0;
    // (489) طابور «ظهر إشعار» بيتسحب ومش بيتسجل: القايمة بقت من الإشعار اللي
    // شكله فلوس، بس الطابور مايتكوّمش في الجانب الأندرويدي.
    await NotifBridge.seen();
    final msgs = await NotifBridge.drain();
    if (msgs.isEmpty) return 0;
    // (489) القايمة بتتسجل من الإشعار اللي شكله فلوس بس: Screenshot وGallery
    // وSystem UI إشعاراتهم مش بتتقرى كحركة، فمش بيدخلوا القايمة خلاص.
    NotifSources.remember(d, n, appsOfMoney(msgs, d));
    final parsed = parseAll(msgs, d);
    if (parsed.isEmpty) return 0;
    return n.smsAdd(parsed);
  }

  /// التطبيقات اللي ظهرت في الدفعة دي (اسم + أيقونة لو الجانب بعتها).
  static List<NotifApp> appsOf(List<Map<String, dynamic>> msgs) {
    final seen = <String>{};
    final out = <NotifApp>[];
    for (final m in msgs) {
      final pkg = '${m['pkg'] ?? ''}'.trim();
      if (pkg.isEmpty || !seen.add(pkg)) continue;
      final name = '${m['app'] ?? ''}'.trim();
      final icon = m['icon'] == null ? null : '${m['icon']}';
      out.add(NotifApp(pkg, name.isEmpty ? pkg : name, icon: icon));
    }
    return out;
  }

  /// (489) تطبيقات النظام اللي عمرها ما بتبعت حركة فلوس. الإشعار نفسه مش
  /// بيتقرى كحركة أصلًا، والقايمة دي شبكة تانية تحتها.
  static const Set<String> systemPkgs = {
    'android',
    'com.android.systemui',
    'com.android.settings',
    'com.android.gallery3d',
    'com.android.documentsui',
    'com.google.android.apps.photos',
    'com.google.android.apps.screenshot',
  };

  /// (489) التطبيقات اللي إشعارها اتقرى كحركة فلوس. دي اللي بتتسجل في
  /// قايمة «التطبيقات اللي أسجل إشعاراتها»، مش كل تطبيق بعت إشعار.
  static List<NotifApp> appsOfMoney(List<Map<String, dynamic>> msgs, AppData d,
      {DateTime? now}) {
    final out = <NotifApp>[];
    final seen = <String>{};
    for (final m in msgs) {
      final pkg = '${m['pkg'] ?? ''}'.trim();
      if (pkg.isEmpty || !seen.add(pkg)) continue;
      if (systemPkgs.contains(pkg.toLowerCase())) continue;
      if (!NotifSources.allows(d, pkg)) continue;
      final body = '${m['body'] ?? ''}'.trim();
      if (body.isEmpty) continue;
      final app = '${m['app'] ?? m['pkg'] ?? ''}';
      if (parseOne(body, app, d, now: now) == null) continue;
      final name = '${m['app'] ?? ''}'.trim();
      final icon = m['icon'] == null ? null : '${m['icon']}';
      out.add(NotifApp(pkg, name.isEmpty ? pkg : name, icon: icon));
    }
    return out;
  }

  /// الجزء النقي: إشعارات خام → حركات. مفصول عن القناة عشان يتجرّب لوحده.
  static List<BankSms> parseAll(List<Map<String, dynamic>> msgs, AppData d,
      {DateTime? now}) {
    final out = <BankSms>[];
    for (final m in msgs) {
      final body = '${m['body'] ?? ''}'.trim();
      if (body.isEmpty) continue;
      final app = '${m['app'] ?? m['pkg'] ?? ''}';
      final pkg = '${m['pkg'] ?? ''}'.trim();
      if (pkg.isNotEmpty && !NotifSources.allows(d, pkg)) continue;
      final b = parseOne(body, app, d, now: now);
      if (b == null) continue;
      if (out.any((e) => e.id == b.id)) continue;
      out.add(b);
    }
    return out;
  }

  /// إشعار واحد → حركة، أو null لو مش حركة (إعلان، كود تحقق، نص مش مفهوم).
  static BankSms? parseOne(String body, String app, AppData d, {DateTime? now}) {
    final s = BankSmsParser.trimTail(BankSmsParser.normalize(body));
    if (s.length < 10) return null;
    if (_isOtp(s) || _isPromo(s)) return null;
    final key = SmsRoute.keyFor(app.isEmpty ? 'notif' : app);
    final type = _walletWord(s) ? 'wallet' : 'bank';
    // مش strict: كتير من إشعارات البنوك من غير رقم مرجعي أو رصيد.
    // الأمان جاي من إن مفيش تسجيل تلقائي: الاقتراح بيوصل للكارت والمستخدم بيأكد.
    final p = GenericSmsParser.parse(s, key, type, now: now);
    var tx = p.tx;
    if (tx == null) return null;
    if (tx.amount <= 0) return null;
    // الجهة/التاجر: المفكّك العام مش بيطلّعها دايمًا، وبنحاول هنا من صيغ البنوك.
    if ((tx.party ?? '').isEmpty) {
      final who = _party(s);
      if (who.isNotEmpty) {
        tx = BankSms(
          id: tx.id,
          kind: tx.kind,
          amount: tx.amount,
          when: tx.when,
          party: who,
          account: tx.account,
          terminal: tx.terminal,
          balance: tx.balance,
          fee: tx.fee,
          source: tx.source,
          currency: tx.currency,
          guess: tx.guess,
        );
      }
    }
    return tx;
  }

  /// اسم الجهة/التاجر من صيغ الرسائل والإشعارات الشائعة.
  /// بيرجع فاضي لو مفيش حاجة واضحة.
  static String _party(String s) {
    const pats = [
      r'لصالح\s+([^\n]{2,40}?)(?:\s+بتاريخ|\s+في|\s+يوم|\s+رصيد|$|[.,،])',
      r'لدى\s+([^\n]{2,40}?)(?:\s+بتاريخ|\s+في|\s+يوم|$|[.,،])',
      r'من\s+([^\n]{2,40}?)(?:\s+بتاريخ|\s+في\s+حسابك|$|[.,،])',
      r'\bat\s+([A-Z0-9][A-Za-z0-9 &\-\.]{2,40}?)(?:\s+on|\s+at|$|[.,])',
      r'\bto\s+([A-Z0-9][A-Za-z0-9 &\-\.]{2,40}?)(?:\s+on|$|[.,])',
    ];
    for (final p in pats) {
      final m = RegExp(p, caseSensitive: false).firstMatch(s);
      if (m == null) continue;
      var v = m.group(1)!.trim();
      v = v.replaceAll(RegExp(r'\s+'), ' ');
      if (v.length < 2) continue;
      if (RegExp(r'^[0-9\s]+$').hasMatch(v)) continue;
      return v;
    }
    return '';
  }

  /// كود تحقق أو رمز مؤقت: مش حركة مهما كان فيه أرقام.
  static bool _isOtp(String s) {
    const marks = [
      'كود التحقق', 'كود التفعيل', 'رمز التحقق', 'رمز التفعيل', 'لا تشارك',
      'متشاركهوش', 'لا تفصح', 'OTP', 'VERIFICATION CODE', 'SECURITY CODE',
      'DO NOT SHARE', 'ONE TIME PASSWORD', 'PASSCODE',
    ];
    final f = s.toUpperCase();
    for (final m in marks) {
      if (f.contains(m)) return true;
    }
    return false;
  }

  /// إعلان أو عرض: كلمات مش بتظهر في إشعار حركة حقيقية.
  static bool _isPromo(String s) {
    const marks = [
      'عرض خاص', 'عروض', 'لفترة محدودة', 'بادر', 'اشترك', 'تمتع', 'خصم حتى',
      'كاش باك', 'استمتع', 'مبروك', 'حملة', 'سجل الآن', 'حتى ٥٠', 'حتى 50',
      'PROMO', 'OFFER', 'LIMITED TIME', 'SUBSCRIBE', 'CASHBACK', 'WIN',
      'CONGRATULATIONS', 'CLICK HERE', 'TERMS APPLY',
    ];
    final f = s.toUpperCase();
    for (final m in marks) {
      if (f.contains(m.toUpperCase())) return true;
    }
    return false;
  }

  static bool _walletWord(String s) {
    const marks = ['محفظة', 'محفظتك', 'كاش', 'WALLET', 'CASH', 'INSTAPAY', 'انستاباي'];
    final f = s.toUpperCase();
    for (final m in marks) {
      if (f.contains(m)) return true;
    }
    return false;
  }
}
