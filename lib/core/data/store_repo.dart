import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../network/api.dart';
import '../network/merchant_api.dart';
import '../utils/format.dart';
import 'reports_by_range.dart';

/// مصدر البيانات الوحيد للوحة: كل الشاشات بتقرا من هنا، وكل نداء بيمر على
/// توكن المتجر، فمفيش شاشة بتقدر تشوف غير بيانات متجرها.
class StoreRepo extends ChangeNotifier {
  StoreRepo._();
  static final StoreRepo i = StoreRepo._();

  // ---------- الطلبات ----------
  List<Map<String, dynamic>> orders = [];
  bool ordersLoading = false;
  bool ordersError = false;
  DateTime? ordersAt;
  bool hasOlder = false;
  bool loadingOlder = false;
  String? _oldest;

  // ---------- المنيو ----------
  List<Map<String, dynamic>> items = [];
  bool itemsLoading = false;
  bool itemsError = false;

  // ---------- منيو كامل بالأسعار (دالة اللوحة) ----------
  List<Map<String, dynamic>> menu = [];
  bool menuLoading = false;
  bool menuError = false;

  // ---------- الاشتراك والفواتير ----------
  Map<String, dynamic>? subscription;
  Map<String, dynamic>? billing;
  bool accountsLoading = false;
  bool accountsError = false;

  // ---------- الدفعات المسجّلة (قراءة بس من `app/payments`) ----------
  List<Map<String, dynamic>> payments = [];
  Map<String, dynamic>? paymentsTotals;
  bool paymentsLoading = false;
  bool paymentsError = false;
  bool paymentsHidden = false;
  bool paymentsHasMore = false;
  static const paymentsPageSize = 50;

  // ---------- الفواتير: شهور دفتر الحساب وحركاتها ----------
  List<Map<String, dynamic>> invoiceMonths = [];
  List<Map<String, dynamic>> invoiceEntries = [];
  bool invoicesLoading = false;
  bool invoicesError = false;
  // 2026-12-09: تفصيل حساب التاجر مع المنصة من `merchant/billing` (نفس دالة
  // billing_summary_v2 + مصروف الإعلانات + تجميع قيود كل أوردر). كل الأرقام من السيرفر.
  Map<String, dynamic>? billingDetail;

  // ---------- التقارير ----------
  // 2026-12-10: رد لكل فترة لوحده (today/week/month). قبل كده كان رد واحد مشترك
  // بين النظرة العامة والتقارير، فكل تحميل كان بيمسح رد التانية.
  final ReportsByRange reports = ReportsByRange();

  Map<String, dynamic>? reportFor(String range) => reports.data(range);
  bool reportLoadingFor(String range) => reports.loading(range);
  bool reportErrorFor(String range) => reports.error(range);

  bool get merchantAvailable => MerchantApi.available;

  void reset() {
    orders = [];
    menu = [];
    items = [];
    subscription = null;
    billing = null;
    payments = [];
    paymentsTotals = null;
    paymentsHidden = false;
    paymentsHasMore = false;
    invoiceMonths = [];
    invoiceEntries = [];
    billingDetail = null;
    reports.clear();
    hasOlder = false;
    _oldest = null;
    ordersAt = null;
    notifyListeners();
  }

  /// أى 401 معناه الجلسة انتهت — الشاشات بتقرا الفلاج ده وتطلع لشاشة الدخول.
  void _fail(Object e) {
    if (e is ApiError && e.isAuth) {
      (onExpired ?? Api.onAuthExpired)?.call();
    }
  }

  VoidCallback? onExpired;

  // ===================== الطلبات =====================

  Future<void> loadOrders({bool quiet = false}) async {
    if (!quiet) {
      ordersLoading = true;
      ordersError = false;
      notifyListeners();
    }
    try {
      final j = await MerchantApi.get('merchant/orders', query: {'limit': '200'});
      final got = (j['orders'] as List?) ?? [];
      orders = got.map((e) => Map<String, dynamic>.from(e as Map)).toList();
      ordersAt = clockNow();
      ordersError = false;
      _oldest = orders.isEmpty ? null : '${orders.last['created_at']}';
      hasOlder = orders.length >= 200;
    } catch (e) {
      _fail(e);
      ordersError = true;
    } finally {
      ordersLoading = false;
      notifyListeners();
    }
  }

