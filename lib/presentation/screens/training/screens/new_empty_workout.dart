import 'package:app/core/constants/theme/colors.dart';
import 'package:app/core/constants/theme/fonts.dart';
import 'package:app/presentation/screens/training/styles/training_styles.dart';
import 'package:app/presentation/widgets/buttons.dart';
import 'package:app/presentation/widgets/heading.dart';
import 'package:app/presentation/widgets/inputs/base.dart';
import 'package:app/presentation/widgets/inputs/numeric_input.dart';
import 'package:app/presentation/widgets/inputs/text_input.dart';
import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_lucide/flutter_lucide.dart';

class NewEmptyWorkoutScreen extends StatefulWidget {
  const NewEmptyWorkoutScreen({super.key});

  @override
  State<NewEmptyWorkoutScreen> createState() => _NewEmptyWorkoutScreenState();
}

class _NewEmptyWorkoutScreenState extends State<NewEmptyWorkoutScreen> {
  final TextEditingController _workoutNameController = TextEditingController();

  final List<_WorkoutExercise> _exercises = [];

  void _addExercise() {
    setState(() {
      _exercises.add(_WorkoutExercise());
    });
  }

  void _removeExercise(int index) {
    setState(() {
      _exercises[index].dispose();
      _exercises.removeAt(index);
    });
  }

  @override
  void dispose() {
    _workoutNameController.dispose();

    for (final exercise in _exercises) {
      exercise.dispose();
    }

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: AppColor.background,
      child: ListView(
        padding: TrainingStyles.pagePadding,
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

          const SizedBox(height: 16),

          SecondaryHeading(text: 'Create empty workout'),

          const SizedBox(height: 6),

          Text(
            'Design your own workout by adding exercises and setting your preferences.',
            style: TrainingStyles.subtitle,
          ),

          const SizedBox(height: 24),

          Text('Workout name', style: TrainingStyles.subtitle),

          const SizedBox(height: 8),

          TextInput(
            inputProperties: InputProperties(
              controller: _workoutNameController,
              placeholder: 'Enter workout name',
            ),
          ),

          const SizedBox(height: 28),

          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Exercises', style: TrainingStyles.title),
              GestureDetector(
                onTap: _addExercise,
                child: const Row(
                  children: [
                    Icon(LucideIcons.plus, color: AppColor.primary, size: 18),
                    SizedBox(width: 6),
                    Text(
                      'Add exercise',
                      style: TextStyle(
                        color: AppColor.primary,
                        fontSize: AppFont.normal,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 16),

          if (_exercises.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 16),
              decoration: TrainingStyles.cardDecoration,
              child: Column(
                children: [
                  Icon(
                    LucideIcons.dumbbell,
                    color: AppColor.fonts.secondary,
                    size: 32,
                  ),
                  const SizedBox(height: 12),
                  Text('No exercises added', style: TrainingStyles.subtitle),
                  const SizedBox(height: 6),
                  Text(
                    'Tap Add exercise to start building your workout.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: AppColor.fonts.secondary,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),

          ..._exercises.asMap().entries.map(
            (entry) => _buildExerciseCard(entry.key, entry.value),
          ),

          const SizedBox(height: 20),

          Button(
            text: 'Add exercise',
            variant: ButtonVariant.secondary,
            onTap: _addExercise,
          ),

          const SizedBox(height: 24),

          Button(text: 'Save workout', onTap: _showSaveConfirmation),
        ],
      ),
    );
  }

  Widget _buildExerciseCard(int index, _WorkoutExercise exercise) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: TrainingStyles.cardDecoration,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Exercise ${index + 1}',
                    style: TextStyle(
                      color: AppColor.fonts.primary,
                      fontSize: AppFont.normal,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                GestureDetector(
                  onTap: () => _removeExercise(index),
                  child: const Padding(
                    padding: EdgeInsets.all(6),
                    child: Icon(
                      LucideIcons.trash,
                      color: AppColor.danger,
                      size: 18,
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 14),

            TextInput(
              inputProperties: InputProperties(
                controller: exercise.nameController,
                placeholder: 'Exercise name',
              ),
            ),

            const SizedBox(height: 16),

            Row(
              children: [
                Expanded(
                  child: _ExerciseInput(
                    label: 'Sets',
                    controller: exercise.setsController,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _ExerciseInput(
                    label: 'Reps',
                    controller: exercise.repsController,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 14),

            _ExerciseInput(
              label: 'Weight (kg)',
              controller: exercise.weightController,
            ),
          ],
        ),
      ),
    );
  }

  void _showSaveConfirmation() {
    // UI-only for now.
    // No training-history endpoint or API request is called.
  }
}

class _ExerciseInput extends StatelessWidget {
  const _ExerciseInput({required this.label, required this.controller});

  final String label;
  final TextEditingController controller;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: TrainingStyles.subtitle),
        const SizedBox(height: 8),
        NumericInput(
          inputProperties: InputProperties(
            controller: controller,
            placeholder: label,
          ),
        ),
      ],
    );
  }
}

class _WorkoutExercise {
  final TextEditingController nameController = TextEditingController();
  final TextEditingController setsController = TextEditingController();
  final TextEditingController repsController = TextEditingController();
  final TextEditingController weightController = TextEditingController();

  void dispose() {
    nameController.dispose();
    setsController.dispose();
    repsController.dispose();
    weightController.dispose();
  }
}
