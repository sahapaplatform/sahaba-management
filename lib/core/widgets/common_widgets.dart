import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';

/// كارت قسم بعنوان — أى مجموعة بيانات فى اللوحة بتترسم جوه واحد منه.
class SectionCard extends StatelessWidget {
  final String title;
  final IconData? icon;
  final String? tip;
  final Widget child;
  final List<Widget> actions;
  const SectionCard({
    super.key,
    required this.title,
    this.icon,
    this.tip,
    required this.child,
    this.actions = const [],
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(children: [
              if (icon != null) ...[
                Icon(icon, size: 19, color: kBrand),
                const SizedBox(width: 8),
              ],
              // العنوان بياخد المساحة الفاضية والنص الطويل بيتقصّر بـ(…) بدل
              // ما الصف يفيض على العرض الضيق. على العرض الواسع الشكل زي ما هو.
              Expanded(
                child: Row(children: [
                  Flexible(
                    child: Text(title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontSize: 16, fontWeight: FontWeight.w800, color: kInk)),
                  ),
                  if (tip != null) ...[
                    const SizedBox(width: 6),
                    InfoTip(tip!),
                  ],
                ]),
              ),
              ...actions,
            ]),
            const SizedBox(height: 12),
            child,
          ],
        ),
      ),
    );
  }
}

/// علامة (؟) بشرح مختصر — الشروح الطويلة بتدخل هنا مش تحت الحقول.
class InfoTip extends StatelessWidget {
  final String text;
  const InfoTip(this.text, {super.key});

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: text,
      triggerMode: TooltipTriggerMode.tap,
      showDuration: const Duration(seconds: 6),
      child: const Icon(Icons.help_outline, size: 15, color: kMuted),
    );
  }
}

/// رقم واحد كبير بعنوان — المستخدم فى النظرة العامة والتقارير.
class StatCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color? color;
  final String? sub;
  final String? tip;
  const StatCard({
    super.key,
    required this.label,
    required this.value,
    required this.icon,
    this.color,
    this.sub,
    this.tip,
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
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: c)),
          if (sub != null) ...[
            const SizedBox(height: 2),
            Text(sub!, style: const TextStyle(fontSize: 12, color: kMuted)),
          ],
        ],
      ),
    );
  }
}

/// شارة صغيرة ملوّنة (حالة طلب، حالة اشتراك…).
class Pill extends StatelessWidget {
  final String text;
  final Color color;
  const Pill(this.text, this.color, {super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Text(text,
          style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: color)),
    );
  }
}

/// حالة فاضية موحدة.
class EmptyState extends StatelessWidget {
  final IconData icon;
  final String text;
  final String? sub;
  const EmptyState({super.key, required this.icon, required this.text, this.sub});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 36, horizontal: 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 42, color: kMuted.withValues(alpha: 0.55)),
            const SizedBox(height: 10),
            Text(text,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: kInk)),
            if (sub != null) ...[
              const SizedBox(height: 4),
              Text(sub!,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 12.5, color: kMuted)),
            ],
          ],
        ),
      ),
    );
  }
}

/// لودر موحد.
class Loader extends StatelessWidget {
  const Loader({super.key});
  @override
  Widget build(BuildContext context) => const Center(
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: 40),
          child: SizedBox(width: 26, height: 26, child: CircularProgressIndicator(strokeWidth: 2.4)),
        ),
      );
}

/// صندوق خطأ بزر «حاول تاني».
class ErrorBox extends StatelessWidget {
  final VoidCallback onRetry;
  final String? text;
  const ErrorBox({super.key, required this.onRetry, this.text});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.cloud_off_outlined, size: 38, color: kMuted),
            const SizedBox(height: 8),
            Text(text ?? 'حصل خطأ في الاتصال، جرّب تاني',
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 13.5, color: kMuted)),
            const SizedBox(height: 12),
            OutlinedButton(onPressed: onRetry, child: const Text('حاول تاني')),
          ],
        ),
      ),
    );
  }
}

/// خانة بحث موحدة.
class SearchField extends StatelessWidget {
  final TextEditingController controller;
  final String hint;
  final ValueChanged<String> onChanged;
  final VoidCallback? onClear;
  const SearchField({
    super.key,
    required this.controller,
    required this.hint,
    required this.onChanged,
    this.onClear,
  });

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      onChanged: onChanged,
      textInputAction: TextInputAction.search,
      decoration: InputDecoration(
        hintText: hint,
        prefixIcon: const Icon(Icons.search, size: 20),
        suffixIcon: controller.text.isEmpty
            ? null
            : IconButton(
                icon: const Icon(Icons.close, size: 18),
                onPressed: () {
                  controller.clear();
                  onChanged('');
                  onClear?.call();
                }),
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      ),
    );
  }
}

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
