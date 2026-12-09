import 'dart:io';

import 'package:app/presentation/screens/app/gallery/widgets/video_thumbnail_helper.dart';
import 'package:app/utils/media.dart';
import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

class MediaTile extends StatelessWidget {
  const MediaTile({super.key, required this.fileEntity, this.onDeleted});

  final FileSystemEntity fileEntity;
  final VoidCallback? onDeleted;

  @override
  Widget build(BuildContext context) {
    final isVideo = isVideoFile(fileEntity.path);
    return AspectRatio(
      aspectRatio: 1,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: GestureDetector(
          onTap: () async {
            final deleted = await context.push<bool>(
              '/app/gallery/view',
              extra: {'imagePath': fileEntity.path},
            );
            if (deleted == true) onDeleted?.call();
          },
          child: isVideo
              ? VideoThumbnailHelper(fileEntity: fileEntity)
              : Image.file(File(fileEntity.path), fit: BoxFit.cover),
        ),
      ),
    );
  }
}
