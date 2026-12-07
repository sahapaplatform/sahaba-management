import 'format.dart';

/// حالة الاشتراك محسوبة فى مكان واحد. النظرة العامة وشاشة الاشتراك والفواتير
/// بيقروا من هنا، عشان مايحصلش إن واحدة تقول «ساري» والتانية تقول «منتهية»
/// على نفس الاشتراك.
///
/// الحقيقة هى التواريخ: starts_at و ends_at. الحقول اللى زى days_left و
/// duration_days مش موجودة فى رد الـapi، وكانت الشاشة بتطبع بدالها صفر وشرطة،
/// فبنحسبها هنا من التواريخ.
enum SubPhase { none, scheduled, active, expired, cancelled }

class SubState {
  const SubState({
    required this.phase,
    this.planName = '',
    this.startsAt,
    this.endsAt,
    this.daysLeft,
    this.durationDays,
    this.daysToStart,
  });

  final SubPhase phase;
  final String planName;
  final DateTime? startsAt;
  final DateTime? endsAt;

  /// الأيام الفاضلة بعد النهاردة. null = مفيش تاريخ نهاية (مفتوح).
  /// صفر = النهاردة آخر يوم، والاشتراك لسه ساري.
  final int? daysLeft;

  /// مدة الاشتراك من التواريخ (يوم النهاية مش محسوب).
  final int? durationDays;

  /// كام يوم فاضل لحد ما الباقة تبدأ.
  final int? daysToStart;

  bool get live => phase == SubPhase.active;
  bool get ended => phase == SubPhase.expired || phase == SubPhase.cancelled;

  /// الشارة: ساري / هيبدأ / منتهي / ملغي
  String get pill {
    switch (phase) {
      case SubPhase.active:
        return 'ساري';
      case SubPhase.scheduled:
        return 'هيبدأ';
      case SubPhase.expired:
        return 'منتهي';
      case SubPhase.cancelled:
        return 'ملغي';
      case SubPhase.none:
        return 'مفيش اشتراك';
    }
  }

  /// سطر كارت الباقة فى النظرة العامة
  String get shortLine {
    switch (phase) {
      case SubPhase.active:
        if (daysLeft == null) return 'مفتوح';
        return daysLeft == 0 ? 'آخر يوم' : 'فاضل ${formatDaysAr(daysLeft!)}';
      case SubPhase.scheduled:
        return daysToStart == null ? 'هيبدأ' : 'هيبدأ بعد ${formatDaysAr(daysToStart!)}';
      case SubPhase.expired:
        return 'منتهية';
      case SubPhase.cancelled:
        return 'ملغي';
      case SubPhase.none:
        return 'مفيش اشتراك';
    }
  }

  /// «الأيام المتبقية» فى شاشة الاشتراك
  String get daysLabel {
    if (daysLeft == null) return 'مفتوح';
    return daysLeft == 0 ? 'آخر يوم' : formatDaysAr(daysLeft!);
  }

  /// «مدة الاشتراك» فى شاشة الاشتراك
  String get durationLabel => durationDays == null ? '—' : formatDaysAr(durationDays!);
}

/// تاريخ اليوم بس، بالتوقيت المحلى
DateTime? _day(dynamic v) {
  if (v == null) return null;
  final d = DateTime.tryParse('$v');
  if (d == null) return null;
  final l = d.toLocal();
  return DateTime(l.year, l.month, l.day);
}

/// فرق الأيام بين تاريخين (يوم النهاية مش محسوب)
int _days(DateTime from, DateTime to) =>
    DateTime.utc(to.year, to.month, to.day)
        .difference(DateTime.utc(from.year, from.month, from.day))
        .inDays;

/// بيحوّل اشتراك السيرفر لحالة واحدة مفهومة. لو مفيش اشتراك بيرجّع
/// [SubPhase.none]، ولو فيه تواريخ هى اللى بتحكم (مش حقل status).
SubState subStateOf(Map<String, dynamic>? s, {DateTime? now}) {
  if (s == null) return const SubState(phase: SubPhase.none);
  final planName = '${s['plan_name'] ?? ''}'.trim();
  final starts = _day(s['starts_at']);
  final ends = _day(s['ends_at']);
  final today = _day(now ?? DateTime.now())!;
  final status = '${s['status'] ?? ''}'.trim();
  final rawLeft = ends == null ? null : _days(today, ends);
  final daysLeft = rawLeft == null ? null : (rawLeft < 0 ? 0 : rawLeft);
  final duration = (starts != null && ends != null) ? _days(starts, ends) : null;
  final toStart = (starts != null && starts.isAfter(today)) ? _days(today, starts) : null;

  SubPhase phase;
  if (status == 'cancelled') {
    phase = SubPhase.cancelled;
  } else if (starts != null && starts.isAfter(today)) {
    phase = SubPhase.scheduled;
  } else if (ends != null && ends.isBefore(today)) {
    phase = SubPhase.expired;
  } else if (starts == null && ends == null) {
    // من غير تواريخ مفيش حاجة نحسبها، فبنمشى على حالة السيرفر
    phase = status == 'expired' ? SubPhase.expired : SubPhase.active;
  } else {
    phase = SubPhase.active;
  }

  return SubState(
    phase: phase,
    planName: planName,
    startsAt: starts,
    endsAt: ends,
    daysLeft: phase == SubPhase.expired || phase == SubPhase.cancelled ? 0 : daysLeft,
    durationDays: duration,
    daysToStart: toStart,
  );
}
