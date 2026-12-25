import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';

import '../core/theme/app_scope.dart';
import '../core/theme/display_prefs.dart';
import '../core/theme/palette.dart';
import '../core/theme/tokens.dart';
import 'ios_list.dart';

/// (367) ناف بار iOS مشترك: عنوان كبير وهو واقف، وبيتقفل على عنوان صغير
/// في النص مع بلور وخط شعري لما المحتوى يمر تحته.
///
/// واحد لكل الشاشات الفرعية اللي فيها قايمة بتسكرول — أول تطبيق على شاشة
/// «التنبيهات والبيانات»، والباقي بعد ما الشكل يتقبل.
class IosNavBar extends StatelessWidget {
  final String title;

  /// (500) أزرار الشريط (زي «تعديل»): بتقعد على الطرف التاني من صف الـ44
  /// وبتفضل ظاهرة والعنوان الكبير واقف — زي أي شريط تنقّل في iOS.
  final List<Widget> actions;

  /// ارتفاع الجزء الظاهر من العنوان الكبير تحت الصف الصغير (سطر واحد).
  static const double largeTitleHeight = 52;

  /// (529n) ارتفاع سطر العنوان الكبير بالحرف: ٣٤ × (41/34) = ٤١.
  static const double largeTitleLine = 41;

  /// (529n) آبل بتلف العنوان الكبير على سطرين بدل ما تقصّه بنقط: Large Title
  /// مش سطر واحد بقص، هو عنوان بيتلف والعربون (52 = 41 + 11) بيكبر معاه.
  static const int largeTitleMaxLines = 2;

  /// ارتفاع الصف الصغير (نفس 44pt بتاعة iOS).
  static const double compactHeight = 44;

  const IosNavBar({super.key, required this.title, this.actions = const []});

  @override
  Widget build(BuildContext context) {
    final a = AppScope.of(context);
    return SliverPersistentHeader(
      pinned: true,
      delegate: _IosNavBarDelegate(
        title: title,
        pal: a.pal,
        actions: actions,
        top: MediaQuery.paddingOf(context).top,
        width: MediaQuery.sizeOf(context).width - Sp.x16 * 2,
        scaler: MediaQuery.textScalerOf(context),
        dir: Directionality.of(context),
      ),
    );
  }
}

class _IosNavBarDelegate extends SliverPersistentHeaderDelegate {
  final String title;
  final Pal pal;
  final List<Widget> actions;
  final double top;
  final double width;
  final TextScaler scaler;

  /// (531) اتجاه النص من التطبيق، مش rtl ثابت: الفرنساوي والإنجليزي LTR.
  final TextDirection dir;

  _IosNavBarDelegate(
      {required this.title,
      required this.pal,
      required this.actions,
      required this.top,
      required this.width,
      required this.scaler,
      this.dir = TextDirection.rtl});

  /// (529n) عدد سطور العنوان الكبير على عرض الشاشة — بيتقاس مرة واحدة
  /// بالـTextPainter قبل الرسم، فالسلايفر يعرف ارتفاعه في maxExtent.
  int get _lines {
    final tp = TextPainter(
      text: TextSpan(
          text: title,
          style: TextStyle(
              fontSize: Fs.largeTitle,
              fontWeight: FontWeight.w700,
              height: IosNavBar.largeTitleLine / 34)),
      textDirection: dir,
      textScaler: scaler,
      maxLines: IosNavBar.largeTitleMaxLines,
    )..layout(maxWidth: width);
    final n = tp.computeLineMetrics().length;
    tp.dispose();
    return n < 1 ? 1 : n;
  }

  /// (529n) ارتفاع العنوان الكبير الفعلي: سطر واحد = 52، سطرين = 93.
  double get _largeH =>
      IosNavBar.largeTitleHeight + (IosNavBar.largeTitleLine * (_lines - 1));

  double get _collapsed => top + IosNavBar.compactHeight;

  @override
  double get minExtent => _collapsed;

  @override
  double get maxExtent => _collapsed + _largeH;

