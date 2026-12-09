import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

class MediaTile extends StatelessWidget {
  const MediaTile({super.key, required this.imagePath, this.onDeleted});

  final String imagePath;
  final VoidCallback? onDeleted;

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: 1,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: GestureDetector(
          onTap: () async {
            final deleted = await context.push<bool>(
              '/app/gallery/view',
              extra: {'imagePath': imagePath},
            );
            if (deleted == true) onDeleted?.call();
          },
          child: Image.file(File(imagePath), fit: BoxFit.cover),
        ),
      ),
    );
  }
}
