import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

class ImageDisplay extends StatelessWidget {
  const ImageDisplay({super.key, required this.path, this.fit, this.headers});

  final String path;
  final BoxFit? fit;
  final Map<String, String>? headers;

  @override
  Widget build(BuildContext context) {
    final isUrl = path.startsWith('http://') || path.startsWith('https://');
    // On web, picked files are blob: URLs, so they load with Image.network
    if (kIsWeb || isUrl) {
      return Image.network(path, fit: fit, headers: headers);
    }
    return Image.file(File(path), fit: fit);
  }
}
