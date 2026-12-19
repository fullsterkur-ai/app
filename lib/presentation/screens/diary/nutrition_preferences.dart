import 'package:app/presentation/screens/diary/widgets/toggle_row.dart';

import 'common.dart';

/// Lets an athlete control how their food diary behaves: whether their diary is
/// included in the research export (consent they can withdraw at any time) and
/// whether rest days are tracked as full-day nutrition.
///
/// Backed purely by the athlete diary ([DiaryScope]); each switch saves
/// immediately. The research-consent fields (`researchConsent`,
/// `consentUpdatedAt`, `consentVersion`) are written exactly as the research
/// export expects them, so participation can be audited.
///
/// Note: research consent is expected to move to the settings privacy section
/// once that screen exists; it lives here for now so consent can be recorded
/// and withdrawn.
class NutritionPreferencesScreen extends StatelessWidget {
  const NutritionPreferencesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final diary = DiaryScope.of(context);
    return DiaryPage([
      Panel([
        ToggleRow(
          icon: Icons.science_outlined,
          title: 'Research participation',
          note:
              'Allow your diary to be included in your research export. '
              'You can withdraw at any time.',
          value: diary.data['researchConsent'] == true,
          onChanged: diary.saving
              ? null
              : (on) => save(
                  context,
                  () => diary.change({
                    'researchConsent': on,
                    'consentUpdatedAt': DateTime.now()
                        .toUtc()
                        .toIso8601String(),
                    'consentVersion': 'c4-diary-export-v1',
                  }),
                ),
        ),
        ToggleRow(
          icon: Icons.calendar_today_rounded,
          title: 'Full-day nutrition',
          note: 'Include rest days in your food diary.',
          value: diary.data['fullDay'] == true,
          onChanged: diary.saving
              ? null
              : (on) => save(context, () => diary.change({'fullDay': on})),
        ),
      ]),
    ]);
  }
}
