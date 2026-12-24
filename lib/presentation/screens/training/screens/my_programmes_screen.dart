import 'package:app/services/periodization.service.dart';
import 'package:app/core/constants/theme/colors.dart';
import 'package:app/core/constants/theme/fonts.dart';
import 'package:app/presentation/widgets/container.dart';
import 'package:app/presentation/widgets/buttons.dart';
import 'package:app/presentation/widgets/heading.dart';
import 'package:flutter/widgets.dart';
import 'package:app/utils/notifications.dart';

class MyProgrammesScreen extends StatefulWidget {
  const MyProgrammesScreen({super.key});

  @override
  State<MyProgrammesScreen> createState() => _MyProgrammesScreenState();
}

class _MyProgrammesScreenState extends State<MyProgrammesScreen> {
  final PeriodizationService _service = PeriodizationService();

  List<Map<String, dynamic>> _programmes = [];

  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadProgrammes();
  }

  Future<void> _loadProgrammes() async {
    setState(() => _loading = true);

    try {
      final programmes = await _service.getMyPrograms();

      if (!mounted) return;

      setState(() {
        _programmes = programmes;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;

      setState(() => _loading = false);

      showNotification(context, title: 'Unable to load programmes: $error');
    }
  }

  Future<void> _activate(Map<String, dynamic> programme) async {
    try {
      await _service.activateMyProgram(programme['_id'].toString());

      if (!mounted) return;

      await _loadProgrammes();

      if (!mounted) return;

      showNotification(context, title: 'Programme activated successfully.');
    } catch (error) {
      if (!mounted) return;

      showNotification(context, title: 'Unable to activate programme: $error');
    }
  }

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: AppColor.background,
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          SecondaryHeading(text: 'My Programmes'),

          const SizedBox(height: 8),

          Text(
            'Your saved, generated and created training programmes.',
            style: TextStyle(
              color: AppColor.fonts.secondary,
              fontSize: AppFont.normal,
            ),
          ),

          const SizedBox(height: 20),

          if (_loading)
            const Center(child: Text('Loading programmes...'))
          else if (_programmes.isEmpty)
            const AppContainer(
              child: Padding(
                padding: EdgeInsets.all(20),
                child: Text('You have not saved any programmes yet.'),
              ),
            )
          else
            ..._programmes.map((programme) {
              final active = programme['is_active'] == true;

              return Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: AppContainer(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          programme['name'] ?? 'Programme',
                          style: TextStyle(
                            color: AppColor.fonts.primary,
                            fontSize: AppFont.normal,
                            fontWeight: FontWeight.bold,
                          ),
                        ),

                        const SizedBox(height: 8),

                        Text(
                          'Source: ${programme['source']}',
                          style: TextStyle(
                            color: AppColor.fonts.secondary,
                            fontSize: AppFont.normal,
                          ),
                        ),

                        const SizedBox(height: 12),

                        if (active) const Text('Currently active'),

                        Button(
                          text: active
                              ? 'Active Programme'
                              : 'Follow this programme',
                          disabled: active,
                          onTap: active ? null : () => _activate(programme),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }),
        ],
      ),
    );
  }
}
