// حالات الحملات وطلبات الإعلانات: مفيش كود إنجليزي على الشاشة.
// السيرفر بيرجّع active / paused / rejected / ... والخريطة في الواجهة.
import 'package:flutter_test/flutter_test.dart';

import 'package:sahaba_merchant/features/ads/presentation/ads_page.dart';

const _campaignStatuses = <String>[
  'active',
  'paused',
  'pending',
  'under_review',
  'approved',
  'rejected',
  'failed',
  'finished',
  'expired',
  'closed',
  'cancelled',
  'refund_pending',
  'duplicate',
];

void main() {
  test('كل حالات الحملات معروفة ليها اسم عربي', () {
    for (final s in _campaignStatuses) {
      final (label, _) = campaignStatusPill(s);
      expect(label, isNot(s), reason: '$s لسه بيطلع بكوده');
      expect(label.trim(), isNotEmpty);
      expect(RegExp('[a-zA-Z_]').hasMatch(label), isFalse,
          reason: '$s طالع فيه إنجليزي: $label');
    }
  });

  test('الأسماء اللي أحمد طلبها بالحرف', () {
    expect(campaignStatusPill('active').$1, 'شغالة');
    expect(campaignStatusPill('paused').$1, 'موقوفة');
    expect(campaignStatusPill('rejected').$1, 'مرفوضة');
    expect(campaignStatusPill('finished').$1, 'منتهية');
    expect(campaignStatusPill('pending').$1, 'بانتظار المراجعة');
  });

  test('حالة مش معروفة: «حالة غير معروفة» مش الكود', () {
    expect(campaignStatusPill('something_new').$1, 'حالة غير معروفة');
    expect(adsRequestStatusPill('something_new').$1, 'حالة غير معروفة');
  });

  test('حالات طلبات الإعلانات عربي كلها', () {
    for (final s in ['approved', 'rejected', 'cancelled', 'pending', 'under_review']) {
      final (label, _) = adsRequestStatusPill(s);
      expect(RegExp('[a-zA-Z_]').hasMatch(label), isFalse, reason: '$s: $label');
    }
    expect(adsRequestStatusPill('approved').$1, 'اتوافق');
    expect(adsRequestStatusPill('rejected').$1, 'مرفوض');
  });
}
