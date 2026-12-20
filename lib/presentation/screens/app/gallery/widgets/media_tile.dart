import 'dart:io';

import 'package:app/core/clients/api.dart';
import 'package:app/models/media_metadata.dart';
import 'package:app/presentation/screens/app/gallery/widgets/video_thumbnail_helper.dart';
import 'package:app/utils/media.dart';
import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

class MediaTile extends StatefulWidget {
  const MediaTile({
    super.key,
    required this.uri,
    required this.metadata,
    this.onModified,
  });

  final Uri uri;
  final MediaMetadata metadata;
  final VoidCallback? onModified;

  @override
  State<StatefulWidget> createState() => _MediaTileState();
}

class _MediaTileState extends State<MediaTile> {
  Map<String, String> _headers = {};

  Future<void> _initHeaders() async {
    final headers = await ApiClient().defaultHeaders;
    if (!mounted) return;
    setState(() => _headers = headers);
  }

  @override
  void initState() {
    super.initState();
    _initHeaders();
  }

  @override
  Widget build(BuildContext context) {
    final isVideo = isVideoFile(widget.uri.path);
    final isLocal = widget.uri.isScheme('file');

    return AspectRatio(
      aspectRatio: 1,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: GestureDetector(
          onTap: () async {
            await context.push<bool>(
              '/app/gallery/view',
              extra: {
                'imagePath': isLocal
                    ? widget.uri.toFilePath()
                    : widget.uri.toString(),
                'metadata': widget.metadata,
              },
            );
            widget.onModified?.call();
          },
          child: isVideo
              ? VideoThumbnailHelper(uri: widget.uri, headers: _headers)
              : (isLocal
                    ? Image.file(File.fromUri(widget.uri), fit: BoxFit.cover)
                    : Image.network(
                        widget.uri.toString(),
                        headers: _headers,
                        fit: BoxFit.cover,
                      )),
        ),
      ),
    );
  }
}
