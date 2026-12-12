import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import '../../../core/network/api.dart';
import '../../../core/network/merchant_api.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/format.dart';
import '../../../core/widgets/common_widgets.dart';
import '../domain/ads_repo.dart';
import '../state/ads_cubit.dart';
import '../state/ads_state.dart';
import '../../../core/widgets/feedback.dart';

/// رسالة عربية واضحة لكل خطأ بيرجع من POST merchant/ads/request.
/// القاعدة: التاجر لازم يعرف بالظبط إيه المشكلة. الكود المعروف ليه رسالة
/// ثابتة، والكود اللى مش معروف بنعرض رسالة السيرفر لو بعت واحدة، وإلا الكود
/// نفسه — عشان مايبقاش فيه فشل ساكت ولا «حدث خطأ» والسيرفر قال السبب.
String adsRequestError(Object e) {
  if (e is! ApiError) return 'مقدرناش نبعت الطلب، اتأكد من النت وجرّب تاني';
  final ApiError err = e;
  switch (err.code) {
    case 'ADS_NOT_ENABLED':
      return 'الإعلانات مش مفعّلة لمتجرك، كلّم الدعم.';
    case 'ACCOUNT_EXPIRED':
      return 'اشتراك المتجر منتهى، جدّده الأول وبعدها ابعت طلب إعلان.';
    case 'ACCOUNT_DUE':
      return 'عليك مستحقات متأخرة، سدّدها الأول وبعدها ابعت طلب إعلان.';
    case 'ACTIVE_CAMPAIGN_EXISTS':
      // المنصة بتسمح بحملة شغالة واحدة: الطلب الجديد بيرجع 409 لحد ما الحالية تخلص.
      return 'عندك حملة إعلانية شغالة بالفعل. استنى لما تخلص وبعدها ابعت طلب جديد.';
    case 'ADS_MIN_DAYS':
      return 'عدد الأيام أقل من الحد الأدنى اللى بتقبله المنصة.';
    case 'CATEGORY_NOT_FOR_STORE':
      return 'التصنيف اللى اخترته مش تابع لمتجرك، اختار تصنيف تانى.';
    case 'CATEGORY_NOT_FOUND':
      return 'التصنيف اللى اخترته مش موجود، اختار تصنيف تانى.';
    case 'INVALID_REQUEST':
      return 'البيانات مش مظبوطة، راجع عدد الأيام والتصنيف وجرّب تانى.';
    case 'TOO_MANY_ATTEMPTS':
      return 'حاولت كتير فى وقت قصير، استنى شوية وجرّب تانى.';
    case 'UNAUTHENTICATED':
      return 'الجلسة انتهت، سجّل دخول تانى.';
    case 'INTERNAL':
    case 'UPSTREAM_TIMEOUT':
      return 'السيرفر مشغول، جرّب بعد شوية.';
  }
  final m = err.message?.trim();
  if (m != null && m.isNotEmpty) return m;
  if (err.status >= 500) return 'السيرفر مشغول، جرّب بعد شوية.';
  final codeText = err.code.isEmpty ? '${err.status}' : err.code;
  return 'مقدرناش نبعت الطلب (كود الخطأ: $codeText)';
}

/// الإعلانات: التاجر بيطلب إعلان من لوحته، والمنصة بتوافق من اللوحة الأم.
/// الدفع برة النظام (تحويل/كاش) — مفيش أى فلوس بتتحرك جوه اللوحة.
class AdsPage extends StatelessWidget {
  const AdsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => AdsCubit(AdsRepo.i)..start(),
      child: const _AdsView(),
    );
  }
}

class _AdsView extends StatelessWidget {
  const _AdsView();

