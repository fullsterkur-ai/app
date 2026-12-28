import 'package:flutter/widgets.dart';

class Clickable extends StatelessWidget {
  const Clickable({
    super.key,
    required this.child,
    this.onTap,
    this.enabled = true,
  });

  final Widget child;
  final VoidCallback? onTap;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: enabled ? SystemMouseCursors.click : SystemMouseCursors.forbidden,
      child: GestureDetector(onTap: enabled ? onTap : null, child: child),
    );
  }
}
