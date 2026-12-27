import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:go_router/go_router.dart';

import 'package:app/core/constants/theme/colors.dart';
import 'package:app/core/constants/theme/fonts.dart';
import 'package:app/presentation/widgets/container.dart';
import 'package:app/presentation/widgets/heading.dart';
import 'package:app/services/periodization.service.dart';

class _EmptySet {
  final TextEditingController weight = TextEditingController();
  final TextEditingController reps = TextEditingController();
  bool completed = false;

  void dispose() {
    weight.dispose();
    reps.dispose();
  }

  Map<String, dynamic> toJson(int number) => {
    'set_number': number,
    'weight_kg': double.tryParse(weight.text.trim()),
    'reps': int.tryParse(reps.text.trim()),
    'completed': completed,
  };
}

class _EmptyExercise {
  final TextEditingController name = TextEditingController();
  final List<_EmptySet> sets = [_EmptySet()];

  void dispose() {
    name.dispose();
    for (final set in sets) {
      set.dispose();
    }
  }
}

class EmptyWorkoutScreen extends StatefulWidget {
  const EmptyWorkoutScreen({super.key});

  @override
  State<EmptyWorkoutScreen> createState() => _EmptyWorkoutScreenState();
}

class _EmptyWorkoutScreenState extends State<EmptyWorkoutScreen> {
  final _service = PeriodizationService();
  final _name = TextEditingController(text: 'Empty Workout');
  final List<_EmptyExercise> _exercises = [_EmptyExercise()];

