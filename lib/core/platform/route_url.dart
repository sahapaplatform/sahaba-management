/// كل حاجة بتخص متصفح الويب في مكان واحد، عشان الـcubits تفضل نضيفة.
/// على الويب بيتستخدم العنوان والتاب، وفي الاختبارات (VM) النسخة الفاضية.
library;

export 'route_url_stub.dart' if (dart.library.html) 'route_url_web.dart';