  /// صفحة أقدم من آخر طلب عندنا (تاريخ كامل بدل آخر ٢٠٠ بس).
  Future<void> loadOlderOrders() async {
    final before = _oldest;
    if (before == null || loadingOlder || !hasOlder) return;
    loadingOlder = true;
    notifyListeners();
    try {
      final j = await MerchantApi.get('merchant/orders',
          query: {'before': before, 'limit': '100'});
      final got = ((j['orders'] as List?) ?? [])
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();
      if (got.isEmpty) {
        hasOlder = false;
      } else {
        orders = [...orders, ...got];
        _oldest = '${got.last['created_at']}';
        hasOlder = j['has_more'] == true;
      }
    } catch (e) {
      _fail(e);
      hasOlder = false;
    } finally {
      loadingOlder = false;
      notifyListeners();
    }
  }

  /// بحث فى كل تاريخ المتجر (مش بس آخر ٢٠٠).
  Future<List<Map<String, dynamic>>> searchOrders(String q) async {
    if (q.trim().isEmpty) return orders;
    final j = await MerchantApi.get('merchant/orders',
        query: {'q': q.trim(), 'limit': '100'});
    return ((j['orders'] as List?) ?? [])
        .map((e) => Map<String, dynamic>.from(e as Map))
        .toList();
  }

  Future<void> setOrderStatus(String id, String status, {String? reason}) async {
    // تغيير الحالة بقى على دالة اللوحة (توكن merchant) — دالة api مش بتقبل توكن اللوحة.
    await MerchantApi.send('PATCH', 'merchant/orders/$id/status',
        body: {'status': status, 'reason': ?reason});
    await loadOrders(quiet: true);
  }

  Future<void> cashCollected(String id) async {
    await Api.call('PATCH', 'app/orders/$id/cash-collected');
    await loadOrders(quiet: true);
  }

  // ===================== المنيو =====================

  Future<void> loadItems({bool quiet = false}) async {
    if (!quiet) {
      itemsLoading = true;
      itemsError = false;
      notifyListeners();
    }
    try {
      final j = await MerchantApi.get('merchant/items');
      items = ((j['items'] as List?) ?? [])
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();
      itemsError = false;
    } catch (e) {
      _fail(e);
      itemsError = true;
    } finally {
      itemsLoading = false;
      notifyListeners();
    }
  }

  Future<void> setItemAvailable(Map<String, dynamic> it, bool v) async {
    final old = it['is_available'];
    it['is_available'] = v;
    notifyListeners();
    try {
      await MerchantApi.send('PATCH', 'merchant/items/${it['id']}', body: {'is_available': v});
    } catch (e) {
      it['is_available'] = old;
      notifyListeners();
      rethrow;
    }
  }

  Future<void> setOptionActive(Map<String, dynamic> o, bool v) async {
    final old = o['is_active'];
    o['is_active'] = v;
    notifyListeners();
    try {
      await MerchantApi.send('PATCH', 'merchant/modifier-options/${o['id']}',
          body: {'is_active': v});
    } catch (e) {
      o['is_active'] = old;
      notifyListeners();
      rethrow;
    }
  }

  /// سويتش واحد لمجموعة إضافات كاملة: بيشغّل/يقفل كل خياراتها.
  Future<void> setGroupActive(Map<String, dynamic> g, bool v) async {
    for (final o in (g['options'] as List?) ?? []) {
      final m = Map<String, dynamic>.from(o as Map);
      if ((m['is_active'] == true) != v) await setOptionActive(m, v);
    }
  }

  /// منيو المتجر بالأسعار والأقسام. لو دالة اللوحة لسه مش متاحة بنرجع
  /// للأصناف من دالة التطبيق (من غير أسعار) بدل ما الشاشة تفضل فاضية.
  Future<void> loadMenu({bool quiet = false}) async {
    if (!quiet) {
      menuLoading = true;
      menuError = false;
      notifyListeners();
    }
    try {
      final j = await MerchantApi.get('merchant/menu');
      menu = ((j['categories'] as List?) ?? [])
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();
      menuError = false;
    } catch (e) {
      _fail(e);
      menuError = true;
      menu = [];
    } finally {
      menuLoading = false;
      notifyListeners();
    }
  }

  // ===================== الخصومات =====================
  // التاجر بيعمل خصم على منيوه، وبيسرى على طول من غير موافقة المنصة.
  // نفس جدول discounts اللى الأدمن بيكتب فيه، فشاشة المنصة بتشوفه فورًا.

