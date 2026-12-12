import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/data/session.dart';
import '../../../core/network/merchant_api.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/open_link.dart';
import '../../../core/widgets/common_widgets.dart';
import '../domain/store_settings_repo.dart';
import '../state/store_cubit.dart';
import '../state/store_state.dart';
import '../../../core/widgets/feedback.dart';

/// إعدادات المتجر: الاسم والتليفون والعنوان.
/// التعديل من إدارة سحابة (الأدمن) فقط — قرار أحمد 2026-12-07. الاستثناء
/// الوحيد: التاجر يقدر يملا خانة فاضية (متجر جديد لسه ماتظبطش)، والسيرفر
/// بيرفض أى تعديل على خانة مليانة أصلاً.
class StorePage extends StatelessWidget {
  const StorePage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => StoreSettingsCubit(StoreSettingsRepo.i)..start(),
      child: const _StoreView(),
    );
  }
}

class _StoreView extends StatefulWidget {
  const _StoreView();

  @override
  State<_StoreView> createState() => _StoreViewState();
}

class _StoreViewState extends State<_StoreView> {
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _address = TextEditingController();

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _address.dispose();
    super.dispose();
  }

  static bool _blank(Object? v) => '${v ?? ''}'.trim().isEmpty;

  static String _v(Object? x) {
    final t = '${x ?? ''}'.trim();
    return t.isEmpty ? '—' : t;
  }

  /// بيبعت الخانات الناقصة بس — أى خانة مليانة مابتتبعتش خالص.
  Future<void> _saveMissing() async {
    final cubit = context.read<StoreSettingsCubit>();
    final s = cubit.state.info;
    if (s == null) return;
    final patch = <String, String>{};
    if (_blank(s['name']) && _name.text.trim().isNotEmpty) {
      patch['name'] = _name.text.trim();
    }
    if (_blank(s['phone']) && _phone.text.trim().isNotEmpty) {
      patch['phone'] = _phone.text.trim();
    }
    if (_blank(s['address']) && _address.text.trim().isNotEmpty) {
      patch['address'] = _address.text.trim();
    }
    if (patch.isEmpty) {
      toast(context, 'اكتب البيانات الناقصة الأول');
      return;
    }
    final ok = await cubit.fill(patch);
    if (!mounted) return;
    toast(context, ok ? 'البيانات اتحفظت' : 'مقدرناش نحفظ، جرّب تاني', error: !ok);
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<StoreSettingsCubit>();
    return BlocBuilder<StoreSettingsCubit, StoreSettingsState>(
      builder: (context, state) {
        final s = state.info;
        final hasMissing = s != null &&
            (_blank(s['name']) || _blank(s['phone']) || _blank(s['address']));
        return ListView(
          padding: const EdgeInsets.all(18),
          children: [
            PageHeader(
              title: 'إعدادات المتجر',
              sub: 'بيانات المتجر اللى بتظهر للعميل',
              actions: [
                if (MerchantApi.available && hasMissing)
                  FilledButton(
                    onPressed: state.saving ? null : _saveMissing,
                    child: state.saving
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2))
                        : const Text('حفظ'),
                  ),
              ],
            ),
            if (!MerchantApi.available)
              SectionCard(
                title: 'البيانات الأساسية',
                icon: Icons.storefront_outlined,
                child: Column(
                  children: [
                    _kv('اسم المتجر', _v(Session.i.store?['name'])),
                    const SizedBox(height: 10),
                    _AdminOnlyNote(phone: state.supportPhone),
                  ],
                ),
              )
            else if (state.loading && s == null)
              const Loader()
            else if (state.error && s == null)
              ErrorBox(onRetry: cubit.refresh)
            else if (s != null) ...[
              SectionCard(
                title: 'البيانات الأساسية',
                icon: Icons.storefront_outlined,
                child: Column(
                  children: [
                    if (_blank(s['name']))
                      _field(_name, 'اسم المتجر')
                    else
                      _kv('اسم المتجر', _v(s['name'])),
                    if (_blank(s['phone']))
                      _field(_phone, 'تليفون المتجر',
                          keyboard: TextInputType.phone, ltr: true)
                    else
                      _kv('تليفون المتجر', _v(s['phone'])),
                    if (_blank(s['address']))
                      _field(_address, 'العنوان', lines: 2)
                    else
                      _kv('العنوان', _v(s['address'])),
                    const SizedBox(height: 10),
                    _AdminOnlyNote(phone: state.supportPhone),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              SectionCard(
                title: 'الحالة',
                icon: Icons.verified_outlined,
                child: Column(
                  children: [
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

  Widget _field(TextEditingController c, String label,
          {TextInputType? keyboard, bool ltr = false, int lines = 1}) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: TextField(
          controller: c,
          keyboardType: keyboard,
          textDirection: ltr ? TextDirection.ltr : null,
          maxLines: lines,
          decoration: InputDecoration(
            labelText: label,
            helperText: 'فاضى — تقدر تملاها مرة واحدة',
            helperStyle: const TextStyle(fontSize: 11, color: kMuted),
          ),
        ),
      );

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

/// سطر بيقول إن التعديل من الإدارة، ومعاه زرار واتساب للدعم لو الرقم متظبط.
class _AdminOnlyNote extends StatelessWidget {
  final String? phone;
  const _AdminOnlyNote({this.phone});

  void _contact() {
    final text = Uri.encodeComponent('مرحبا، محتاج أعدّل بيانات متجرى فى سحابة.');
    openExternal('https://wa.me/$phone?text=$text');
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(12, 6, 6, 6),
      decoration: BoxDecoration(
        color: kBrandTint,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          const Icon(Icons.lock_outline, size: 16, color: kBrand),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'التعديل من إدارة سحابة بس.',
              style: const TextStyle(fontSize: 12, height: 1.4, color: kInk),
            ),
          ),
          if (phone != null)
            TextButton.icon(
              onPressed: _contact,
              icon: const Icon(Icons.chat_bubble_outline, size: 15),
              label: const Text('كلّم الدعم'),
            ),
        ],
      ),
    );
  }
}
