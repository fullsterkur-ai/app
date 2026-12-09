import 'dart:io';

import 'package:app/presentation/widgets/buttons.dart';
import 'package:app/services/gallery.service.dart';
import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

class GalleryViewScreen extends StatelessWidget {
  const GalleryViewScreen({super.key});

  Future<void> _handleDelete(BuildContext context, String path) async {
    await deleteMediaFromGallery(path);
    if (context.mounted) context.pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final extra = GoRouterState.of(context).extra as Map<String, dynamic>?;
    final path = extra?['imagePath'] as String?;
    if (path == null) return const Text('Invalid invocation');

    return SafeArea(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: InteractiveViewer(
              maxScale: 5,
              child: SizedBox.expand(
                child: Image.file(File(path), fit: BoxFit.contain),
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
