import 'dart:convert';
import 'dart:io';

import 'package:app/core/clients/api.dart';
import 'package:app/models/media_metadata.dart';
import 'package:app/services/blob.service.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

const String galleryDir = 'gallery';
const String _metadataFileName = 'gallery_metadata.json';

final client = ApiClient();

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

Stream<(Uri, MediaMetadata)> _fetchCloudGallery() async* {
  final response = await client.get('/media/my');
  for (final media in response.apiResponseBody['media']) {
    yield (Uri.parse(media['url']), MediaMetadata.fromJson(media));
  }
}

Stream<(Uri, MediaMetadata)> fetchGallery() async* {
  if (kIsWeb) {
    yield* _fetchCloudGallery();
    return;
  }

  final dir = await getApplicationDocumentsDirectory();
  final metadata = await _readMetadata();

  for (final entry in metadata.entries) {
    final file = File(p.join(dir.path, galleryDir, entry.key));
    yield (file.uri, entry.value);
  }
}

Future<String?> _saveMediaInDeviceGallery(
  XFile file,
  MediaMetadata metadata,
) async {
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

Future<(String, String)> _getCloudMediaUploadMetadata() async {
  final mediaUploadUrlResponse = await createMediaUploadUrl();
  if (!mediaUploadUrlResponse.success) {
    throw Exception('Unable to fetch media upload url');
  }
  final mediaUploadUrl = mediaUploadUrlResponse.apiResponseBody['url'];
  final mediaUploadUuid = mediaUploadUrlResponse.apiResponseBody['uuid'];
  if (mediaUploadUrl == null || mediaUploadUuid == null) {
    throw Exception('Unexpected response at media upload');
  }
  return (mediaUploadUrl.toString(), mediaUploadUuid.toString());
}

Future<void> _uploadMediaInCloud(XFile file, String mediaUploadUrl) async {
  final fileBytes = await file.readAsBytes();
  final uploadResponse = await http.put(
    Uri.parse(mediaUploadUrl),
    headers: {'x-ms-blob-type': 'BlockBlob', 'Content-Type': file.mimeType!},
    body: fileBytes,
  );

  if (uploadResponse.statusCode != 201) {
    throw Exception(
      'Upload failed: ${uploadResponse.statusCode} ${uploadResponse.body}',
    );
  }
}

Future<String> _registerCloudUploadedMedia(String uuid) async {
  final response = await client.put(
    '/media/upload/complete',
    body: {'uuid': uuid},
  );
  if (!response.success) throw Exception('Media registration failed');
  final url = response.apiResponseBody['url'];
  if (url == null) {
    throw Exception('Unexpected response at media upload registration');
  }
  return url;
}

Future<String> _saveMediaInCloud(XFile file, MediaMetadata metadata) async {
  final mimeType = file.mimeType;
  if (mimeType == null) {
    throw Exception('Unable to determine the mime type of the file');
  }

  final (mediaUploadUrl, mediaUploadUuid) =
      await _getCloudMediaUploadMetadata();
  await _uploadMediaInCloud(file, mediaUploadUrl);

  final url = await _registerCloudUploadedMedia(mediaUploadUuid);
  return url;
}

Future<String?> saveMediaInGallery(XFile file, MediaMetadata metadata) async {
  if (kIsWeb) {
    return _saveMediaInCloud(file, metadata);
  } else {
    return _saveMediaInDeviceGallery(file, metadata);
  }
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
