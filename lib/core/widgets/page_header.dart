import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';

/// عنوان صفحة: عنوان + سطر توضيحى + أزرار.
class PageHeader extends StatelessWidget {
  final String title;
  final String? sub;
  final List<Widget> actions;
  const PageHeader({super.key, required this.title, this.sub, this.actions = const []});

  @override
  Widget build(BuildContext context) {
    final title = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(this.title,
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: kInk)),
        if (sub != null)
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Text(sub!, style: const TextStyle(fontSize: 12.5, color: kMuted)),
          ),
      ],
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: LayoutBuilder(builder: (context, box) {
        // على الموبايل الأزرار بتنزل تحت العنوان سطر لوحدها بدل ما تتزاحم
        if (actions.isNotEmpty && box.maxWidth < 620) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              title,
              const SizedBox(height: 8),
              Wrap(spacing: 8, runSpacing: 6, crossAxisAlignment: WrapCrossAlignment.center, children: actions),
            ],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(child: title),
            ...actions,
          ],
        );
      }),
    );
  }
}
