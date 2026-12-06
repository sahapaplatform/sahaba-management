import 'package:material_ui/material_ui.dart';

import '../../../core/data/session.dart';
import '../../../core/data/store_repo.dart';
import '../../../core/network/merchant_api.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../../core/widgets/feedback.dart';

/// إعدادات المتجر: الاسم، التليفون، العنوان. باقى البيانات (اللوجو، النقطة،
/// رسوم التوصيل) بتتظبط من المنصة.
class StorePage extends StatefulWidget {
  const StorePage({super.key});
  @override
  State<StorePage> createState() => _StorePageState();
}

class _StorePageState extends State<StorePage> {
  final repo = StoreRepo.i;
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _address = TextEditingController();
  bool _filled = false;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    repo.loadStore().then((_) => _fill());
  }

  void _fill() {
    final s = repo.storeInfo;
    if (s == null || _filled) return;
    _name.text = '${s['name'] ?? ''}';
    _phone.text = '${s['phone'] ?? ''}';
    _address.text = '${s['address'] ?? ''}';
    _filled = true;
    if (mounted) setState(() {});
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      await repo.saveStore({
        'name': _name.text.trim(),
        'phone': _phone.text.trim(),
        'address': _address.text.trim(),
      });
      if (mounted) toast(context, 'إعدادات المتجر اتحفظت');
    } catch (_) {
      if (mounted) toast(context, 'مقدرناش نحفظ، جرّب تاني', error: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: repo,
      builder: (context, _) {
        final s = repo.storeInfo;
        return ListView(
          padding: const EdgeInsets.all(18),
          children: [
            PageHeader(
              title: 'إعدادات المتجر',
              sub: 'الاسم والتليفون والعنوان اللى بيظهر للعميل',
              actions: [
                if (MerchantApi.available && s != null)
                  FilledButton(
                    onPressed: _saving ? null : _save,
                    child: _saving
                        ? const SizedBox(
                            width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                        : const Text('حفظ'),
                  ),
              ],
            ),
            if (!MerchantApi.available)
              SectionCard(
                title: 'بيانات المتجر',
                icon: Icons.storefront_outlined,
                child: Column(
                  children: [
                    _kv('الاسم', '${Session.i.store?['name'] ?? ''}'),
                    _kv('الرابط', '/${Session.i.store?['slug'] ?? ''}'),
                    const SizedBox(height: 10),
                    const EmptyState(
                      icon: Icons.construction_outlined,
                      text: 'التعديل بيتفتح مع تحديث اللوحة',
                      sub: 'تعديل البيانات محتاج خدمة اللوحة الجديدة، ولسه مش متنشرة',
                    ),
                  ],
                ),
              )
            else if (repo.storeLoading && s == null)
              const Loader()
            else if (repo.storeError && s == null)
              ErrorBox(onRetry: repo.loadStore)
            else if (s != null) ...[
              SectionCard(
                title: 'البيانات الأساسية',
                icon: Icons.storefront_outlined,
                child: Column(
                  children: [
                    TextField(
                      controller: _name,
                      decoration: const InputDecoration(labelText: 'اسم المتجر'),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: _phone,
                      keyboardType: TextInputType.phone,
                      textDirection: TextDirection.ltr,
                      decoration: const InputDecoration(labelText: 'تليفون المتجر'),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: _address,
                      maxLines: 2,
                      decoration: const InputDecoration(labelText: 'العنوان'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              SectionCard(
                title: 'الحالة',
                icon: Icons.verified_outlined,
                child: Column(
                  children: [
                    _kv('رابط المنيو', '/${s['slug'] ?? ''}'),
                    _kv('التصنيف', '${s['store_type'] ?? '—'}'),
                    _kv('مفتوح للعملاء', s['is_published'] == true ? 'أيوة' : 'لأ'),
                    _kv('بيستقبل طلبات', s['is_accepting_orders'] == true ? 'أيوة' : 'لأ'),
                  ],
                ),
              ),
            ],
          ],
        );
      },
    );
  }

  Widget _kv(String k, String v) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(children: [
          Expanded(child: Text(k, style: const TextStyle(fontSize: 12.5, color: kMuted))),
          Text(v,
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: kInk)),
        ]),
      );
}
