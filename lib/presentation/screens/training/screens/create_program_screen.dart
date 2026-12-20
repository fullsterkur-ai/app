import 'package:app/core/constants/theme/colors.dart';
import 'package:app/core/constants/theme/fonts.dart';
import 'package:app/presentation/widgets/buttons.dart';
import 'package:app/presentation/widgets/heading.dart';
import 'package:app/utils/notifications.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:app/services/periodization.service.dart';

class CreateProgramScreen extends StatefulWidget {
  const CreateProgramScreen({super.key});

  @override
  State<CreateProgramScreen> createState() => _CreateProgramScreenState();
}

class _CreateProgramScreenState extends State<CreateProgramScreen> {
  String _level = 'Beginner';
  String _goal = 'Strength';
  String _equipment = 'Full Gym';

  int _days = 3;
  int _duration = 8;
  int _exercisesPerSession = 5;

  List<String> _goals = [];
  List<String> _equipmentProfiles = [];

  bool _isLoadingOptions = true;
  String? _optionsError;

  @override
  void initState() {
    super.initState();
    _loadProgramOptions();
  }

  Future<void> _loadProgramOptions() async {
    try {
      final options = await PeriodizationService().getProgramOptions();

      if (!mounted) return;

      setState(() {
        _goals = options.goals;
        _equipmentProfiles = options.equipment;

        // Keep preferred defaults when available.
        _goal = _goals.firstWhere(
          (value) => value.toLowerCase() == 'strength',
          orElse: () => _goals.isNotEmpty ? _goals.first : '',
        );

        _equipment = _equipmentProfiles.firstWhere(
          (value) => value.toLowerCase() == 'full gym',
          orElse: () =>
              _equipmentProfiles.isNotEmpty ? _equipmentProfiles.first : '',
        );

        _isLoadingOptions = false;
        _optionsError = null;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _isLoadingOptions = false;
        _optionsError = e.toString();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: AppColor.background,
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: GestureDetector(
              onTap: () => context.pop(),
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: Icon(
                  LucideIcons.arrow_left,
                  color: AppColor.fonts.primary,
                  size: 22,
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),

          SecondaryHeading(text: 'Build your training program'),
          SizedBox(height: 6),
          Text(
            'Choose your training preferences to configure a program.',
            style: TextStyle(
              color: AppColor.fonts.secondary,
              fontSize: AppFont.normal,
            ),
          ),
          const SizedBox(height: 24),

          _SelectionField<String>(
            label: 'Training level',
            value: _level,
            values: const ['Beginner', 'Intermediate', 'Advanced'],
            onChanged: (value) => setState(() => _level = value),
          ),

          if (_isLoadingOptions)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 16),
              child: Center(
                child: SizedBox(
                  width: 22,
                  height: 22,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.fromBorderSide(
                        BorderSide(color: AppColor.primary, width: 2),
                      ),
                    ),
                  ),
                ),
              ),
            )
          else if (_optionsError != null)
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Unable to load training options.',
                  style: TextStyle(
                    color: AppColor.fonts.secondary,
                    fontSize: AppFont.normal,
                  ),
                ),
                Text(
                  _optionsError!,
                  style: TextStyle(
                    color: AppColor.fonts.secondary,
                    fontSize: AppFont.normal,
                  ),
                ),
                Button(text: 'Retry', onTap: _loadProgramOptions),
              ],
            )
          else ...[
            _SelectionField<String>(
              label: 'Training goal',
              value: _goal,
              values: _goals,
              onChanged: (value) => setState(() => _goal = value),
            ),

            _SelectionField<String>(
              label: 'Equipment',
              value: _equipment,
              values: _equipmentProfiles,
              onChanged: (value) => setState(() => _equipment = value),
            ),
          ],
          _SelectionField<int>(
            label: 'Training days per week',
            value: _days,
            values: const [2, 3, 4, 5, 6],
            onChanged: (value) => setState(() => _days = value),
          ),
          _SelectionField<int>(
            label: 'Program duration (weeks)',
            value: _duration,
            values: const [4, 6, 8, 10, 12],
            onChanged: (value) => setState(() => _duration = value),
          ),
          _SelectionField<int>(
            label: 'Exercises per session',
            value: _exercisesPerSession,
            values: const [3, 4, 5, 6, 7, 8],
            onChanged: (value) => setState(() => _exercisesPerSession = value),
          ),
          const SizedBox(height: 24),

          if (!_isLoadingOptions && _optionsError == null)
            Button(text: 'Continue', onTap: _showConfiguration),
        ],
      ),
    );
  }

  Future<void> _generateProgram() async {
    final settings = {
      'athlete_id': 'demo-athlete',
      'goal': _goal.toLowerCase(),
      'experience': _level.toLowerCase(),
      'equipment': _equipment,
      'days_per_week': _days,
      'weeks': _duration,
      'week_number': 1,
      'exercises_per_session': _exercisesPerSession,

      // No performance target configured.
      'competition_date': null,
      'target_exercise': null,
      'target_metric': null,
      'current_performance': null,
      'target_performance': null,
      'target_load': null,
      'target_load_unit': null,
      'performance_unit': null,

      // Demo defaults.
      'starting_loads_kg': <String, double>{},
      'fatigue': 3,
      'performance_declining': false,
      'simulation_completed_all_sets': true,
      'simulation_completed_target_reps': true,
      'simulation_effort': 6,
      'excluded_exercises': <String>[],
      'restriction_notes': '',
    };

    try {
      final result = await PeriodizationService().generatePlan(settings);

      if (!mounted) return;

      context.pushNamed('generated-schedule', extra: {'schedule': result});
    } catch (e) {
      if (!mounted) return;

      debugPrint('Generation error: $e');

      showNotification(context, title: 'Failed to generate program: $e');
    }
  }

  void _showConfiguration() {
    final summary =
        'Level: $_level\n'
        'Goal: $_goal\n'
        'Equipment: $_equipment\n'
        'Days per week: $_days\n'
        'Duration: $_duration weeks\n'
        'Exercises per session: $_exercisesPerSession';

    showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Program configuration',
      barrierColor: const Color(0x99000000),
      pageBuilder: (dialogContext, _, _) {
        return Center(
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 30),
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: AppColor.secondary,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Program configuration',
                  style: TextStyle(
                    color: AppColor.fonts.primary,
                    fontSize: AppFont.normal,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  summary,
                  style: TextStyle(
                    color: AppColor.fonts.secondary,
                    fontSize: AppFont.normal,
                  ),
                ),
                const SizedBox(height: 24),
                Row(
                  children: [
                    Expanded(
                      child: Button(
                        text: 'Edit',
                        variant: ButtonVariant.secondary,
                        onTap: () => Navigator.pop(dialogContext),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Button(
                        text: 'Confirm',
                        variant: ButtonVariant.primary,
                        onTap: () {
                          Navigator.pop(dialogContext);
                          _generateProgram();
                        },
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _SelectionField<T> extends StatelessWidget {
  const _SelectionField({
    required this.label,
    required this.value,
    required this.values,
    required this.onChanged,
  });

  final String label;
  final T value;
  final List<T> values;
  final ValueChanged<T> onChanged;

  Future<void> _showOptions(BuildContext context) async {
    final selectedValue = await showGeneralDialog<T>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Select $label',
      barrierColor: const Color(0x99000000),
      pageBuilder: (dialogContext, _, _) {
        return Center(
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 30),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColor.secondary,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    color: AppColor.fonts.primary,
                    fontSize: AppFont.normal,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 16),
                ...values.map(
                  (option) => GestureDetector(
                    onTap: () => Navigator.pop(dialogContext, option),
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              option.toString(),
                              style: TextStyle(color: AppColor.fonts.primary),
                            ),
                          ),
                          if (option == value)
                            const Icon(
                              LucideIcons.check,
                              color: AppColor.primary,
                              size: 18,
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );

    if (selectedValue != null) {
      onChanged(selectedValue);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              color: AppColor.fonts.secondary,
              fontSize: AppFont.normal,
            ),
          ),
          const SizedBox(height: 7),
          GestureDetector(
            onTap: () => _showOptions(context),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
              decoration: BoxDecoration(
                color: AppColor.background,
                border: Border.all(color: AppColor.secondary),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      value.toString(),
                      style: TextStyle(
                        color: AppColor.fonts.primary,
                        fontSize: AppFont.normal,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
