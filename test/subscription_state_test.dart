import 'package:flutter_test/flutter_test.dart';
import 'package:sahaba_merchant/core/utils/subscription_state.dart';

/// حالة الاشتراك لازم تتقرا من التواريخ، مش من حقول السيرفر اللى مش موجودة.
/// الحالات دى هى الحدود اللى بتفرق بين «ساري» و«منتهي» و«هيبدأ».
void main() {
  // النهاردة ٧ ديسمبر ٢٠٢٦، وقت ثابت عشان الاختبار مايتعلقش بالساعة
  final now = DateTime(2026, 12, 7, 10, 30);

  Map<String, dynamic> sub([Map<String, dynamic> extra = const {}]) => {
        'plan_name': 'باقة النسبة 5%',
        'status': 'active',
        ...extra,
      };

  test('باقة بتنتهى النهاردة: لسه سارية والنهاردة آخر يوم', () {
    final st = subStateOf(
        sub({'starts_at': '2026-11-07T12:00:00Z', 'ends_at': '2026-12-07T12:00:00Z'}),
        now: now);
    expect(st.phase, SubPhase.active);
    expect(st.live, isTrue);
    expect(st.daysLeft, 0);
    expect(st.shortLine, 'آخر يوم');
    expect(st.daysLabel, 'آخر يوم');
    expect(st.pill, 'ساري');
  });

  test('باقة انتهت امبارح: منتهية وصفر أيام', () {
    final st = subStateOf(
        sub({'starts_at': '2026-11-06T12:00:00Z', 'ends_at': '2026-12-06T12:00:00Z'}),
        now: now);
    expect(st.phase, SubPhase.expired);
    expect(st.ended, isTrue);
    expect(st.daysLeft, 0);
    expect(st.shortLine, 'منتهية');
    expect(st.pill, 'منتهي');
  });

  test('باقة لسه مابدأتش: هيبدأ، ومش منتهية', () {
    final st = subStateOf(
        sub({'starts_at': '2027-01-01T12:00:00Z', 'ends_at': '2027-02-01T12:00:00Z'}),
        now: now);
    expect(st.phase, SubPhase.scheduled);
    expect(st.ended, isFalse);
    expect(st.pill, 'هيبدأ');
    expect(st.daysToStart, 25);
    expect(st.shortLine, 'هيبدأ بعد 25 يوم');
  });

  test('باقة من غير تواريخ: سارية ومفتوحة', () {
    final st = subStateOf(sub(), now: now);
    expect(st.phase, SubPhase.active);
    expect(st.daysLeft, isNull);
    expect(st.daysLabel, 'مفتوح');
    expect(st.shortLine, 'مفتوح');
    expect(st.durationLabel, '—');
  });

  test('متجر ١١: من ١ ديسمبر لـ١ يناير من غير days_left — الأيام بتتحسب من التواريخ', () {
    final st = subStateOf({
      'plan_name': 'باقة النسبة 5%',
      'status': 'active',
      'starts_at': '2026-12-01T12:00:00Z',
      'ends_at': '2027-01-01T12:00:00Z',
    }, now: now);
    expect(st.phase, SubPhase.active);
    expect(st.daysLeft, 25);
    expect(st.daysLabel, '25 يوم');
    expect(st.durationLabel, '31 يوم');
    expect(st.shortLine, 'فاضل 25 يوم');
  });

  test('اشتراك ملغي بيفضل ملغي حتى لو تاريخ النهاية لسه', () {
    final st = subStateOf(
        sub({
          'status': 'cancelled',
          'starts_at': '2026-12-01T12:00:00Z',
          'ends_at': '2027-01-01T12:00:00Z',
        }),
        now: now);
    expect(st.phase, SubPhase.cancelled);
    expect(st.pill, 'ملغي');
    expect(st.daysLeft, 0);
  });

  test('السيرفر قال منتهي والتواريخ لسه ماخلصتش: التواريخ هى الحكم', () {
    final st = subStateOf(
        sub({
          'status': 'expired',
          'starts_at': '2026-12-01T12:00:00Z',
          'ends_at': '2027-01-01T12:00:00Z',
        }),
        now: now);
    expect(st.phase, SubPhase.active);
    expect(st.daysLeft, 25);
  });

  test('من غير اشتراك خالص', () {
    final st = subStateOf(null, now: now);
    expect(st.phase, SubPhase.none);
    expect(st.shortLine, 'مفيش اشتراك');
  });
}
