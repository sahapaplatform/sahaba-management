/// المسافات والأقطار والمقاسات — نفس أرقام الشاشات الحالية بالحرف.
/// أي مسافة أو قطر جديد بيتضاف هنا، وممنوع رقم سحري جوّه شاشة.
class AppSpacing {
  const AppSpacing._();

  static const double x4 = 4;
  static const double x6 = 6;
  static const double x8 = 8;
  static const double x10 = 10;
  static const double x12 = 12;
  static const double x14 = 14;
  static const double x16 = 16;
  static const double x18 = 18;
  static const double x20 = 20;
  static const double x24 = 24;
  static const double x32 = 32;
  static const double x36 = 36;
  static const double x40 = 40;
  static const double x48 = 48;

  /// حشو الصفحات.
  static const double pagePad = 18;

  /// حشو الكروت.
  static const double cardPad = 16;

  /// حشو الشيتات.
  static const double sheetPad = 18;

  /// حشو صف/خانة صغيرة.
  static const double tilePad = 10;

  /// فاصل صغير بين سطرين مترابطين.
  static const double gap = 6;
}

/// أقطار الزوايا.
class AppRadius {
  const AppRadius._();

  static const double x4 = 4;
  static const double x8 = 8;
  static const double x9 = 9;
  static const double x10 = 10;
  static const double x12 = 12;
  static const double x14 = 14;
  static const double x16 = 16;
  static const double x18 = 18;

  /// كبسولة (شارات وفلاتر).
  static const double pill = 999;
}

/// مقاسات ثابتة بتتكرر.
class AppSizes {
  const AppSizes._();

  /// أقصى عرض لفورم الدخول.
  static const double formMax = 420;

  /// صورة صنف كبيرة.
  static const double thumb = 46;

  /// صورة صنف صغيرة.
  static const double thumbSm = 34;

  /// ارتفاع أقل عنصر تحكم (زر/حقل).
  static const double control = 44;

  /// عرض القايمة الجانبية.
  static const double sidebar = 252;

  /// من العرض ده وطالع نعتبره ديسكتوب.
  static const double wideAt = 980;

  /// من العرض ده وطالع العنوان والأزرار يقفوا في سطر واحد.
  static const double headerRow = 620;

  /// ارتفاع رسم بياني.
  static const double chart = 130;
}
