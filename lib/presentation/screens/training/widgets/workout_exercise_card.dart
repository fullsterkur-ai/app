import 'package:flutter/widgets.dart';
import 'package:flutter_lucide/flutter_lucide.dart';

import 'package:app/core/constants/theme/colors.dart';
import 'package:app/core/constants/theme/fonts.dart';
import 'package:app/presentation/widgets/container.dart';

class WorkoutSetEntry {
  final TextEditingController weight;
  final TextEditingController reps;
  bool done;

  WorkoutSetEntry({String weight = '', String reps = '', this.done = false})
    : weight = TextEditingController(text: weight),
      reps = TextEditingController(text: reps);

  Map<String, dynamic> toJson(int number) => {
    'set_number': number,
    'weight_kg': double.tryParse(weight.text.trim()),
    'reps': int.tryParse(reps.text.trim()),
    'completed': done,
  };

  void dispose() {
    weight.dispose();
    reps.dispose();
  }
}

class WorkoutExerciseCard extends StatefulWidget {
  final String exerciseName;
  final int targetSets;
  final int? targetReps;
  final double? targetWeightKg;
  final List<Map<String, dynamic>> initialSets;
  final Future<void> Function(List<Map<String, dynamic>>) onSave;

  const WorkoutExerciseCard({
    super.key,
    required this.exerciseName,
    required this.targetSets,
    required this.onSave,
    this.targetReps,
    this.targetWeightKg,
    this.initialSets = const [],
  });

  @override
  State<WorkoutExerciseCard> createState() => _WorkoutExerciseCardState();
}

class _WorkoutExerciseCardState extends State<WorkoutExerciseCard> {
  late final List<WorkoutSetEntry> _sets;
  bool _saving = false;
  bool _saved = false;
  String? _message;

  String _kgText(double? kg) {
    if (kg == null) return '';
    return kg == kg.roundToDouble() ? kg.toInt().toString() : kg.toString();
  }

  @override
  void initState() {
    super.initState();
    if (widget.initialSets.isNotEmpty) {
      final sorted = [...widget.initialSets]
        ..sort(
          (a, b) => (a['set_number'] as num).compareTo(b['set_number'] as num),
        );
      _sets = [
        for (final item in sorted)
          WorkoutSetEntry(
            weight: item['weight_kg']?.toString() ?? '',
            reps: item['reps']?.toString() ?? '',
            done: item['completed'] == true,
          ),
      ];
      _saved = true;
    } else {
      _sets = List.generate(
        widget.targetSets > 0 ? widget.targetSets : 1,
        (_) => WorkoutSetEntry(
          weight: _kgText(widget.targetWeightKg),
          reps: widget.targetReps?.toString() ?? '',
        ),
      );
    }
  }

  bool _valid(WorkoutSetEntry entry) {
    final kg = double.tryParse(entry.weight.text.trim());
    final reps = int.tryParse(entry.reps.text.trim());
    return kg != null && kg.isFinite && kg >= 0 && reps != null && reps >= 0;
  }

  void _edited() {
    if (_saved || _message != null) {
      setState(() {
        _saved = false;
        _message = null;
      });
    }
  }

  void _toggleDone(int index) {
    if (_saving) return;
    final entry = _sets[index];
    if (!entry.done && !_valid(entry)) {
      setState(() => _message = 'Enter valid kg and reps first.');
      return;
    }
    setState(() {
      entry.done = !entry.done;
      _saved = false;
      _message = null;
    });
  }

  void _addSet() {
    final last = _sets.isEmpty ? null : _sets.last;
    setState(() {
      _sets.add(
        WorkoutSetEntry(
          weight: last?.weight.text ?? _kgText(widget.targetWeightKg),
          reps: last?.reps.text ?? widget.targetReps?.toString() ?? '',
        ),
      );
      _saved = false;
      _message = null;
    });
  }

