import 'package:path/path.dart' as p;

const videoExtensions = {
  '.mp4',
  '.mov',
  '.m4v',
  '.avi',
  '.mkv',
  '.webm',
  '.3gp',
};

bool isVideoFile(String path) {
  return videoExtensions.contains(p.extension(path));
}
