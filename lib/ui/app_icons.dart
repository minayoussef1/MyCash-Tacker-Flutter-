import 'package:flutter/cupertino.dart';
import '../core/theme/app_icons.dart' show AppIcon, kForkKnifeArt;

import '../core/models/cats.dart' show catIcon, kCatFood;

/// (422) الإيموجي كم أيقونة واجهة اتمنع: آبل بترسم أيقونات الواجهة بـSF Symbols،
/// والإيموجي بيتغيّر شكله ولونه ووزنه من جهاز لجهاز ومن إصدار iOS لإصدار.
///
/// الدالة دي بتحوّل أي إيموجي قديم لرمز Cupertino. مهمة لسببين:
/// ١) البيانات المحفوظة عند المستخدم فيها إيموجي (رمز المحفظة، رمز التصنيف)،
///    فالسجلات القديمة لازم تفضل بتتعرض صح.
/// ٢) أي نص جاي من المستخدم فيه إيموجي بيفضل نص زي ما هو — إحنا بنغيّر
///    الأيقونات اللي إحنا بنرسمها، مش كلامه.
///
/// بترجع null لو الإيموجي مش معروف، وساعتها اللي بينده يقرر.
IconData? iconOfEmoji(String e) {
  final k = e.replaceAll('\uFE0F', '').trim();
  return _map[k];
}

/// نفس الحكاية، بس بترجع أيقونة بديلة لو مش معروف — للحالات اللي الأيقونة
/// فيها إلزامية (صف فيه رمز مش ممكن يبقى فاضي).
IconData iconOfEmojiOr(String e, IconData fallback) =>
    iconOfEmoji(e) ?? fallback;

const Map<String, IconData> _map = {
  // حالة
  '✅': CupertinoIcons.checkmark_circle_fill,
  '✓': CupertinoIcons.checkmark_alt,
  '✔': CupertinoIcons.checkmark_alt,
  '✕': CupertinoIcons.xmark,
  '⚠': CupertinoIcons.exclamationmark_triangle_fill,
  '🚧': CupertinoIcons.exclamationmark_triangle_fill,
  '🚨': CupertinoIcons.exclamationmark_circle_fill,
  // جمع وطرح
  '➕': CupertinoIcons.add,
  '➖': CupertinoIcons.minus,
  '➗': CupertinoIcons.divide,
  // فلوس
  '💰': CupertinoIcons.money_dollar_circle,
  '💵': CupertinoIcons.money_dollar,
  '💱': CupertinoIcons.arrow_right_arrow_left,
  '💳': CupertinoIcons.creditcard,
  '👛': CupertinoIcons.bag_fill,
  '🏦': CupertinoIcons.building_2_fill,
  // مستندات وفواتير
  '🧾': CupertinoIcons.doc_text,
  '📋': CupertinoIcons.doc_on_clipboard,
  '📝': CupertinoIcons.doc_text,
  '📺': CupertinoIcons.tv_fill,
  '📊': CupertinoIcons.chart_bar_alt_fill,
  '📈': CupertinoIcons.arrow_up_right,
  '📉': CupertinoIcons.arrow_down_right,
  '↑': CupertinoIcons.arrow_up,
  '↓': CupertinoIcons.arrow_down,
  '↗': CupertinoIcons.arrow_up_right,
  '↩': CupertinoIcons.arrow_uturn_left,
  // أهداف وخطط
  '🎯': CupertinoIcons.scope,
  '🎉': CupertinoIcons.sparkles,
  '⭐': CupertinoIcons.star_fill,
  '🔮': CupertinoIcons.wand_stars,
  '⚖': CupertinoIcons.equal,
  // تنبيهات وإعدادات
  '🔔': CupertinoIcons.bell_fill,
  '⚙': CupertinoIcons.gear_alt_fill,
  '🔁': CupertinoIcons.arrow_2_circlepath,
  '⏳': CupertinoIcons.clock,
  '⚡': CupertinoIcons.bolt_fill,
  '🌱': CupertinoIcons.leaf_arrow_circlepath,
  '✂': CupertinoIcons.scissors,
  // أشخاص وتعاملات
  '🤝': CupertinoIcons.hand_raised,
  '🙏': CupertinoIcons.hand_raised_fill,
  '👋': CupertinoIcons.hand_point_right,
  // أجهزة ووسائط
  '📱': CupertinoIcons.device_phone_portrait,
  '💻': CupertinoIcons.desktopcomputer,
  '🎙': CupertinoIcons.mic_fill,
  '✍': CupertinoIcons.pencil_outline,
  '✏': CupertinoIcons.pencil,
  '📷': CupertinoIcons.camera_fill,
  '🖼': CupertinoIcons.photo_fill,
  '🎮': CupertinoIcons.game_controller,
  // تصنيفات
  '🍴': CupertinoIcons.bag_fill,
  '🚌': CupertinoIcons.bus,
  '🛒': CupertinoIcons.cart_fill,
  '❤': CupertinoIcons.heart_fill,
  '🎓': CupertinoIcons.book_fill,
  '💼': CupertinoIcons.briefcase_fill,
  '🎁': CupertinoIcons.gift_fill,
  '🏠': CupertinoIcons.house_fill,
  '⋯': CupertinoIcons.ellipsis,
};

/// (422) رمز التصنيف كأيقونة: بيقرا نفس مصدر البيانات (catIcon) ويحوّله لرمز.
/// التصنيفات المخصّصة اللي المستخدم كتب لها إيموجي بيفضل لها إيموجي لو مش
/// معروف عندنا — بنستبدل اللي إحنا بنرسمه، مش اللي هو كتبه.
IconData? catGlyph(String? name) => name == null ? null : iconOfEmoji(catIcon(name));

/// (422) شوكة وسكينة مرسومة بالمسارات زي رسمة البرجر القديمة: Cupertino
/// ماعندهاش رمز أكل، والحراس بيمنعوا أيقونات Material في lib. رمز عام مش
/// أصل علامة، فمرسوم هنا ومش محتاج ملف بره.
/// أي قسم ده؟ أكل = الشوكة والسكينة المرسومة، وأي قسم تاني = رمزه.
bool isFoodCat(String cat) => cat == kCatFood || catIcon(cat) == '🍴';

/// رمز القسم كـWidget: بيستخدم في أي مكان بياخد Widget بدل IconData.
class CatMark extends StatelessWidget {
  const CatMark(this.cat, {super.key, this.size = 18, this.color});
  final String cat;
  final double size;
  final Color? color;
  @override
  Widget build(BuildContext context) => isFoodCat(cat)
      ? AppIcon.raw(kForkKnifeArt, size: size, color: color, filled: true)
      : Icon(catGlyph(cat) ?? CupertinoIcons.tag_fill, size: size, color: color);
}
