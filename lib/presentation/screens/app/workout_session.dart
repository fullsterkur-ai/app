import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:app/core/constants/theme/colors.dart';
import 'package:flutter/material.dart';

class WorkoutSessionScreen extends StatefulWidget {
  const WorkoutSessionScreen({super.key});

  @override
  State<WorkoutSessionScreen> createState() => _WorkoutSessionScreenState();
}

class _WorkoutSessionScreenState extends State<WorkoutSessionScreen> {
  final List<Map<String, dynamic>> exercises = [
    {'name': 'Deadlifts', 'weight': '200'},
    {'name': 'Deadlifts (paused)', 'weight': '130'},
    {'name': 'Bent-over Row', 'weight': '100'},
    {'name': 'Back Extensions', 'weight': '40'},
    {'name': 'Bicep Curls (Dumbbell)', 'weight': '25'},
  ];

  final Map<String, List<Map<String, dynamic>>> loggedSets = {};

  void addSet(String exercise) {
    setState(() {
      loggedSets.putIfAbsent(exercise, () => []);
      loggedSets[exercise]!.add({
        'weight': '',
        'reps': '',
        'rpe': '',
        'completed': false,
      });
    });
  }

  int get completedSets {
    int count = 0;
    for (final sets in loggedSets.values) {
      count += sets.where((s) => s['completed'] == true).length;
    }
    return count;
  }

  int get totalSets {
    return loggedSets.values.fold(0, (sum, sets) => sum + sets.length);
  }

  @override
  void initState() {
    super.initState();

    for (final exercise in exercises) {
      loggedSets[exercise['name']] = [];
      addSet(exercise['name']);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Localizations(
      locale: const Locale('en'),
      delegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      child: Scaffold(
        backgroundColor: AppColor.background,
        appBar: AppBar(
          backgroundColor: AppColor.background,
          foregroundColor: AppColor.fonts.primary,
          title: const Text('Workout session'),
        ),
        body: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'PPL training',
                      style: TextStyle(
                        color: AppColor.fonts.primary,
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Week 4 • Day 2',
                      style: TextStyle(color: AppColor.fonts.secondary),
                    ),
                    const SizedBox(height: 16),
                    LinearProgressIndicator(
                      value: totalSets == 0 ? 0 : completedSets / totalSets,
                      backgroundColor: const Color(0xFF444444),
                      color: AppColor.primary,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '$completedSets / $totalSets sets completed',
                      style: TextStyle(color: AppColor.fonts.secondary),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  itemCount: exercises.length,
                  itemBuilder: (context, index) {
                    final exercise = exercises[index];
                    final name = exercise['name'] as String;
                    final sets = loggedSets[name]!;

                    return _exerciseCard(name, exercise['weight'], sets);
                  },
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(20),
                child: SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton(
                    onPressed: _finishWorkout,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColor.primary,
                      foregroundColor: Colors.white,
                    ),
                    child: const Text(
                      'Finish workout',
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

  Widget _exerciseCard(
    String name,
    String prescribedWeight,
    List<Map<String, dynamic>> sets,
  ) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF303030),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            name,
            style: TextStyle(
              color: AppColor.fonts.primary,
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            'Prescribed weight: $prescribedWeight kg',
            style: TextStyle(color: AppColor.fonts.secondary, fontSize: 12),
          ),
          const SizedBox(height: 14),

          ...sets.asMap().entries.map((entry) {
            final index = entry.key;
            final set = entry.value;

            return _setRow(name, index, set);
          }),

          TextButton.icon(
            onPressed: () => addSet(name),
            icon: const Icon(Icons.add),
            label: const Text('Add set'),
          ),
        ],
      ),
    );
  }

  Widget _setRow(String exercise, int index, Map<String, dynamic> set) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                'Set ${index + 1}',
                style: TextStyle(
                  color: AppColor.fonts.primary,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const Spacer(),
              Checkbox(
                value: set['completed'],
                activeColor: AppColor.primary,
                onChanged: (value) {
                  setState(() {
                    set['completed'] = value ?? false;
                  });
                },
              ),
              Text(
                'Completed',
                style: TextStyle(color: AppColor.fonts.secondary, fontSize: 12),
              ),
            ],
          ),
          Row(
            children: [
              Expanded(
                child: _numberField(
                  'Weight (kg)',
                  set['weight'],
                  (value) => set['weight'] = value,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _numberField(
                  'Reps',
                  set['reps'],
                  (value) => set['reps'] = value,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _numberField(
                  'RPE',
                  set['rpe'],
                  (value) => set['rpe'] = value,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _numberField(
    String label,
    String initialValue,
    Function(String) onChanged,
  ) {
    return TextFormField(
      initialValue: initialValue,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      style: TextStyle(color: AppColor.fonts.primary, fontSize: 13),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: TextStyle(color: AppColor.fonts.secondary, fontSize: 11),
        enabledBorder: const OutlineInputBorder(
          borderSide: BorderSide(color: Color(0xFF555555)),
        ),
        focusedBorder: OutlineInputBorder(
          borderSide: BorderSide(color: AppColor.primary),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
      ),
      onChanged: onChanged,
    );
  }

  void _finishWorkout() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Finish workout?'),
        content: Text('$completedSets out of $totalSets sets completed.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Continue workout'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              Navigator.pop(context);
            },
            child: const Text('Finish'),
          ),
        ],
      ),
    );
  }
}
