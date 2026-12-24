import 'package:intl/intl.dart';

/// تنسيق الأرقام والتواريخ فى مكان واحد.

final _money = NumberFormat('#,##0.00', 'en');
final _moneyShort = NumberFormat('#,##0.##', 'en');
final _int = NumberFormat('#,##0', 'en');
final _monthName = DateFormat('MMMM', 'ar');
/// «ديسمبر» — أسماء الشهور بس، من غير أرقام (الأرقام بتتكتب لاتينية).
String arMonth(DateTime d) => _monthName.format(d);

String money(num? v) {
  final d = (v ?? 0).toDouble();
  return '${d == d.roundToDouble() ? _moneyShort.format(d) : _money.format(d)} ج.م';
}

String intNum(num? v) => _int.format((v ?? 0).round());



/// «ديسمبر ٢٠٢٦» من مفتاح شهر زى `2026-12`.
String monthLabel(String key) {
  final d = DateTime.tryParse('$key-01');
  return d == null ? key : '${arMonth(d)} ${d.year}';
}

String dateOf(String? iso) {
  if (iso == null || iso.isEmpty) return '—';
  final d = DateTime.tryParse(iso)?.toLocal();
  return d == null ? '—' : '${d.day} ${arMonth(d)} ${d.year}';
}

String dateTimeOf(String? iso) {
  if (iso == null || iso.isEmpty) return '—';
  final d = DateTime.tryParse(iso)?.toLocal();
  return d == null ? '—' : '${d.day} ${arMonth(d)} ${d.year} - ${clockOf(d)}';
}

/// ساعة بالعربي بأرقام لاتينية: `5:09 م`.
///
/// `DateFormat('h:mm a', 'ar')` بيطلع الأرقام الهندية (٥:٠٩)، والخط المستخدم في
/// اللوحة بيرسمها صغيرة/مكسورة فالسطر يبان زي «0:.. م» (شكوى المراجع على
/// تبويب الطلبات). باقي اللوحة كلها أرقامها لاتينية، فبنكتب الوقت بنفس الأسلوب:
/// ساعة:دقيقة كاملة + ص/م.
String clockOf(DateTime d) {
  final h = d.hour % 12 == 0 ? 12 : d.hour % 12;
  final m = d.minute.toString().padLeft(2, '0');
  return '$h:$m ${d.hour < 12 ? 'ص' : 'م'}';
}

String timeOf(String? iso) {
  if (iso == null || iso.isEmpty) return '—';
  final d = DateTime.tryParse(iso)?.toLocal();
  return d == null ? '—' : clockOf(d);
}

/// مفرد/مثنى/جمع بالعربي المصري: 1 دقيقة، دقيقتين، 5 دقايق، 15 دقيقة.
String _unit(int n, String one, String two, String many) {
  if (n == 1) return one;
  if (n == 2) return two;
  if (n <= 10) return '$n $many';
  return '$n $one';
}

/// عدد الأيام بالعربي الصح: يوم، يومين، 3 أيام، 15 يوم.
/// نفس القاعدة المستخدمة في أي مكان بيعرض عدد أيام.
String formatDaysAr(int n) {
  if (n == 1) return 'يوم';
  if (n == 2) return 'يومين';
  if (n <= 10) return '$n أيام';
  return '$n يوم';
}

/// عدد الأصناف بالعربي الصح: صنف واحد، صنفين، 3 أصناف، 15 صنف.
String itemsCount(int n) {
  if (n == 1) return 'صنف واحد';
  if (n == 2) return 'صنفين';
  if (n <= 10) return '$n أصناف';
  return '$n صنف';
}

/// الساعة اللي التطبيق بيحسب عليها «النهاردة» و«قبل كام» ووقت آخر تحميل.
/// في التشغيل العادي دي الساعة الحقيقية. التستات بتثبّتها على وقت واحد
/// عشان اللقطات ما تتغيّرش بين تشغيلة وتشغيلة.
DateTime Function() clockNow = DateTime.now;

/// «قبل كام» بالعربي المختصر.
String ago(String? iso) {
  final d = DateTime.tryParse(iso ?? '')?.toLocal();
  if (d == null) return '—';
  final diff = clockNow().difference(d);
  if (diff.inMinutes < 1) return 'دلوقتى';
  if (diff.inMinutes < 60) return 'قبل ${_unit(diff.inMinutes, 'دقيقة', 'دقيقتين', 'دقايق')}';
  if (diff.inHours < 24) return 'قبل ${_unit(diff.inHours, 'ساعة', 'ساعتين', 'ساعات')}';
  return 'قبل ${_unit(diff.inDays, 'يوم', 'يومين', 'أيام')}';
}

/// 14:30 → 2:30 م (أرقام لاتينية زي باقي اللوحة — كانت بتطلع ٢:٣٠)
String clock(String? hhmm) {
  if (hhmm == null || hhmm.length < 5) return '—';
  final parts = hhmm.split(':');
  final h = int.tryParse(parts[0]) ?? 0;
  final m = parts.length > 1 ? int.tryParse(parts[1]) ?? 0 : 0;
  return clockOf(DateTime(2000, 1, 1, h, m));
}
