/// (439) إجابات الأسئلة اليومية اللي بتيجي من إشعار من غير ما التطبيق يتفتح.
///
/// التطبيق كله ملف JSON واحد بيكتبه الـisolate بتاع الواجهة. اللمسة على زرار
/// في الإشعار بتشتغل في isolate تاني، فمينفعش تكتب الملف ده — ممكن تدوس على
/// اللي في الذاكرة. عشان كده اللمسة بتكتب سطر في ملف إجابات صغير (كتابة
/// ذرية)، والتطبيق لما يقوم بيدمج السطور دي في السجل.
///
/// الدمج idempotent: كل سطر ليه معرّف، والدمج بيتخطى أي إجابة اتدمجت قبل كده
/// (العملية نفسها شايلة علامة 'dq' = '<qid>|<date>')، وبيتخطى إجابة سؤال
/// اتجاوب في التطبيق نفس اليوم، فمفيش عملية بتتكتب مرتين.
library;

import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';

import '../models/models.dart';
import 'daily_questions.dart';

/// إجابة واحدة: سؤال + اليوم اللي اترد فيه + المبلغ والبند وقت الرد.
class DqAnswer {
  final String id; // معرّف الإجابة نفسها
  final String qid; // السؤال
  final String date; // isoDay لليوم اللي اترد فيه
  final num amt;
  final String cat, q, type;

  const DqAnswer({
    required this.id,
    required this.qid,
    required this.date,
    required this.amt,
    required this.cat,
    required this.q,
    this.type = 'expense',
  });

  /// العلامة اللي بتتكتب على العملية وبتخلّي الدمج idempotent.
  String get mark => '$qid|$date';

  Map<String, dynamic> toJson() => {
        'id': id,
        'qid': qid,
        'date': date,
        'amt': amt,
        'cat': cat,
        'q': q,
        'type': type,
      };

  factory DqAnswer.fromJson(Map<String, dynamic> j) => DqAnswer(
        id: '${j['id'] ?? ''}',
        qid: '${j['qid'] ?? ''}',
        date: '${j['date'] ?? ''}',
        amt: j['amt'] is num
            ? j['amt'] as num
            : num.tryParse('${j['amt']}') ?? 0,
        cat: '${j['cat'] ?? ''}',
        q: '${j['q'] ?? ''}',
        type: '${j['type'] ?? 'expense'}',
      );
}

/// اسم ملف الإجابات في مجلد دعم التطبيق.
const String kDqAnswersFile = 'dq_answers.jsonl';

/// ضيف إجابة لملف الإجابات: سطر واحد، وكتابة ذرية (ملف مؤقت + إعادة تسمية)
/// عشان لمسة على الإشعار ما تسيبش ملف نصه ناقص لو العملية اتقفلت في النص.
Future<bool> appendDqAnswer(DqAnswer a, {String? dir}) async {
  try {
    final d = dir ?? (await _supportDir());
    if (d == null) return false;
    final f = File('$d/$kDqAnswersFile');
    final tmp = File('$d/$kDqAnswersFile.tmp');
    final line = '${jsonEncode(a.toJson())}\n';
    final prev = f.existsSync() ? f.readAsStringSync() : '';
    tmp.writeAsStringSync('$prev$line', flush: true);
    tmp.renameSync(f.path);
    return true;
  } catch (_) {
    return false;
  }
}

/// اقرأ الإجابات المعلّقة. أي سطر مش مفهوم بيتخطى بدل ما يرمي الملف كله.
List<DqAnswer> readDqAnswersSync(String dir) {
  final f = File('$dir/$kDqAnswersFile');
  if (!f.existsSync()) return const [];
  final out = <DqAnswer>[];
  for (final line in f.readAsLinesSync()) {
    final s = line.trim();
    if (s.isEmpty) continue;
    try {
      final j = jsonDecode(s);
      if (j is Map) out.add(DqAnswer.fromJson(Map<String, dynamic>.from(j)));
    } catch (_) {}
  }
  return out;
}

/// امسح الإجابات اللي اتدمجت (بعد ما الدمج يخلص).
Future<void> clearDqAnswers({String? dir}) async {
  try {
    final d = dir ?? (await _supportDir());
    if (d == null) return;
    final f = File('$d/$kDqAnswersFile');
    if (f.existsSync()) f.deleteSync();
  } catch (_) {}
}

/// مجلد الإجابات. الافتراضي مجلد دعم التطبيق؛ التستات بتحقن مجلد مؤقت.
Future<Directory?> Function() dqDir = () async {
  try {
    return await getApplicationSupportDirectory();
  } catch (_) {
    return null;
  }
};

/// (439) تستات بس: مسار ثابت بدل مجلد التطبيق.
void setDqDirForTest(Future<Directory?> Function() f) => dqDir = f;

Future<String?> _supportDir() async {
  try {
    final d = await dqDir();
    return d?.path;
  } catch (_) {
    return null;
  }
}

/// نتيجة الدمج: السجل الجديد وعدد الإجابات اللي اتدمجت فعلًا.
class DqMergeResult {
  final List<Tx> tx;
  final List<DailyQ> qs;
  final int applied;
  const DqMergeResult(this.tx, this.qs, this.applied);
}

/// (439) دمج الإجابات في السجل. دالة صافية (من غير ملفات) عشان تتست.
///
/// - إجابة سؤال اتجاوب في التطبيق نفس اليوم = بتترمي، مفيش عملية تانية.
/// - إجابة اتدمجت قبل كده (فيه عملية شايلة نفس العلامة) = بتترمي.
/// - غير كده: عملية بتاريخ يوم الرد، والسؤال بيتعلّم إنه اتجاوب.
DqMergeResult mergeDqAnswers(
    List<Tx> tx, List<DailyQ> qs, List<DqAnswer> answers) {
  final outTx = List<Tx>.of(tx);
  final outQs = List<DailyQ>.of(qs);
  final marks = <String>{
    for (final t in tx)
      if ('${t.extra['dq'] ?? ''}'.isNotEmpty) '${t.extra['dq']}'
  };
  var applied = 0;
  for (final a in answers) {
    if (a.qid.isEmpty || a.date.isEmpty) continue;
    // 'no' = اتخطى: بيتعلّم بس، مفيش عملية.
    final skipped = a.type == 'no';
    if (!skipped && a.amt <= 0) continue;
    if (marks.contains(a.mark)) continue;
    final i = outQs.indexWhere((q) => q.id == a.qid);
    if (i >= 0 && outQs[i].lastDone == a.date) continue;
    marks.add(a.mark);
    applied++;
    if (!skipped) {
      outTx.add(Tx(
        id: 'dq-${a.id}',
        type: a.type,
        cat: a.cat,
        amt: a.amt,
        note: a.q,
        date: a.date,
        t: DateTime.parse('${a.date}T00:00:00').millisecondsSinceEpoch,
        extra: {'dq': a.mark},
      ));
    }
    if (i >= 0) outQs[i] = outQs[i].copyWith(lastDone: a.date);
  }
  return DqMergeResult(outTx, outQs, applied);
}
