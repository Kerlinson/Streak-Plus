import 'package:image_picker/image_picker.dart';
import 'package:streak/core/utils/app_dirs.dart';
import 'package:streak/core/utils/image_import.dart';

Future<String?> selectPhoto() async => (await ImagePicker().pickImage(
  source: ImageSource.gallery,
  maxWidth: 1600,
  maxHeight: 1600,
  imageQuality: 95,
))?.path;

Future<String> storePhoto(String path, String prefix) async {
  final dir = await appDataDir();
  return importImage(
    path,
    '${dir.path}/${prefix}_${DateTime.now().microsecondsSinceEpoch}.jpg',
  );
}