  @override
  bool shouldRebuild(covariant _IosNavBarDelegate old) =>
      old.title != title ||
      old.pal != pal ||
      old.top != top ||
      old.width != width ||
      !identical(old.actions, actions);

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) {
    // 0 = واقف (العنوان الكبير ظاهر)، 1 = مقفول (الصف الصغير بس)
    final largeH = _largeH;
    final t = (shrinkOffset / largeH).clamp(0.0, 1.0);
    // النافذتين مش بيتقاطعوا: الكبير بيخلص خفوت عند ٠٫٧ والصغير بيبدأ بعده،
    // فمفيش لحظة الاتنين فيها ظاهرين مع بعض.
    final compactIn = ((t - .62) / .30).clamp(0.0, 1.0);
    final surface = iosSurfaceOf(pal);
    final line = pal.line;
    final dark = pal.brightness == Brightness.dark;

    // (542) سطح الشريط مرة واحدة: الفلتر بيتشال لما التمويه يتقفل، والسطح
    // نفسه (الشفافية + الحد) بيفضل زي ما هو.
    // (561) لما التمويه مقفول مفيش بلور يحمي النص اللي بيمر تحت الشريط،
    // فسطح ٨٦٪ كان بيسيب المحتوى يتقرا من ورا العنوان. القاعدة اللي مينا
    // حددها: «الزجاج مقفول = مصمت، مش شفاف أصلًا». فالسطح بيبقى مصمت تمامًا
    // أول ما المحتوى يبدأ يعدّي تحته، والتدرّج قصير عشان ما يبقاش فيه لحظة
    // شفافة والمحتوى باين.
    final fade = blurOn
        ? ((t - .05) / .35).clamp(0.0, 1.0)
        : ((t - .02) / .10).clamp(0.0, 1.0);
    final alpha = (blurOn ? (dark ? .80 : .86) : 1.0) * fade;
    final navSurface = Container(
      key: const ValueKey('nav-surface'),
      decoration: BoxDecoration(
        color: surface.withValues(alpha: alpha),
        border: Border(bottom: BorderSide(color: line, width: .5)),
      ),
    );

    // (374) البار عقدة واحدة بمفتاح ترتيب ٠: المفتاح اللي على زرار الرجوع
    // لوحده مكانش بيفيد، لأن الـSliverList جنبه من غير مفتاح فالمقارنة بتقع
    // على الترتيب الهندسي — وفي العربي الترتيب الهندسي بيحط المحتوى قبل
    // البار (خوارزمية الـknot بتاعة Flutter بتعكس في RTL). العقدة دي بتخلي
    // البار والمحتوى شقيقين بمفتاح/بدون مفتاح، فالبار ييجي أول في الاتجاهين.
    return Semantics(
      container: true,
      sortKey: const OrdinalSortKey(0),
      child: ClipRect(
      child: Stack(
        children: [
          // الخلفية: بلور + سطح شبه شفاف تحته، بقيم material بتاع iOS
          // (٨٦٪ فاتح / ٨٠٪ غامق) — المحتوى اللي بيمر تحت البار بيبان مموّه
          // مش مستوي. الشفافية بتتحرك مع الطي، والبلور دايم في الشجرة —
          // Opacity فوق BackdropFilter بتخرجه من الحساب.
          //
          // (370) الهارنس مش بيرندر BackdropFilter خالص، فالستيلات من هنا
          // بتوريك سطح شبه شفاف من غير بلور تحته — ده مش اللي بيتبعت على
          // الجهاز. عشان كده الجولدنز بتتقص من فوق (١٠٣ + ٥٢) ومابتشهدش
          // على شكل البار.
          // (542) سطح الشريط زي ما هو؛ الفلتر هو اللي بيتشال لما التمويه
          // يتقفل — الشفافية والتدرّج بيفضلوا، البلور لأ.
          Positioned.fill(
            child: ClipRect(
              child: blurOn
                  ? BackdropFilter(
                      // (552) قوة التمويه من السلايدر — كانت ٢٦ ثابتة.
                      filter: ImageFilter.blur(
                          sigmaX: 26 * blurScale, sigmaY: 26 * blurScale),
                      child: navSurface,
                    )
                  : navSurface,
            ),
          ),
          // الصف الصغير: رجوع على اليمين (RTL) وعنوان في النص.
          // (501) العنوان بيتمركز على الشريط كله مش على المسافة الفاضية بين
          // زرار الرجوع وأزرار الطرف التاني — أزرار الشريط بتزيد وتقل ومكان
          // العنوان ما بيتحركش، زي iOS.
          Positioned(
            top: top,
            left: 0,
            right: 0,
            height: IosNavBar.compactHeight,
            child: Stack(
              children: [
                Positioned.fill(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 64),
                    child: Center(
                      child: Opacity(
                        opacity: compactIn,
                        child: Semantics(
                          header: true,
                          child: Text(
                          title,
                          key: const ValueKey('nav-compact-title'),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          // (520) عنوان الشريط الصغير: ١٧ semi-bold — نفس
                          // Headline في جدول أبل (17/22/Semibold).
                          style: TextStyle(
                              fontSize: Fs.navTitle,
                              fontWeight: FontWeight.w600,
                              color: pal.text),
                        ),
                        ),
                      ),
                    ),
                  ),
                ),
                // (519) زرار الرجوع بيظهر بس لما فين حاجة نرجع لها
                // (`canPop`) — على حرف بداية المحتوى (يمين في RTL)، ٤٤×٤٤،
                // والعنوان محجوز له ٦٤ من الطرفين فمش بيتصادم معاه.
                if (Navigator.of(context).canPop())
                  const PositionedDirectional(
                    start: 0,
                    top: 0,
                    bottom: 0,
                    child: Padding(
                      padding: EdgeInsetsDirectional.only(start: Sp.x8),
                      child: IosBackButton(),
                    ),
                  ),
                // (500) أزرار الشريط على الطرف التاني — بتفضل ظاهرة
                // والعنوان الكبير واقف، زي شريط iOS.
                if (actions.isNotEmpty)
                  PositionedDirectional(
                    end: 0,
                    top: 0,
                    bottom: 0,
                    child: Padding(
                      padding: const EdgeInsetsDirectional.only(end: Sp.x8),
                      child: Row(
                          mainAxisSize: MainAxisSize.min, children: actions),
                    ),
                  ),
              ],
            ),
          ),
          // العنوان الكبير: بيطلع لفوق ويتلاشى مع الطي
          Positioned(
            top: _collapsed - largeH * t,
            left: Sp.x16,
            right: Sp.x16,
            height: largeH,
            child: Opacity(
              opacity: 1 - ((t - .30) / .40).clamp(0.0, 1.0),
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: Semantics(
                  header: true,
                  child: Text(
                  title,
                  key: const ValueKey('nav-large-title'),
                  maxLines: IosNavBar.largeTitleMaxLines,
                  overflow: TextOverflow.ellipsis,
                  // (520) العنوان الكبير: ٣٤ bold، ارتفاع السطر ٤١ —
                  // Large Title في جدول أبل (34/41/Emphasized: Bold).
                  style: TextStyle(
                      fontSize: Fs.largeTitle,
                      fontWeight: FontWeight.w700,
                      height: 41 / 34,
                      color: pal.text),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    ),
    );
  }
}

/// (369) صفحة فرعية بالناف بار المشترك: العنوان الكبير بيقفل على صف صغير
/// مثبّت والمحتوى بيمر تحته.
///
/// ده الجسم الموحّد لكل الشاشات اللي كانت بتبدأ بـ`IosSubHeader`: الـSliver
/// والبار بيتكتبوا مرة واحدة هنا، فأي تعديل في البار بيوصل لكلهم. الشاشة
/// بتلفّها في `SafeArea(top: false)` — البار بياخد ارتفاع الحافة العلوية من
/// `MediaQuery` بنفسه، فلو SafeArea خدها قبله الصف الصغير يقع تحت الحافة
/// بمسافة زيادة.
class IosNavPage extends StatelessWidget {
  final String title;
  final EdgeInsets padding;
  final List<Widget> children;

  /// (500) أزرار في شريط التنقّل (زي «تعديل» في شاشة التصنيفات).
  final List<Widget> actions;

  const IosNavPage({
    super.key,
    required this.title,
    required this.children,
    this.actions = const [],
    this.padding = const EdgeInsets.fromLTRB(Sp.x14, Sp.x10, Sp.x14, Sp.x30),
  });

  @override
  Widget build(BuildContext context) {
    // الحافة السفلية بتتضاف هنا بدل ما الشاشة تلفّ نفسها في SafeArea: القايمة
    // بتمتد لآخر الشاشة والمحتوى بيمر تحت مؤشر الهوم، وآخر صف بيقدر يطلع
    // فوقه — نفس سلوك قوايم iOS.
    final bottom = MediaQuery.paddingOf(context).bottom;
    // (373) ترتيب التركيز اتقاس ومحتاجش مفاتيح: الـpinned header بيطلع
    // أول محطة في traversalOrder زي ما هو (الجرد بيقيسه لكل شاشة).
    return CustomScrollView(
      slivers: [
        IosNavBar(title: title, actions: actions),
        SliverPadding(
          padding: padding.copyWith(bottom: padding.bottom + bottom),
          sliver: SliverList.list(children: children),
        ),
      ],
    );
  }
}
