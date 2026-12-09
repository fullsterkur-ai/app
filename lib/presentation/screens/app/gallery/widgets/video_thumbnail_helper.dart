import 'dart:io';

import 'package:app/core/constants/theme/colors.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:video_thumbnail_fx/video_thumbnail_fx.dart';

class VideoThumbnailHelper extends StatefulWidget {
  const VideoThumbnailHelper({super.key, required this.fileEntity});

  final FileSystemEntity fileEntity;

  @override
  State<VideoThumbnailHelper> createState() => _VideoThumbnailState();
}

class _VideoThumbnailState extends State<VideoThumbnailHelper> {
  Future<String?> loadThumbnail() async {
    final thumbnail = await VideoThumbnail.thumbnailFile(
      video: widget.fileEntity.path,
    );
    return thumbnail;
  }

  late final thumbnail = loadThumbnail();
  @override
  Widget build(BuildContext context) {
    return FutureBuilder<String?>(
      future: thumbnail,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          print(snapshot.error);
          return const SizedBox.expand();
        }
        final result = snapshot.data;
        if (result == null) return const SizedBox.expand();
        return Stack(
          fit: StackFit.expand,
          children: [
            Image.file(File(result), fit: BoxFit.cover),
            Positioned(
              left: 5,
              top: 5,
              child: Icon(LucideIcons.play, color: AppColor.fonts.secondary),
            ),
          ],
        );
      },
    );
  }
}