  List<Map<String, dynamic>> discounts = [];
  bool discountsLoading = false;
  bool discountsError = false;

  Future<void> loadDiscounts({bool quiet = false}) async {
    if (!quiet) {
      discountsLoading = true;
      discountsError = false;
      notifyListeners();
    }
    try {
      final j = await MerchantApi.get('merchant/discounts');
      discounts = ((j['discounts'] as List?) ?? const [])
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();
      discountsError = false;
    } catch (e) {
      _fail(e);
      discountsError = true;
      discounts = [];
    } finally {
      discountsLoading = false;
      notifyListeners();
    }
  }

  Future<void> createDiscount(Map<String, dynamic> body) async {
    await MerchantApi.send('POST', 'merchant/discounts', body: body);
    await loadDiscounts(quiet: true);
  }

  Future<void> updateDiscount(String id, Map<String, dynamic> patch) async {
    await MerchantApi.send('PATCH', 'merchant/discounts/$id', body: patch);
    await loadDiscounts(quiet: true);
  }

  Future<void> deleteDiscount(String id) async {
    await MerchantApi.send('DELETE', 'merchant/discounts/$id');
    await loadDiscounts(quiet: true);
  }

  // ===================== الاشتراك والحسابات =====================

  Map<String, dynamic>? _account;

  Future<void> loadAccounts({bool quiet = false}) async {
    if (!quiet) {
      accountsLoading = true;
      accountsError = false;
      notifyListeners();
    }
    try {
      final s = await MerchantApi.get('merchant/account');
      _account = s;
      subscription = s['subscription'] is Map
          ? Map<String, dynamic>.from(s['subscription'] as Map)
          : null;
      accountsError = false;
    } catch (e) {
      // كارت الاشتراك وكارت الحسابات قاعدين فى لوحة التاجر بشكل دايم — كلام
      // أحمد 2026-12-07: إخفاؤهم بيخص تطبيق العميل/الاستقبال بس. فمهما رجّع
      // السيرفر (STORE_ACCOUNTS_HIDDEN) إحنا مابنخفيش الكروت هنا خالص؛ بنعرض
      // خطأ وزرار «حاول تاني» والمتجر يفضل شايف مكانهم.
      _fail(e);
      accountsError = true;
    }
    try {
      final acc = _account ?? await MerchantApi.get('merchant/account');
      // الخريطة دي هي عقد `merchant/account` اللي الكارت بيقرا منه: كل حقل
      // السيرفر بيرجّعه وبنستخدمه لازم يتكتب هنا بالاسم. المفتاح الناقص بيرجع
      // null والشاشة بتقول «مش متاح» — مش صفر. (باج ٢٠٢٦-١٢-٠٨: `delivered_orders`
      // كان ناقص، فالكارت كان بيقول ٠ والمتجر عنده ٣٨ طلب متسلّم.)
      // `cap_reached` جوه `subscription`، و`can_request_ads`/`support_whatsapp`
      // بيقروا من `AccountRepo` على نفس النداء — مش محتاجينهم هنا.
      billing = {
        'balance': acc['balance'],
        'month_total': acc['month_total'],
        // عدد الطلبات اللي اتسلمت الشهر ده، وتفصيل الدفتر بالنوع (month_totals).
        'delivered_orders': acc['delivered_orders'],
        'month_totals': acc['month_totals'],
        'due': acc['due'],
        'expired': acc['expired'],
        // أرقام المديونية من نفس الرد — السيرفر هو اللي بيحسبها.
        'debt': acc['debt'],
        'debt_limit': acc['debt_limit'],
        'debt_over_limit': acc['debt_over_limit'],
        'grace_days_left': acc['grace_days_left'],
        // الدفعات والترحيل: بتيجى من نفس الرد بعد ١١٤. لو السيرفر لسه مش
        // بيرجّعها، بتفضل null والكارت بيخفى البلوك بدل ما يعرض صفر كذّاب.
        'payments_total': acc['payments_total'],
        'carried_total': acc['carried_total'],
        'net_after_payments': acc['net_after_payments'],
      };
    } catch (_) {}
    await loadPayments();
    // الفواتير وحساب التاجر مع المنصة: `merchant/billing` (دالة التاجر، توكن typ=merchant)
    // بيرجع نفس شكل billing_summary_v2 (months + entries) وزيادة تفصيل الشهر:
    // إجمالي العمولة ورسوم البوابة، عدد الأوردرات المدفوعة إلكتروني، مصروف الإعلانات،
    // وتجميع قيود كل أوردر. كل الأرقام من القاعدة — مفيش حساب في التطبيق.
    // (قبل 2026-12-09 كان النداء `app/billing` وهو بيقبل توكن typ=app بس، فكان بيرد 401
    //  وقسم الفواتير كان دايماً بيقول «مقدرناش نجيب حركات الحساب».)
    invoicesLoading = true;
    try {
      final j = await MerchantApi.get('billing') as Map;
      billingDetail = Map<String, dynamic>.from(j);
      invoiceMonths = (j['months'] as List?)
              ?.whereType<Map>()
              .map((e) => Map<String, dynamic>.from(e))
              .toList() ??
          [];
      invoiceEntries = (j['entries'] as List?)
              ?.whereType<Map>()
              .map((e) => Map<String, dynamic>.from(e))
              .toList() ??
          [];
      invoicesError = false;
    } catch (e) {
      billingDetail = null;
      invoiceMonths = [];
      invoiceEntries = [];
      // مفيش _fail هنا: فشل نداء الفواتير مش جلسة بايظة، والكارت بيقول الجملة الواضحة.
      invoicesError = true;
    }
    invoicesLoading = false;
    accountsLoading = false;
    notifyListeners();
  }

