/// (531) مفاتيح بيانات التطبيق: أسماء الفئات والمحافظ المخزّنة.
///
/// دي **مش نصوص عرض** — دي القيمة اللي بتتخزن في الداتابيز، وبتتحوّل
/// للغة المستخدم وقت العرض بـ[catLabel] و[walletLabel]. عشان كده مكانها
/// هنا في core، وممنوع تتحوّل لترجمة: لو اتغيّرت، البيانات القديمة تتوه.
library;

// فئات مدمجة — الأساس في cats.dart، وهنا اللي مش موجود هناك بس.
export 'cats.dart'
    show
        kCatFood,
        kCatTransport,
        kCatBills,
        kCatShopping,
        kCatHealth,
        kCatFun,
        kCatEdu,
        kCatOther,
        kCatSalary,
        kCatDebts;
const String kCatSideJob = 'شغل إضافي';
const String kCatGift = 'هدية';
const String kCatLoan = 'سلفة';
const String kCatRefund = 'استرداد';
const String kCatZakat = 'زكاة';
const String kCatTithe = 'عشور';

// كلمات مفتاحية لاختيار رمز الفئة المخصصة من اسمها
const String kKwMarketing = 'تسويق';
const String kKwTravel = 'سفر';
const String kKwTrip = 'رحل';
const String kKwCoffee = 'قهوة';
const String kKwRestaurants = 'مطاعم';
const String kKwFuel = 'بنزين';
const String kKwClothes = 'ملابس';
const String kKwMaintenance = 'صيانة';
const String kKwSubs = 'اشتراك';
const String kKwTax = 'ضرائب';
const String kKwInsurance = 'تأمين';
const String kKwGifts = 'هدايا';
const String kKwElectric = 'كهربا';
const String kKwNet = 'نت';
const String kKwInternet = 'إنترنت';
const String kKwMobile = 'موبايل';
const String kKwMedicine = 'دوا';

// أسماء المحافظ/الحسابات المخزّنة
const String kWalCash = 'كاش';
const String kWalBank = 'حساب بنكي';
const String kWalCard = 'بطاقة';
const String kWalDefault = 'محفظة';
const String kWalVodafone = 'فودافون كاش';

/// بيانات معاينة شكل المحافظ في شاشة المظهر (مش بيانات المستخدم).
const String kPreviewAmount = '13,080 ج.م';
const String kPreviewBank = 'بنك';
const String kPreviewBankAmount = '9,000 ج.م';
const String kPreviewVodafoneAmount = '3,080 ج.م';
const String kPreviewCashAmount = '1,000 ج.م';
