import 'common.dart';

/// Lets an athlete control how their food diary behaves: whether their diary is
/// included in the research export (consent they can withdraw at any time) and
/// whether rest days are tracked as full-day nutrition.
///
/// Backed purely by the athlete diary ([DiaryScope]); each switch saves
/// immediately. The research-consent fields (`researchConsent`,
/// `consentUpdatedAt`, `consentVersion`) are written exactly as the research
/// export expects them, so participation can be audited.
class NutritionPreferencesScreen extends StatelessWidget {
  const NutritionPreferencesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final diary = DiaryScope.of(context);
    return DiaryPage([
      Panel([
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Research participation'),
          subtitle: hint(
            'Allow your diary to be included in your research export. '
            'You can withdraw at any time.',
          ),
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
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Full-day nutrition'),
          subtitle: hint('Include rest days in your food diary.'),
          value: diary.data['fullDay'] == true,
          onChanged: diary.saving
              ? null
              : (on) => save(context, () => diary.change({'fullDay': on})),
        ),
      ]),
    ]);
  }
}