  final DateTime _firstDate = DateTime(2020);
  late final DateTime _today;
  late DateTime _date;

  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _today = DateTime(now.year, now.month, now.day);
    _date = _today;
  }

  @override
  void dispose() {
    _name.dispose();
    for (final exercise in _exercises) {
      exercise.dispose();
    }
    for (final node in _focusNodes.values) {
      node.dispose();
    }
    super.dispose();
  }

  String get _dateString {
    final year = _date.year.toString().padLeft(4, '0');
    final month = _date.month.toString().padLeft(2, '0');
    final day = _date.day.toString().padLeft(2, '0');
    return '$year-$month-$day';
  }

  void _changeDate(int days) {
    final next = DateTime(_date.year, _date.month, _date.day + days);
    if (_saving || next.isBefore(_firstDate) || next.isAfter(_today)) {
      return;
    }
    setState(() => _date = next);
  }

  bool _validSet(_EmptySet set) {
    final kg = double.tryParse(set.weight.text.trim());
    final reps = int.tryParse(set.reps.text.trim());
    return kg != null && kg.isFinite && kg >= 0 && reps != null && reps > 0;
  }

  Future<void> _save() async {
    if (_saving) return;

    if (_name.text.trim().isEmpty) {
      setState(() => _error = 'Enter a workout name.');
      return;
    }

    if (_exercises.isEmpty ||
        _exercises.any((e) => e.name.text.trim().isEmpty)) {
      setState(() => _error = 'Add a name for every exercise.');
      return;
    }

    if (_exercises.any(
      (e) => e.sets.any((s) => s.completed && !_validSet(s)),
    )) {
      setState(
        () => _error = 'Enter valid weight and reps for completed sets.',
      );
      return;
    }

    if (!_exercises.any((e) => e.sets.any((s) => s.completed))) {
      setState(() => _error = 'Complete at least one set.');
      return;
    }

    FocusScope.of(context).unfocus();
    setState(() {
      _saving = true;
      _error = null;
    });

    try {
      await _service.saveEmptyWorkout(
        workoutName: _name.text.trim(),
        workoutDate: _dateString,
        exercises: [
          for (final exercise in _exercises)
            {
              'exercise_name': exercise.name.text.trim(),
              'actual_sets': [
                for (int i = 0; i < exercise.sets.length; i++)
                  exercise.sets[i].toJson(i + 1),
              ],
            },
        ],
      );

      if (!mounted) return;
      context.pop(true);
    } catch (_) {
      if (!mounted) return;
      setState(() => _error = 'Could not save workout. Please try again.');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Widget _field(
    TextEditingController controller,
    String hint, {
    TextInputType keyboard = TextInputType.text,
  }) {
    final style = TextStyle(
      color: AppColor.fonts.primary,
      fontSize: AppFont.normal,
    );

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      decoration: BoxDecoration(
        border: Border.all(color: AppColor.fonts.secondary),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Stack(
        children: [
          ValueListenableBuilder<TextEditingValue>(
            valueListenable: controller,
            builder: (context, value, child) {
              if (value.text.isNotEmpty) return const SizedBox.shrink();
              return Text(
                hint,
                style: style.copyWith(color: AppColor.fonts.secondary),
              );
            },
          ),
          EditableText(
            controller: controller,
            focusNode: _focusFor(controller),
            readOnly: _saving,
            keyboardType: keyboard,
            style: style,
            cursorColor: AppColor.fonts.primary,
            backgroundCursorColor: AppColor.fonts.secondary,
          ),
        ],
      ),
    );
  }

  final Map<TextEditingController, FocusNode> _focusNodes = {};

  FocusNode _focusFor(TextEditingController controller) =>
      _focusNodes.putIfAbsent(controller, () => FocusNode());

  void _releaseField(TextEditingController controller) {
    _focusNodes.remove(controller)?.dispose();
  }

  Widget _action(String label, VoidCallback? onTap) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Text(
          label,
          style: TextStyle(
            color: onTap == null
                ? AppColor.fonts.secondary
                : AppColor.fonts.primary,
            fontWeight: FontWeight.w600,
            fontSize: AppFont.normal,
          ),
        ),
      ),
    );
  }

  Widget _iconAction(IconData icon, VoidCallback? onTap, String label) {
    return Semantics(
      button: true,
      label: label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Icon(
            icon,
            size: 22,
            color: onTap == null
                ? AppColor.fonts.secondary
                : AppColor.fonts.primary,
          ),
        ),
      ),
    );
  }

  Widget _exerciseCard(int index) {
    final exercise = _exercises[index];

    return AppContainer(
      key: ObjectKey(exercise),
      child: Padding(
        padding: const EdgeInsets.all(16),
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
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                _action(
                  'Remove',
                  _saving
                      ? null
                      : () {
                          _releaseField(exercise.name);
                          for (final set in exercise.sets) {
                            _releaseField(set.weight);
                            _releaseField(set.reps);
                          }
                          setState(() => _exercises.removeAt(index));
                          exercise.dispose();
                        },
                ),
              ],
            ),
            const SizedBox(height: 12),
            _field(exercise.name, 'Exercise name'),
            const SizedBox(height: 16),
            for (int i = 0; i < exercise.sets.length; i++) _setRow(exercise, i),
            _action(
              '+ Add set',
              _saving
                  ? null
                  : () => setState(() => exercise.sets.add(_EmptySet())),
            ),
          ],
        ),
      ),
    );
  }

  Widget _setRow(_EmptyExercise exercise, int index) {
    final set = exercise.sets[index];

    return Padding(
      key: ObjectKey(set),
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Set ${index + 1}',
            style: TextStyle(color: AppColor.fonts.secondary),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                child: _field(
                  set.weight,
                  'kg',
                  keyboard: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _field(set.reps, 'Reps', keyboard: TextInputType.number),
              ),
              _iconAction(
                set.completed ? LucideIcons.circle_check : LucideIcons.circle,
                _saving
                    ? null
                    : () {
                        if (!set.completed && !_validSet(set)) {
                          setState(
                            () => _error = 'Enter valid kg and reps first.',
                          );
                          return;
                        }
                        setState(() {
                          set.completed = !set.completed;
                          _error = null;
                        });
                      },
                set.completed ? 'Mark set incomplete' : 'Mark set complete',
              ),
              if (exercise.sets.length > 1)
                _iconAction(
                  LucideIcons.minus,
                  _saving
                      ? null
                      : () {
                          _releaseField(set.weight);
                          _releaseField(set.reps);
                          setState(() => exercise.sets.removeAt(index));
                          set.dispose();
                        },
                  'Remove set',
                ),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: AppColor.background,
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: _iconAction(
                LucideIcons.arrow_left,
                _saving ? null : () => context.pop(),
                'Back',
              ),
            ),
            SecondaryHeading(text: 'Empty Workout'),
            const SizedBox(height: 16),
            _field(_name, 'Workout name'),
            const SizedBox(height: 12),
            AppContainer(
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: Row(
                  children: [
                    _iconAction(
                      LucideIcons.chevron_left,
                      !_saving && _date.isAfter(_firstDate)
                          ? () => _changeDate(-1)
                          : null,
                      'Previous day',
                    ),
                    Expanded(
                      child: Text(
                        _dateString,
                        textAlign: TextAlign.center,
                        style: TextStyle(color: AppColor.fonts.primary),
                      ),
                    ),
                    _iconAction(
                      LucideIcons.chevron_right,
                      !_saving && _date.isBefore(_today)
                          ? () => _changeDate(1)
                          : null,
                      'Next day',
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            for (int i = 0; i < _exercises.length; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: _exerciseCard(i),
              ),
            _action(
              '+ Add exercise',
              _saving
                  ? null
                  : () => setState(() => _exercises.add(_EmptyExercise())),
            ),
            const SizedBox(height: 16),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Text(
                  _error!,
                  style: TextStyle(color: AppColor.fonts.primary),
                ),
              ),
            AppContainer(
              child: _action(
                _saving ? 'Saving…' : 'Save workout',
                _saving ? null : _save,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
