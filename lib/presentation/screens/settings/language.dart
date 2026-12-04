import 'package:app/presentation/widgets/buttons.dart';
import 'package:app/presentation/widgets/container.dart';
import 'package:app/presentation/widgets/heading.dart';
import 'package:app/presentation/widgets/radio.dart';
import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

class LanguageSettingsScreen extends StatefulWidget {
  const LanguageSettingsScreen({super.key});

  @override
  State<LanguageSettingsScreen> createState() => _LanguageSettingsScreenState();
}

class _LanguageSettingsScreenState extends State<LanguageSettingsScreen> {
  String _selected = 'english';

  final languages = {'English': 'english'};

  void handleCancel() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/settings');
    }
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsetsGeometry.symmetric(vertical: 40, horizontal: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 14,
        children: [
          TertiaryHeading(text: 'Preferred Language'),
          ...languages.entries.map(
            (e) => MouseRegion(
              cursor: SystemMouseCursors.click,
              child: GestureDetector(
                onTap: () => setState(() => _selected = e.value),
                child: AppContainer(
                  child: Radio(
                    label: e.key,
                    value: e.value,
                    groupValue: _selected,
                    onChanged: (value) => setState(() => _selected = value),
                  ),
                ),
              ),
            ),
          ),
          const Button(text: 'Update preferences'),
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