  Future<void> _request(BuildContext context) async {
    final cubit = context.read<AdsCubit>();
    final data = cubit.state.ads ?? {};
    final cats = ((data['categories'] as List?) ?? const [])
        .map((e) => Map<String, dynamic>.from(e as Map))
        .toList();
    // «كل التصنيفات» مفتاح محلى فى الفورم بس؛ بيتبعت للسيرفر category_id = null.
    // ده الخيار الافتراضى لأن أكتر العملاء مبيفتحوش تصنيف أصلاً.
    const allKey = 'all';
    String? catId = allKey;
    // الأسعار كلها جاية جاهزة من GET merchant/ads (نفس دالة الحل اللى بتسعّر الحملة وقت الإنشاء)،
    // فمفيش أى قاعدة تسعير هنا: الفورم بيضرب سعر اليوم × عدد الأيام بس.
    final days = TextEditingController(text: '7');
    final note = TextEditingController();
    String? err;
    StateSetter? refresh;

    await showFormSheet(
      context,
      title: 'طلب إعلان',
      saveLabel: 'ابعت الطلب',
      child: StatefulBuilder(
        builder: (ctx, setSt) {
        refresh = setSt;
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            DropdownButtonFormField<String>(
              initialValue: catId,
              decoration: const InputDecoration(labelText: 'التصنيف'),
              items: [
                const DropdownMenuItem(value: allKey, child: Text('كل التصنيفات')),
                for (final c in cats)
                  DropdownMenuItem(value: '${c['id']}', child: Text('${c['name']}')),
              ],
              onChanged: (v) => setSt(() => catId = v),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: days,
              keyboardType: TextInputType.number,
              onChanged: (_) => setSt(() {}),
              decoration: const InputDecoration(labelText: 'عدد الأيام'),
            ),
            const SizedBox(height: 10),
            _PriceSummary(
              key: const Key('ad-total'),
              dailyPrice: adDailyPrice(data, catId == allKey ? null : catId),
              days: int.tryParse(days.text.trim()) ?? 0,
            ),
            const SizedBox(height: 10),
            TextField(
              controller: note,
              maxLines: 2,
              decoration: const InputDecoration(labelText: 'ملاحظة للمنصة (اختياري)'),
            ),
            if (err != null)
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Text(err!,
                    style: const TextStyle(fontSize: 12.5, color: kDanger, height: 1.6)),
              ),
            const SizedBox(height: 10),
            const Text(
              '«كل التصنيفات» بيظهر لكل العملاء على الرئيسية، مش جوه تصنيف واحد بس. '
              'الطلب بيتبعت للمنصة، وبعد الموافقة بيتشغّل. الدفع بيتم برة النظام مع فريق سحابة.',
              style: TextStyle(fontSize: 11.5, color: kMuted, height: 1.7),
            ),
          ],
        );
        },
      ),
      onSave: () async {
        final d = int.tryParse(days.text.trim()) ?? 0;
        if (d <= 0 || d > 365) {
          err = 'اكتب عدد أيام صحيح';
          refresh?.call(() {});
          return false;
        }
        try {
          await cubit.request({
            'category_id': catId == allKey ? null : catId,
            'days': d,
            if (note.text.trim().isNotEmpty) 'note': note.text.trim(),
          });
          return true;
        } catch (e) {
          err = adsRequestError(e);
          refresh?.call(() {});
          return false;
        }
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<AdsCubit>();
    return BlocBuilder<AdsCubit, AdsState>(
      builder: (context, state) {
        final d = state.ads ?? {};
        final campaigns = ((d['campaigns'] as List?) ?? const []);
        final requests = ((d['requests'] as List?) ?? const []);
        // رصيد الإعلانات رقم فلوس من السيرفر: المفتاح الناقص = «مش متاح»
        // مش صفر (نفس قاعدة كارت الحسابات والتقارير).
        final balance = num.tryParse('${d['balance']}');

        return ListView(
          padding: const EdgeInsets.all(18),
          children: [
            PageHeader(
              title: 'الإعلانات',
              sub: 'ظهور متجرك فى بلوك «متاجر مميزة» على الصفحة الرئيسية',
              actions: [
                if (MerchantApi.available)
                  Tooltip(
                    message: state.canRequest
                        ? ''
                        : 'الحساب موقوف مؤقتًا — سدّد المستحقات الأول',
                    child: FilledButton.icon(
                      onPressed: state.canRequest ? () => _request(context) : null,
                      icon: const Icon(Icons.add, size: 18),
                      label: const Text('طلب إعلان'),
                    ),
                  ),
              ],
            ),
            if (!MerchantApi.available)
              const SectionCard(
                title: 'الإعلانات',
                icon: Icons.campaign_outlined,
                child: EmptyState(
                  icon: Icons.construction_outlined,
                  text: 'القسم ده بيتفتح مع تحديث اللوحة',
                  sub: 'طلبات الإعلانات محتاجة خدمة اللوحة الجديدة، ولسه مش متنشرة',
                ),
              )
            else if (state.loading && state.ads == null)
              const Loader()
            else if (state.error && state.ads == null)
              ErrorBox(onRetry: cubit.refresh)
            else ...[
              SectionCard(
                title: 'الحملات',
                icon: Icons.campaign_outlined,
                actions: [
                  Pill(balance == null ? 'الرصيد: مش متاح' : 'رصيد ${money(balance)}',
                      (balance ?? 0) > 0 ? kBrand : kMuted),
                ],
                child: campaigns.isEmpty
                    ? const EmptyState(
                        icon: Icons.campaign_outlined,
                        text: 'مفيش حملات شغالة',
                        sub: 'ابعت طلب إعلان والمنصة هتوافق عليه',
                      )
                    : Column(
                        children: [
                          for (final raw in campaigns) _CampaignRow(c: Map<String, dynamic>.from(raw as Map)),
                        ],
                      ),
              ),
              const SizedBox(height: 12),
              SectionCard(
                title: 'طلبات الإعلانات',
                icon: Icons.pending_actions_outlined,
                child: requests.isEmpty
                    ? const EmptyState(
                        icon: Icons.pending_actions_outlined,
                        text: 'مفيش طلبات',
                      )
                    : Column(
                        children: [
                          for (final raw in requests) _RequestRow(r: Map<String, dynamic>.from(raw as Map)),
                        ],
                      ),
              ),
            ],
          ],
        );
      },
    );
  }
}

