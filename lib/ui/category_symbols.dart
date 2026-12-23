import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart' show Colors;
import '../core/models/data_keys.dart';
import 'app_icons.dart';


const categoryChipSize = 29.0;
const categoryChipRadius = 7.0;
/// (500) شريحة قايمة المنتقي أكبر من شريحة السجل: ٣٤ بحواف ١٠٫٥ ورمز ١٧.
const pickerChipSize = 34.0;
const pickerChipRadius = 10.5;
const pickerChipGlyph = 17.0;
const categoryChipMinContrast = 3.0;
const categoryLightHeader = Color(0xFF595961);

/// A fixed Cupertino icon for each built-in category ID. Custom categories
/// keep their saved emoji instead of using this map.
const builtinCategorySymbols = <String, IconData>{
  kCatFood: CupertinoIcons.bag_fill,
  kCatTransport: CupertinoIcons.bus,
  kCatBills: CupertinoIcons.doc_text_fill,
  kCatShopping: CupertinoIcons.cart_fill,
  kCatHealth: CupertinoIcons.heart_fill,
  kCatFun: CupertinoIcons.game_controller_solid,
  kCatEdu: CupertinoIcons.book_fill,
  kCatOther: CupertinoIcons.ellipsis,
  kCatSalary: CupertinoIcons.briefcase_fill,
  kCatSideJob: CupertinoIcons.desktopcomputer,
  kCatGift: CupertinoIcons.gift_fill,
  kCatDebts: CupertinoIcons.money_dollar_circle_fill,
  kCatLoan: CupertinoIcons.money_dollar_circle_fill,
  kCatRefund: CupertinoIcons.arrow_uturn_left,
};

/// (363) تصنيفات مخصصة: الرمز من الاسم عن طريق جدول كلمات مفتاحية، ومفيش
/// إيموجي في أي قايمة — خلط الإيموجي مع رموز Cupertino في عمود واحد هو
/// اللي كان بيخلي الشاشة تبان من غير أيقونات.
const _customKeywordSymbols = <String, IconData>{
  kKwMarketing: CupertinoIcons.chart_bar_fill,
  kKwTravel: CupertinoIcons.paperplane_fill,
  kKwTrip: CupertinoIcons.paperplane_fill,
  kKwCoffee: CupertinoIcons.flame_fill,
  kKwRestaurants: CupertinoIcons.flame_fill,
  kCatFood: CupertinoIcons.bag_fill,
  kKwFuel: CupertinoIcons.car_fill,
  kKwClothes: CupertinoIcons.bag_fill,
  kKwMaintenance: CupertinoIcons.gear_alt_fill,
  kKwSubs: CupertinoIcons.repeat,
  kKwTax: CupertinoIcons.doc_text_fill,
  kKwInsurance: CupertinoIcons.checkmark_shield,
  kKwGifts: CupertinoIcons.gift_fill,
  kCatGift: CupertinoIcons.gift_fill,
  kCatEdu: CupertinoIcons.book_fill,
  kKwElectric: CupertinoIcons.bolt_fill,
  kKwNet: CupertinoIcons.wifi,
  kKwInternet: CupertinoIcons.wifi,
  kKwMobile: CupertinoIcons.device_phone_portrait,
  kCatHealth: CupertinoIcons.heart_fill,
  kKwMedicine: CupertinoIcons.heart_fill,
};

/// (363) مصدر واحد للرمز: الماب المدمج للأسماء المدمجة، وجدول الكلمات
/// المفتاحية للمخصصة، وtag_fill لما مفيش تطابق.
IconData categorySymbolOf(String id) {
  final builtin = builtinCategorySymbols[id];
  if (builtin != null) return builtin;
  final name = id.trim();
  for (final e in _customKeywordSymbols.entries) {
    if (name.contains(e.key)) return e.value;
  }
  return CupertinoIcons.tag_fill;
}

Color? explicitCategoryColor(String value) {
  final hex = value.startsWith('#') ? value.substring(1) : value;
  if (!RegExp(r'^[0-9a-fA-F]{6}$').hasMatch(hex)) return null;
  return Color(0xFF000000 | int.parse(hex, radix: 16));
}

/// Darken only as much as needed for a white glyph. Check the quantized color
/// because that's what gets painted. An unset color uses the current accent.
Color categoryChipFill(Color? categoryColor, Color accent) {
  final source = (categoryColor ?? accent).withValues(alpha: 1);
  bool passes(Color c) =>
      1.05 / (c.computeLuminance() + .05) >= categoryChipMinContrast;
  if (passes(source)) return source;
  var low = 0.0, high = 1.0;
  var passing = Colors.black;
  for (var i = 0; i < 14; i++) {
    final mix = (low + high) / 2;
    final candidate = Color(Color.lerp(source, Colors.black, mix)!.toARGB32());
    if (passes(candidate)) {
      passing = candidate;
      high = mix;
    } else {
      low = mix;
    }
  }
  return passing;
}

class CategoryChip extends StatelessWidget {
  const CategoryChip({
    super.key,
    required this.symbol,
    required this.emoji,
    required this.fill,
    this.size = categoryChipSize,
    this.radius = categoryChipRadius,
    this.glyphSize = 16,
  });

  final IconData? symbol;
  final String emoji;
  final Color fill;

  /// (500) الشريحة الواحدة بترسم بأي مقاس: السجل ٢٩/٧، المنتقي ٣٤/١٠٫٥.
  final double size;
  final double radius;
  final double glyphSize;

  @override
  Widget build(BuildContext context) => SizedBox.square(
        dimension: size,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: fill,
            borderRadius: BorderRadius.circular(radius),
          ),
          child: Center(
            child: emoji == '🍴'
                ? CatMark(kCatFood, size: glyphSize, color: Colors.white)
                : symbol != null
                    ? Icon(symbol, size: glyphSize, color: Colors.white)
                    : Icon(iconOfEmojiOr(emoji, CupertinoIcons.tag_fill),
                        size: glyphSize, color: Colors.white),
          ),
        ),
      );
}
