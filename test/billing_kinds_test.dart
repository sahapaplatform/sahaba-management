// أنواع حركات دفتر الحساب في لوحة التاجر: كل نوع بيرجّعه السيرفر لازم يظهر
// بالعربي، والصفوف القديمة زي الجديدة — التعريب في الواجهة لكل صف.
import 'package:flutter_test/flutter_test.dart';

import 'package:sahaba_merchant/features/subscription/presentation/subscription_page.dart';

void main() {
  test('كل نوع حركة معروف له اسم عربي، مش مفتاح إنجليزي', () {
    for (final k in billingKinds) {
      final ar = billingKindAr(k);
      expect(ar, isNot(k), reason: '$k لسه بيطلع بمفتاحه');
      expect(ar.trim(), isNotEmpty);
      expect(RegExp('[a-zA-Z_]').hasMatch(ar), isFalse, reason: '$k: $ar');
    }
  });

  test('مفيش نوع متكرر في القائمة', () {
    expect(billingKinds.toSet().length, billingKinds.length);
  });

  test('الأنواع اللي كانت ناقصة وظهرت إنجليزي على الشاشة', () {
    expect(billingKindAr('coupon_discount'), 'خصم كوبون');
    expect(billingKindAr('cancel_penalty'), 'غرامة إلغاء');
    expect(billingKindAr('refund_food'), 'مرتجع أكل');
    expect(billingKindAr('cancel_trip'), 'إلغاء توصيل');
    expect(billingKindAr('ads_credit'), 'رصيد إعلانات');
  });

  test('الأنواع القديمة زي ما هي (مفيش تغيير في نص ظاهر)', () {
    expect(billingKindAr('commission'), 'عمولة');
    expect(billingKindAr('platform_discount'), 'خصم ممول من سحابة');
    expect(billingKindAr('settlement'), 'دفعة اتسددت');
  });

  test('نوع مجهول: «نوع غير معروف» مش المفتاح الخام', () {
    expect(billingKindAr('some_future_kind'), 'نوع غير معروف');
  });
}
