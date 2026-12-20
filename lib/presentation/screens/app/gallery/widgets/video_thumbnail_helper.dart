import 'dart:typed_data';

import 'package:app/core/constants/theme/colors.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:video_thumbnail_fx/video_thumbnail_fx.dart';

class VideoThumbnailHelper extends StatefulWidget {
  const VideoThumbnailHelper({super.key, required this.uri, this.headers});

  final Uri uri;
  final Map<String, String>? headers;

  @override
  State<VideoThumbnailHelper> createState() => _VideoThumbnailState();
}

class _VideoThumbnailState extends State<VideoThumbnailHelper> {
  Future<Uint8List?> loadThumbnail() async {
    final uri = widget.uri;
    final thumbnail = await VideoThumbnail.thumbnailData(
      video: uri.isScheme('file') ? uri.toFilePath() : uri.toString(),
      headers: widget.headers,
    );
    return thumbnail;
  }

  late final thumbnail = loadThumbnail();
  @override
  Widget build(BuildContext context) {
    return kIsWeb
        ? Icon(LucideIcons.video, color: AppColor.fonts.secondary)
        : FutureBuilder<Uint8List?>(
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
                  Image.memory(result, fit: BoxFit.cover),
                  Positioned(
                    left: 5,
                    top: 5,
                    child: Icon(
                      LucideIcons.play,
                      color: AppColor.fonts.secondary,
                    ),
                  ),
                ],
              );
            },
          );
  }
}
