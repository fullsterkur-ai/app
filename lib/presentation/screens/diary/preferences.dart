import 'package:app/services/diary_platform.dart';
import 'package:app/services/environment-nutrition.service.dart';

import 'common.dart';

class PreferenceScreen extends StatefulWidget {
  const PreferenceScreen(this.section, {super.key});
  final String section;
  @override
  State<PreferenceScreen> createState() => _PreferenceState();
}

class _PreferenceState extends State<PreferenceScreen> {
  final fields = {
    for (final key in [
      'city',
      'diet',
      'allergies',
      'dislikes',
      'gymTemperature',
    ])
      key: TextEditingController(),
  };
  String? gym;
  bool initialized = false, locating = false;
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (initialized) return;
    initialized = true;
    final data = DiaryScope.of(context).data;
    for (final f in fields.entries) {
      f.value.text = data[f.key]?.toString() ?? '';
    }
    gym = data['gym'];
  }

  @override
  void dispose() {
    for (final c in fields.values) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext c) {
    final diary = DiaryScope.of(c),
        section = widget.section,
        training = section == 'training-preferences';
    Widget field(String key, String label) => TextField(
      controller: fields[key],
      decoration: InputDecoration(labelText: label),
      maxLength: 180,
    );
    return DiaryPage(
      [
        if (training || section == 'training-location')
          Panel([
            title('Training location'),
            field('city', 'Training city'),
            OutlinedButton.icon(
              icon: const Icon(Icons.my_location),
              onPressed: locating
                  ? null
                  : () async {
                      setState(() => locating = true);
                      try {
                        final city = await DiaryPlatform.city();
                        if (!mounted) return;
                        if (city != null) {
                          fields['city']!.text = city;
                        } else {
                          message(c, 'Enter your city to use local weather.');
                        }
                      } catch (_) {
                        if (c.mounted)
                          message(c, 'Location unavailable. Enter your city.');
                      } finally {
                        if (mounted) setState(() => locating = false);
                      }
                    },
              label: Text(locating ? 'Locating…' : 'Use current location'),
            ),
          ]),
        if (training || section == 'training-environment')
          Panel([
            title('Gym environment'),
            choices(
              ['Indoor AC', 'Indoor non-AC', 'Semi-outdoor', 'Outdoor'],
              gym,
              (s) => setState(() => gym = s),
            ),
            if (gym == 'Indoor AC')
              TextField(
                controller: fields['gymTemperature'],
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                  signed: true,
                ),
                decoration: const InputDecoration(
                  labelText: 'Gym temperature (°C)',
                  hintText: 'e.g. 22 (adjustable daily)',
                ),
              ),
          ]),
        if (section == 'food-preferences')
          Panel([
            title('Food preferences'),
            field('diet', 'Dietary preferences'),
            field('allergies', 'Allergies'),
            field('dislikes', 'Disliked foods'),
          ]),
        if (section == 'nutrition-preferences')
          Panel([
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Research participation'),
              subtitle: hint(
                'Allow your diary to be included in your research export. You can withdraw at any time.',
              ),
              value: diary.data['researchConsent'] == true,
              onChanged: diary.saving
                  ? null
                  : (on) => save(
                      c,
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
                  : (on) => save(c, () => diary.change({'fullDay': on})),
            ),
          ]),
        if (section == 'reminder-settings')
          Panel([
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Device reminders'),
              value: diary.data['notifications'] == true,
              onChanged: diary.saving
                  ? null
                  : (on) async {
                      if (on && !await DiaryPlatform.permission()) {
                        if (c.mounted)
                          message(
                            c,
                            'Enable notifications on your Android device.',
                          );
                        return;
                      }
                      if (c.mounted)
                        await save(
                          c,
                          () => diary.change({'notifications': on}),
                        );
                    },
            ),
            link(
              'Notification Center',
              Icons.notifications_outlined,
              () => c.push('/app/notifications'),
            ),
          ]),
      ],
      footer:
          section.endsWith('nutrition-preferences') ||
              section == 'reminder-settings'
          ? null
          : action(
              'Save & continue',
              diary.saving
                  ? null
                  : () async {
                      if ((training || section == 'training-location') &&
                          fields['city']!.text.trim().isEmpty) {
                        message(c, 'Enter your training city.');
                        return;
                      }
                      if ((training || section == 'training-environment') &&
                          gym == null) {
                        message(c, 'Select your gym environment.');
                        return;
                      }
                      final temperatureText = fields['gymTemperature']!.text
                          .trim();
                      final temperature = double.tryParse(temperatureText);
                      if (gym == 'Indoor AC' &&
                          temperatureText.isNotEmpty &&
                          (temperature == null ||
                              !temperature.isFinite ||
                              temperature < -10 ||
                              temperature > 60)) {
                        message(
                          c,
                          'Enter a valid temperature between -10 and 60 °C.',
                        );
                        return;
                      }
                      if (await save(
                            c,
                            () => diary.change({
                              if (training || section == 'training-location')
                                'city': fields['city']!.text.trim(),
                              if (training || section == 'training-environment')
                                'gym': gym,
                              if (training || section == 'training-environment')
                                'gymTemperatureUpdatedAt': temperature == null
                                    ? null
                                    : DateTime.now().toUtc().toIso8601String(),
                              if (training || section == 'training-environment')
                                'gymTemperature': gym == 'Indoor AC'
                                    ? temperature
                                    : null,
                              if (training) 'onboarded': true,
                              if (section == 'food-preferences')
                                for (final k in [
                                  'diet',
                                  'allergies',
                                  'dislikes',
                                ])
                                  k: fields[k]!.text.trim(),
                            }),
                          ) &&
                          c.mounted) {
                        if (training) {
                          c.go('/app');
                        } else if (c.canPop()) {
                          c.pop();
                        } else {
                          c.go('/settings');
                        }
                      }
                    },
            ),
    );
  }
}

class WeatherTile extends StatefulWidget {
  const WeatherTile(this.city, {super.key});
  final String city;
  @override
  State<WeatherTile> createState() => _WeatherTileState();
}

class _WeatherTileState extends State<WeatherTile> {
  final service = EnvironmentNutritionService();
  late final weather = service.getCurrentEnvironment(city: widget.city);
  @override
  void dispose() {
    service.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext c) => FutureBuilder(
    future: weather,
    builder: (c, s) => hint(
      s.hasData
          ? '${widget.city} · ${s.data!.temperatureC} °C outdoors · ${s.data!.weatherDescription}'
          : '${widget.city} · ${s.hasError ? 'Weather unavailable' : 'Loading weather…'}',
    ),
  );
}
