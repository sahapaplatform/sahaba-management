// ملف ويب بس: dart:html ممنوع فى الـlint على غير الويب، وده الملف المخصص له.
// ignore_for_file: deprecated_member_use, avoid_web_libraries_in_flutter
import 'dart:html' as html;

/// على الويب: بيفتح الرابط فى تاب جديد.
void openExternal(String url) => html.window.open(url, '_blank');
