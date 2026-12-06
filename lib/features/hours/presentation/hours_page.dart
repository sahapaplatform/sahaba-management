import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_strings.dart';
import '../../../core/data/store_repo.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/format.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../../core/widgets/feedback.dart';

/// المواعيد: لكل يوم مفتوح/مقفول + وقت الفتح والقفل. الحفظ مرة واحدة لكل الأسبوع.
class HoursPage extends StatefulWidget {
  const HoursPage({super.key});
  @override
  State<HoursPage> createState() => _HoursPageState();
}

class _HoursPageState extends State<HoursPage> {
  final repo = StoreRepo.i;
  late List<Map<String, dynamic>> _draft;
  bool _dirty = false;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _draft = _emptyWeek();
    repo.loadHours().then((_) {
      if (mounted) setState(() => _draft = _fromRepo());
    });
  }

  List<Map<String, dynamic>> _emptyWeek() => [
        for (var d = 0; d < 7; d++)
          {'day_of_week': d, 'is_closed': false, 'opens_at': '10:00', 'closes_at': '23:00'},
      ];

  List<Map<String, dynamic>> _fromRepo() {
    final byDay = {for (final h in repo.hours) h['day_of_week']: h};
    return [
      for (var d = 0; d < 7; d++)
        {
          'day_of_week': d,
          'is_closed': byDay[d]?['is_closed'] == true,
          'opens_at': _hhmm(byDay[d]?['opens_at']) ?? '10:00',
          'closes_at': _hhmm(byDay[d]?['closes_at']) ?? '23:00',
        },
    ];
  }

  static String? _hhmm(dynamic v) {
    final s = '${v ?? ''}';
    if (s.length < 5) return null;
    return s.substring(0, 5);
  }

  Future<void> _pick(int i, bool open) async {
    final cur = '${_draft[i][open ? 'opens_at' : 'closes_at']}';
    final parts = cur.split(':');
    final t = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(
        hour: int.tryParse(parts[0]) ?? 10,
        minute: parts.length > 1 ? int.tryParse(parts[1]) ?? 0 : 0,
      ),
    );
    if (t == null) return;
    setState(() {
      _draft[i][open ? 'opens_at' : 'closes_at'] =
          '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';
      _dirty = true;
    });
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      await repo.saveHours(_draft);
      if (mounted) {
        setState(() => _dirty = false);
        toast(context, 'المواعيد اتحفظت');
      }
    } catch (_) {
      if (mounted) toast(context, 'مقدرناش نحفظ المواعيد، جرّب تاني', error: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: repo,
      builder: (context, _) {
        return ListView(
          padding: const EdgeInsets.all(18),
          children: [
            PageHeader(
              title: 'المواعيد',
              sub: 'ساعات العمل اللى العميل بيشوفها',
              actions: [
                if (_dirty)
                  FilledButton(
                    onPressed: _saving ? null : _save,
                    child: _saving
                        ? const SizedBox(
                            width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                        : const Text('حفظ التغييرات'),
                  ),
              ],
            ),
            if (repo.hoursLoading && repo.hours.isEmpty)
              const Loader()
            else if (repo.hoursError && repo.hours.isEmpty)
              ErrorBox(onRetry: repo.loadHours)
            else
              SectionCard(
                title: 'الأسبوع',
                icon: Icons.schedule_outlined,
                child: Column(
                  children: [
                    for (var i = 0; i < 7; i++) _dayRow(i),
                  ],
                ),
              ),
            const SizedBox(height: 10),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 4),
              child: Text(
                'اليوم المقفول مش هيستقبل طلبات، والعميل هيشوف «مغلق». المواعيد بتتحفظ للمتجر كله.',
                style: TextStyle(fontSize: 12, color: kMuted, height: 1.7),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _dayRow(int i) {
    final d = _draft[i];
    final closed = d['is_closed'] == true;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          SizedBox(
            width: 74,
            child: Text(S.dayNames[i],
                style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: kInk)),
          ),
          Switch(
            value: !closed,
            onChanged: (v) => setState(() {
              d['is_closed'] = !v;
              _dirty = true;
            }),
          ),
          const SizedBox(width: 4),
          if (closed)
            const Expanded(
              child: Text('مقفول',
                  style: TextStyle(fontSize: 12.5, color: kMuted, fontWeight: FontWeight.w600)),
            )
          else ...[
            Expanded(
              child: _timeButton('من', '${d['opens_at']}', () => _pick(i, true)),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _timeButton('لـ', '${d['closes_at']}', () => _pick(i, false)),
            ),
          ],
        ],
      ),
    );
  }

  Widget _timeButton(String label, String value, VoidCallback onTap) {
    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
        decoration: BoxDecoration(
          color: const Color(0xFFF8FAF9),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: kLine),
        ),
        child: Row(children: [
          Text('$label ',
              style: const TextStyle(fontSize: 11.5, color: kMuted)),
          const Spacer(),
          Text(clock(value),
              style: const TextStyle(
                  fontSize: 12.5, fontWeight: FontWeight.w700, color: kInk)),
        ]),
      ),
    );
  }
}
