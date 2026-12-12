import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:sahaba_merchant/core/data/session.dart';
import 'package:sahaba_merchant/core/data/store_repo.dart';
import 'package:sahaba_merchant/core/network/api.dart';
import 'package:sahaba_merchant/core/network/merchant_api.dart';
import 'package:sahaba_merchant/core/utils/format.dart';

/// سيرفر وهمى واحد بيرد على كل نداءات اللوحة ببيانات ثابتة، عشان لقطات
/// الشاشات (golden) تطلع بنفس المحتوى قبل وبعد إعادة التنظيم.
///
/// أى تغيير في شكل الردود هنا لازم يكون مقصود: اللقطات بتتقارن بيه.
class FakeServer {
  FakeServer({this.adsEnabled = true});

  final bool adsEnabled;
  final calls = <String>[];

  http.Client client() => MockClient((req) async {
    final p = req.url.path;
    calls.add('${req.method} $p');
    if (req.method == 'GET') {
      if (p.endsWith('/orders')) return _ok({'orders': orders});
      if (p.endsWith('/menu')) return _ok({'categories': menu});
      if (p.endsWith('/items')) return _ok({'items': items});
      if (p.endsWith('/modifier-groups')) return _ok({'groups': addons});
      if (p.endsWith('/hours')) return _ok({'hours': hours});
      if (p.endsWith('/blocked-phones')) return _ok({'items': blocked});
      if (p.endsWith('/discounts')) return _ok({'discounts': discounts});
      if (p.endsWith('/account')) return _ok(account);
      if (p.endsWith('/billing')) return _ok(billing);
      if (p.endsWith('/payments')) return _ok(payments);
      if (p.endsWith('/reports')) return _ok(report);
      if (p.endsWith('/store')) return _ok({'store': store});
      if (p.endsWith('/ads')) return _ok(ads);
    }
    return _ok(<String, dynamic>{});
  });

  http.Response _ok(Object j, [int code = 200]) =>
      http.Response.bytes(utf8.encode(jsonEncode(j)), code,
          headers: {'content-type': 'application/json; charset=utf-8'});

  // ---------- بيانات ثابتة ----------

  final store = <String, dynamic>{
    'id': 'r1',
    'slug': 'burger-lab',
    'name': 'برجر لاب',
    'phone': '01001234567',
    'address': 'سموحة، الإسكندرية',
    'store_type': 'مطاعم',
    'is_published': true,
    'is_accepting_orders': true,
  };

  Map<String, dynamic> get account => {
        'expired': false,
        'due': false,
        // نفس رد اللايف لمتجر التست بالحرف (٩:٣٠ م): balance −90.98،
        // month_total −90.98، payments_total 0، carried_total 0،
        // net_after_payments 157.48 (بعد فيكس الـAPI).
        'balance': -90.98,
        'month_total': -90.98,
        'delivered_orders': 42,
        'debt': 0,
        'debt_limit': 500,
        'debt_over_limit': false,
        'grace_days_left': 0,
        // الدفعات والترحيل (بعد ١١٤): بتظهر جوه كارت الحسابات قراءة بس.
        'payments_total': 0.0,
        'carried_total': 0.0,
        'net_after_payments': 157.48,
        'can_request_ads': true,
        'support_whatsapp': '201000000000',
        'subscription': {
          'plan_name': 'باقة شهرية',
          'status': 'active',
          'starts_at': '2026-12-01T00:00:00Z',
          'ends_at': '2026-12-31T00:00:00Z',
          'monthly_order_cap': 500,
          'orders_used': 42,
          'cap_reached': false,
          // 2026-12-09: نسبة العمولة والرسم الثابت لكل أوردر في كارت الباقة.
          'commission_percent': 3,
          'fixed_fee_per_order': 2.5,
        },
        // 120 رسوم سحابة − 210.98 خصم ممول = −90.98 = month_total.
        'month_totals': {
          'commission': 120.0,
          'platform_discount': -210.98,
        },
      };

  /// نداء `app/payments`: المبلغ نص عشري زي ما السيرفر بيبعته بالحرف.
  Map<String, dynamic> get payments => {
        'payments': <Map<String, dynamic>>[],
        'totals': {'to_sahaba': 0, 'to_merchant': 0, 'net': 0},
        'limit': 50,
        'offset': 0,
      };

