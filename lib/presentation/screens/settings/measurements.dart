import 'package:app/models/user_preferences.dart';
import 'package:app/presentation/widgets/buttons.dart';
import 'package:app/presentation/widgets/select.dart';
import 'package:app/services/user.service.dart';
import 'package:app/utils/enums.dart';
import 'package:app/utils/notifications.dart';
import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';
import 'package:toastification/toastification.dart';

class MeasurementsSettingsScreen extends StatefulWidget {
  const MeasurementsSettingsScreen({super.key});

  @override
  State<StatefulWidget> createState() => _MeasurementsSettingsScreenState();
}

class _MeasurementsSettingsScreenState
    extends State<MeasurementsSettingsScreen> {
  String _weightPreference = 'Kilogram (kg)';
  String _distancePreference = 'Meters (m)';

  void handleCancel() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/settings');
    }
  }

  Future<void> handleUpdate() async {
    bool success = false;
    String? err;

    (success, err) = await updateMyPreferences(
      UserPreferences(
        measurements: MeasurementPreferences(
          weight: WeightPreference.values.fromLabel(_weightPreference),
          distance: DistancePreference.values.fromLabel(_distancePreference),
        ),
      ),
    );

    if (!success) {
      return showNotification(
        context,
        title: err ?? 'An error occured',
        type: ToastificationType.error,
      );
    } else {
      return showNotification(context, title: 'Preferences updated!');
    }
  }

  Future<void> loadPreferences() async {
    final preferences = await fetchMyPreferences();
    setState(() {
      _weightPreference =
          preferences.measurements?.weight.label ?? _weightPreference;
      _distancePreference =
          preferences.measurements?.distance.label ?? _distancePreference;
    });
  }

  @override
  void initState() {
    super.initState();
    loadPreferences();
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsetsGeometry.symmetric(vertical: 40, horizontal: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 14,
        children: [
          AppSelectField(
            label: 'Weight measurement',
            value: _weightPreference,
            options: WeightPreference.values.labels,
            onChanged: (value) => setState(() => _weightPreference = value),
          ),
          AppSelectField(
            label: 'Distance measurement',
            value: _distancePreference,
            options: DistancePreference.values.labels,
            onChanged: (value) => setState(() => _distancePreference = value),
          ),
          Button(text: 'Update preferences', onTap: handleUpdate),
          Button(
            text: 'Cancel',
            variant: ButtonVariant.secondary,
            onTap: handleCancel,
          ),
        ],
      ),
    );
  }
}