/// السعر اليومى لتصنيف (null = «كل التصنيفات») من رد GET merchant/ads.
/// لو التصنيف مالوش سعر فى الرد، بنرجع للسعر العام اللى السيرفر باعته.
num? adDailyPrice(Map<String, dynamic> data, String? categoryId) {
  num? n(Object? v) => v == null ? null : num.tryParse('$v');
  if (categoryId == null) return n(data['all_daily_price']) ?? n(data['daily_price']);
  for (final raw in (data['categories'] as List?) ?? const []) {
    final c = Map<String, dynamic>.from(raw as Map);
    if ('${c['id']}' == categoryId) return n(c['daily_price']) ?? n(data['daily_price']);
  }
  return n(data['daily_price']);
}

/// سطر إحصاءات الحملة. كل رقم من رد السيرفر، والمفتاح الناقص بيتكتب «مش متاح»
/// مش صفر — «0 ظهور» بيقول للتاجر إن حملته مش بتظهر وهى بتظهر.
String campaignStatsLine(Map<String, dynamic> c) {
  num? n(Object? v) => v == null ? null : num.tryParse('$v');
  const missing = 'مش متاح';
  final used = n(c['days_used']);
  final purchased = n(c['days_purchased']);
  final days = (used == null || purchased == null)
      ? missing
      : '${used.toInt()} من ${purchased.toInt()} يوم';
  final impressions = n(c['impressions_count']);
  final clicks = n(c['clicks_count']);
  final impText = impressions == null ? missing : '${impressions.toInt()} ظهور';
  final clickText = clicks == null ? missing : '${clicks.toInt()} نقرة';
  return '$days • $impText • $clickText';
}

/// الإجمالى قبل ما التاجر يبعت الطلب: عدد الأيام × سعر اليوم.
class _PriceSummary extends StatelessWidget {
  final num? dailyPrice;
  final int days;
  const _PriceSummary({super.key, required this.dailyPrice, required this.days});

