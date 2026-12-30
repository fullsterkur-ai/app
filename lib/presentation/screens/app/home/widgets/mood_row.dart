import 'package:app/presentation/screens/diary/common.dart';
import 'package:app/presentation/widgets/container.dart';

/// Today's mood on a 1 to 5 scale. The numbers stand for [moods], so the sleep
/// check-in and the nutrition plan read the same value.
class MoodRow extends StatelessWidget {
  const MoodRow({super.key, required this.selected, required this.onSelect});

  final String? selected;
  final ValueChanged<String>? onSelect;

  @override
  Widget build(BuildContext context) {
    final soft = TextStyle(color: AppColor.fonts.secondary);
    return AppContainer(
      child: Row(
        spacing: 4,
        children: [
          Text('Drained', style: soft),
          for (final (i, mood) in moods.indexed)
            Expanded(
              child: Semantics(
                button: true,
                selected: mood == selected,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: onSelect == null ? null : () => onSelect!(mood),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(
                        color: mood == selected
                            ? AppColor.primary
                            : AppColor.secondary,
                      ),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      child: Text(
                        '${i + 1}',
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          Text('Fired up', style: soft),
        ],
      ),
    );
  }
}
