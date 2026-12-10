import 'dart:convert';
import 'dart:io';

import 'package:app/models/media_metadata.dart';
import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

const String galleryDir = 'gallery';
const String _metadataFileName = 'gallery_metadata.json';

Future<File> _metadataFile() async {
  final dir = await getApplicationDocumentsDirectory();
  return File(p.join(dir.path, _metadataFileName));
}

Future<void> _writeMetadata(Map<String, MediaMetadata> data) async {
  final file = await _metadataFile();
  await file.writeAsString(
    jsonEncode(data.map((key, value) => MapEntry(key, value.toJson()))),
  );
}

Future<Map<String, MediaMetadata>> _readMetadata() async {
  if (kIsWeb) return {};

  final file = await _metadataFile();
  if (!await file.exists()) return {};

  final raw = jsonDecode(await file.readAsString()) as Map<String, dynamic>;
  return raw.map(
    (key, value) =>
        MapEntry(key, MediaMetadata.fromJson(value as Map<String, dynamic>)),
  );
}

Stream<(File, MediaMetadata)> fetchGallery() async* {
  if (kIsWeb) return;

  final dir = await getApplicationDocumentsDirectory();
  final metadata = await _readMetadata();

  for (final entry in metadata.entries) {
    yield (File(p.join(dir.path, galleryDir, entry.key)), entry.value);
  }
}

Future<String?> saveMediaInGallery(XFile file, MediaMetadata metadata) async {
  if (kIsWeb) return null;

  final dir = await getApplicationDocumentsDirectory();
  final gallery = Directory(p.join(dir.path, galleryDir));
  await gallery.create(recursive: true);

  final filename =
      '${DateTime.now().millisecondsSinceEpoch}${p.extension(file.path)}';
  final filePath = p.join(gallery.path, filename);
  await file.saveTo(filePath);

  final all = await _readMetadata();
  all[filename] = metadata;
  await _writeMetadata(all);
  return filePath;
}

Future<MediaMetadata> updateMediaField(
  File file,
  String fieldName,
  dynamic value,
) async {
  final all = await _readMetadata();
  final key = p.basename(file.path);

  final json = all[key]!.toJson();
  json[fieldName] = value is DateTime ? value.toIso8601String() : value;

  final updated = MediaMetadata.fromJson(json);
  all[key] = updated;
  await _writeMetadata(all);
  return updated;
}

Future<void> deleteMediaFromGallery(String path) async {
  if (kIsWeb) return;

  final file = File(path);
  if (await file.exists()) await file.delete();

  final all = await _readMetadata();
  if (all.remove(p.basename(path)) != null) await _writeMetadata(all);
}
