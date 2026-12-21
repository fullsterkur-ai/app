import 'package:path/path.dart' as p;

const videoMimeTypes = {
  '.mp4': 'video/mp4',
  '.mov': 'video/quicktime',
  '.m4v': 'video/x-m4v',
  '.avi': 'video/x-msvideo',
  '.mkv': 'video/x-matroska',
  '.webm': 'video/webm',
  '.3gp': 'video/3gpp',
};

const imageMimeTypes = {
  '.jpg': 'image/jpeg',
  '.jpeg': 'image/jpeg',
  '.png': 'image/png',
  '.gif': 'image/gif',
  '.webp': 'image/webp',
  '.heic': 'image/heic',
};

String mimeTypeOf(String path) {
  final ext = p.extension(path).toLowerCase();
  return videoMimeTypes[ext] ??
      imageMimeTypes[ext] ??
      'application/octet-stream';
}

bool isVideoFile(String path) {
  return videoMimeTypes.containsKey(p.extension(path).toLowerCase());
}
