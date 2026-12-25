import '../logic/commit_logic.dart';
import '../sms/sms_inbox.dart';
import '../i18n/strings.dart';
import '../models/models.dart';
import '../util/format.dart';
import 'reminders.dart';

/// (555) قايمة الجرس الواحدة.
///
/// مينا اختار إن التنبيهات تعيش في الجرس (زي آبل)، فالجرس بقى فيه كل حاجة
/// مؤقتة في مكان واحد: التجديدات القريبة، رسايل البنك الواصلة، والتذكيرات
/// اللي كانت موجودة قبل كده. صف واحد بشكل واحد، ومرتّبين بالوقت.
///
/// البادج بيعدّ الصفوف دي نفسها، فمفيش رقم بيتحسب من حاجة تانية غير اللي
/// المستخدم شايفه.
///
/// التجديد بيدخل بس لما يبقى قريب (٣ أيام، نفس نافذة سكشن «الجاي قريب»
/// اللي كان في الرئيسية)، فالقايمة تفضل قصيرة.
class BellRow {
  const BellRow(this.key, this.title, this.body, this.at,
      {this.to = '', this.ref = '', this.next = ''});

  final String key, title, body;

  /// وقت الصف — بيحدد ترتيبه في القايمة.
  final DateTime at;

  /// فين بيفتح: `sub` الخطة، `sms` رسايل البنك، `bill`/`loan`/`rep`/`add`
  /// زي ما كانت.
  final String to, ref;

  /// (555) تاريخ التجديد اللي الصف بيمثله — بيتكتب في snooze لو اتمسح.
  final String next;
}

/// (555) كل صفوف الجرس، مرتّبة بالوقت.
List<BellRow> bellRows(AppData d, Tr tr, DateTime now) {
  final out = <BellRow>[];
  final done = d.rest['remDone'];
  final skipped = done is Map ? done : const {};
  void add(BellRow r) {
    if (skipped[r.key] != null) return;
    out.add(r);
  }

  // ١) التذكيرات الموجودة (فواتير، أقساط، ملخص الشهر...). التجديد واليومي
  // ليهم مساراتهم هنا، فبنستثنيهم من remItems عشان ما يتكرروش.
  for (final it in remItems(d, tr, now)) {
    if (it.key.startsWith('sub') || it.key.startsWith('daily')) continue;
    add(BellRow(it.key, it.title, it.body, it.at, to: it.to, ref: it.ref));
  }

  // ٢) التجديدات القريبة.
  final snooze = d.rest['renewSnooze'];
  final snoozed = snooze is Map ? snooze : const {};
  final cur = d.settings.cur;
  for (final s in CommitData.from(d.rest).subs) {
    if (s.next.length < 10) continue;
    final n = daysTo(s.next);
    if (n > 3) continue;
    final key = 'sub${s.id}${s.next}';
    // اتسحب من الرئيسية قبل كده = تذكير لسه ما اتشافش، فمكانه فوق.
    final at = snoozed[s.id] == s.next
        ? now
        : DateTime(now.year, now.month, now.day + n - 1, 9, 0);
    add(BellRow(
      key,
      '📺 ${s.name}',
      tr
          .t('rem_renew_body')
          .replaceAll('{d}', dayMonth(s.next))
          .replaceAll('{a}', fmtNum(s.amt.round()))
          .replaceAll('{c}', cur),
      at.isBefore(now) ? now : at,
      to: 'sub',
      ref: s.id,
      next: s.next,
    ));
  }

  // ٣) رسايل البنك اللي لسه ما اتأكدتش: صف في اللستة طول ما هي معلّقة.
  // الشيت اللي بيفتح عند الفتح بيسيب الصف مكانه، فلو اتقفل بالغلط الرسالة
  // لسه موجودة هنا. اللي بيشيلها هو «تأكيد» أو «تعديل» لما يخلصوا.
  for (final p in SmsInbox.pending(d)) {
    String head;
    String who = '';
    if (p.kind == 'bill') {
      final b = p.bill!;
      head = tr
          .t('sms_home_bill')
          .replaceFirst('{n}', '${b.title} · ${b.line}')
          .replaceFirst('{a}', amtText(b.amount, cur));
    } else {
      final b = p.tx!;
      final amt = amtText(b.total, cur);
      head = b.isIn
          ? tr.t('sms_home_in').replaceFirst('{a}', amt)
          : (b.kind == 'atm'
              ? tr.t('sms_home_atm').replaceFirst('{a}', amt)
              : tr.t('sms_home_out').replaceFirst('{a}', amt));
      who = (b.party ?? '').isNotEmpty
          ? b.party!
          : ((b.terminal ?? '').isNotEmpty ? b.terminal! : '');
    }
    add(BellRow('sms${p.pid}', head, who, p.when, to: 'sms', ref: p.pid));
  }

  out.sort((a, b) => a.at.compareTo(b.at));
  return out;
}

/// (555) «٢٧/١٢» — نفس شكل التاريخ اللي التجديد بيتكتب بيه في كل حتة.
String dayMonth(String iso) {
  final p = iso.length >= 10 ? iso.substring(0, 10).split('-') : iso.split('-');
  if (p.length < 3) return iso;
  return '${fmtNum(int.tryParse(p[2]) ?? 0)}/${fmtNum(int.tryParse(p[1]) ?? 0)}';
}
