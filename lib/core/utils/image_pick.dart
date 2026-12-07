import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:image/image.dart' as img;

/// صورة جاهزة للرفع: مضغوطة ومحوّلة JPEG، فحجمها بيبقى صغير وثابت.
class PreparedImage {
  final Uint8List bytes;
  final String ext;
  final int width;
  final int height;
  final int originalBytes;
  const PreparedImage(this.bytes, this.ext, this.width, this.height, this.originalBytes);

  String get summary =>
      '${(originalBytes / 1024).round()}KB → ${(bytes.length / 1024).round()}KB ($width×$height)';
}

/// بيختار صورة من الموبايل أو الكمبيوتر. بيرجّع null لو المستخدم قفل النافذة.
Future<Uint8List?> pickImageBytes() async {
  final files = await FilePicker.pickFiles(type: FileType.image);
  if (files.isEmpty) return null;
  final data = await files.first.readAsBytes();
  return data.isEmpty ? null : data;
}

/// بيضغط أى صورة مرفوعة: أطول ضلع 1600، JPEG، والجودة بتنزل لحد ما الحجم
/// يبقى تحت 300KB. بيرجّع null لو الملف مش صورة.
Future<PreparedImage?> prepareImage(Uint8List input,
    {int maxDim = 1600, int maxBytes = 300 * 1024}) async {
  final original = input.length;
  img.Image? decoded;
  try {
    decoded = img.decodeImage(input);
  } catch (_) {
    decoded = null;
  }
  if (decoded == null) return null;

  var work = img.bakeOrientation(decoded);
  if (work.hasAlpha) {
    final flat = img.Image(width: work.width, height: work.height, numChannels: 3);
    img.fill(flat, color: img.ColorRgb8(255, 255, 255));
    img.compositeImage(flat, work);
    work = flat;
  }
  if (work.width > maxDim || work.height > maxDim) {
    work = work.width >= work.height
        ? img.copyResize(work, width: maxDim, interpolation: img.Interpolation.average)
        : img.copyResize(work, height: maxDim, interpolation: img.Interpolation.average);
  }

  var quality = 85;
  var out = Uint8List.fromList(img.encodeJpg(work, quality: quality));
  while (out.length > maxBytes && quality > 45) {
    quality -= 10;
    out = Uint8List.fromList(img.encodeJpg(work, quality: quality));
  }
  var dim = 1600;
  while (out.length > maxBytes && dim > 700) {
    dim = (dim * 3) ~/ 4;
    final smaller = work.width >= work.height
        ? img.copyResize(work, width: dim, interpolation: img.Interpolation.average)
        : img.copyResize(work, height: dim, interpolation: img.Interpolation.average);
    out = Uint8List.fromList(img.encodeJpg(smaller, quality: 70));
    work = smaller;
  }
  return PreparedImage(out, 'jpg', work.width, work.height, original);
}
