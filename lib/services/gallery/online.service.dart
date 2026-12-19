import 'package:app/core/clients/api.dart';
import 'package:app/models/media_metadata.dart';
import 'package:app/services/blob.service.dart';
import 'package:app/services/gallery/abstract.service.dart';
import 'package:image_picker/image_picker.dart';
import 'package:http/http.dart' as http;

class OnlineGalleryService implements GalleryService {
  final ApiClient client = ApiClient();

  @override
  Future<void> deleteMedia(String path) async {
    final uri = Uri.parse(path);
    final filename = uri.pathSegments.last.split('.')[0];
    final response = await client.delete('/media/my/$filename');
    if (!response.success) throw Exception('Could not delete');
  }

  @override
  Stream<(Uri, MediaMetadata)> fetchGallery() async* {
    final response = await client.get('/media/my');
    if (!response.success) throw Exception(response.error);
    for (final media in response.apiResponseBody['media']) {
      yield (Uri.parse(media['url']), MediaMetadata.fromJson(media));
    }
  }

  @override
  Future<String?> saveMedia(XFile file, MediaMetadata metadata) async {
    final mimeType = file.mimeType;
    if (mimeType == null) {
      throw Exception('Unable to determine the mime type of the file');
    }

    final (mediaUploadUrl, mediaUploadUuid) =
        await _getCloudMediaUploadMetadata();
    await _uploadMediaInCloud(file, mediaUploadUrl);

    final url = await _registerCloudUploadedMedia(mediaUploadUuid, metadata);
    return url;
  }

  @override
  Future<MediaMetadata> updateMediaField(
    Uri file,
    String fieldName,
    value,
  ) async {
    final filename = file.pathSegments.last.split('.')[0];
    final response = await client.patch(
      '/media/my/$filename',
      body: {fieldName: value},
    );
    if (!response.success) throw Exception('Could not update');
    final media = response.apiResponseBody['media'];
    if (media == null) throw Exception('Invalid body in update response');
    return MediaMetadata.fromJson(media);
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

  Future<String> _registerCloudUploadedMedia(
    String uuid,
    MediaMetadata metadata,
  ) async {
    final response = await client.put(
      '/media/upload/complete',
      body: {'uuid': uuid, 'metadata': metadata.toJson()},
    );
    if (!response.success) throw Exception('Media registration failed');
    final url = response.apiResponseBody['url'];
    if (url == null) {
      throw Exception('Unexpected response at media upload registration');
    }
    return url;
  }
}
