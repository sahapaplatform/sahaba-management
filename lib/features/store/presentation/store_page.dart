import 'package:material_ui/material_ui.dart';

import '../../../core/data/session.dart';
import '../../../core/data/store_repo.dart';
import '../../../core/network/merchant_api.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/common_widgets.dart';

/// إعدادات المتجر: الاسم والتليفون والعنوان — عرض بس.
/// التعديل من إدارة سحابة (الأدمن) فقط — قرار أحمد 2026-12-07. باقى البيانات
/// (اللوجو، النقطة، رسوم التوصيل) بتتظبط من المنصة برضه.
class StorePage extends StatefulWidget {
  const StorePage({super.key});
  @override
  State<StorePage> createState() => _StorePageState();
}

class _StorePageState extends State<StorePage> {
  final repo = StoreRepo.i;

  @override
  void initState() {
    super.initState();
    repo.loadStore();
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
            const PageHeader(
              title: 'إعدادات المتجر',
              sub: 'بيانات المتجر اللى بتظهر للعميل',
            ),
            if (!MerchantApi.available)
              SectionCard(
                title: 'البيانات الأساسية',
                icon: Icons.storefront_outlined,
                child: Column(
                  children: [
                    _kv('اسم المتجر', _v(Session.i.store?['name'])),
                    _kv('رابط المنيو', '/${Session.i.store?['slug'] ?? ''}'),
                    const SizedBox(height: 10),
                    const _AdminOnlyNote(),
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
                    _kv('اسم المتجر', _v(s['name'])),
                    _kv('تليفون المتجر', _v(s['phone'])),
                    _kv('العنوان', _v(s['address'])),
                    const SizedBox(height: 10),
                    const _AdminOnlyNote(),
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
                    _kv('التصنيف', _v(s['store_type'])),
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

  static String _v(Object? x) {
    final t = '${x ?? ''}'.trim();
    return t.isEmpty ? '—' : t;
  }

  Widget _kv(String k, String v) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(k, style: const TextStyle(fontSize: 12.5, color: kMuted)),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                v,
                textAlign: TextAlign.end,
                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: kInk),
              ),
            ),
          ],
        ),
      );
}

/// سطر واحد بيقول للتاجر إن التعديل من الإدارة — الشاشة كلها قراءة بس.
class _AdminOnlyNote extends StatelessWidget {
  const _AdminOnlyNote();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: kBrandTint,
        borderRadius: BorderRadius.circular(10),
      ),
      child: const Row(
        children: [
          Icon(Icons.lock_outline, size: 16, color: kBrand),
          SizedBox(width: 8),
          Expanded(
            child: Text(
              'التعديل من إدارة سحابة بس. محتاج تغيّر حاجة؟ كلّم الدعم.',
              style: TextStyle(fontSize: 12, color: kInk),
            ),
          ),
        ],
      ),
    );
  }
}
