import 'package:app/core/constants/theme/colors.dart';
import 'package:app/core/constants/theme/fonts.dart';
import 'package:app/presentation/widgets/buttons.dart';
import 'package:app/presentation/widgets/container.dart';
import 'package:app/presentation/widgets/heading.dart';
import 'package:app/services/periodization.service.dart';
import 'package:app/utils/notifications.dart';
import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_lucide/flutter_lucide.dart';

class WorkoutExecutionScreen extends StatefulWidget {
  const WorkoutExecutionScreen({
    super.key,
    required this.schedule,
    required this.session,
    required this.weekNumber,
    required this.dayNumber,
  });

  final Map<String, dynamic> schedule;
  final Map<String, dynamic> session;
  final int weekNumber;
  final int dayNumber;

  @override
  State<WorkoutExecutionScreen> createState() => _WorkoutExecutionScreenState();
}

class _WorkoutExecutionScreenState extends State<WorkoutExecutionScreen> {
  final PeriodizationService _service = PeriodizationService();

  final Map<int, int> _completedSets = {};
  final Map<int, int> _completedReps = {};
  final Map<int, int> _efforts = {};
  final Set<int> _submittedExercises = {};
  final Set<int> _submittingExercises = {};

  List<Map<String, dynamic>> get _exercises {
    final value = widget.session['exercises'];

    if (value is! List) return [];

    return value
        .whereType<Map>()
        .map((item) => Map<String, dynamic>.from(item))
        .toList();
  }

  Map<String, dynamic> get _athlete {
    final value = widget.schedule['athlete'];

    if (value is Map) {
      return Map<String, dynamic>.from(value);
    }

    return {};
  }

  String get _athleteId =>
      (widget.schedule['athlete_id'] ??
              _athlete['athlete_id'] ??
              'demo-athlete')
          .toString();

  String get _goal =>
      (widget.schedule['goal'] ?? _athlete['goal'] ?? 'strength').toString();

  String get _experience =>
      (widget.schedule['experience'] ?? _athlete['experience'] ?? 'beginner')
          .toString();

  int _toInt(dynamic value, {int fallback = 0}) {
    if (value is int) return value;
    return int.tryParse(value?.toString() ?? '') ?? fallback;
  }

