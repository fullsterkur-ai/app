import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:app/core/constants/theme/colors.dart';
import 'package:app/core/constants/theme/fonts.dart';
import 'package:app/presentation/widgets/container.dart';
import 'package:app/presentation/widgets/buttons.dart';
import 'package:app/presentation/widgets/heading.dart';
import 'package:app/presentation/widgets/inputs/base.dart';
import 'package:app/presentation/widgets/inputs/text_input.dart';
import 'package:app/services/periodization.service.dart';
import 'package:app/utils/notifications.dart';
import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

class AddProgramScreen extends StatefulWidget {
  const AddProgramScreen({super.key});

  @override
  State<AddProgramScreen> createState() => _AddProgramScreenState();
}

class _AddProgramScreenState extends State<AddProgramScreen> {
  final PeriodizationService _periodizationService = PeriodizationService();

  final TextEditingController _nameController = TextEditingController();

  final TextEditingController _descriptionController = TextEditingController();

  final TextEditingController _durationController = TextEditingController(
    text: '8',
  );

  final TextEditingController _daysController = TextEditingController(
    text: '3',
  );

  final TextEditingController _equipmentController = TextEditingController();

  String _selectedGoal = 'Strength';
  String _selectedLevel = 'Beginner';

  bool _isSubmitting = false;

  static const List<String> _goals = [
    'Strength',
    'Bodybuilding',
    'Competition',
  ];

  static const List<String> _levels = ['Beginner', 'Intermediate', 'Advanced'];

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    _durationController.dispose();
    _daysController.dispose();
    _equipmentController.dispose();
    super.dispose();
  }

  Future<void> _submitProgram() async {
    final name = _nameController.text.trim();
    final description = _descriptionController.text.trim();
    final equipment = _equipmentController.text.trim();

    final duration = int.tryParse(_durationController.text.trim());
    final days = int.tryParse(_daysController.text.trim());

    if (name.isEmpty ||
        description.isEmpty ||
        equipment.isEmpty ||
        duration == null ||
        days == null ||
        duration < 1 ||
        duration > 52 ||
        days < 1 ||
        days > 7) {
      showNotification(context, title: 'Please enter valid program details.');
      return;
    }

    setState(() {
      _isSubmitting = true;
    });

    try {
      await _periodizationService.createProgram({
        'name': name,
        'goal': _selectedGoal,
        'level': _selectedLevel,
        'durationWeeks': duration,
        'daysPerWeek': days,
        'description': description,
        'equipment': equipment,
      });

      if (!mounted) return;

      context.pop(true);
    } catch (error) {
      if (!mounted) return;

      showNotification(context, title: 'Unable to create program: $error');
    } finally {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
        });
      }
    }
  }

  Widget _buildSelectionButtons({
    required String title,
    required List<String> options,
    required String selectedValue,
    required ValueChanged<String> onSelected,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: TextStyle(
            color: AppColor.fonts.primary,
            fontSize: AppFont.normal,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: options.map((option) {
            final selected = selectedValue == option;

            return Button(
              text: option,
              width: null,
              variant: selected
                  ? ButtonVariant.primary
                  : ButtonVariant.secondary,
              onTap: () => onSelected(option),
            );
          }).toList(),
        ),
      ],
    );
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

          SecondaryHeading(text: 'Create Training Program'),

          const SizedBox(height: 6),

          Text(
            'Enter the details of the expert-created program.',
            style: TextStyle(
              color: AppColor.fonts.secondary,
              fontSize: AppFont.normal,
            ),
          ),

          const SizedBox(height: 20),

          AppContainer(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextInput(
                  inputProperties: InputProperties(
                    label: 'Program name',
                    controller: _nameController,
                    placeholder: 'Enter program name',
                  ),
                ),

                const SizedBox(height: 20),

                _buildSelectionButtons(
                  title: 'Training goal',
                  options: _goals,
                  selectedValue: _selectedGoal,
                  onSelected: (value) {
                    setState(() {
                      _selectedGoal = value;
                    });
                  },
                ),

                const SizedBox(height: 20),

                _buildSelectionButtons(
                  title: 'Experience level',
                  options: _levels,
                  selectedValue: _selectedLevel,
                  onSelected: (value) {
                    setState(() {
                      _selectedLevel = value;
                    });
                  },
                ),

                const SizedBox(height: 20),

                Input(
                  keyboardType: TextInputType.number,
                  inputFormatters: [Input.digitsOnlyTextInputFormatter],
                  inputProperties: InputProperties(
                    label: 'Duration (weeks)',
                    controller: _durationController,
                    placeholder: 'Enter duration',
                  ),
                ),

                const SizedBox(height: 20),

                Input(
                  keyboardType: TextInputType.number,
                  inputFormatters: [Input.digitsOnlyTextInputFormatter],
                  inputProperties: InputProperties(
                    label: 'Training days per week',
                    controller: _daysController,
                    placeholder: 'Enter number of days',
                  ),
                ),

                const SizedBox(height: 20),

                TextInput(
                  inputProperties: InputProperties(
                    label: 'Required equipment',
                    controller: _equipmentController,
                    placeholder: 'e.g. Full Gym, Dumbbells, Bodyweight',
                  ),
                ),

                const SizedBox(height: 20),

                TextInput(
                  inputProperties: InputProperties(
                    label: 'Program description',
                    controller: _descriptionController,
                    placeholder: 'Describe the training program',
                  ),
                ),

                const SizedBox(height: 24),

                Button(
                  text: _isSubmitting
                      ? 'Creating Program...'
                      : 'Create Program',
                  disabled: _isSubmitting,
                  onTap: _isSubmitting ? null : _submitProgram,
                ),

                const SizedBox(height: 10),

                Button(
                  text: 'Cancel',
                  variant: ButtonVariant.secondary,
                  onTap: _isSubmitting ? null : () => context.pop(),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
