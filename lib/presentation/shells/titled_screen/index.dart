import 'package:app/core/constants/theme/colors.dart';
import 'package:app/presentation/widgets/heading.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:go_router/go_router.dart';

class TitledScreenShell extends StatelessWidget {
  const TitledScreenShell({super.key, required this.child, this.title});
  final Widget child;
  final String? title;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: SizedBox.expand(
        child: Column(
          children: [
            DecoratedBox(
              decoration: BoxDecoration(color: AppColor.primary),
              child: Padding(
                padding: EdgeInsetsGeometry.all(20),
                child: Row(
                  spacing: 14,
                  children: [
                    MouseRegion(
                      cursor: SystemMouseCursors.click,
                      child: GestureDetector(
                        onTap: () {
                          if (Navigator.canPop(context)) {
                            Navigator.pop(context);
                          } else {
                            context.go('/app');
                          }
                        },
                        child: Icon(
                          LucideIcons.chevron_left,
                          color: AppColor.fonts.primary,
                        ),
                      ),
                    ),
                    if (title != null) SecondaryHeading(text: title!),
                  ],
                ),
              ),
            ),
            Expanded(child: child),
          ],
        ),
      ),
    );
  }
}
