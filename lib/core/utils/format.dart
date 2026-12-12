import 'package:intl/intl.dart';

/// تنسيق الأرقام والتواريخ فى مكان واحد.

final _money = NumberFormat('#,##0.00', 'en');
final _moneyShort = NumberFormat('#,##0.##', 'en');
final _int = NumberFormat('#,##0', 'en');
final _date = DateFormat('d MMM yyyy', 'ar');
final _dateTime = DateFormat('d MMM yyyy - h:mm a', 'ar');
final _time = DateFormat('h:mm a', 'ar');

String money(num? v) {
  final d = (v ?? 0).toDouble();
  return '${d == d.roundToDouble() ? _moneyShort.format(d) : _money.format(d)} ج.م';
}

String intNum(num? v) => _int.format((v ?? 0).round());

final _month = DateFormat('MMMM yyyy', 'ar');

/// «ديسمبر ٢٠٢٦» من مفتاح شهر زى `2026-12`.
String monthLabel(String key) {
  final d = DateTime.tryParse('$key-01');
  return d == null ? key : _month.format(d);
}

String dateOf(String? iso) {
  if (iso == null || iso.isEmpty) return '—';
  final d = DateTime.tryParse(iso)?.toLocal();
  return d == null ? '—' : _date.format(d);
}

String dateTimeOf(String? iso) {
  if (iso == null || iso.isEmpty) return '—';
  final d = DateTime.tryParse(iso)?.toLocal();
  return d == null ? '—' : _dateTime.format(d);
}

String timeOf(String? iso) {
  if (iso == null || iso.isEmpty) return '—';
  final d = DateTime.tryParse(iso)?.toLocal();
  return d == null ? '—' : _time.format(d);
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

/// 14:30 → ٢:٣٠ م
String clock(String? hhmm) {
  if (hhmm == null || hhmm.length < 5) return '—';
  final parts = hhmm.split(':');
  final h = int.tryParse(parts[0]) ?? 0;
  final m = parts.length > 1 ? int.tryParse(parts[1]) ?? 0 : 0;
  return _time.format(DateTime(2000, 1, 1, h, m));
}
