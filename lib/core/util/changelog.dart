/// (308) آخر عشر دفعات بكلام قصير، بتتعرض في «عن التطبيق».
/// مصدرها CHANGELOG.md — سطر واحد لكل دفعة، عربي وإنجليزي.
library;

class ChangeEntry {
  final String phase;
  final String ar;
  final String en;
  const ChangeEntry(this.phase, this.ar, this.en);
}

const List<ChangeEntry> kChangelog = [
  ChangeEntry('393', 'الكارت والكومبوزر والهيدر زي المرجع، تباين النص التاني صحّ، '
      'وعناوين التابات لقارئ الشاشة. ملاحظة اتسجلت: شيل اسم السويتش في المرتب '
      'خلّاه هدف من غير اسم، فرجّعناه',
      'The card, composer and header as referenced, secondary text contrast fixed, '
          'and tab headings for screen readers. Noted: dropping the salary switch label '
          'made it an unnamed target, so it went back'),
  ChangeEntry('307', 'حالة فاضية واحدة في التطبيق كله، قايمة الرسائل بقت أسرع، '
      'ورفع/تنزيل درايف بيعيد المحاولة لوحده',
      'One empty state across the app, a faster message list, and Drive uploads retry on their own'),
  ChangeEntry('306', 'الحفظ الفاشل بقى يبان، وملف البيانات لو اتلف مايتستبدلش بحساب فاضي، '
      'وزرار «تراجع» بيغطي حذف التصنيفات والأهداف والرسائل',
      'A failed save is now visible, a damaged data file is never replaced by an empty one, '
          'and undo covers deleting categories, goals and messages'),
  ChangeEntry('305', 'الشهر المالي بقى على التقويم الحقيقي: اختيار 31 يبدأ 31 في الشهور اللي 31 يوم',
      'The budget month follows the real calendar: picking 31 starts on the 31st'),
  ChangeEntry('303', 'الضبط اتقسم أربع مجموعات، والمال والمرتب والحسابات انتقلوا لشاشة الحساب، '
      'ونوع المحفظة بقى «محفظة إلكترونية»',
      'Settings in four groups, money and accounts moved into the account screen, '
          'and the wallet kind reads "E-wallet"'),
  ChangeEntry('302', 'كلمة واحدة للحركة وكلمة واحدة للمحفظة، وحالة فاضية أوضح للمحافظ والرسائل والسجل',
      'One word for a transaction and one for a wallet, with clearer empty states'),
  ChangeEntry('301', 'آخر رقم نسخة مكتوب بالإيد اتشال، و«عن التطبيق» و«مساعدة» بيقروا النسخة الحقيقية',
      'The last hand-written version number is gone; About and Help read the real one'),
  ChangeEntry('300', 'النسخة اللي في «عن التطبيق» بقت جاية من pubspec.yaml مش مكتوبة بالإيد',
      'The version in About now comes from pubspec.yaml'),
  ChangeEntry('299', 'الضبط اتقسم ست مجموعات، وكل صف بيفتح اللي كان بيفتحه',
      'Settings in six groups, every row opening what it opened before'),
  ChangeEntry('298', 'سطر واحد لسبب المشكلة، وبيقول الحاجة الصح',
      'One line for the reason, naming the right thing'),
  ChangeEntry('297', 'الفشل الصامت بقى مسموع: لو حاجة فشلت، التطبيق بيقول',
      'A silent failure is no longer silent: if something fails, the app says so'),
];
