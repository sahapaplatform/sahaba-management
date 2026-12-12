import 'package:flutter_test/flutter_test.dart';
import 'package:sahaba_merchant/features/shell/presentation/shell.dart';

/// شريط المستحقات: حالة الطلبات من `can_take_orders` مش من `due`.
/// الباج: البانر كان بيقول «مفيش طلبات جديدة» والمتجر بيستقبل طلبات.
void main() {
  test('مستحقات والطلبات شغالة: البانر ميقولش إن الطلبات واقفة', () {
    final t = accountBannerText(
        expired: false, balance: 9.6, canTakeOrders: true, debtOverLimit: false);
    expect(t, 'إجمالي المستحق 9.60 ج.م. الطلبات شغالة، والإعلانات متوقفة لحد السداد.');
    expect(t.contains('مفيش طلبات'), isFalse);
  });

  test('مستحقات والطلبات واقفة: النسخة القوية', () {
    final t = accountBannerText(
        expired: false, balance: 9.6, canTakeOrders: false, debtOverLimit: false);
    expect(t,
        'إجمالي المستحق 9.60 ج.م. بياناتك بتشوفها عادى، بس مفيش طلبات جديدة ولا إعلانات لحد ما تسدد.');
  });

  test('السيرفر ما قالش: منأكدش إن الطلبات واقفة', () {
    final t = accountBannerText(
        expired: false, balance: 9.6, canTakeOrders: null, debtOverLimit: false);
    expect(t, 'إجمالي المستحق 9.60 ج.م. بياناتك بتشوفها عادى، والإعلانات متوقفة لحد السداد.');
    expect(t.contains('مفيش طلبات'), isFalse);
    expect(t.contains('الطلبات شغالة'), isFalse);
  });

  test('عدّى حد المديونية: البانر بيقول كده', () {
    final t = accountBannerText(
        expired: false, balance: 600, canTakeOrders: true, debtOverLimit: true);
    expect(t.contains('وصلت حد المديونية'), isTrue);
    expect(t.startsWith('إجمالي المستحق 600 ج.م.'), isTrue);
  });

  test('الاشتراك خلص: رسالة التجديد مش رسالة المستحقات', () {
    final t = accountBannerText(
        expired: true, balance: 0, canTakeOrders: true, debtOverLimit: false);
    expect(t.contains('اشتراك متجرك خلص'), isTrue);
    expect(t.contains('الطلبات شغالة'), isFalse);
  });
}