  /// الدفعات المسجّلة: قراءة بس من `app/payments`. المبلغ بييجي نص عشري
  /// ("250.50") فبنحوّله صراحةً هنا — مفيش `as num`. و`STORE_ACCOUNTS_HIDDEN`
  /// معناها الكارت مخفي للمتجر، مش خطأ: القايمة تختفي.
  Future<void> loadPayments({bool more = false}) async {
    if (paymentsLoading) return;
    paymentsLoading = true;
    if (!more) {
      paymentsError = false;
      notifyListeners();
    }
    final offset = more ? payments.length : 0;
    try {
      final j = await Api.call('GET', 'app/payments',
          query: {'limit': '$paymentsPageSize', 'offset': '$offset'}) as Map;
      final got = (j['payments'] as List?)
              ?.whereType<Map>()
              .map((e) => Map<String, dynamic>.from(e))
              .toList() ??
          [];
      payments = more ? [...payments, ...got] : got;
      paymentsTotals = j['totals'] is Map
          ? Map<String, dynamic>.from(j['totals'] as Map)
          : null;
      paymentsHasMore = got.length >= paymentsPageSize;
      paymentsHidden = false;
      paymentsError = false;
    } catch (e) {
      if (e is ApiError && e.code == 'STORE_ACCOUNTS_HIDDEN') {
        payments = [];
        paymentsTotals = null;
        paymentsHasMore = false;
        paymentsHidden = true;
        paymentsError = false;
      } else if (e is ApiError && e.isAuth) {
        // نفس السبب: `app/payments` بترفض توكن لوحة التاجر بـ401. ده مش انتهاء
        // جلسة، فمابنطلعش المتجر برة اللوحة — بنعرض خطأ على القايمة بس.
        payments = [];
        paymentsTotals = null;
        paymentsHasMore = false;
        paymentsError = true;
      } else {
        _fail(e);
        paymentsError = true;
      }
    } finally {
      paymentsLoading = false;
      notifyListeners();
    }
  }

  // ===================== التقارير =====================

  Future<void> loadReport(String range) async {
    reports.start(range);
    notifyListeners();
    try {
      final j = await MerchantApi.get('merchant/reports',
          query: {'range': range});
      reports.ok(range, j);
    } catch (e) {
      _fail(e);
      reports.fail(range);
    } finally {
      notifyListeners();
    }
  }

  // ===================== المناديب =====================

  // ===================== تعديل المنيو =====================
  // كل عملية بتقرا المنيو من السيرفر بعدها، عشان الشاشة تعرض الحقيقة
  // مش نسخة محلية ممكن تختلف عن الباقى.

  Future<void> createCategory(String name,
      {String? description, String? imageUrl, bool isActive = true}) async {
    await MerchantApi.send('POST', 'merchant/categories', body: {
      'name': name,
      'is_active': isActive,
      if (description != null && description.trim().isNotEmpty)
        'description': description.trim(),
      if (imageUrl != null && imageUrl.trim().isNotEmpty) 'image_url': imageUrl.trim(),
    });
    await loadMenu(quiet: true);
  }