  /// نداء `app/billing`: إجمالي كل شهر + حركاته (نفس شكل تطبيق الاستقبال).
  Map<String, dynamic> get billing => {
        // 2026-12-09: نفس شكل `merchant/billing` — months + entries زي الأول،
        // وزيادة تفصيل حساب التاجر مع المنصة اللي القسم الجديد بيقرا منه.
        'month': '2026-12-01',
        'entries_total': 2,
        'entries_offset': 0,
        'entries_limit': 100,
        'delivered_orders': 42,
        'commission_total': 60.0,
        'fixed_fee_total': 5.0,
        'gateway_total': 15.0,
        'electronic_orders': 3,
        'ads_spent_month': 80.0,
        'ads_charge_days': 4,
        'order_charges': [
          {'order_number': 326, 'commission': 45.0, 'gateway': 15.0, 'total': 60.0},
          {'order_number': 331, 'commission': 15.0, 'gateway': 0, 'total': 15.0},
        ],
        'balance': -90.98,
        'month_total': -90.98,
        'months': [
          {
            'month': '2026-12',
            'total': -90.98,
            'paid_total': 0,
            'carried_total': 0,
            'remaining': -90.98,
            'status': 'clear',
          },
        ],
        'entries': [
          {
            'period_month': '2026-12-01',
            'kind': 'commission',
            'amount': 120.0,
            'order_number': 326,
            'created_at': '2026-12-06T10:00:00Z',
          },
          {
            'period_month': '2026-12-01',
            'kind': 'platform_discount',
            'amount': -210.98,
            'created_at': '2026-12-06T10:00:00Z',
          },
        ],
      };

  /// تواريخ الطلبات بتتحسب من نص الليل النهاردة مش من «دلوقتي»، عشان الطلب
  /// يفضل «النهاردة» مهما كان وقت تشغيل التست. قبل كده كانت «دلوقتي ناقص ٣
  /// ساعات»، فلو الـCI اشتغل بين ١٢ و٣ الفجر الطلب يقع على إمبارح و«مبيعات
  /// النهاردة» تبقى صفر — يعني اللقطة كانت بتفشل حسب الساعة.
  /// الترتيب محفوظ: الفرق الأكبر بيطلع وقت أقدم.
  String _ago(Duration d) => clockNow().subtract(d).toUtc().toIso8601String();

  List<Map<String, dynamic>> get orders => [
    {
      'id': 'o1',
      'order_number': 118,
      'status': 'new',
      'order_type': 'delivery',
      'total': 245.0,
      'subtotal': 200.0,
      'delivery_fee': 25.0,
      'service_fee': 5.0,
      'coupon_discount': 0,
      'payment_method': 'cash',
      'payment_status': 'unpaid',
      'customer_name': 'محمود سيد',
      'customer_phone': '01122334455',
      'created_at': _ago(const Duration(hours: 3)),
      'delivery_address': 'سموحة، شارع فوزي معاذ',
      'address_landmark': 'أمام الصيدلية',
      'building_number': '12',
      'floor_number': '3',
      'apartment_number': '5',
      'customer_notes': 'من غير بصل',
      'delivery_distance_km': 2.4,
      'delivery_by': 'sahaba',
      'courier_name': 'أحمد مندوب',
      'courier_phone': '01099887766',
      'pickup_code': '4412',
      'return_code': '7821',
      'items': [
        {
          'name': 'كلاسيك برجر',
          'quantity': 2,
          'variant': 'كبير',
          'total_price': 150.0,
          'notes': 'كاتشب زيادة',
          'modifiers': [
            {'name': 'جبنة شيدر'},
            {'name': 'بيكون'},
          ],
        },
        {
          'name': 'بيبسي',
          'quantity': 1,
          'total_price': 50.0,
          'modifiers': <Map<String, dynamic>>[],
        },
      ],
    },
    {
      'id': 'o2',
      'order_number': 117,
      'status': 'ready',
      'order_type': 'pickup',
      'total': 95.0,
      'subtotal': 95.0,
      'delivery_fee': 0,
      'service_fee': 0,
      'coupon_discount': 0,
      'payment_method': 'cash',
      'payment_status': 'unpaid',
      'customer_name': 'سارة إبراهيم',
      'customer_phone': '01055443322',
      'created_at': _ago(const Duration(hours: 5)),
      'items': [
        {'name': 'تشيز برجر', 'quantity': 1, 'total_price': 95.0},
      ],
    },
    {
      'id': 'o3',
      'order_number': 116,
      'status': 'delivered',
      'order_type': 'delivery',
      'total': 310.0,
      'subtotal': 280.0,
      'delivery_fee': 30.0,
      'service_fee': 0,
      'coupon_discount': 0,
      'payment_method': 'card',
      'payment_status': 'paid',
      'customer_name': 'كريم فؤاد',
      'customer_phone': '01233445566',
      'created_at': _ago(const Duration(hours: 9)),
      'delivery_address': 'العصافرة، شارع ٤٥',
      'items': [
        {'name': 'دبل برجر', 'quantity': 1, 'total_price': 210.0},
        {'name': 'بطاطس', 'quantity': 2, 'total_price': 70.0},
      ],
    },
    {
      'id': 'o4',
      'order_number': 115,
      'status': 'cancelled',
      'order_type': 'delivery',
      'total': 120.0,
      'subtotal': 120.0,
      'payment_method': 'cash',
      'payment_status': 'unpaid',
      'customer_name': 'هدى مصطفى',
      'customer_phone': '01177889900',
      'created_at': _ago(const Duration(days: 2)),
      'cancellation_reason': 'العميل مردش',
      'items': [
        {'name': 'كلاسيك برجر', 'quantity': 1, 'total_price': 120.0},
      ],
    },
  ];

