import 'package:app/models/media_metadata.dart';
import 'package:image_picker/image_picker.dart';

abstract class GalleryService {
  Stream<(Uri, MediaMetadata)> fetchGallery();
  Future<String?> saveMedia(XFile file, MediaMetadata metadata);
  Future<MediaMetadata> updateMediaField(
    Uri file,
    String fieldName,
    dynamic value,
  );
  Future<void> deleteMedia(String path);
}
