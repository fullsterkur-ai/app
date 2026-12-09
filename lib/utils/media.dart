import 'dart:io';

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

bool isVideoFile(FileSystemEntity fileEntity) {
  return videoExtensions.contains(p.extension(fileEntity.path));
}
