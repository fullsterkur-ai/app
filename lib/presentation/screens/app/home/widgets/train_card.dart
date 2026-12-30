import 'package:app/core/constants/theme/colors.dart';
import 'package:app/presentation/widgets/buttons.dart';
import 'package:app/presentation/widgets/container.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:go_router/go_router.dart';

/// The athlete's active program and its next session.
class TrainCard extends StatelessWidget {
  const TrainCard({super.key, required this.programme});

  final Future<Map<String, dynamic>> programme;

  @override
  Widget build(BuildContext context) {
    return AppContainer(
      child: Row(
        spacing: 12,
        children: [
          Icon(LucideIcons.dumbbell, size: 28, color: AppColor.fonts.secondary),
          Expanded(
            child: FutureBuilder<Map<String, dynamic>>(
              future: programme,
              builder: (context, snapshot) {
                final name = snapshot.data?['program']?['name'];
                final day = snapshot.data?['next_session']?['day'];
                final waiting =
                    snapshot.connectionState != ConnectionState.done;
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 4,
                  children: [
                    Text(
                      name?.toString() ?? (waiting ? '' : 'No active program'),
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    if (name != null)
                      Text(
                        day == null
                            ? 'Completed'
                            : 'Week ${snapshot.data?['current_week']}, day $day',
                        style: TextStyle(color: AppColor.fonts.secondary),
                      ),
                  ],
                );
              },
            ),
          ),
          Column(
            spacing: 8,
            children: [
              Button(
                text: 'Start training',
                width: 124,
                onTap: () => context.go('/app/train'),
              ),
              Button(
                text: 'View programs',
                width: 124,
                variant: ButtonVariant.secondary,
                onTap: () => context.go('/app/train'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