  final menu = <Map<String, dynamic>>[
    {
      'id': 'c1',
      'name': 'البرجر',
      'description': 'على الفحم',
      'image_url': '',
      'is_active': true,
      'items': [
        {
          'id': 'i1',
          'name': 'كلاسيك برجر',
          'price': 75,
          'is_available': true,
          'description': 'لحمة ١٢٠ جرام مع جبنة',
          'image_url': '',
          'pricing_mode': 'single',
          'modifier_groups': [
            {
              'id': 'g1',
              'name': 'الإضافات',
              'options': [
                {'id': 'op1', 'name': 'جبنة شيدر', 'price': 10, 'is_active': true},
                {'id': 'op2', 'name': 'بيكون', 'price': 15, 'is_active': true},
              ],
            },
          ],
          'variants': <Map<String, dynamic>>[],
        },
        {
          'id': 'i2',
          'name': 'دبل برجر',
          'price': 210,
          'is_available': false,
          'description': 'قطعتين لحمة',
          'image_url': '',
          'pricing_mode': 'variants',
          'modifier_groups': <Map<String, dynamic>>[],
          'variants': [
            {'id': 'v1', 'name': 'وسط', 'price': 190, 'is_available': true},
            {'id': 'v2', 'name': 'كبير', 'price': 210, 'is_available': true},
          ],
        },
      ],
    },
    {
      'id': 'c2',
      'name': 'المشروبات',
      'description': '',
      'image_url': '',
      'is_active': false,
      'items': [
        {
          'id': 'i3',
          'name': 'بيبسي',
          'price': 50,
          'is_available': true,
          'description': '',
          'image_url': '',
          'pricing_mode': 'single',
          'modifier_groups': <Map<String, dynamic>>[],
          'variants': <Map<String, dynamic>>[],
        },
      ],
    },
  ];

  final items = <Map<String, dynamic>>[
    {
      'id': 'i1',
      'name': 'كلاسيك برجر',
      'category': 'البرجر',
      'is_available': true,
      'modifier_groups': [
        {
          'id': 'g1',
          'name': 'الإضافات',
          'options': [
            {'id': 'op1', 'name': 'جبنة شيدر', 'is_active': true},
            {'id': 'op2', 'name': 'بيكون', 'is_active': false},
          ],
        },
      ],
    },
    {
      'id': 'i2',
      'name': 'دبل برجر',
      'category': 'البرجر',
      'is_available': false,
      'modifier_groups': <Map<String, dynamic>>[],
    },
    {
      'id': 'i3',
      'name': 'بيبسي',
      'category': 'المشروبات',
      'is_available': true,
      'modifier_groups': <Map<String, dynamic>>[],
    },
  ];

