// فتح رابط برّه اللوحة. النسخة الحقيقية على الويب (تاب جديد)، ونسخة فاضية
// على غير الويب عشان الاختبارات تشتغل من غير dart:html.
export 'open_link_stub.dart' if (dart.library.html) 'open_link_web.dart';
