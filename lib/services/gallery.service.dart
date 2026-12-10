import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

const String galleryDir = 'gallery';

Stream<FileSystemEntity> fetchGallery() async* {
  if (kIsWeb) return;
  final dir = await getApplicationDocumentsDirectory();
  final gallery = Directory(p.join(dir.path, galleryDir));
  await gallery.create(recursive: true);
  yield* gallery.list();
}

Future<void> saveMediaInGallery(XFile file) async {
  if (kIsWeb) return;

  final dir = await getApplicationDocumentsDirectory();
  final gallery = Directory(p.join(dir.path, galleryDir));
  await gallery.create(recursive: true);
  await file.saveTo(
    p.join(
      gallery.path,
      '${DateTime.now().millisecondsSinceEpoch}${p.extension(file.path)}',
    ),
  );
}

Future<void> deleteMediaFromGallery(String path) async {
  if (kIsWeb) return;

  final file = File(path);
  if (await file.exists()) await file.delete();
}