  Future<void> _submitFeedback(int index, Map<String, dynamic> exercise) async {
    if (_submittedExercises.contains(index) ||
        _submittingExercises.contains(index)) {
      return;
    }

    final exerciseName = (exercise['exercise_name'] ?? 'Exercise').toString();

    final plannedSets = _toInt(exercise['sets']);
    final plannedReps = exercise['reps'];

    final completedSets = _completedSets[index] ?? plannedSets;
    final completedReps =
        _completedReps[index] ?? _toInt(plannedReps, fallback: 0);
    final effort = _efforts[index] ?? 6;

    if (completedSets < 0 || completedReps < 0) {
      showNotification(
        context,
        title: 'Please enter valid completed sets and reps.',
      );
      return;
    }

    setState(() => _submittingExercises.add(index));

    try {
      await _service.submitWorkoutFeedback({
        'athlete_id': _athleteId,
        'exercise_name': exerciseName,
        'goal': _goal,
        'experience': _experience,
        'planned_sets': plannedSets,
        'planned_reps': plannedReps,
        'completed_sets': completedSets,
        'average_completed_reps': completedReps,
        'effort': effort,
        'week_number': widget.weekNumber,
      });

      if (!mounted) return;

      setState(() {
        _submittingExercises.remove(index);
        _submittedExercises.add(index);
      });

      showNotification(context, title: '$exerciseName feedback submitted.');
    } catch (error) {
      if (!mounted) return;

      setState(() => _submittingExercises.remove(index));

      showNotification(
        context,
        title: 'Could not submit feedback. Please try again.',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final exercises = _exercises;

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
                padding: EdgeInsets.all(8),
                child: Icon(
                  LucideIcons.arrow_left,
                  color: AppColor.fonts.primary,
                  size: 22,
                ),
              ),
            ),
          ),
          SecondaryHeading(text: 'Workout Session'),
          const SizedBox(height: 8),
          Text(
            'Week ${widget.weekNumber} • Day ${widget.dayNumber}',
            style: TextStyle(
              color: AppColor.fonts.secondary,
              fontSize: AppFont.normal,
            ),
          ),
          const SizedBox(height: 20),
          if (exercises.isEmpty)
            const AppContainer(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Text('No exercises are available for this session.'),
              ),
            )
          else
            ...exercises.asMap().entries.map((entry) {
              final index = entry.key;
              final exercise = entry.value;

              return Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: _buildExerciseCard(index, exercise),
              );
            }),
        ],
      ),
    );
  }

  Widget _buildExerciseCard(int index, Map<String, dynamic> exercise) {
    final name = (exercise['exercise_name'] ?? 'Exercise').toString();
    final plannedSets = _toInt(exercise['sets']);
    final plannedReps = exercise['reps']?.toString() ?? '-';

    final isSubmitted = _submittedExercises.contains(index);
    final isSubmitting = _submittingExercises.contains(index);

    return AppContainer(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              name,
              style: TextStyle(
                color: AppColor.fonts.primary,
                fontSize: AppFont.normal,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Prescribed: $plannedSets sets × $plannedReps reps',
              style: TextStyle(
                color: AppColor.fonts.secondary,
                fontSize: AppFont.normal,
              ),
            ),
            const SizedBox(height: 18),

            _buildNumberInput(
              label: 'Completed sets',
              value: _completedSets[index] ?? plannedSets,
              enabled: !isSubmitted,
              onChanged: (value) {
                _completedSets[index] = value;
              },
            ),
            const SizedBox(height: 12),

            _buildNumberInput(
              label: 'Average completed reps per set',
              value: _completedReps[index] ?? _toInt(exercise['reps']),
              enabled: !isSubmitted,
              onChanged: (value) {
                _completedReps[index] = value;
              },
            ),
            const SizedBox(height: 12),

            _buildEffortSelector(index: index, enabled: !isSubmitted),
            const SizedBox(height: 16),

            if (isSubmitted)
              Text(
                'Feedback submitted',
                style: TextStyle(
                  color: AppColor.fonts.secondary,
                  fontSize: AppFont.normal,
                ),
              )
            else
              Button(
                text: isSubmitting ? 'Submitting...' : 'Submit feedback',
                variant: ButtonVariant.primary,
                onTap: isSubmitting
                    ? () {}
                    : () => _submitFeedback(index, exercise),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildNumberInput({
    required String label,
    required int value,
    required bool enabled,
    required ValueChanged<int> onChanged,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            color: AppColor.fonts.secondary,
            fontSize: AppFont.normal,
          ),
        ),
        const SizedBox(height: 8),
        AppContainer(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: EditableText(
              controller: TextEditingController(text: value.toString()),
              focusNode: FocusNode(),
              keyboardType: TextInputType.number,
              style: TextStyle(
                color: AppColor.fonts.primary,
                fontSize: AppFont.normal,
              ),
              cursorColor: AppColor.fonts.primary,
              backgroundCursorColor: AppColor.background,
              readOnly: !enabled,
              onChanged: (input) {
                onChanged(int.tryParse(input) ?? 0);
              },
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildEffortSelector({required int index, required bool enabled}) {
    final selectedEffort = _efforts[index] ?? 6;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Effort (RPE)',
          style: TextStyle(
            color: AppColor.fonts.secondary,
            fontSize: AppFont.normal,
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: List.generate(10, (i) {
            final value = i + 1;
            final selected = selectedEffort == value;

            return GestureDetector(
              onTap: enabled
                  ? () {
                      setState(() {
                        _efforts[index] = value;
                      });
                    }
                  : null,
              child: AppContainer(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Text(
                    '$value${selected ? ' ✓' : ''}',
                    style: TextStyle(
                      color: selected
                          ? AppColor.fonts.primary
                          : AppColor.fonts.secondary,
                    ),
                  ),
                ),
              ),
            );
          }),
        ),
      ],
    );
  }
}
