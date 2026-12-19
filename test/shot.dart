// (482) كتابة الصور من التِستات — من غير أي مسار مطلق.
//
// التِستات اللي بتتسلّم ممنوع فيها مسار مطلق: /downloads موجود على جهاز
// المطوّر ومش موجود على رَنَّر CI، وكانت الكتابة عليه بتفشل التِست كله.
// الدالة دي بتختار مكان موجود: /downloads لو موجود (بيئة الشغل)، وإلا مجلد
// مؤقت بيعمله بنفسه.
import 'dart:io';

Directory? _cached;

/// المجلد اللي الصور بتتكتب فيه.
Directory shotDir() {
  final d = _cached;
  if (d != null) return d;
  final dev = Directory('/downloads');
  if (dev.existsSync()) return _cached = dev;
  return _cached = Directory.systemTemp.createTempSync('mycash_shots');
}
