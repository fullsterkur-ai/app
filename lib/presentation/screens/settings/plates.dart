import 'package:app/models/user_preferences.dart';
import 'package:app/presentation/widgets/buttons.dart';
import 'package:app/presentation/widgets/plate_picker/index.dart';
import 'package:app/services/user.service.dart';
import 'package:app/utils/notifications.dart';
import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';
import 'package:toastification/toastification.dart';

class PlateScreen extends StatefulWidget {
  const PlateScreen({super.key});

  @override
  State<StatefulWidget> createState() => _PlateScreenState();
}

class _PlateScreenState extends State<PlateScreen> {
  double _selectedWeight = 0.5;
  double _initialWeight = 0.5;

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
      UserPreferences(minimumWeightIncrement: _selectedWeight * 2),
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
      _initialWeight =
          preferences.minimumWeightIncrement != null &&
              preferences.minimumWeightIncrement != 0
          ? preferences.minimumWeightIncrement! / 2
          : _initialWeight;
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
          PlatePicker(
            initialValue: _initialWeight,
            onValueChange: (double weight) {
              setState(() => _selectedWeight = weight);
            },
          ),
          Button(text: 'Update smallest weight plate', onTap: handleUpdate),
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
