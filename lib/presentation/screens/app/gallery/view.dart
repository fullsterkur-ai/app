import 'dart:io';

import 'package:app/presentation/widgets/buttons.dart';
import 'package:app/presentation/widgets/video_player.dart';
import 'package:app/services/gallery.service.dart';
import 'package:app/utils/media.dart';
import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

class GalleryViewScreen extends StatefulWidget {
  const GalleryViewScreen({super.key});

  @override
  State<StatefulWidget> createState() => _GalleryViewScreenState();
}

class _GalleryViewScreenState extends State<GalleryViewScreen> {
  Future<void> _handleDelete(BuildContext context, String path) async {
    await deleteMediaFromGallery(path);
    if (context.mounted) context.pop(true);
  }

  String? getPathFromContext() {
    final extra = GoRouterState.of(context).extra as Map<String, dynamic>?;
    final path = extra?['imagePath'] as String?;
    return path;
  }

  @override
  Widget build(BuildContext context) {
    final path = getPathFromContext();
    if (path == null) return const Text('Invalid invocation');
    final isVideo = isVideoFile(path);

    return SafeArea(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: InteractiveViewer(
              maxScale: 5,
              child: SizedBox.expand(
                child: isVideo
                    ? AppVideoPlayer(file: File(path))
                    : Image.file(File(path), fit: BoxFit.contain),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(20),
            child: Button(
              text: 'Delete',
              variant: ButtonVariant.danger_secondary,
              onTap: () => _handleDelete(context, path),
            ),
          ),
        ],
      ),
    );
  }
}
