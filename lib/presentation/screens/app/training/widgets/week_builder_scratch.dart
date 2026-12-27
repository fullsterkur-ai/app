import 'package:app/core/constants/theme/colors.dart';
import 'package:app/models/exercise.dart';
import 'package:app/models/workout.dart';
import 'package:app/presentation/widgets/buttons.dart';
import 'package:app/presentation/widgets/clickable.dart';
import 'package:app/presentation/widgets/container.dart';
import 'package:app/presentation/widgets/heading.dart';
import 'package:app/presentation/widgets/inputs/base.dart';
import 'package:app/presentation/widgets/inputs/numeric_input.dart';
import 'package:app/presentation/widgets/inputs/text_input.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_lucide/flutter_lucide.dart';

class WeekBuilderScratch extends StatefulWidget {
  const WeekBuilderScratch({
    super.key,
    required this.currentWeek,
    required this.program,
    required this.onDelete,
    required this.onChange,
  });

  final int currentWeek;
  final List<({List<WorkoutDay> sessions})> program;
  final VoidCallback onDelete;
  final VoidCallback onChange;

  @override
  State<WeekBuilderScratch> createState() => _WeekBuilderScratchState();
}

class _WeekBuilderScratchState extends State<WeekBuilderScratch> {
  final _controllers = <(Exercise, String), TextEditingController>{};

  TextEditingController _controller(
    Exercise exercise,
    String field,
    Object value,
    ValueChanged<String> save,
  ) {
    return _controllers.putIfAbsent((exercise, field), () {
      final controller = TextEditingController(text: '$value');
      controller.addListener(() => save(controller.text));
      return controller;
    });
  }

  void _disposeControllers(Iterable<Exercise> exercises) {
    final removed = <TextEditingController>[];
    for (final exercise in exercises) {
      for (final field in ['name', 'sets', 'reps']) {
        final controller = _controllers.remove((exercise, field));
        if (controller != null) removed.add(controller);
      }
    }

    // Dispose after the rebuild, once the inputs have stopped using them.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      for (final controller in removed) {
        controller.dispose();
      }
    });
  }

  void _deleteExercise(WorkoutDay day, Exercise exercise) {
    setState(() => day.exercises.remove(exercise));
    _disposeControllers([exercise]);
    widget.onChange();
  }

  void _deleteDay(List<WorkoutDay> days, WorkoutDay day) {
    setState(() => days.remove(day));
    _disposeControllers(day.exercises);
    widget.onChange();
  }

  void _deleteWeek() {
    final exercises = [
      for (final day in widget.program[widget.currentWeek].sessions)
        ...day.exercises,
    ];
    widget.onDelete();
    widget.onChange();
    _disposeControllers(exercises);
  }

  @override
  void dispose() {
    for (final controller in _controllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final days = widget.program[widget.currentWeek].sessions;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 14,
      children: [
        for (final (index, day) in days.indexed)
          AppContainer(
            key: ObjectKey(day),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 10,
              children: [
                Row(
                  spacing: 8,
                  children: [
                    Expanded(child: TertiaryHeading(text: 'Day ${index + 1}')),
                    Clickable(
                      onTap: () => _deleteDay(days, day),
                      child: Icon(
                        LucideIcons.trash,
                        color: AppColor.fonts.secondary,
                      ),
                    ),
                  ],
                ),
                Row(
                  spacing: 8,
                  children: [
                    for (final (label, flex) in [
                      ('Exercise', 3),
                      ('Sets', 1),
                      ('Reps', 1),
                    ])
                      Expanded(
                        flex: flex,
                        child: Text(
                          label,
                          style: TextStyle(
                            color: AppColor.fonts.secondary,
                            fontWeight: FontWeight.w100,
                          ),
                        ),
                      ),
                    const SizedBox(width: 24),
                  ],
                ),
                for (final exercise in day.exercises)
                  Row(
                    key: ObjectKey(exercise),
                    spacing: 8,
                    children: [
                      Expanded(
                        flex: 3,
                        child: TextInput(
                          inputProperties: InputProperties(
                            controller: _controller(
                              exercise,
                              'name',
                              exercise.name,
                              (v) {
                                exercise.name = v;
                                widget.onChange();
                              },
                            ),
                          ),
                        ),
                      ),
                      Expanded(
                        child: NumericInput(
                          inputProperties: InputProperties(
                            controller: _controller(
                              exercise,
                              'sets',
                              exercise.sets,
                              (v) => exercise.sets = int.tryParse(v) ?? 0,
                            ),
                          ),
                          includeIncrementControls: false,
                        ),
                      ),
                      Expanded(
                        child: NumericInput(
                          inputProperties: InputProperties(
                            controller: _controller(
                              exercise,
                              'reps',
                              exercise.reps,
                              (v) => exercise.reps = int.tryParse(v) ?? 0,
                            ),
                          ),
                          includeIncrementControls: false,
                        ),
                      ),
                      Clickable(
                        onTap: () => _deleteExercise(day, exercise),
                        child: Icon(
                          LucideIcons.trash,
                          color: AppColor.fonts.secondary,
                        ),
                      ),
                    ],
                  ),
                Button(
                  text: 'Add exercise',
                  variant: ButtonVariant.secondary,
                  onTap: () {
                    setState(() => day.exercises.add(Exercise()));
                    widget.onChange();
                  },
                ),
              ],
            ),
          ),
        Button(
          text: 'Add day',
          variant: ButtonVariant.secondary,
          onTap: () => setState(() => days.add(WorkoutDay())),
          disabled: days.length >= 7,
        ),
        Button(
          text: 'Delete week',
          variant: ButtonVariant.danger_secondary,
          onTap: _deleteWeek,
          disabled: widget.program.length <= 1,
        ),
      ],
    );
  }
}
