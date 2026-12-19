import 'package:app/presentation/widgets/buttons.dart';
import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        spacing: 16,
        children: [
          const Text('home'),
          Button(text: 'Sleep', onTap: () => context.push('/app/sleep')),
          Button(
            text: 'Hydration',
            onTap: () => context.push('/app/hydration'),
          ),
          Button(
            text: 'Nutrition',
            onTap: () => context.push('/app/nutrition'),
          ),
          Button(
            text: 'Reminders',
            onTap: () => context.push('/app/notifications'),
          ),
          Button(
            text: 'Environment',
            onTap: () => context.push('/app/environment'),
          ),
        ],
      ),
    );
  }
}
