import 'package:app/models/environment.dart';
import 'package:app/presentation/screens/diary/environment.dart';
import 'package:app/presentation/widgets/inputs/numeric_input.dart';
import 'package:app/presentation/widgets/inputs/text_input.dart';
import 'package:app/services/athlete_diary.dart';
import 'package:app/services/environment.service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Returns a fixed outdoor estimate instead of calling the network, so the
/// screen's fetch path can be driven without a backend.
class _FakeEnvironmentService extends EnvironmentService {
  _FakeEnvironmentService(this.response);

  final EnvironmentCurrentResponse response;

  @override
  Future<EnvironmentCurrentResponse> getCurrentEnvironment({
    required String city,
    String? countryCode,
  }) async => response;
}

void main() {
  // ---- EnvironmentReading: the measured-indoor vs outdoor-estimate split ----

  test('a measured indoor reading is tagged as measured and keeps no city', () {
    final reading = EnvironmentReading(
      time: DateTime(2026, 12, 17, 8),
      environmentType: EnvironmentType.indoorNonAc,
      dataSource: EnvironmentDataSource.manual,
      temperatureC: 29,
      humidityPct: 70,
      measured: true,
    );

    expect(reading.measured, isTrue);
    expect(reading.provenance, 'Measured indoors');

    final map = reading.toMap();
    expect(map['measured'], isTrue);
    expect(map['dataSource'], 'MANUAL');
    expect(map.containsKey('city'), isFalse);
    expect(map.containsKey('airQualityIndex'), isFalse);
    expect(EnvironmentReading.fromMap(map).temperatureC, 29);
  });

  test('an outdoor reading is an estimate and keeps air quality + city', () {
    final reading = EnvironmentReading(
      time: DateTime(2026, 12, 17, 8),
      environmentType: EnvironmentType.outdoor,
      dataSource: EnvironmentDataSource.openweather,
      temperatureC: 31,
      humidityPct: 80,
      measured: false,
      airQualityIndex: 2,
      city: 'Colombo',
    );

    expect(reading.measured, isFalse);
    expect(reading.provenance, contains('OpenWeather'));

    final map = reading.toMap();
    expect(map['airQualityIndex'], 2);
    expect(map['city'], 'Colombo');
    expect(EnvironmentReading.fromMap(map).measured, isFalse);
  });

  test('environment type labels round-trip and classify indoor correctly', () {
    for (final type in EnvironmentType.all) {
      expect(EnvironmentType.fromLabel(EnvironmentType.label(type)), type);
    }
    expect(EnvironmentType.isIndoor(EnvironmentType.indoorAc), isTrue);
    expect(EnvironmentType.isIndoor(EnvironmentType.indoorNonAc), isTrue);
    expect(EnvironmentType.isIndoor(EnvironmentType.outdoor), isFalse);
    expect(EnvironmentType.isIndoor(EnvironmentType.semiOutdoor), isFalse);
  });

  // ---- Screen: real EnvironmentScreen + real AthleteDiary (no network) ----

  late List<Entry> persisted;

  AthleteDiary makeDiary([Entry? initial]) {
    persisted = [];
    return AthleteDiary(
      (data) async => persisted.add(Map<String, dynamic>.from(data)),
      initial ?? {},
      (payload) async => {'all_targets': <Entry>[]},
    );
  }

  final cannedOutdoor = EnvironmentCurrentResponse.fromJson({
    'location': {'city': 'Colombo', 'country': 'LK'},
    'temperature_c': 29,
    'humidity_pct': 75,
    'openweather_aqi_category': 2,
    'openweather_aqi_label': 'Fair',
    'air_quality_availability': 'AVAILABLE',
    'weather_description': 'Clear sky',
    'observed_at_utc': '2026-12-17T08:00:00Z',
    'source': 'OPENWEATHER',
    'environment_type': 'OUTDOOR_ESTIMATE',
    'cached': false,
  });

  Future<void> pump(
    WidgetTester tester,
    AthleteDiary diary, {
    EnvironmentService? service,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        home: DiaryScope(
          diary: diary,
          child: Scaffold(body: EnvironmentScreen(service: service)),
        ),
      ),
    );
    await tester.pump();
  }

  testWidgets('fetching outdoor weather shows the estimate with provenance', (
    tester,
  ) async {
    final diary = makeDiary();
    await pump(tester, diary, service: _FakeEnvironmentService(cannedOutdoor));

    await tester.enterText(
      find.descendant(
        of: find.byType(TextInput),
        matching: find.byType(EditableText),
      ),
      'Colombo',
    );
    await tester.tap(find.text('Fetch weather'));
    await tester.pump();
    await tester.pump();

    expect(find.text('29°C · 75% humidity'), findsOneWidget);
    expect(
      find.textContaining('Outdoor estimate · OpenWeather'),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('saving measured indoor conditions records a measured reading', (
    tester,
  ) async {
    final diary = makeDiary();
    await pump(tester, diary);

    // The default environment is Indoor (no AC), so the indoor fields are what
    // gets saved.
    final numberFields = find.descendant(
      of: find.byType(NumericInput),
      matching: find.byType(EditableText),
    );
    await tester.enterText(numberFields.at(0), '29'); // temperature
    await tester.enterText(numberFields.at(1), '70'); // humidity
    await tester.pump();

    await tester.tap(find.text('Save conditions'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 5)); // let the SnackBar settle

    final saved = diary.entries('environment');
    expect(saved, hasLength(1));
    expect(saved.first['measured'], isTrue);
    expect(saved.first['environmentType'], EnvironmentType.indoorNonAc);
    expect(saved.first['dataSource'], EnvironmentDataSource.manual);
    expect((saved.first['temperatureC'] as num).toDouble(), 29);
    expect((saved.first['humidityPct'] as num).toDouble(), 70);
  });
}
