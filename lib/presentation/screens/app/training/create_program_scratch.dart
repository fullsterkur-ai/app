import 'package:app/core/constants/theme/colors.dart';
import 'package:app/models/workout.dart';
import 'package:app/presentation/screens/app/training/widgets/week_builder_scratch.dart';
import 'package:app/presentation/widgets/clickable.dart';
import 'package:app/presentation/widgets/inputs/base.dart';
import 'package:app/presentation/widgets/inputs/text_input.dart';
import 'package:app/presentation/widgets/loading.dart';
import 'package:app/presentation/widgets/pill.dart';
import 'package:app/services/periodization.service.dart';
import 'package:app/utils/notifications.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:go_router/go_router.dart';
import 'package:toastification/toastification.dart';

class CreateProgramScratchScreen extends StatefulWidget {
  const CreateProgramScratchScreen({super.key});

  @override
  State<StatefulWidget> createState() => _CreateProgramScratchScreenState();
}

class _CreateProgramScratchScreenState
    extends State<CreateProgramScratchScreen> {
  final _programNameController = TextEditingController(text: 'My program');
  final List<({List<WorkoutDay> sessions})> _program = [
    (sessions: [WorkoutDay()]),
  ];
  bool _saving = false;
  int _selectedWeek = 0;

  bool get _canSave =>
      _programNameController.text.trim().isNotEmpty &&
      _program
          .expand((week) => week.sessions)
          .expand((day) => day.exercises)
          .every((exercise) => exercise.name.trim().isNotEmpty);

  void _addWeek() {
    setState(() {
      _program.add((sessions: [WorkoutDay()]));
      _selectedWeek = _program.length - 1;
    });
  }

  void _deleteWeek() {
    if (_program.length <= 1) return;

    setState(() {
      _program.removeAt(_selectedWeek);
      if (_selectedWeek > 0) _selectedWeek--;
    });
  }

  Future<void> _saveProgram() async {
    setState(() => _saving = true);
    try {
      await PeriodizationService().createPlan(
        _programNameController.text,
        _program,
      );
      if (!mounted) return;
      showNotification(
        context,
        title: 'Program created',
        type: ToastificationType.success,
      );
      context.pop();
    } catch (error) {
      debugPrint('$error');
      if (!mounted) return;
      showNotification(
        context,
        title: 'An error occurred, please try again later.',
        type: ToastificationType.error,
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _programNameController,
      builder: (context, widget) => SingleChildScrollView(
        padding: const EdgeInsetsGeometry.fromLTRB(20, 20, 20, 40),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 14,
          children: [
            Row(
              spacing: 14,
              children: [
                Expanded(
                  child: TextInput(
                    inputProperties: InputProperties(
                      controller: _programNameController,
                    ),
                  ),
                ),
                _saving
                    ? CircularLoadingWidget(radius: 12)
                    : Clickable(
                        onTap: _saveProgram,
                        enabled: _canSave,
                        child: Icon(
                          LucideIcons.save,
                          color: _canSave
                              ? AppColor.primary
                              : AppColor.secondary,
                        ),
                      ),
              ],
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              spacing: 14,
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      spacing: 6,
                      children: [
                        for (int i = 0; i < _program.length; i++)
                          Clickable(
                            onTap: () => setState(() => _selectedWeek = i),
                            child: Pill(
                              active: _selectedWeek == i,
                              child: Text('Week ${i + 1}'),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                Clickable(
                  onTap: _addWeek,
                  child: Icon(
                    LucideIcons.list_plus,
                    color: AppColor.fonts.secondary,
                  ),
                ),
              ],
            ),
            WeekBuilderScratch(
              program: _program,
              currentWeek: _selectedWeek,
              onDelete: _deleteWeek,
              onChange: () => setState(() {}),
            ),
          ],
        ),
      ),
    );
  }
}
