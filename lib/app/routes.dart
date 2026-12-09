import 'package:material_ui/material_ui.dart';

import '../features/ads/presentation/ads_page.dart';
import '../features/discounts/presentation/discounts_page.dart';
import '../features/availability/presentation/availability_page.dart';
import '../features/blocked/presentation/blocked_page.dart';
import '../features/hours/presentation/hours_page.dart';
import '../features/menu/presentation/addons_page.dart';
import '../features/menu/presentation/menu_page.dart';
import '../features/orders/presentation/orders_page.dart';
import '../features/overview/presentation/overview_page.dart';
import '../features/reports/presentation/reports_page.dart';
import '../features/store/presentation/store_page.dart';
import '../features/subscription/presentation/subscription_page.dart';

/// شاشة من شاشات اللوحة: المسار، الاسم فى القايمة، المجموعة، الأيقونة، والصفحة.
/// الترتيب هنا هو ترتيب القايمة الجانبية.
class AppRoute {
  final String path;
  final String title;
  final String group;
  final IconData icon;
  final Widget Function() build;
  const AppRoute(this.path, this.title, this.group, this.icon, this.build);
}

/// كل شاشة فى مكان واحد: المجموعة بتتنظم بالمجال (المتجر/التشغيل/المالية...)
/// عشان اللوحة تكبر من غير لغبطة.
final List<AppRoute> appRoutes = [
  AppRoute('overview', 'نظرة عامة', 'الرئيسية', Icons.dashboard_outlined, () => const OverviewPage()),
  AppRoute('orders', 'الطلبات', 'المتجر', Icons.receipt_long_outlined, () => const OrdersPage()),
  AppRoute('menu', 'المنيو', 'المتجر', Icons.menu_book_outlined, () => const MenuPage()),
  AppRoute('addons', 'الإضافات', 'المتجر', Icons.tune, () => const AddonsPage()),
  AppRoute('discounts', 'الخصومات', 'المتجر', Icons.local_offer_outlined, () => const DiscountsPage()),
  AppRoute('availability', 'الإيقاف والإخفاء', 'المتجر', Icons.toggle_on_outlined, () => const AvailabilityPage()),
  AppRoute('hours', 'المواعيد', 'المتجر', Icons.schedule_outlined, () => const HoursPage()),
  AppRoute('blocked', 'المحظورين', 'التشغيل', Icons.block_outlined, () => const BlockedPage()),
  AppRoute('reports', 'التقارير', 'المالية', Icons.query_stats_outlined, () => const ReportsPage()),
  AppRoute('subscription', 'الاشتراك والفواتير', 'المالية', Icons.workspace_premium_outlined, () => const SubscriptionPage()),
  AppRoute('ads', 'الإعلانات', 'التسويق', Icons.campaign_outlined, () => const AdsPage()),
  AppRoute('store', 'إعدادات المتجر', 'الإعدادات', Icons.storefront_outlined, () => const StorePage()),
];

/// الشاشات اللى تظهر للتاجر فى القايمة. تبويب «الإعلانات» بيظهر بس لما
/// الإعلانات تكون مفعّلة للمتجر — كلام أحمد: التبويب الظاهر معناه الإعلان
/// مفتوح، واللى مش ظاهر معناه مش متفعّل.
List<AppRoute> visibleRoutes({required bool adsEnabled}) =>
    appRoutes.where((r) => r.path != 'ads' || adsEnabled).toList();

int routeIndex(String? path) {
  final k = appRoutes.indexWhere((r) => r.path == path);
  return k < 0 ? 0 : k;
}

/// أسماء مسارات قديمة أو مختصرة لسه بتوصل في لينكات محفوظة عند التجار أو في
/// إشعارات قديمة. من غير الخريطة دي بتروح «نظرة عامة» في صمت، والتاجر يفتكر
/// إن اللينك بايظ. كل مفتاح بيشاور على مسار حقيقي في [appRoutes].
const Map<String, String> routeAliases = {
  'finance': 'reports',
  'settings': 'store',
  'ads-prices': 'ads',
};

/// الشاشة اللي اللوحة تفتح عليها أول تحميل.
///
/// المسار اللي في العنوان بيفوز دايمًا:
/// - مسار معروف (`/reports`) → تابته، حتى لو فيه تاب محفوظ من قبل.
/// - مسار من [routeAliases] (`/finance`) → تاب الشاشة اللي بيشاور عليها.
/// - مسار مجهول (`/whatever`) → «نظرة عامة»، مش آخر تاب اتفتح.
/// - مفيش مسار خالص (فتح الدومين لوحده) → آخر تاب محفوظ في نفس التاب، وإلا
///   الأولى. ده الحالة الوحيدة اللي التاب المحفوظ بيستخدم فيها.
int initialScreenIndex({required String? urlPath, required String? storedPath}) {
  if (urlPath != null && urlPath.isNotEmpty) {
    return routeIndex(routeAliases[urlPath] ?? urlPath);
  }
  return routeIndex(storedPath);
}
