import 'package:app/core/constants/theme/fonts.dart';
import 'package:app/models/environment.dart';
import 'package:app/presentation/widgets/buttons.dart';
import 'package:app/presentation/widgets/inputs/base.dart';
import 'package:app/presentation/widgets/inputs/numeric_input.dart';
import 'package:app/presentation/widgets/inputs/text_input.dart';
import 'package:app/presentation/widgets/select.dart';
import 'package:app/services/device_location.service.dart';
import 'package:app/services/environment.service.dart';

import 'common.dart';

/// Training-environment screen (C4).
///
/// Lets the athlete record the conditions they are training in, keeping two
/// kinds of data clearly apart:
///   * OUTDOOR weather — fetched as an OpenWeather estimate for a city.
///   * INDOOR conditions — measured by the athlete and typed in.
/// The reading that matches the selected training environment is saved to the
/// diary, tagged so the research can always tell a measured indoor reading
/// from an outdoor estimate.
class EnvironmentScreen extends StatefulWidget {
  const EnvironmentScreen({super.key, this.service, this.locationService});

  /// Injectable for tests; defaults to the real [EnvironmentService].
  final EnvironmentService? service;

  /// Injectable for tests; defaults to the real [DeviceLocationService].
  final DeviceLocationService? locationService;

  @override
  State<EnvironmentScreen> createState() => _EnvironmentScreenState();
}

class _EnvironmentScreenState extends State<EnvironmentScreen> {
  late final EnvironmentService _service =
      widget.service ?? EnvironmentService();
  late final DeviceLocationService _locationService =
      widget.locationService ?? const DeviceLocationService();

  String _envType = EnvironmentType.indoorNonAc;
  final _cityCtrl = TextEditingController();
  final _indoorTempCtrl = TextEditingController();
  final _indoorHumidityCtrl = TextEditingController();

  EnvironmentCurrentResponse? _outdoor;
  bool _fetching = false;
  bool _locating = false;

  /// Revealed when the athlete chooses to type a city rather than use their
  /// current position.
  bool _manualCity = false;
  String? _fetchError;
  bool _saving = false;

  /// Set once the backend reports it has no weather endpoint, so the fetch
  /// action is withdrawn rather than left as a button that always fails.
  bool _outdoorUnavailable = false;

  /// The last reading written to the diary, shown so a save is visible.
  EnvironmentReading? _savedReading;

  @override
  void dispose() {
    _cityCtrl.dispose();
    _indoorTempCtrl.dispose();
    _indoorHumidityCtrl.dispose();
    super.dispose();
  }

  bool get _indoorSelected => EnvironmentType.isIndoor(_envType);

  // The numeric field pre-fills 0, so 0 (and out-of-range values) count as
  // "not entered" rather than a real measurement.
  double? get _indoorTemp {
    final t = double.tryParse(_indoorTempCtrl.text.trim());
    return (t != null && t > 0 && t <= 60) ? t : null;
  }

  double? get _indoorHumidity {
    final h = double.tryParse(_indoorHumidityCtrl.text.trim());
    return (h != null && h > 0 && h <= 100) ? h : null;
  }

  /// The reading that will be saved — it always matches the selected training
  /// environment, so it is unambiguously measured-indoor or outdoor-estimate.
  EnvironmentReading? get _activeReading {
    final now = DateTime.now();
    if (_indoorSelected) {
      final t = _indoorTemp, h = _indoorHumidity;
      if (t == null || h == null) return null;
      return EnvironmentReading(
        time: now,
        environmentType: _envType,
        dataSource: EnvironmentDataSource.manual,
        temperatureC: t,
        humidityPct: h,
        measured: true,
      );
    }
    final o = _outdoor;
    if (o == null) return null;
    return EnvironmentReading(
      time: now,
      environmentType: _envType,
      dataSource: EnvironmentDataSource.openweather,
      temperatureC: o.temperatureC,
      humidityPct: o.humidityPct,
      measured: false,
      airQualityIndex: o.openweatherAqiCategory?.toDouble(),
      city: o.location.city,
    );
  }

  /// Primary way to get outdoor weather: read the athlete's current position
  /// and fetch for that city, so no typing is needed.
  Future<void> _useMyLocation() async {
    setState(() {
      _locating = true;
      _fetchError = null;
    });
    try {
      final city = await _locationService.currentCity();
      if (!mounted) return;
      _cityCtrl.text = city;
      setState(() => _locating = false);
      await _fetchOutdoor();
      return;
    } on DeviceLocationException catch (e) {
      if (!mounted) return;
      setState(() => _fetchError = e.message);
    } catch (_) {
      if (!mounted) return;
      setState(
        () => _fetchError =
            'Could not read your location. Enter a city '
            'instead.',
      );
    }
    if (mounted) setState(() => _locating = false);
  }

