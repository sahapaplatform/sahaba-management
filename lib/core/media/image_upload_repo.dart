import '../data/store_repo.dart';

/// ريبو رفع الصور: الويدجت والـcubit بيتكلموا مع ده مش مع `StoreRepo` على طول.
class ImageUploadRepo {
  ImageUploadRepo([StoreRepo? store]) : _store = store ?? StoreRepo.i;

  final StoreRepo _store;

  Future<String> upload(String kind, String ext, List<int> bytes) =>
      _store.uploadImage(kind, ext, bytes);
}
