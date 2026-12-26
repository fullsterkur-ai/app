import 'package:flutter/widgets.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:go_router/go_router.dart';

import 'package:app/core/constants/theme/colors.dart';
import 'package:app/core/constants/theme/fonts.dart';
import 'package:app/presentation/widgets/container.dart';
import 'package:app/presentation/widgets/heading.dart';
import 'package:app/presentation/screens/training/widgets/workout_exercise_card.dart';
import 'package:app/services/periodization.service.dart';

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
  final _service = PeriodizationService();
  final Map<int, List<Map<String, dynamic>>> _savedSets = {};
  bool _loading = true;
  String? _error;

  List<Map<String, dynamic>> get _exercises {
    final value = widget.session['exercises'];
    if (value is! List) return [];
    return value
        .whereType<Map>()
        .map((item) => Map<String, dynamic>.from(item))
        .toList();
  }

  int? _toInt(dynamic value) {
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '');
  }

  double? _toDouble(dynamic value) {
    if (value is num) return value.toDouble();
    return double.tryParse(value?.toString() ?? '');
  }

  @override
  void initState() {
    super.initState();
    _loadLogs();
  }

  Future<void> _loadLogs() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final logs = await _service.getWorkoutLogs(
        weekNumber: widget.weekNumber,
        dayNumber: widget.dayNumber,
      );
      if (!mounted) return;
      setState(() {
        _savedSets.clear();
        for (final log in logs) {
          final index = _toInt(log['exercise_index']);
          final sets = log['actual_sets'];
          if (index != null && sets is List) {
            _savedSets[index] = sets
                .whereType<Map>()
                .map((item) => Map<String, dynamic>.from(item))
                .toList();
          }
        }
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'Could not load workout logs.';
      });
    }
  }

  Future<void> _saveExercise(int index, List<Map<String, dynamic>> sets) async {
    await _service.saveExerciseLog(
      weekNumber: widget.weekNumber,
      dayNumber: widget.dayNumber,
      exerciseIndex: index,
      actualSets: sets,
    );
    _savedSets[index] = sets;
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
                padding: const EdgeInsets.all(8),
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
            'Week ${widget.weekNumber} · Session ${widget.dayNumber}',
            style: TextStyle(
              color: AppColor.fonts.secondary,
              fontSize: AppFont.normal,
            ),
          ),
          const SizedBox(height: 20),
          if (_loading)
            Text(
              'Loading workout…',
              style: TextStyle(color: AppColor.fonts.primary),
            )
          else if (_error != null) ...[
            Text(_error!, style: TextStyle(color: AppColor.fonts.primary)),
            GestureDetector(
              onTap: _loadLogs,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Text(
                  'Retry',
                  style: TextStyle(color: AppColor.fonts.primary),
                ),
              ),
            ),
          ] else if (exercises.isEmpty)
            const AppContainer(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Text('No exercises are available for this session.'),
              ),
            )
          else
            for (int i = 0; i < exercises.length; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: WorkoutExerciseCard(
                  key: ValueKey(
                    'week-${widget.weekNumber}-day-${widget.dayNumber}-exercise-$i',
                  ),
                  exerciseName:
                      '${i + 1}. ${exercises[i]['exercise_name'] ?? 'Exercise'}',
                  targetSets: _toInt(exercises[i]['sets']) ?? 1,
                  targetReps: _toInt(exercises[i]['reps']),
                  targetWeightKg: _toDouble(exercises[i]['load_kg']),
                  initialSets: _savedSets[i] ?? const [],
                  onSave: (sets) => _saveExercise(i, sets),
                ),
              ),
        ],
      ),
    );
  }
}
