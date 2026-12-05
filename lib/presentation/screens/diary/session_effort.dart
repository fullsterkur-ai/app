import 'package:app/core/clients/api.dart';

import 'common.dart';

Future<void> collectSessionEffort(BuildContext context, Entry session) async {
  final diary = DiaryScope.of(context);
  int? rating;
  final confirmed = await showModalBottomSheet<bool>(
    context: context,
    useSafeArea: true,
    isScrollControlled: true,
    builder: (sheet) => StatefulBuilder(
      builder: (c, update) => Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          20,
          20,
          MediaQuery.viewInsetsOf(c).bottom + 20,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 12,
            children: [
              title('How hard was your workout?'),
              hint('Rate the whole session. 0 is rest, 10 is maximal effort.'),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (var value = 0; value <= 10; value++)
                    ChoiceChip(
                      label: Text('$value'),
                      selected: rating == value,
                      showCheckmark: false,
                      backgroundColor: AppColor.background,
                      selectedColor: AppColor.primary,
                      onSelected: (_) => update(() => rating = value),
                    ),
                ],
              ),
              action(
                'Save effort',
                rating == null ? null : () => Navigator.pop(c, true),
              ),
            ],
          ),
        ),
      ),
    ),
  );
  if (confirmed != true || !context.mounted) return;
  final client = ApiClient();
  try {
    final response = await client.put(
      '/athlete-diary/sessions/${Uri.encodeComponent(session['id'])}/effort',
      body: {'actualSessionRpe': rating},
    );
    if (!response.success) throw StateError('Could not save effort');
    if (context.mounted)
      await save(
        context,
        () => diary.change({
          'sessionEfforts': {
            ...?diary.data['sessionEfforts'] as Map?,
            session['id']: rating,
          },
        }),
      );
  } catch (_) {
    if (context.mounted) {
      message(context, 'Could not save effort. Please try again.');
    }
  }
}
