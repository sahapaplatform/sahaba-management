import 'dart:typed_data';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../utils/image_pick.dart';
import 'image_upload_repo.dart';
import 'image_upload_state.dart';

/// رفع صورة الصنف/القسم: الاختيار، فحص الحجم، الضغط، والرفع.
/// نفس المسار والرسائل اللي كانت جوّه `ImageField` بالحرف.
class ImageUploadCubit extends Cubit<ImageUploadState> {
  ImageUploadCubit(
    this._repo,
    this._kind, {
    Future<Uint8List?> Function()? pick,
    Future<PreparedImage?> Function(Uint8List)? prepare,
  })  : _pick = pick ?? pickImageBytes,
        _prepare = prepare ?? prepareImage,
        super(const ImageUploadState());

  final ImageUploadRepo _repo;
  final String _kind;

  // الاختيار والضغط بيتحقنوا في الاختبارات بدل ما نفتح ملف من الجهاز.
  final Future<Uint8List?> Function() _pick;
  final Future<PreparedImage?> Function(Uint8List) _prepare;

  static const _maxBytes = 20 * 1024 * 1024;

  Future<void> pick() async {
    if (state.busy) return;
    final raw = await _pick();
    if (isClosed || raw == null) return;
    if (raw.length > _maxBytes) {
      _say('الصورة كبيرة أوى، اختار صورة أصغر');
      return;
    }
    emit(state.copyWith(busy: true, clearMessage: true));
    try {
      final prepared = await _prepare(raw);
      if (isClosed) return;
      if (prepared == null) {
        emit(state.copyWith(busy: false));
        _say('الملف ده مش صورة');
        return;
      }
      final url = await _repo.upload(_kind, prepared.ext, prepared.bytes);
      if (isClosed) return;
      emit(state.copyWith(busy: false, url: url));
      _say('الصورة اترفعت (${prepared.summary})');
    } catch (_) {
      if (isClosed) return;
      emit(state.copyWith(busy: false));
      _say('مقدرناش نرفع الصورة، جرّب تانى');
    }
  }

  /// «شيل الصورة»: بنفضّي الرابط من الحالة عشان الويدجت يرسم من غير صورة.
  void clearUrl() => emit(state.copyWith(clearUrl: true, clearMessage: true));

  void _say(String message) {
    if (isClosed) return;
    emit(state.copyWith(message: message, messageId: state.messageId + 1));
  }
}
