import 'package:app/core/constants/theme/colors.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

class CreateProgramScreen extends StatefulWidget {
  const CreateProgramScreen({super.key});

  @override
  State<CreateProgramScreen> createState() => _CreateProgramScreenState();
}

class _CreateProgramScreenState extends State<CreateProgramScreen> {
  final _formKey = GlobalKey<FormState>();
  final _programNameController = TextEditingController(
    text: 'My training program',
  );

  String _goal = 'Strength';
  String _experience = 'Beginner';
  String _equipment = 'Full Gym';
  int _trainingDays = 3;
  int _durationWeeks = 8;
  int _exercisesPerWorkout = 5;

  final List<String> _goals = ['Strength', 'Bodybuilding', 'Competition'];

  final List<String> _experienceLevels = [
    'Beginner',
    'Intermediate',
    'Advanced',
  ];

  final List<String> _equipmentOptions = [
    'Full Gym',
    'Dumbbells Only',
    'Barbell Only',
    'Bodyweight',
    'Home Gym',
  ];

  @override
  void dispose() {
    _programNameController.dispose();
    super.dispose();
  }

  void _generateProgram() {
    if (!_formKey.currentState!.validate()) return;

    final settings = {
      'program_name': _programNameController.text.trim(),
      'goal': _goal,
      'experience': _experience,
      'equipment': _equipment,
      'training_days': _trainingDays,
      'duration_weeks': _durationWeeks,
      'exercises_per_workout': _exercisesPerWorkout,
    };

    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColor.background,
        title: Text(
          'Settings ready',
          style: TextStyle(color: AppColor.fonts.primary),
        ),
        content: Text(
          'Your program settings have been collected. '
          'Program generation will be connected later.',
          style: TextStyle(color: AppColor.fonts.secondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Continue'),
          ),
        ],
      ),
    );

    debugPrint('Program settings: $settings');
  }

  InputDecoration _inputDecoration(String label) {
    return InputDecoration(
      labelText: label,
      labelStyle: TextStyle(color: AppColor.fonts.secondary),
      filled: true,
      fillColor: AppColor.background,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(
          color: AppColor.fonts.secondary.withOpacity(0.3),
        ),
      ),
    );
  }

  Widget _sectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10, top: 20),
      child: Text(
        title,
        style: TextStyle(
          color: AppColor.fonts.primary,
          fontSize: 16,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _numberSelector({
    required String title,
    required int value,
    required int minimum,
    required int maximum,
    required ValueChanged<int> onChanged,
    required String suffix,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        border: Border.all(color: AppColor.fonts.secondary.withOpacity(0.3)),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: TextStyle(color: AppColor.fonts.primary)),
                const SizedBox(height: 4),
                Text(
                  '$value $suffix',
                  style: TextStyle(color: AppColor.fonts.secondary),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: value > minimum ? () => onChanged(value - 1) : null,
            icon: const Icon(Icons.remove_circle_outline),
          ),
          Text(
            '$value',
            style: TextStyle(
              color: AppColor.fonts.primary,
              fontWeight: FontWeight.bold,
            ),
          ),
          IconButton(
            onPressed: value < maximum ? () => onChanged(value + 1) : null,
            icon: const Icon(Icons.add_circle_outline),
          ),
        ],
      ),
    );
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
          title: const Text('Create Program'),
        ),
        body: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Text(
                'Build your training program',
                style: TextStyle(
                  color: AppColor.fonts.primary,
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Set your preferences to prepare a program.',
                style: TextStyle(color: AppColor.fonts.secondary),
              ),

              _sectionTitle('Program name'),
              TextFormField(
                controller: _programNameController,
                style: TextStyle(color: AppColor.fonts.primary),
                decoration: _inputDecoration('Program name'),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Please enter a program name';
                  }
                  return null;
                },
              ),

              _sectionTitle('Training goal'),
              DropdownButtonFormField<String>(
                value: _goal,
                decoration: _inputDecoration('Goal'),
                dropdownColor: AppColor.background,
                style: TextStyle(color: AppColor.fonts.primary),
                items: _goals
                    .map(
                      (item) =>
                          DropdownMenuItem(value: item, child: Text(item)),
                    )
                    .toList(),
                onChanged: (value) {
                  if (value != null) setState(() => _goal = value);
                },
              ),

              _sectionTitle('Experience level'),
              DropdownButtonFormField<String>(
                value: _experience,
                decoration: _inputDecoration('Experience'),
                dropdownColor: AppColor.background,
                style: TextStyle(color: AppColor.fonts.primary),
                items: _experienceLevels
                    .map(
                      (item) =>
                          DropdownMenuItem(value: item, child: Text(item)),
                    )
                    .toList(),
                onChanged: (value) {
                  if (value != null) {
                    setState(() => _experience = value);
                  }
                },
              ),

              _sectionTitle('Available equipment'),
              DropdownButtonFormField<String>(
                value: _equipment,
                decoration: _inputDecoration('Equipment'),
                dropdownColor: AppColor.background,
                style: TextStyle(color: AppColor.fonts.primary),
                items: _equipmentOptions
                    .map(
                      (item) =>
                          DropdownMenuItem(value: item, child: Text(item)),
                    )
                    .toList(),
                onChanged: (value) {
                  if (value != null) setState(() => _equipment = value);
                },
              ),

              _sectionTitle('Training schedule'),
              _numberSelector(
                title: 'Training days per week',
                value: _trainingDays,
                minimum: 1,
                maximum: 7,
                suffix: 'days',
                onChanged: (value) {
                  setState(() => _trainingDays = value);
                },
              ),
              const SizedBox(height: 10),
              _numberSelector(
                title: 'Program duration',
                value: _durationWeeks,
                minimum: 1,
                maximum: 24,
                suffix: 'weeks',
                onChanged: (value) {
                  setState(() => _durationWeeks = value);
                },
              ),
              const SizedBox(height: 10),
              _numberSelector(
                title: 'Exercises per workout',
                value: _exercisesPerWorkout,
                minimum: 1,
                maximum: 15,
                suffix: 'exercises',
                onChanged: (value) {
                  setState(() => _exercisesPerWorkout = value);
                },
              ),

              const SizedBox(height: 28),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _generateProgram,
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                  ),
                  child: const Text('Generate program'),
                ),
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }
}
