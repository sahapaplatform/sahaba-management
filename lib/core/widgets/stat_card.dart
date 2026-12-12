import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import 'section_card.dart';

/// رقم واحد كبير بعنوان — المستخدم فى النظرة العامة والتقارير.
class StatCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color? color;
  final String? sub;
  final String? tip;
  /// سطور القيمة وحجم خطها — أسماء الباقات طويلة ومش المفروض تتقص.
  final int valueMaxLines;
  final double valueFontSize;
  const StatCard({
    super.key,
    required this.label,
    required this.value,
    required this.icon,
    this.color,
    this.sub,
    this.tip,
    this.valueMaxLines = 1,
    this.valueFontSize = 20,
  });

  @override
  Widget build(BuildContext context) {
    final c = color ?? kBrand;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: kLine),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                  color: c.withValues(alpha: 0.10), borderRadius: BorderRadius.circular(10)),
              child: Icon(icon, size: 18, color: c),
            ),
            const SizedBox(width: 8),
            Flexible(
              child: Text(label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 12.5, color: kMuted, fontWeight: FontWeight.w600)),
            ),
            if (tip != null) ...[const SizedBox(width: 4), InfoTip(tip!)],
          ]),
          const SizedBox(height: 10),
          Text(value,
              maxLines: valueMaxLines,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                  fontSize: valueFontSize,
                  height: 1.25,
                  fontWeight: FontWeight.w800,
                  color: c)),
          if (sub != null) ...[
            const SizedBox(height: 2),
            Text(sub!, style: const TextStyle(fontSize: 12, color: kMuted)),
          ],
        ],
      ),
    );
  }
}
