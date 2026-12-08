import '../network/api.dart';

/// رسائل الأخطاء في مكان واحد — كل نص بيروح للمستخدم بيمر من هنا،
/// فمفيش نص عربي متكرر جوّه شاشة.
String loginErrorText(ApiError e) => switch (e.code) {
  'INVALID_CODE' => 'الكود غلط، تأكد منه وجرّب تاني',
  'STORE_DEACTIVATED' => 'المتجر موقوف حاليًا، كلّم الدعم',
  'WRONG_APP_CODE' => 'الكود ده مش كود لوحة التاجر',
  _ => 'مقدرناش نفعّل، جرّب تاني',
};

/// أي فشل مش من السيرفر (شبكة/مهلة/استثناء).
const networkErrorText = 'مفيش اتصال بالنت، جرّب تاني';

/// خطأ حفظ في الفورمات (إضافات/أقسام/أصناف/خصومات): نفس الرسائل اللي كانت
/// جوّه الشاشات.
String saveErrorText(Object e) {
  if (e is ApiError) {
    if (e.status == 401) return 'الجلسة انتهت، سجّل دخول تانى';
    if (e.status >= 500) return 'السيرفر مشغول، جرّب بعد شوية';
  }
  return 'مقدرناش نحفظ، جرّب تانى';
}

/// كود المتجر نفسه اتغيّر (تدوير كود): كل التوكنات القديمة بطلت والسيرفر
/// بيرفض `merchant/refresh` بكود `MERCHANT_CODE_ROTATED`. الرسالة بتقول للتاجر
/// يعمل إيه، بدل «انتهت الجلسة» اللي بتخليه فاكر إن اللوحة بايظة.
const codeRotatedText = 'كود الدخول اتغيّر. ادخل بكود المتجر الجديد.';

/// جلسة انتهت لسبب تاني (توكن قديم، حساب اتقفل...): الدخول بالكود من جديد.
const sessionEndedText = 'انتهت الجلسة، ادخل كود المتجر تاني';

/// نص شاشة الدخول بعد ما الجلسة تقع من غير إجراء من التاجر.
String sessionNoticeText(String? code) =>
    code == 'MERCHANT_CODE_ROTATED' ? codeRotatedText : sessionEndedText;
