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

/// «من كام يوم» بالعربي المختصر.
String ago(String? iso) {
  final d = DateTime.tryParse(iso ?? '')?.toLocal();
  if (d == null) return '—';
  final diff = DateTime.now().difference(d);
  if (diff.inMinutes < 1) return 'دلوقتى';
  if (diff.inMinutes < 60) return 'من ${diff.inMinutes} دقيقة';
  if (diff.inHours < 24) return 'من ${diff.inHours} ساعة';
  return 'من ${diff.inDays} يوم';
}

/// 14:30 → ٢:٣٠ م
String clock(String? hhmm) {
  if (hhmm == null || hhmm.length < 5) return '—';
  final parts = hhmm.split(':');
  final h = int.tryParse(parts[0]) ?? 0;
  final m = parts.length > 1 ? int.tryParse(parts[1]) ?? 0 : 0;
  return _time.format(DateTime(2000, 1, 1, h, m));
}
