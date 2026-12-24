import 'package:app/core/constants/theme/colors.dart';
import 'package:app/presentation/widgets/buttons.dart';
import 'package:app/presentation/widgets/clickable.dart';
import 'package:app/presentation/widgets/container.dart';
import 'package:app/presentation/widgets/heading.dart';
import 'package:app/presentation/widgets/inputs/base.dart';
import 'package:app/presentation/widgets/inputs/numeric_input.dart';
import 'package:app/presentation/widgets/inputs/text_input.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_lucide/flutter_lucide.dart';

class Exercise {
  final name = TextEditingController();
  final sets = TextEditingController(text: '3');
  final reps = TextEditingController(text: '10');
}

class WorkoutDay {
  final List<Exercise> exercises = [];
}

class WeekBuilderScratch extends StatefulWidget {
  const WeekBuilderScratch({
    super.key,
    required this.currentWeek,
    required this.program,
    required this.onDelete,
  });

  final int currentWeek;
  final List<List<WorkoutDay>> program;
  final VoidCallback onDelete;

  @override
  State<WeekBuilderScratch> createState() => _WeekBuilderScratchState();
}

class _WeekBuilderScratchState extends State<WeekBuilderScratch> {
  @override
  Widget build(BuildContext context) {
    final days = widget.program[widget.currentWeek];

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
                      onTap: () => setState(() => days.remove(day)),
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
                            controller: exercise.name,
                          ),
                        ),
                      ),
                      Expanded(
                        child: NumericInput(
                          inputProperties: InputProperties(
                            controller: exercise.sets,
                          ),
                          includeIncrementControls: false,
                        ),
                      ),
                      Expanded(
                        child: NumericInput(
                          inputProperties: InputProperties(
                            controller: exercise.reps,
                          ),
                          includeIncrementControls: false,
                        ),
                      ),
                      Clickable(
                        onTap: () =>
                            setState(() => day.exercises.remove(exercise)),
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
                  onTap: () => setState(() => day.exercises.add(Exercise())),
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
          onTap: widget.onDelete,
          disabled: widget.program.length <= 1,
        ),
      ],
    );
  }
}
