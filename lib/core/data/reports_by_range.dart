/// ردود التقارير لكل فترة (today/week/month) في مكان واحد، كل فترة بردها.
///
/// 2026-12-10: قبل كده كان `StoreRepo.report` واحد مشترك بين شاشة النظرة العامة
/// (بتحمّل range=today) وشاشة التقارير (بتحمّل range=week/month)، وكل تحميل كان
/// بيكتب فوق رد التانية. النتيجة إن صفحة كانت تقدر ترسم إجمالي فترة مع جدول أيام
/// فترة تانية (صف: «مبيعات ١٠ ديسمبر» 99.50 مقابل 99.90 في النظرة العامة، والاتنين
/// من نفس الأوردر). دلوقتي كل فترة ليها ردها وحالتها لوحدها.
class ReportsByRange {
  final Map<String, Map<String, dynamic>> _data = {};
  final Map<String, bool> _loading = {};
  final Map<String, bool> _error = {};

  Map<String, dynamic>? data(String range) => _data[range];
  bool loading(String range) => _loading[range] ?? false;
  bool error(String range) => _error[range] ?? false;

  void start(String range) {
    _loading[range] = true;
    _error[range] = false;
  }

  void ok(String range, Map<String, dynamic> json) {
    _data[range] = json;
    _loading[range] = false;
    _error[range] = false;
  }

  void fail(String range) {
    _loading[range] = false;
    _error[range] = true;
  }

  void clear() {
    _data.clear();
    _loading.clear();
    _error.clear();
  }
}