  Future<void> updateCategory(String id, Map<String, dynamic> patch) async {
    await MerchantApi.send('PATCH', 'merchant/categories/$id', body: patch);
    await loadMenu(quiet: true);
  }

  Future<void> deleteCategory(String id) async {
    await MerchantApi.send('DELETE', 'merchant/categories/$id');
    await loadMenu(quiet: true);
  }

  /// صنف جديد. لو اتبعتت [groupIds] بتربط الإضافات بالصنف بعد الإنشاء.
  Future<String?> createItem({
    required String categoryId,
    required String name,
    required num price,
    String? description,
    String? imageUrl,
    bool isAvailable = true,
    List<String> groupIds = const [],
  }) async {
    final j = await MerchantApi.send('POST', 'merchant/items', body: {
      'category_id': categoryId,
      'name': name,
      'price': price,
      'is_available': isAvailable,
      if (description != null && description.trim().isNotEmpty)
        'description': description.trim(),
      if (imageUrl != null && imageUrl.trim().isNotEmpty) 'image_url': imageUrl.trim(),
    });
    final id = (j['item'] as Map?)?['id'] as String?;
    if (id != null && groupIds.isNotEmpty) {
      await MerchantApi.send('PUT', 'merchant/items/$id/modifier-groups',
          body: {'group_ids': groupIds});
    }
    await loadMenu(quiet: true);
    return id;
  }

  Future<void> updateItem(String id, Map<String, dynamic> patch,
      {List<String>? groupIds}) async {
    if (patch.isNotEmpty) {
      await MerchantApi.send('PATCH', 'merchant/items/$id', body: patch);
    }
    if (groupIds != null) {
      await MerchantApi.send('PUT', 'merchant/items/$id/modifier-groups',
          body: {'group_ids': groupIds});
    }
    await loadMenu(quiet: true);
  }

  Future<void> deleteItem(String id) async {
    await MerchantApi.send('DELETE', 'merchant/items/$id');
    await loadMenu(quiet: true);
  }

  /// ترتيب الأقسام: بيبدّل مكان القسم مع اللى جنبه، وبيعيد ترقيم الكل
  /// (10، 20، 30…) عشان الأرقام القديمة المتساوية متلخبطش الترتيب.
  Future<void> moveCategory(String id, int delta) async {
    final ids = menu.map((c) => '${c['id']}').toList();
    final i = ids.indexOf(id);
    final j = i + delta;
    if (i < 0 || j < 0 || j >= ids.length) return;
    final t = ids[i];
    ids[i] = ids[j];
    ids[j] = t;
    for (var k = 0; k < ids.length; k++) {
      await MerchantApi.send('PATCH', 'merchant/categories/${ids[k]}',
          body: {'sort_order': (k + 1) * 10});
    }
    await loadMenu(quiet: true);
  }

  /// ترتيب صنف جوه قسمه.
  Future<void> moveItem(String categoryId, String id, int delta) async {
    final cat = menu.firstWhere((c) => '${c['id']}' == categoryId,
        orElse: () => <String, dynamic>{});
    final items = ((cat['items'] as List?) ?? const [])
        .map((e) => Map<String, dynamic>.from(e as Map))
        .toList();
    final ids = items.map((e) => '${e['id']}').toList();
    final i = ids.indexOf(id);
    final j = i + delta;
    if (i < 0 || j < 0 || j >= ids.length) return;
    final t = ids[i];
    ids[i] = ids[j];
    ids[j] = t;
    for (var k = 0; k < ids.length; k++) {
      await MerchantApi.send('PATCH', 'merchant/items/${ids[k]}',
          body: {'sort_order': (k + 1) * 10});
    }
    await loadMenu(quiet: true);
  }

  // ===================== الإضافات =====================

  List<Map<String, dynamic>> addons = [];
  bool addonsLoading = false;
  bool addonsError = false;

  Future<void> loadAddons({bool quiet = false}) async {
    if (!quiet) {
      addonsLoading = true;
      addonsError = false;
      notifyListeners();
    }
    try {
      final j = await MerchantApi.get('merchant/modifier-groups');
      addons = ((j['groups'] as List?) ?? const [])
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();
      addonsError = false;
    } catch (e) {
      _fail(e);
      addonsError = true;
    } finally {
      addonsLoading = false;
      notifyListeners();
    }
  }

