import 'dart:convert';
import 'dart:io';

import 'package:app/core/clients/api.dart';
import 'package:app/services/gallery/online.service.dart';
import 'package:app/utils/media.dart';
import 'package:path/path.dart' as p;
import 'package:http/http.dart' as http;
import 'package:app/models/media_metadata.dart';
import 'package:app/services/gallery/abstract.service.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';

class OfflineGalleryService implements GalleryService {
  static const String galleryDir = 'gallery';
  static const String _metadataFileName = 'gallery_metadata.json';

  @override
  Future<void> deleteMedia(String path) async {
    final file = File(path);
    if (await file.exists()) await file.delete();

    final all = await _readMetadata();
    if (all.remove(p.basename(path)) != null) await _writeMetadata(all);
  }

  @override
  Stream<(Uri, MediaMetadata)> fetchGallery() async* {
    final dir = await getApplicationDocumentsDirectory();
    final metadata = await _readMetadata();

    for (final entry in metadata.entries) {
      final file = File(p.join(dir.path, galleryDir, entry.key));
      yield (file.uri, entry.value);
    }
  }

  @override
  Future<String?> saveMedia(XFile file, MediaMetadata metadata) async {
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

  @override
  Future<MediaMetadata> updateMediaField(
    Uri file,
    String fieldName,
    value,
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

  Future<MediaMetadata> uploadToCloud(File file, MediaMetadata metadata) async {
    final cloudService = OnlineGalleryService();
    final url = await cloudService.saveMedia(
      XFile.fromData(await file.readAsBytes(), mimeType: mimeTypeOf(file.path)),
      metadata,
    );
    if (url == null) throw Exception('Unable to retrieve url from upload');
    final uuid = url.split('/').last.split('.').first;
    await updateMediaField(file.uri, 'uuid', uuid);
    return await updateMediaField(file.uri, 'url', url);
  }

  Future<void> syncMediaToDevice() async {
    final cloudService = OnlineGalleryService();
    final cloudGallery = await cloudService.fetchGallery().toList();
    final remote = {
      for (final (uri, metadata) in cloudGallery)
        uri.toString(): (uri, metadata),
    };

    final local = await _readMetadata();
    final syncedUrls = <String>{};

    // Update already synced items, and unlink remotely deleted ones
    for (final entry in local.entries.toList()) {
      final url = entry.value.url?.toString();
      if (url == null) continue;

      final match = remote[url];
      if (match != null) syncedUrls.add(url);

      local[entry.key] = MediaMetadata.fromJson({
        ...(match?.$2 ?? entry.value).toJson(),
        'url': match == null ? null : url,
      });
    }
    await _writeMetadata(local);

    // Download new items
    final httpClient = http.Client();
    try {
      final headers = await ApiClient().defaultHeaders;

      for (final MapEntry(key: url, value: (uri, metadata)) in remote.entries) {
        if (syncedUrls.contains(url)) continue;

        final response = await httpClient.get(uri, headers: headers);
        if (response.statusCode != 200) {
          print('Failed to download $uri: ${response.statusCode}');
          continue;
        }

        await saveMedia(
          XFile.fromData(
            response.bodyBytes,
            mimeType: response.headers['content-type'],
            path: uri.path,
          ),
          MediaMetadata.fromJson({...metadata.toJson(), 'url': url}),
        );
      }
    } finally {
      httpClient.close();
    }
  }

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
    final file = await _metadataFile();
    if (!await file.exists()) return {};

    final raw = jsonDecode(await file.readAsString()) as Map<String, dynamic>;
    return raw.map(
      (key, value) =>
          MapEntry(key, MediaMetadata.fromJson(value as Map<String, dynamic>)),
    );
  }
}