  Future<void> _save() async {
    if (_saving) return;
    if (_sets.any((entry) => entry.done && !_valid(entry))) {
      setState(() => _message = 'Check kg and reps for completed sets.');
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() {
      _saving = true;
      _message = null;
    });
    try {
      await widget.onSave([
        for (int i = 0; i < _sets.length; i++) _sets[i].toJson(i + 1),
      ]);
      if (!mounted) return;
      setState(() {
        _saved = true;
        _message = 'Exercise saved.';
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _message = 'Could not save. Please try again.');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  void dispose() {
    for (final node in _focusNodes.values) {
      node.dispose();
    }
    for (final entry in _sets) {
      entry.dispose();
    }
    super.dispose();
  }

  Widget _field(TextEditingController controller, {required bool decimal}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
      decoration: BoxDecoration(
        border: Border.all(color: AppColor.fonts.secondary),
        borderRadius: BorderRadius.circular(6),
      ),
      child: EditableText(
        controller: controller,
        focusNode: _focusNodes.putIfAbsent(controller, () => FocusNode()),
        keyboardType: TextInputType.numberWithOptions(decimal: decimal),
        readOnly: _saving,
        textAlign: TextAlign.center,
        style: TextStyle(
          color: AppColor.fonts.primary,
          fontSize: AppFont.normal,
        ),
        cursorColor: AppColor.fonts.primary,
        backgroundCursorColor: AppColor.background,
        onChanged: (_) => _edited(),
      ),
    );
  }

  final Map<TextEditingController, FocusNode> _focusNodes = {};

  Widget _header(String text) => Text(
    text,
    textAlign: TextAlign.center,
    style: TextStyle(color: AppColor.fonts.secondary, fontSize: 12),
  );

  Widget _action(String label, VoidCallback? onTap, {IconData? icon}) {
    return GestureDetector(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 18, color: AppColor.fonts.primary),
              const SizedBox(width: 8),
            ],
            Text(label, style: TextStyle(color: AppColor.fonts.primary)),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final target = [
      '${widget.targetSets} sets',
      if (widget.targetReps != null) '${widget.targetReps} reps',
      if (widget.targetWeightKg != null) '${_kgText(widget.targetWeightKg)} kg',
    ].join(' · ');

    return AppContainer(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.exerciseName,
              style: TextStyle(
                color: AppColor.fonts.primary,
                fontSize: 18,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Target: $target',
              style: TextStyle(
                color: AppColor.fonts.secondary,
                fontSize: AppFont.normal,
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                SizedBox(width: 32, child: _header('Set')),
                Expanded(child: _header('Target')),
                const SizedBox(width: 6),
                Expanded(child: _header('kg')),
                const SizedBox(width: 8),
                Expanded(child: _header('Reps')),
                const SizedBox(width: 6),
                SizedBox(width: 36, child: _header('Done')),
              ],
            ),
            const SizedBox(height: 12),
            for (int i = 0; i < _sets.length; i++)
              Padding(
                key: ObjectKey(_sets[i]),
                padding: const EdgeInsets.only(bottom: 10),
                child: Row(
                  children: [
                    SizedBox(
                      width: 32,
                      child: Text(
                        '${i + 1}',
                        style: TextStyle(color: AppColor.fonts.primary),
                      ),
                    ),
                    Expanded(
                      child: _header(
                        widget.targetReps == null
                            ? '—'
                            : '${widget.targetReps} reps',
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(child: _field(_sets[i].weight, decimal: true)),
                    const SizedBox(width: 8),
                    Expanded(child: _field(_sets[i].reps, decimal: false)),
                    const SizedBox(width: 6),
                    SizedBox(
                      width: 36,
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => _toggleDone(i),
                        child: Padding(
                          padding: const EdgeInsets.all(6),
                          child: Icon(
                            _sets[i].done
                                ? LucideIcons.circle_check
                                : LucideIcons.circle,
                            size: 24,
                            color: _sets[i].done
                                ? AppColor.fonts.primary
                                : AppColor.fonts.secondary,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            _action(
              'Add set',
              _saving ? null : _addSet,
              icon: LucideIcons.plus,
            ),
            _action(
              _saving
                  ? 'Saving…'
                  : _saved
                  ? 'Saved'
                  : 'Save exercise',
              _saving || _saved ? null : _save,
            ),
            if (_message != null)
              Text(
                _message!,
                style: TextStyle(color: AppColor.fonts.secondary),
              ),
          ],
        ),
      ),
    );
  }
}
