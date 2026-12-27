import 'package:app/presentation/widgets/inputs/base.dart';
import 'package:app/presentation/widgets/inputs/text_input.dart';

import 'common.dart';

/// Lets an athlete record their dietary preferences, allergies and disliked
/// foods on the athlete diary so the nutrition features can tailor what they
/// suggest.
///
/// It is backed purely by the diary ([DiaryScope]) — there are no device
/// permissions, platform channels or bundled food imagery here — so it stays
/// usable for every athlete regardless of platform.
class FoodPreferencesScreen extends StatefulWidget {
  const FoodPreferencesScreen({super.key});

  @override
  State<FoodPreferencesScreen> createState() => _FoodPreferencesState();
}

class _FoodPreferencesState extends State<FoodPreferencesScreen> {
  final fields = {
    for (final key in ['diet', 'allergies', 'dislikes'])
      key: TextEditingController(),
  };
  bool initialized = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (initialized) return;
    initialized = true;
    final data = DiaryScope.of(context).data;
    for (final f in fields.entries) {
      f.value.text = data[f.key]?.toString() ?? '';
    }
  }

  @override
  void dispose() {
    for (final c in fields.values) {
      c.dispose();
    }
    super.dispose();
  }

  Widget _field(String key, String label) => TextInput(
    inputProperties: InputProperties(
      label: label,
      controller: fields[key],
      maxLength: 180,
    ),
  );

  @override
  Widget build(BuildContext context) {
    final diary = DiaryScope.of(context);
    return DiaryPage(
      [
        Panel([
          title('Food preferences'),
          _field('diet', 'Dietary preferences'),
          _field('allergies', 'Allergies'),
          _field('dislikes', 'Disliked foods'),
        ]),
      ],
      footer: action(
        'Save',
        diary.saving
            ? null
            : () async {
                final saved = await save(
                  context,
                  () => diary.change({
                    for (final k in ['diet', 'allergies', 'dislikes'])
                      k: fields[k]!.text.trim(),
                  }),
                );
                if (!saved || !context.mounted) return;
                if (context.canPop()) {
                  context.pop();
                } else {
                  context.go('/settings');
                }
              },
      ),
    );
  }
}