  @override
  Widget build(BuildContext context) {
    final price = dailyPrice;
    final String text;
    if (price == null) {
      text = 'السعر هيتحدد من المنصة بعد الطلب';
    } else if (days <= 0) {
      text = 'سعر اليوم ${money(price)}';
    } else {
      text = 'سعر اليوم ${money(price)} × $days يوم = الإجمالى ${money(price * days)}';
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
          color: kBrand.withValues(alpha: 0.08), borderRadius: BorderRadius.circular(10)),
      child: Text(text,
          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: kInk)),
    );
  }
}

/// اسم حالة الحملة بالعربي + لونها.
///
/// السيرفر بيرجّع الحالة كود إنجليزي (`active`، `paused`، `rejected`...)،
/// والخريطة هنا في الواجهة — مفيش أي تغيير على الـAPI أو الداتابيز.
/// الحالة اللي مش في الخريطة بتطلع «حالة غير معروفة»، مش الكود الإنجليزي:
/// أحمد عاوز كل النصوص عربي، والكود الخام مش بيقول للتاجر حاجة.
(String, Color) campaignStatusPill(String status) => switch (status) {
      'active' => ('شغالة', kBrand),
      'paused' => ('موقوفة', kWarn),
      'pending' || 'under_review' => ('بانتظار المراجعة', kWarn),
      'approved' => ('متوافق عليها', kBrand),
      'rejected' => ('مرفوضة', kDanger),
      'failed' => ('فشلت', kDanger),
      'finished' || 'expired' || 'closed' => ('منتهية', kMuted),
      'cancelled' => ('ملغية', kMuted),
      'refund_pending' => ('مستنية استرداد', kWarn),
      'duplicate' => ('مكررة', kMuted),
      _ => ('حالة غير معروفة', kMuted),
    };

/// اسم حالة طلب الإعلان بالعربي. نفس القاعدة: مفيش كود إنجليزي على الشاشة.
(String, Color) adsRequestStatusPill(String status) => switch (status) {
      'approved' => ('اتوافق', kBrand),
      'rejected' => ('مرفوض', kDanger),
      'cancelled' => ('ملغي', kMuted),
      'pending' || 'under_review' => ('مستني موافقة', kWarn),
      _ => ('حالة غير معروفة', kMuted),
    };

class _CampaignRow extends StatelessWidget {
  final Map<String, dynamic> c;
  const _CampaignRow({required this.c});

  @override
  Widget build(BuildContext context) {
    final status = '${c['status']}';
    final active = status == 'active';
    final (statusLabel, statusColor) = campaignStatusPill(status);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(children: [
        Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
              color: (active ? kBrand : kMuted).withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(9)),
          child: Icon(Icons.campaign_outlined, size: 17, color: active ? kBrand : kMuted),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(c['category_id'] == null ? 'كل التصنيفات' : '${c['category_name'] ?? '—'}',
                  style: const TextStyle(
                      fontSize: 13.5, fontWeight: FontWeight.w700, color: kInk)),
              Text(campaignStatsLine(c),
                  style: const TextStyle(fontSize: 11.5, color: kMuted)),
            ],
          ),
        ),
        Pill(statusLabel, statusColor),
      ]),
    );
  }
}

class _RequestRow extends StatelessWidget {
  final Map<String, dynamic> r;
  const _RequestRow({required this.r});

  @override
  Widget build(BuildContext context) {
    final status = '${r['status']}';
    final (label, color) = adsRequestStatusPill(status);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('${r['category_id'] == null ? 'كل التصنيفات' : (r['category_name'] ?? '—')} • ${formatDaysAr(num.tryParse('${r['days'] ?? 0}')?.toInt() ?? 0)}',
                  style: const TextStyle(
                      fontSize: 13, fontWeight: FontWeight.w600, color: kInk)),
              Text('${dateOf('${r['created_at']}')}',
                  style: const TextStyle(fontSize: 11.5, color: kMuted)),
            ],
          ),
        ),
        Pill(label, color),
      ]),
    );
  }
}
