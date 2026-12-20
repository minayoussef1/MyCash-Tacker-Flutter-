/// (507) خط التطبيق الثابت: العربي من IBM Plex Sans Arabic، واللاتيني
/// والأرقام من الخط اللاتيني.
///
/// Flutter بيدوّر على الحرف في fontFamily الأول، ولو مش موجود بيروح
/// لـfontFamilyFallback. الخط اللاتيني مالوش أي حرف عربي (متأكد من جدول
/// الحروف)، فالعربي بيروح لبلكس أوتوماتيك ومفيش أي كود في الشاشات.
///
/// **لتغيير الخط اللاتيني: السطر اللي تحت بس + الملفات في assets/fonts.**
const String kAppLatinFamily = 'Geist';
const String kAppArabicFamily = 'IBMPlexSansArabic';

/// ترتيب الحروف: اللاتيني الأول (هو اللي بيرسم الأرقام واللاتيني)،
/// والعربي بعده كـfallback.
const String kAppFontFamily = kAppLatinFamily;
const List<String> kAppFontFallback = <String>[kAppArabicFamily];

/// (507) خط تقرير الـPDF: بيرسم بـCanvas، فمحتاج عيلة عربية مسجّلة.
const String kPdfFontFamily = kAppArabicFamily;