  Future<void> _fetchOutdoor() async {
    final city = _cityCtrl.text.trim();
    if (city.isEmpty) {
      message(context, 'Enter a city first.');
      return;
    }
    setState(() {
      _fetching = true;
      _fetchError = null;
      // Judge each attempt on its own. The backend answers 404 both when the
      // weather route isn't deployed and when it can't find the city, so a
      // typo used to retire the fetch button for the rest of the visit and
      // leave no way to correct the spelling.
      _outdoorUnavailable = false;
    });
    try {
      final result = await _service.getCurrentEnvironment(city: city);
      if (!mounted) return;
      setState(() => _outdoor = result);
    } on EnvironmentServiceException catch (e) {
      if (!mounted) return;
      setState(() {
        _fetchError = e.message;
        _outdoorUnavailable = e.unavailable;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _fetchError = 'Could not fetch the weather.');
    } finally {
      if (mounted) setState(() => _fetching = false);
    }
  }

  Future<void> _save() async {
    final reading = _activeReading;
    if (reading == null) {
      message(
        context,
        _indoorSelected
            ? 'Enter indoor temperature and humidity first.'
            : 'Fetch the outdoor weather first.',
      );
      return;
    }
    setState(() => _saving = true);
    final diary = DiaryScope.of(context);
    // save() reports failures (and an expired session) through the same
    // notification the rest of the diary uses.
    final saved = await save(
      context,
      () => diary.add('environment', [reading.toMap()]),
    );
    if (!mounted) return;
    setState(() => _saving = false);
    if (saved) {
      setState(() => _savedReading = reading);
      message(context, 'Conditions saved · ${reading.provenance}');
    }
  }

  @override
  Widget build(BuildContext context) {
    final reading = _activeReading;
    return DiaryPage(
      [
        hint(
          'Record the conditions you are training in. Indoor readings you '
          'measure yourself are kept separate from the outdoor weather '
          'estimate.',
        ),
        _wherePanel(),
        _outdoorPanel(),
        _indoorPanel(),
        _summaryPanel(reading),
      ],
      footer: Button(
        text: _saving ? 'Saving…' : 'Save conditions',
        disabled: _saving,
        onTap: _saving ? null : _save,
      ),
    );
  }

  Widget _wherePanel() => Panel([
    title('Where are you training?'),
    AppSelectField(
      label: 'Training environment',
      value: EnvironmentType.label(_envType),
      options: [for (final t in EnvironmentType.all) EnvironmentType.label(t)],
      onChanged: (label) =>
          setState(() => _envType = EnvironmentType.fromLabel(label)),
    ),
  ]);

  Widget _outdoorPanel() => Panel([
    title('Outdoor weather'),
    if (_outdoorUnavailable) ...[
      hint(
        'Outdoor weather is not available yet. Enter your measured conditions '
        'below instead.',
      ),
    ] else ...[
      hint('An estimate fetched from OpenWeather for where you are.'),
      Button(
        text: _locating
            ? 'Finding you…'
            : _fetching
            ? 'Fetching…'
            : 'Use my location',
        disabled: _locating || _fetching,
        onTap: _locating || _fetching ? null : _useMyLocation,
      ),
      if (!_manualCity)
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => setState(() => _manualCity = true),
          child: const Text(
            'Enter a city instead',
            style: TextStyle(
              color: AppColor.primary,
              fontWeight: FontWeight.w600,
            ),
          ),
        )
      else ...[
        TextInput(
          inputProperties: InputProperties(
            controller: _cityCtrl,
            label: 'City',
            placeholder: 'e.g. Colombo',
          ),
        ),
        Button(
          text: _fetching ? 'Fetching…' : 'Fetch weather',
          variant: ButtonVariant.secondary,
          disabled: _fetching || _locating,
          onTap: _fetching || _locating ? null : _fetchOutdoor,
        ),
      ],
      if (_fetchError != null)
        Text(_fetchError!, style: TextStyle(color: AppColor.fonts.danger)),
      if (_outdoor != null) _outdoorResult(_outdoor!),
    ],
  ]);

  Widget _outdoorResult(EnvironmentCurrentResponse o) {
    final air = o.hasAirQuality
        ? 'Air quality: ${o.openweatherAqiLabel ?? o.openweatherAqiCategory}'
        : 'Air quality: not available';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _reading(
          '${o.temperatureC.toStringAsFixed(0)}°C'
          ' · ${o.humidityPct.toStringAsFixed(0)}% humidity',
        ),
        hint('${o.weatherDescription} · $air'),
        _tag('Outdoor estimate · OpenWeather${o.cached ? ' (cached)' : ''}'),
      ],
    );
  }

  Widget _indoorPanel() => Panel([
    title('Measured indoor conditions'),
    hint('Enter the readings from your own thermometer / hygrometer.'),
    NumericInput(
      inputProperties: InputProperties(
        controller: _indoorTempCtrl,
        label: 'Indoor temperature (°C)',
        placeholder: 'e.g. 29',
      ),
    ),
    NumericInput(
      inputProperties: InputProperties(
        controller: _indoorHumidityCtrl,
        label: 'Indoor humidity (%)',
        placeholder: 'e.g. 70',
      ),
    ),
    if (_indoorTemp != null && _indoorHumidity != null)
      _tag('Measured indoors'),
  ]);

  Widget _summaryPanel(EnvironmentReading? reading) => Panel([
    title('This session'),
    if (reading == null)
      hint(
        _indoorSelected
            ? 'Enter your measured indoor temperature and humidity above.'
            : _outdoorUnavailable
            ? 'Switch to an indoor environment to record measured conditions.'
            : 'Fetch the outdoor weather above.',
      )
    else ...[
      _reading(
        '${reading.temperatureC.toStringAsFixed(0)}°C'
        ' · ${reading.humidityPct.toStringAsFixed(0)}% humidity',
      ),
      hint(
        '${EnvironmentType.label(reading.environmentType)} · '
        '${reading.provenance}',
      ),
    ],
    if (_savedReading != null)
      _tag('Saved · ${stamp(context, _savedReading!.time)}'),
  ]);

  Widget _reading(String text) => Text(
    text,
    style: TextStyle(
      fontWeight: FontWeight.w600,
      fontSize: AppFont.header.tertiary,
      color: AppColor.fonts.info,
    ),
  );

  Widget _tag(String text) => Align(
    alignment: Alignment.centerLeft,
    child: DecoratedBox(
      decoration: BoxDecoration(
        color: AppColor.background,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        child: Text(text, style: TextStyle(color: AppColor.fonts.secondary)),
      ),
    ),
  );
}