  final addons = <Map<String, dynamic>>[
    {
      'id': 'g1',
      'name': 'الإضافات',
      'is_active': true,
      'item_ids': ['i1'],
      'options': [
        {'id': 'op1', 'name': 'جبنة شيدر', 'price': 10, 'is_active': true},
        {'id': 'op2', 'name': 'بيكون', 'price': 15, 'is_active': false},
      ],
    },
    {
      'id': 'g2',
      'name': 'الحجم',
      'is_active': false,
      'item_ids': <String>[],
      'options': [
        {'id': 'op3', 'name': 'وسط', 'price': 0, 'is_active': true},
        {'id': 'op4', 'name': 'كبير', 'price': 20, 'is_active': true},
      ],
    },
  ];

  final hours = <Map<String, dynamic>>[
    for (var d = 0; d < 7; d++)
      {
        'day_of_week': d,
        'is_closed': d == 5,
        'opens_at': '10:00',
        'closes_at': '23:00',
      },
  ];

  final blocked = <Map<String, dynamic>>[
    {
      'id': 'b1',
      'phone': '01011122233',
      'note': 'طلب وهمي',
      'created_at': '2026-12-05T10:00:00Z',
    },
    {
      'id': 'b2',
      'phone': '01555566677',
      'note': '',
      'created_at': '2026-12-03T18:30:00Z',
    },
  ];

  final discounts = <Map<String, dynamic>>[
    {
      'id': 'd1',
      'title': 'خصم على البرجر',
      'discount_type': 'percentage',
      'discount_value': 20,
      'is_active': true,
      'funded_by': 'restaurant',
      'min_order_amount': 100,
      'max_discount_amount': 40,
      'menu_item_ids': 'i1,i2',
    },
    {
      'id': 'd2',
      'title': 'خصم المنصة',
      'discount_type': 'fixed_amount',
      'discount_value': 15,
      'is_active': true,
      'funded_by': 'platform',
      'min_order_amount': null,
      'max_discount_amount': null,
      'menu_item_ids': null,
    },
  ];

  final report = <String, dynamic>{
    'from': '2026-12-01T00:00:00Z',
    'to': '2026-12-07T23:59:59Z',
    'sales': 8420.0,
    'orders': 96,
    'cancelled': 4,
    'avg': 87.7,
    'delivery_fees': 640.0,
    'top_items': [
      {'name': 'كلاسيك برجر', 'qty': 54, 'sales': 4050.0},
      {'name': 'دبل برجر', 'qty': 21, 'sales': 4410.0},
      {'name': 'بيبسي', 'qty': 38, 'sales': 1900.0},
    ],
    'by_hour': [
      for (var h = 10; h < 24; h++)
        {'hour': h, 'sales': (h * 37 % 400).toDouble()},
    ],
    'by_day': [
      for (var d = 1; d <= 7; d++)
        {'date': '2026-12-0$d', 'sales': (d * 640 % 2000).toDouble()},
    ],
  };

  final ads = <String, dynamic>{
    'balance': 150.0,
    'daily_price': 25.0,
    'all_daily_price': 40.0,
    'categories': [
      {'id': 'fc1', 'name': 'مطاعم', 'daily_price': 25.0},
      {'id': 'fc2', 'name': 'كافيهات', 'daily_price': 18.0},
    ],
    'campaigns': [
      {
        'status': 'active',
        'category_id': null,
        'category_name': null,
        'days_used': 3,
        'days_purchased': 7,
        'impressions_count': 1240,
        'clicks_count': 86,
      },
      {
        'status': 'finished',
        'category_id': 'fc1',
        'category_name': 'مطاعم',
        'days_used': 5,
        'days_purchased': 5,
        'impressions_count': 2100,
        'clicks_count': 140,
      },
    ],
    'requests': [
      {
        'status': 'pending',
        'category_id': 'fc1',
        'category_name': 'مطاعم',
        'days': 7,
        'created_at': '2026-12-06T09:00:00Z',
      },
      {
        'status': 'approved',
        'category_id': null,
        'category_name': null,
        'days': 3,
        'created_at': '2026-11-28T09:00:00Z',
      },
    ],
  };
}

/// يظبّط الجلسة والـAPI على السيرفر الوهمى قبل رسم أى شاشة.
void useFakeServer(FakeServer server) {
  Api.client = server.client();
  Api.token = 'fake-token';
  MerchantApi.available = true;
  Session.i.store = <String, dynamic>{
    'name': server.store['name'],
    'slug': server.store['slug'],
  };
  Session.i.error = null;
  Session.i.busy = false;
  StoreRepo.i.reset();
}
