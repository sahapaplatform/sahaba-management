import 'package:material_ui/material_ui.dart';

/// هوية سحابة الخضراء (متاخدة من الشعار) — أى لون أساسى بيتغير من هنا بس.
const kBrand = Color(0xFF0F6944);
const kBrandSoft = Color(0x1A0F6944);
const kBrandTint = Color(0xFFEFF6F1);
const kInk = Color(0xFF1A2B22);
const kMuted = Color(0xFF6B7A71);
const kLine = Color(0xFFE4EAE6);
const kBg = Color(0xFFF4F7F5);
const kDanger = Color(0xFFDC2626);
const kWarn = Color(0xFFD97706);
const kInfo = Color(0xFF2563EB);

/// ألوان حالات الطلب — نفس ترتيب تطبيق الاستقبال.
Color statusColor(String s) => switch (s) {
      'new' => const Color(0xFFD97706),
      'confirmed' => const Color(0xFF2563EB),
      'preparing' => const Color(0xFF7C3AED),
      'ready' => kBrand,
      'out_for_delivery' => const Color(0xFF0E7490),
      'delivered' => const Color(0xFF4B5563),
      'cancelled' => kDanger,
      _ => kMuted,
    };
