import 'package:app/presentation/widgets/buttons.dart';
import 'package:app/presentation/widgets/heading.dart';
import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

class TrainingScreen extends StatelessWidget {
  const TrainingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsetsGeometry.symmetric(vertical: 40, horizontal: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 14,
        children: [
          TertiaryHeading(text: 'Quick actions'),
          Button(
            text: 'Gallery',
            onTap: () => context.push('/app/gallery'),
            variant: ButtonVariant.secondary,
          ),
        ],
      ),
    );
  }
}