  Future<void> createGroup(String name, {num sort = 0}) async {
    await MerchantApi.send('POST', 'merchant/modifier-groups',
        body: {'name': name, 'sort_order': sort.toInt()});
    await loadAddons(quiet: true);
  }

  Future<void> updateGroup(String id, Map<String, dynamic> patch) async {
    await MerchantApi.send('PATCH', 'merchant/modifier-groups/$id', body: patch);
    await loadAddons(quiet: true);
  }

  Future<void> deleteGroup(String id) async {
    await MerchantApi.send('DELETE', 'merchant/modifier-groups/$id');
    await loadAddons(quiet: true);
    await loadMenu(quiet: true);
  }

  Future<void> createOption(String groupId, String name, num price) async {
    await MerchantApi.send('POST', 'merchant/modifier-options',
        body: {'modifier_group_id': groupId, 'name': name, 'price': price});
    await loadAddons(quiet: true);
  }

  Future<void> updateOption(String id, Map<String, dynamic> patch) async {
    await MerchantApi.send('PATCH', 'merchant/modifier-options/$id', body: patch);
    await loadAddons(quiet: true);
  }

  Future<void> deleteOption(String id) async {
    await MerchantApi.send('DELETE', 'merchant/modifier-options/$id');
    await loadAddons(quiet: true);
  }

  // ===================== أحجام الصنف =====================
  // الصنف اللى بيتباع بأحجام (وسط/كبير): كل حجم له سعر، والعميل بيشوف
  // «يبدأ من» أرخص حجم. أى تعديل بيرجّع المنيو من السيرفر عشان الشاشة
  // تعرض الأحجام الجديدة على طول.

  Future<void> createVariant(String itemId, String name, num price) async {
    await MerchantApi.send('POST', 'merchant/items/$itemId/variants',
        body: {'name': name, 'price': price});
    await loadMenu(quiet: true);
  }

  Future<void> updateVariant(String id, Map<String, dynamic> patch) async {
    await MerchantApi.send('PATCH', 'merchant/variants/$id', body: patch);
    await loadMenu(quiet: true);
  }

  /// مسح حجم. بنبعت سعر الصنف نفسه مع المسح عشان السيرفر لما آخر حجم
  /// يتمسح يرجّع الصنف للسعر اللى التاجر شايفه فى الفورم، مش لسعر الحجم
  /// اللى اتمسح.
  Future<void> deleteVariant(String id, {num? price}) async {
    await MerchantApi.send('DELETE', 'merchant/variants/$id',
        body: price == null ? null : {'price': price});
    await loadMenu(quiet: true);
  }

  /// سعر الصنف الحالى من آخر منيو محمّل. بيتقرا وقت المسح عشان يبقى السعر
  /// المحفوظ على السيرفر، مش اللى مكتوب فى الخانة ولسه ماتحفظش.
  num itemPrice(String itemId) {
    for (final c in menu) {
      for (final i in ((c['items'] as List?) ?? const [])) {
        final m = i as Map;
        if ('${m['id']}' == itemId) return num.tryParse('${m['price']}') ?? 0;
      }
    }
    return 0;
  }

  /// أحجام صنف من آخر منيو محمّل (بعد أى تعديل بيبقى محدّث).
  List<Map<String, dynamic>> variantsOf(String itemId) {
    for (final c in menu) {
      for (final i in ((c['items'] as List?) ?? const [])) {
        if ('${(i as Map)['id']}' == itemId) {
          return (((i['variants'] as List?) ?? const []))
              .map((e) => Map<String, dynamic>.from(e as Map))
              .toList();
        }
      }
    }
    return const [];
  }

  /// بيرفع صورة ويرجّع رابطها العام. الرفع نفسه بيروح على التخزين مباشرة
  /// برابط موقّع، فالصورة الكبيرة مابتعديش على الدالة.
  Future<String> uploadImage(String kind, String ext, List<int> bytes) async {
    final j = await MerchantApi.send('POST', 'merchant/uploads',
        body: {'kind': kind, 'ext': ext});
    final r = await http.put(Uri.parse('${j['upload_url']}'),
        headers: {'content-type': '${j['content_type']}', 'x-upsert': 'true'},
        body: bytes);
    if (r.statusCode >= 300) throw ApiError(r.statusCode, 'UPLOAD_FAILED');
    return '${j['public_url']}';
  }
}
