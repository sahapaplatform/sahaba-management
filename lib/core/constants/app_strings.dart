/// النصوص المشتركة بين أكتر من شاشة. نص شاشة واحدة يفضل جوه شاشتها.
class S {
  S._();

  static const appName = 'لوحة التاجر';
  static const egp = 'ج.م';

  static const stNew = 'جديد';
  static const stConfirmed = 'مؤكد';
  static const stPreparing = 'قيد التحضير';
  static const stReady = 'جاهز';
  static const stOut = 'خرج للتوصيل';
  static const stDelivered = 'تم التسليم';
  static const stCancelled = 'ملغي';

  static String status(String s) => switch (s) {
        'new' => stNew,
        'confirmed' => stConfirmed,
        'preparing' => stPreparing,
        'ready' => stReady,
        'out_for_delivery' => stOut,
        'delivered' => stDelivered,
        'cancelled' => stCancelled,
        _ => s,
      };

  static String paymentMethod(String m, String orderType) => switch (m) {
        'cash' => orderType == 'pickup' ? 'كاش عند الاستلام من المتجر' : 'كاش عند الاستلام',
        'card' => 'كارت',
        'wallet' => 'محفظة',
        _ => m,
      };

  static const save = 'حفظ';
  static const saved = 'اتحفظ';
  static const cancel = 'إلغاء';
  static const retry = 'حاول تاني';
  static const loading = 'بيحمّل…';
  static const empty = 'مفيش حاجة هنا';
  static const error = 'حصل خطأ في الاتصال، جرّب تاني';
  static const search = 'بحث';
  static const today = 'النهاردة';
  static const week = 'آخر ٧ أيام';
  static const month = 'الشهر ده';
  static const all = 'الكل';

  static const dayNames = [
    'الحد',
    'الاتنين',
    'التلات',
    'الأربع',
    'الخميس',
    'الجمعة',
    'السبت',
  ];
}
