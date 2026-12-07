import 'package:flutter_test/flutter_test.dart';
import 'package:sahaba_merchant/features/ads/presentation/ads_page.dart';

/// إحصاءات الحملة: كل رقم من رد السيرفر. المفتاح الناقص = «مش متاح» مش صفر،
/// لأن «0 ظهور» بيقول للتاجر إن حملته مش بتظهر وهى بتظهر.
void main() {
  test('الحقول كاملة: الأرقام زى ما السيرفر بعتها', () {
    final line = campaignStatsLine({
      'days_used': 1,
      'days_purchased': 10,
      'impressions_count': 83,
      'clicks_count': 0,
    });
    expect(line, '1 من 10 يوم • 83 ظهور • 0 نقرة');
  });

  test('الظهور والنقر ناقصين: «مش متاح» مش صفر', () {
    final line = campaignStatsLine({
      'days_used': 1,
      'days_purchased': 10,
    });
    expect(line, '1 من 10 يوم • مش متاح • مش متاح');
    expect(line.contains('0 ظهور'), isFalse);
    expect(line.contains('0 نقرة'), isFalse);
  });

  test('أيام الاستخدام ناقصة: «مش متاح» والأرقام التانية بتفضل', () {
    final line = campaignStatsLine({
      'impressions_count': 465,
      'clicks_count': 5,
    });
    expect(line, 'مش متاح • 465 ظهور • 5 نقرة');
  });

  test('صفر حقيقى من السيرفر بيفضل صفر', () {
    final line = campaignStatsLine({
      'days_used': 0,
      'days_purchased': 7,
      'impressions_count': 0,
      'clicks_count': 0,
    });
    expect(line, '0 من 7 يوم • 0 ظهور • 0 نقرة');
  });
}
