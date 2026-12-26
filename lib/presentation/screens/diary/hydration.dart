import 'dart:convert';

import 'package:app/core/constants/theme/fonts.dart';
import 'package:app/presentation/screens/diary/widgets/bottle.dart';
import 'package:app/presentation/screens/diary/widgets/callout.dart';
import 'package:app/presentation/screens/diary/widgets/selectable_tile.dart';
import 'package:app/presentation/screens/diary/widgets/step_circle.dart';
import 'package:app/presentation/widgets/buttons.dart';
import 'package:app/presentation/widgets/inputs/base.dart';
import 'package:app/presentation/widgets/inputs/numeric_input.dart';
import 'package:app/services/nutrition_plan.dart';
import 'package:app/utils/notifications.dart';

import 'common.dart';
import 'quick_bite_sheet.dart';

String volume(int ml) => ml >= 1000
    ? '${double.parse((ml / 1000).toStringAsFixed(3))} L'.replaceFirst(
        '.0 L',
        ' L',
      )
    : '$ml ml';

/// Opens hydration logging as a sheet on top of the current screen.
Future<void> quickDrink(BuildContext c, {Entry? edit}) {
  final diary = DiaryScope.of(c);
  return showAppBottomSheet<void>(
    c,
    child: Builder(
      builder: (ctx) {
        final media = MediaQuery.of(ctx);
        final screen = HydrationScreen(quick: true, edit: edit);
        return SizedBox(
          height: (media.size.height * .8 - media.viewInsets.bottom).clamp(
            260.0,
            media.size.height,
          ),
          child: ctx.getInheritedWidgetOfExactType<DiaryScope>() != null
              ? screen
              : DiaryScope(diary: diary, child: screen),
        );
      },
    ),
  );
}

class HydrationScreen extends StatefulWidget {
  const HydrationScreen({super.key, this.quick = false, this.edit});
  final bool quick;
  final Entry? edit;
  @override
  State<HydrationScreen> createState() => _HydrationState();
}

class _HydrationState extends State<HydrationScreen> {
  static const _sizes = [250, 500, 750, 1000];
  static const _types = ['Water', 'Sports Drink', 'Electrolyte'];

  int _selectedMl = 500;
  int _bottleCount = 1;
  bool _customMode = false;

  /// Drinks the athlete has swiped away. change() flips `saving` and notifies
  /// before the entry actually leaves `data`, so without this the rebuild that
  /// notification triggers would put the dismissed row back in the tree and
  /// Flutter would throw over it.
  final _dismissed = <String>{};

  static String _rowKey(Entry row) => '${row['id'] ?? row['time']}';
  final _customCtrl = TextEditingController();
  String _type = 'Water';
  DateTime? _consumed;
  String? _planKey;
  Future<Map<String, dynamic>>? _planFuture;

