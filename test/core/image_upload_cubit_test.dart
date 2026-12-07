// رفع الصورة بعد ما خرج من الويدجت: النجاح، الحجم الكبير، والفشل ثم المحاولة
// التانية — كلهم لازم يشتغلوا زي الأول بالحرف.
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:sahaba_merchant/core/media/image_upload_cubit.dart';
import 'package:sahaba_merchant/core/media/image_upload_repo.dart';
import 'package:sahaba_merchant/core/utils/image_pick.dart';

class _FakeRepo implements ImageUploadRepo {
  int calls = 0;
  bool fail = false;
  String? lastKind;

  @override
  Future<String> upload(String kind, String ext, List<int> bytes) async {
    calls++;
    lastKind = kind;
    if (fail) throw Exception('boom');
    return 'https://cdn.example.com/$kind.$ext';
  }
}

PreparedImage _prepared() =>
    PreparedImage(Uint8List.fromList([1, 2, 3]), 'jpg', 800, 600, 120 * 1024);

void main() {
  late _FakeRepo repo;
  Uint8List? raw;

  setUp(() {
    repo = _FakeRepo();
    raw = Uint8List.fromList(List.filled(64, 7));
  });

  ImageUploadCubit build() => ImageUploadCubit(
        repo,
        'items',
        pick: () async => raw,
        prepare: (_) async => _prepared(),
      );

  test('الرفع الناجح بيحط الرابط وبيقول إنه اترفع', () async {
    final cubit = build();
    await cubit.pick();
    expect(cubit.state.url, 'https://cdn.example.com/items.jpg');
    expect(cubit.state.message, startsWith('الصورة اترفعت'));
    expect(cubit.state.busy, isFalse);
    expect(repo.lastKind, 'items');
    await cubit.close();
  });

  test('صورة أكبر من ٢٠ ميجا بتترفض من غير رفع', () async {
    raw = Uint8List(21 * 1024 * 1024);
    final cubit = build();
    await cubit.pick();
    expect(repo.calls, 0);
    expect(cubit.state.message, 'الصورة كبيرة أوى، اختار صورة أصغر');
    await cubit.close();
  });

  test('الفشل بيرجع رسالة، والمحاولة التانية بتنجح', () async {
    repo.fail = true;
    final cubit = build();
    await cubit.pick();
    expect(cubit.state.message, 'مقدرناش نرفع الصورة، جرّب تانى');
    expect(cubit.state.busy, isFalse);
    expect(cubit.state.url, isNull);

    repo.fail = false;
    await cubit.pick();
    expect(cubit.state.url, 'https://cdn.example.com/items.jpg');
    expect(repo.calls, 2);
    await cubit.close();
  });

  test('اختيار صورة اتلغى مش بيعمل حاجة', () async {
    raw = null;
    final cubit = build();
    await cubit.pick();
    expect(repo.calls, 0);
    expect(cubit.state.message, isNull);
    await cubit.close();
  });
}
