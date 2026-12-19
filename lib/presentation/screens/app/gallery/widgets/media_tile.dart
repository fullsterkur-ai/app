import 'dart:io';

import 'package:app/models/media_metadata.dart';
import 'package:app/presentation/screens/app/gallery/widgets/video_thumbnail_helper.dart';
import 'package:app/utils/media.dart';
import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

class MediaTile extends StatelessWidget {
  const MediaTile({
    super.key,
    required this.fileEntity,
    required this.metadata,
    this.onModified,
  });

  final FileSystemEntity fileEntity;
  final MediaMetadata metadata;
  final VoidCallback? onModified;

  @override
  Widget build(BuildContext context) {
    final isVideo = isVideoFile(fileEntity.path);
    return AspectRatio(
      aspectRatio: 1,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: GestureDetector(
          onTap: () async {
            await context.push<bool>(
              '/app/gallery/view',
              extra: {'imagePath': fileEntity.path, 'metadata': metadata},
            );
            onModified?.call();
          },
          child: isVideo
              ? VideoThumbnailHelper(fileEntity: fileEntity)
              : Image.file(File(fileEntity.path), fit: BoxFit.cover),
        ),
      ),
    );
  }
}
