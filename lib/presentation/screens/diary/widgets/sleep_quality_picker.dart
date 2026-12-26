import 'package:app/core/constants/theme/fonts.dart';
import 'package:app/presentation/screens/diary/common.dart';

const _faces = {'Poor': '😣', 'Fair': '😐', 'Good': '🙂', 'Great': '😄'};

/// Asks how well the athlete slept, as faces with a word under each. The
/// answer is one of [qualities].
class SleepQualityPicker extends StatelessWidget {
  const SleepQualityPicker({
    super.key,
    required this.selected,
    required this.onSelect,
  });

  final String? selected;
  final ValueChanged<String> onSelect;

  @override
  Widget build(BuildContext context) => Row(
    spacing: 8,
    children: [
      for (final quality in qualities)
        Expanded(
          child: Semantics(
            button: true,
            selected: quality == selected,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => onSelect(quality),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 10),
                decoration: BoxDecoration(
                  color: quality == selected
                      ? AppColor.primary
                      : AppColor.background,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Column(
                  spacing: 6,
                  children: [
                    ExcludeSemantics(
                      child: Text(
                        _faces[quality]!,
                        style: const TextStyle(fontSize: 30),
                      ),
                    ),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        quality,
                        style: TextStyle(
                          fontSize: AppFont.normal,
                          fontWeight: FontWeight.w600,
                          color: quality == selected
                              ? AppColor.fonts.primary
                              : AppColor.fonts.secondary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
    ],
  );
}
