import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:app/core/constants/theme/colors.dart';
import 'package:flutter/material.dart';

class NewEmptyWorkoutScreen extends StatefulWidget {
  const NewEmptyWorkoutScreen({super.key});

  @override
  State<NewEmptyWorkoutScreen> createState() => _NewEmptyWorkoutScreenState();
}

class _NewEmptyWorkoutScreenState extends State<NewEmptyWorkoutScreen> {
  final TextEditingController _nameController = TextEditingController(
    text: 'My workout',
  );

  final List<Map<String, dynamic>> _exercises = [];

  final List<String> _availableExercises = [
    'Bench Press',
    'Squat',
    'Deadlift',
    'Overhead Press',
    'Bent-over Row',
    'Lat Pulldown',
    'Pull-ups',
    'Dumbbell Curl',
    'Tricep Pushdown',
    'Leg Press',
    'Romanian Deadlift',
    'Lateral Raises',
    'Chest Fly',
    'Leg Curl',
    'Calf Raises',
  ];

  void _addExercise(String name) {
    setState(() {
      _exercises.add({'name': name, 'sets': '3', 'reps': '10', 'weight': '0'});
    });
  }

  void _removeExercise(int index) {
    setState(() {
      _exercises.removeAt(index);
    });
  }

  void _updateExercise(int index, String field, String value) {
    _exercises[index][field] = value;
  }

  void _showExercisePicker() {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF303030),
      isScrollControlled: true,
      builder: (context) {
        return SafeArea(
          child: SizedBox(
            height: MediaQuery.of(context).size.height * 0.65,
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(18),
                  child: Text(
                    'Select exercise',
                    style: TextStyle(
                      color: AppColor.fonts.primary,
                      fontSize: 19,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                Expanded(
                  child: ListView.builder(
                    itemCount: _availableExercises.length,
                    itemBuilder: (context, index) {
                      final exercise = _availableExercises[index];

                      final alreadyAdded = _exercises.any(
                        (item) => item['name'] == exercise,
                      );

                      return ListTile(
                        title: Text(
                          exercise,
                          style: TextStyle(color: AppColor.fonts.primary),
                        ),
                        trailing: alreadyAdded
                            ? const Icon(Icons.check, color: Colors.green)
                            : Icon(Icons.add, color: AppColor.primary),
                        onTap: alreadyAdded
                            ? null
                            : () {
                                _addExercise(exercise);
                                Navigator.pop(context);
                              },
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _saveWorkout() {
    if (_nameController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a workout name.')),
      );
      return;
    }

    if (_exercises.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please add at least one exercise.')),
      );
      return;
    }

    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: const Color(0xFF303030),
        title: const Text(
          'Workout configured',
          style: TextStyle(color: Colors.white),
        ),
        content: Text(
          '${_nameController.text}\n'
          '${_exercises.length} exercises added.\n\n'
          'Persistent saving will be connected in a later step.',
          style: const TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(dialogContext);
            },
            child: const Text('Continue editing'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(dialogContext);
              Navigator.pop(context);
            },
            child: const Text('Done'),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Localizations(
      locale: const Locale('en'),
      delegates: [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      child: Scaffold(
        backgroundColor: AppColor.background,
        appBar: AppBar(
          backgroundColor: AppColor.background,
          foregroundColor: AppColor.fonts.primary,
          title: const Text('New empty workout'),
        ),
        body: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.all(20),
                  children: [
                    Text(
                      'Workout name',
                      style: TextStyle(
                        color: AppColor.fonts.secondary,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: _nameController,
                      style: TextStyle(color: AppColor.fonts.primary),
                      decoration: _inputDecoration('Workout name'),
                    ),
                    const SizedBox(height: 26),

                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Exercises (${_exercises.length})',
                          style: TextStyle(
                            color: AppColor.fonts.primary,
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        TextButton.icon(
                          onPressed: _showExercisePicker,
                          icon: const Icon(Icons.add),
                          label: const Text('Add exercise'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),

                    if (_exercises.isEmpty)
                      Container(
                        padding: const EdgeInsets.all(28),
                        decoration: BoxDecoration(
                          border: Border.all(color: const Color(0xFF454545)),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Column(
                          children: [
                            Icon(
                              Icons.fitness_center,
                              size: 38,
                              color: AppColor.fonts.secondary,
                            ),
                            const SizedBox(height: 12),
                            Text(
                              'No exercises added yet',
                              style: TextStyle(color: AppColor.fonts.secondary),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'Add exercises to build your workout.',
                              style: TextStyle(
                                color: AppColor.fonts.secondary,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),

                    ..._exercises.asMap().entries.map((entry) {
                      final index = entry.key;
                      final exercise = entry.value;

                      return _exerciseCard(index, exercise);
                    }),

                    const SizedBox(height: 15),

                    OutlinedButton.icon(
                      onPressed: _showExercisePicker,
                      icon: const Icon(Icons.add),
                      label: const Text('Add another exercise'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColor.primary,
                        side: BorderSide(color: AppColor.primary),
                        padding: const EdgeInsets.all(14),
                      ),
                    ),
                  ],
                ),
              ),

              Padding(
                padding: const EdgeInsets.all(20),
                child: SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton(
                    onPressed: _saveWorkout,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColor.primary,
                      foregroundColor: Colors.white,
                    ),
                    child: const Text(
                      'Save workout',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _exerciseCard(int index, Map<String, dynamic> exercise) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF303030),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  exercise['name'],
                  style: TextStyle(
                    color: AppColor.fonts.primary,
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                  ),
                ),
              ),
              IconButton(
                onPressed: () => _removeExercise(index),
                icon: const Icon(Icons.delete_outline, color: Colors.redAccent),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(child: _exerciseField(index, 'sets', 'Sets')),
              const SizedBox(width: 8),
              Expanded(child: _exerciseField(index, 'reps', 'Reps')),
              const SizedBox(width: 8),
              Expanded(child: _exerciseField(index, 'weight', 'Weight (kg)')),
            ],
          ),
        ],
      ),
    );
  }

  Widget _exerciseField(int index, String field, String label) {
    return TextFormField(
      key: ValueKey('${_exercises[index]['name']}-$field'),
      initialValue: _exercises[index][field],
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      onChanged: (value) {
        _updateExercise(index, field, value);
      },
      style: TextStyle(color: AppColor.fonts.primary, fontSize: 13),
      decoration: _inputDecoration(label),
    );
  }

  InputDecoration _inputDecoration(String label) {
    return InputDecoration(
      labelText: label,
      labelStyle: TextStyle(color: AppColor.fonts.secondary, fontSize: 12),
      enabledBorder: const OutlineInputBorder(
        borderSide: BorderSide(color: Color(0xFF555555)),
      ),
      focusedBorder: OutlineInputBorder(
        borderSide: BorderSide(color: AppColor.primary),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
    );
  }
}