  @override
  void initState() {
    super.initState();
    // Deferred: NumericInput normalizes its controller's text in its own
    // initState, which notifies this listener while HydrationScreen is still
    // building — calling setState synchronously there throws.
    _customCtrl.addListener(() {
      if (!mounted) return;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) setState(() {});
      });
    });
    final e = widget.edit;
    if (e != null) {
      final ml = (e['ml'] as num?)?.toInt() ?? 500;
      _bottleCount = (e['count'] as num?)?.toInt() ?? 1;
      if (_sizes.contains(ml)) {
        _selectedMl = ml;
      } else {
        _customMode = true;
        _customCtrl.text = '$ml';
      }
      _type = e['type']?.toString() ?? 'Water';
      _consumed = entryTime(e);
    } else if (!widget.quick) {
      _bottleCount = 0;
    }
  }

  @override
  void dispose() {
    _customCtrl.dispose();
    super.dispose();
  }

  int get _unitMl {
    if (_customMode) {
      return int.tryParse(_customCtrl.text.trim()) ?? 0;
    }
    return _selectedMl;
  }

  int get _totalMl => _unitMl * _bottleCount;

  @override
  Widget build(BuildContext c) {
    final diary = DiaryScope.of(c);
    final now = DateTime.now();
    final upcoming = diary.workouts
        .where(
          (w) =>
              w['completed'] != true &&
              entryTime(w)
                  .add(
                    Duration(minutes: (w['duration'] as num?)?.toInt() ?? 60),
                  )
                  .isAfter(now),
        )
        .firstOrNull;
    final actual = <int, int>{};
    for (final e in diary.today('drinks')) {
      actual.update(
        e['ml'],
        (n) => n + (e['count'] as int),
        ifAbsent: () => e['count'],
      );
    }
    final history = [
      for (final row in diary.entries('drinks'))
        if (!_dismissed.contains(_rowKey(row))) row,
    ]..sort((a, b) => entryTime(b).compareTo(entryTime(a)));

    if (!widget.quick) {
      final payload = guidancePayload(diary);
      final keyPayload = {...payload}..remove('now_utc');
      final nextKey = jsonEncode(keyPayload);
      if (_planKey != nextKey) {
        _planKey = nextKey;
        _planFuture = requestNutritionPlan(payload);
      }
    }

    return DiaryPage(
      [
        if (!widget.quick)
          FutureBuilder<Map<String, dynamic>>(
            future: _planFuture,
            builder: (context, snapshot) {
              final hyd =
                  snapshot.data?['hydration_summary'] as Map<String, dynamic>?;
              final target = hyd?['pre_workout_ml_range']?.toString();
              return Callout(
                icon: Icons.water_drop_rounded,
                body: upcoming != null
                    ? 'Drink ${target?.isNotEmpty == true ? target : '500 ml'} before ${clockText(c, entryTime(upcoming))} workout'
                    : 'Today’s intake: ${volume(diary.fluidMl)}, ${hyd?['primary_fluid_type'] ?? 'Water'}',
              );
            },
          ),

        // Hero bottle preview + quantity stepper
        Panel([
          Row(
            spacing: 12,
            children: [
              SizedBox(
                width: 76,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    spacing: 4,
                    children: [
                      for (var i = 0; i < _bottleCount.clamp(1, 3); i++)
                        Bottle(
                          _unitMl > 0 ? _unitMl : 500,
                          glow: _bottleCount > 0,
                        ),
                    ],
                  ),
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 6,
                  children: [
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: title(
                        _totalMl > 0
                            ? '${volume(_totalMl)} Selected'
                            : 'Select bottles',
                      ),
                    ),
                    hint(
                      _unitMl > 0
                          ? '$_bottleCount × ${volume(_unitMl)} ${_type.toLowerCase()}'
                          : 'Enter custom ml below',
                    ),
                    Row(
                      spacing: 10,
                      children: [
                        StepCircle(
                          icon: Icons.remove,
                          tooltip: 'Remove $_selectedMl ml bottle',
                          onTap: _bottleCount > 0
                              ? () => setState(() => _bottleCount--)
                              : null,
                        ),
                        Text(
                          '$_bottleCount',
                          style: TextStyle(
                            fontSize: AppFont.header.secondary,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        StepCircle(
                          icon: Icons.add,
                          tooltip: 'Add $_selectedMl ml bottle',
                          onTap: _bottleCount < 20
                              ? () => setState(() => _bottleCount++)
                              : null,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ]),

        // Bottle size selector
        Row(
          spacing: 8,
          children: [
            for (final ml in _sizes)
              Expanded(
                child: SelectableTile(
                  label: ml == 1000 ? '1L' : '${ml}ml',
                  selected: !_customMode && _selectedMl == ml,
                  background: AppColor.secondary,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  onTap: () => setState(() {
                    _customMode = false;
                    _selectedMl = ml;
                    if (_bottleCount == 0) _bottleCount = 1;
                  }),
                ),
              ),
          ],
        ),

        // Drink type + custom amount
        Panel([
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final t in _types)
                SelectableTile(
                  label: t,
                  selected: _type == t,
                  pill: true,
                  onTap: () => setState(() => _type = t),
                ),
              SelectableTile(
                label: 'Custom ml',
                selected: _customMode,
                pill: true,
                onTap: () => setState(() {
                  _customMode = !_customMode;
                  if (_customMode && _bottleCount == 0) _bottleCount = 1;
                }),
              ),
            ],
          ),
          if (_customMode)
            NumericInput(
              inputProperties: InputProperties(
                label: 'Custom amount (ml)',
                placeholder: 'e.g. 350',
                controller: _customCtrl,
              ),
            ),
        ]),

        if (widget.quick)
          const Callout(
            icon: Icons.warning_amber_rounded,
            tone: CalloutTone.warning,
            body: 'Sip small amounts during rest between sets.',
          ),

        if (!widget.quick)
          Panel([
            Row(
              spacing: 8,
              children: [
                Expanded(child: title('Today’s intake')),
                Text(
                  volume(diary.fluidMl),
                  style: TextStyle(
                    fontSize: AppFont.header.tertiary,
                    fontWeight: FontWeight.bold,
                    color: AppColor.fonts.info,
                  ),
                ),
              ],
            ),
            if (actual.isEmpty) hint('No drinks logged yet today.'),
            for (final s in actual.entries)
              Row(
                spacing: 8,
                children: [
                  hint('${s.value} × ${volume(s.key)}'),
                  Expanded(
                    child: Wrap(
                      spacing: 4,
                      children: [
                        for (var i = 0; i < s.value.clamp(0, 10); i++)
                          Bottle(s.key, small: true),
                        if (s.value > 10) hint('+${s.value - 10}'),
                      ],
                    ),
                  ),
                ],
              ),
          ]),

        // Shortcut into intra-workout Quick Bite logging (food + sports drinks).
        if (!widget.quick)
          GestureDetector(
            onTap: () => openQuickBiteSheet(c),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
              decoration: BoxDecoration(
                color: AppColor.secondary,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: AppColor.primary.withValues(alpha: 0.35),
                ),
              ),
              child: Row(
                spacing: 12,
                children: [
                  const Icon(
                    Icons.restaurant_rounded,
                    color: AppColor.primary,
                    size: 20,
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: 2,
                      children: [
                        const Text(
                          'Eating during your session?',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: AppFont.normal,
                          ),
                        ),
                        hint('Log a quick bite or sports drink'),
                      ],
                    ),
                  ),
                  Icon(Icons.chevron_right, color: AppColor.fonts.secondary),
                ],
              ),
            ),
          ),

        if (!widget.quick && history.isNotEmpty)
          Panel([
            title('History'),
            hint('Swipe left to delete a drink.'),
            for (final e in history.take(12))
              Dismissible(
                key: ValueKey('drink-${_rowKey(e)}'),
                direction: DismissDirection.endToStart,
                background: Container(
                  alignment: Alignment.centerRight,
                  padding: const EdgeInsets.only(right: 16),
                  decoration: BoxDecoration(
                    color: AppColor.danger,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    Icons.delete_outline,
                    color: AppColor.fonts.primary,
                    size: 20,
                  ),
                ),
                onDismissed: (_) {
                  setState(() => _dismissed.add(_rowKey(e)));
                  save(c, () => diary.replace('drinks', e, null));
                },
                child: link(
                  '${e['count']} × ${volume(e['ml'])}',
                  Icons.water_drop_outlined,
                  () => quickDrink(c, edit: e),
                  subtitle: "${e['type']}, ${stamp(c, entryTime(e))}",
                ),
              ),
          ]),

        if (widget.edit != null)
          Button(
            text: 'Delete drink',
            variant: ButtonVariant.danger_secondary,
            disabled: diary.saving,
            onTap: () async {
              if (await save(
                    c,
                    () => diary.replace('drinks', widget.edit!, null),
                  ) &&
                  c.mounted) {
                Navigator.pop(c);
              }
            },
          ),
      ],
      footer: Button(
        text: widget.edit != null
            ? 'Save changes'
            : widget.quick
            ? 'Log & Back to Sets'
            : _totalMl > 0
            ? 'I drank ${volume(_totalMl)}'
            : 'Add Drink',
        disabled: _totalMl <= 0 || diary.saving,
        onTap: () async {
          final ml = _unitMl;
          if (ml < 50 || ml > 5000) {
            message(c, 'Enter an amount between 50 and 5000 ml.');
            return;
          }
          final at = (_consumed ?? DateTime.now()).toUtc().toIso8601String();
          final entry = {
            'id':
                widget.edit?['id'] ??
                DateTime.now().microsecondsSinceEpoch.toString(),
            'ml': ml,
            'count': _bottleCount,
            'type': _type,
            'time': at,
          };
          final ok = await save(
            c,
            () => widget.edit != null
                ? diary.replace('drinks', widget.edit!, entry)
                : diary.add('drinks', [entry]),
          );
          if (ok && c.mounted) {
            if (widget.quick || widget.edit != null) {
              Navigator.pop(c);
            } else {
              setState(() {
                _bottleCount = 0;
                _consumed = null;
              });
              message(c, 'Saved ${volume(ml * (entry['count'] as int))}.');
            }
          }
        },
      ),
    );
  }
}
