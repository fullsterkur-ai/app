import 'dart:convert';

import 'package:app/presentation/widgets/buttons.dart';
import 'package:app/services/nutrition_plan.dart';

import 'common.dart';
import 'quick_bite_sheet.dart';

class Bottle extends StatelessWidget {
  const Bottle(this.ml, {super.key, this.small = false, this.glow = false});
  final int ml;
  final bool small;
  final bool glow;

  @override
  Widget build(BuildContext context) {
    final height =
        (ml <= 250
            ? 52
            : ml <= 500
            ? 64
            : ml <= 750
            ? 72
            : 80) *
        (small ? 0.5 : 1.0);
    return Semantics(
      label: '$ml ml bottle',
      child: SizedBox(
        width: height * .46,
        height: height,
        child: CustomPaint(painter: _BottleArt(glow: glow)),
      ),
    );
  }
}

class _BottleArt extends CustomPainter {
  const _BottleArt({this.glow = false});
  final bool glow;

  @override
  void paint(Canvas canvas, Size s) {
    canvas.scale(s.width / 26, s.height / 60);
    final body = Path()
      ..moveTo(9, 7)
      ..lineTo(17, 7)
      ..quadraticBezierTo(17, 12, 21, 16)
      ..quadraticBezierTo(23, 20, 23, 25)
      ..lineTo(23, 55)
      ..quadraticBezierTo(23, 59, 19, 59)
      ..lineTo(7, 59)
      ..quadraticBezierTo(3, 59, 3, 55)
      ..lineTo(3, 25)
      ..quadraticBezierTo(3, 19, 6, 15)
      ..quadraticBezierTo(9, 11, 9, 7)
      ..close();

    if (glow) {
      canvas.drawPath(
        body,
        Paint()
          ..color = AppColor.primary.withValues(alpha: 0.45)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4.5),
      );
    }
    canvas.drawPath(body, Paint()..color = const Color(0xff102c44));
    canvas.save();
    canvas.clipPath(body);
    canvas.drawPath(
      Path()
        ..moveTo(0, 22)
        ..quadraticBezierTo(7, 18, 13, 22)
        ..quadraticBezierTo(19, 25, 26, 21)
        ..lineTo(26, 60)
        ..lineTo(0, 60)
        ..close(),
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xff52c4ff), Color(0xff138cf5), Color(0xff0d62b8)],
        ).createShader(const Rect.fromLTWH(0, 0, 26, 60)),
    );
    canvas.drawLine(
      const Offset(7, 19),
      const Offset(7, 52),
      Paint()
        ..color = Colors.white30
        ..strokeWidth = 1.6,
    );
    canvas.restore();
    canvas.drawPath(
      body,
      Paint()
        ..color = const Color(0xff5ec0ff)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(8, 2, 10, 6),
        const Radius.circular(1.8),
      ),
      Paint()..color = const Color(0xff2397f5),
    );
  }

  @override
  bool shouldRepaint(_BottleArt old) => old.glow != glow;
}

String volume(int ml) => ml >= 1000
    ? '${double.parse((ml / 1000).toStringAsFixed(3))} L'.replaceFirst(
        '.0 L',
        ' L',
      )
    : '$ml ml';

Future<void> quickDrink(BuildContext c) {
  final diary = DiaryScope.of(c);
  return showModalBottomSheet(
    context: c,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: AppColor.secondary,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
    ),
    builder: (ctx) => Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(ctx).bottom),
      child: FractionallySizedBox(
        heightFactor: .84,
        child: ctx.getInheritedWidgetOfExactType<DiaryScope>() != null
            ? const HydrationScreen(quick: true)
            : DiaryScope(
                diary: diary,
                child: const HydrationScreen(quick: true),
              ),
      ),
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
  int _quickTab = 0; // 0 = Log Water, 1 = Quick Bite (Image 6)
  final _customCtrl = TextEditingController();
  String _type = 'Water';
  DateTime? _consumed;
  String? _planKey;
  Future<Map<String, dynamic>>? _planFuture;

  @override
  void initState() {
    super.initState();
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
    final history = [...diary.entries('drinks')]
      ..sort((a, b) => entryTime(b).compareTo(entryTime(a)));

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
        // Image 6 top segmented toggle when opened in quick modal
        if (widget.quick && widget.edit == null)
          Center(
            child: Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: AppColor.background,
                borderRadius: BorderRadius.circular(24),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _pillSegment('Log Water', _quickTab == 0, () {
                    setState(() => _quickTab = 0);
                  }),
                  _pillSegment('Quick Bite', _quickTab == 1, () {
                    final parentCtx = c;
                    Navigator.pop(c);
                    openQuickBiteSheet(parentCtx);
                  }),
                ],
              ),
            ),
          ),

        // Image 7 top dark guidance banner pill
        if (!widget.quick)
          FutureBuilder<Map<String, dynamic>>(
            future: _planFuture,
            builder: (context, snapshot) {
              final hyd =
                  snapshot.data?['hydration_summary'] as Map<String, dynamic>?;
              final target = hyd?['pre_workout_ml_range']?.toString();
              final bannerText = upcoming != null
                  ? 'Drink ${target?.isNotEmpty == true ? target : '500 ml'} before ${clockText(c, entryTime(upcoming))} workout'
                  : 'Today’s intake: ${volume(diary.fluidMl)} · ${hyd?['primary_fluid_type'] ?? 'Water'}';
              return Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 11,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xff102235),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: AppColor.primary.withValues(alpha: 0.45),
                  ),
                ),
                child: Row(
                  spacing: 10,
                  children: [
                    const Icon(
                      Icons.water_drop_rounded,
                      color: AppColor.primary,
                      size: 18,
                    ),
                    Expanded(
                      child: Text(
                        bannerText,
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 13.5,
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),

        // Image 7 hero glowing bottle + quantity stepper card
        Panel([
          Row(
            spacing: 12,
            children: [
              // Glowing blue bottle preview (1-3 bottles)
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
                      child: Text(
                        _totalMl > 0
                            ? '${volume(_totalMl)} Selected'
                            : 'Select bottles',
                        style: const TextStyle(
                          fontFamily: 'Rubik',
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    hint(
                      _unitMl > 0
                          ? '$_bottleCount × ${volume(_unitMl)} ${_type.toLowerCase()}'
                          : 'Enter custom ml below',
                    ),
                    const SizedBox(height: 2),
                    Row(
                      spacing: 10,
                      children: [
                        _circleStep(
                          Icons.remove,
                          'Remove $_selectedMl ml bottle',
                          _bottleCount > 0
                              ? () => setState(() => _bottleCount--)
                              : null,
                        ),
                        Text(
                          '$_bottleCount',
                          style: const TextStyle(
                            fontSize: 19,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        _circleStep(
                          Icons.add,
                          'Add $_selectedMl ml bottle',
                          _bottleCount < 20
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

        // 4 clean bottle size selector tiles + Custom
        Row(
          spacing: 8,
          children: [
            for (final ml in _sizes)
              Expanded(
                child: GestureDetector(
                  onTap: () => setState(() {
                    _customMode = false;
                    _selectedMl = ml;
                    if (_bottleCount == 0) _bottleCount = 1;
                  }),
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: !_customMode && _selectedMl == ml
                          ? AppColor.primary
                          : AppColor.secondary,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      ml == 1000 ? '1L' : '${ml}ml',
                      style: TextStyle(
                        fontFamily: 'Rubik',
                        fontWeight: FontWeight.w700,
                        fontSize: 13.5,
                        color: !_customMode && _selectedMl == ml
                            ? Colors.white
                            : AppColor.fonts.secondary,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),

        // Drink type pills + Custom ml toggle (Image 6 & 7)
        Panel([
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final t in _types)
                GestureDetector(
                  onTap: () => setState(() => _type = t),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: _type == t
                          ? AppColor.primary
                          : AppColor.background,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      t,
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                        color: _type == t
                            ? Colors.white
                            : AppColor.fonts.secondary,
                      ),
                    ),
                  ),
                ),
              GestureDetector(
                onTap: () => setState(() {
                  _customMode = !_customMode;
                  if (_customMode && _bottleCount == 0) _bottleCount = 1;
                }),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: _customMode ? AppColor.primary : AppColor.background,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    'Custom ml',
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
                      color: _customMode
                          ? Colors.white
                          : AppColor.fonts.secondary,
                    ),
                  ),
                ),
              ),
            ],
          ),
          if (_customMode)
            TextField(
              controller: _customCtrl,
              keyboardType: TextInputType.number,
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(
                labelText: 'Custom amount (ml)',
                hintText: 'e.g. 350',
              ),
            ),
        ]),

        if (widget.quick)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: const Color(0xff2c2519),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: const Color(0xfff5a623).withValues(alpha: 0.4),
              ),
            ),
            child: const Row(
              spacing: 8,
              children: [
                Icon(
                  Icons.warning_amber_rounded,
                  color: Color(0xfff5a623),
                  size: 18,
                ),
                Expanded(
                  child: Text(
                    'Sip small amounts during rest between sets.',
                    style: TextStyle(fontSize: 12.5),
                  ),
                ),
              ],
            ),
          ),

        if (!widget.quick)
          Panel([
            Row(
              spacing: 8,
              children: [
                Expanded(child: title('Today’s intake')),
                Text(
                  volume(diary.fluidMl),
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: Color(0xff52c4ff),
                  ),
                ),
              ],
            ),
            if (actual.isEmpty) hint('No drinks logged yet today.'),
            for (final s in actual.entries)
              Row(
                spacing: 8,
                children: [
                  Text('${s.value} × ${volume(s.key)}'),
                  Expanded(
                    child: Wrap(
                      spacing: 4,
                      children: [
                        for (var i = 0; i < s.value.clamp(0, 10); i++)
                          Bottle(s.key, small: true),
                        if (s.value > 10) Text('+${s.value - 10}'),
                      ],
                    ),
                  ),
                ],
              ),
          ]),

        if (!widget.quick && history.isNotEmpty)
          Panel([
            title('History'),
            hint('Swipe left to delete a drink.'),
            for (final e in history.take(12))
              Dismissible(
                key: ValueKey('drink-${e['id'] ?? e['time']}'),
                direction: DismissDirection.endToStart,
                background: Container(
                  alignment: Alignment.centerRight,
                  padding: const EdgeInsets.only(right: 16),
                  decoration: BoxDecoration(
                    color: AppColor.danger,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.delete_outline,
                    color: Colors.white,
                    size: 20,
                  ),
                ),
                onDismissed: (_) =>
                    save(c, () => diary.replace('drinks', e, null)),
                child: link(
                  '${e['count']} × ${volume(e['ml'])}',
                  Icons.water_drop_outlined,
                  () => showModalBottomSheet(
                    context: c,
                    isScrollControlled: true,
                    useSafeArea: true,
                    backgroundColor: AppColor.secondary,
                    builder: (ctx) => FractionallySizedBox(
                      heightFactor: .88,
                      child:
                          ctx.getInheritedWidgetOfExactType<DiaryScope>() !=
                              null
                          ? HydrationScreen(quick: true, edit: e)
                          : DiaryScope(
                              diary: diary,
                              child: HydrationScreen(quick: true, edit: e),
                            ),
                    ),
                  ),
                  subtitle: "${e['type']} · ${stamp(c, entryTime(e))}",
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
            ? 'I drank this · ${volume(_totalMl)}'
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

  Widget _pillSegment(String label, bool active, VoidCallback onTap) =>
      GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
          decoration: BoxDecoration(
            color: active ? AppColor.primary : Colors.transparent,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontFamily: 'Rubik',
              fontWeight: FontWeight.w700,
              fontSize: 13,
              color: active ? Colors.white : AppColor.fonts.secondary,
            ),
          ),
        ),
      );

  Widget _circleStep(IconData icon, String tooltip, VoidCallback? onTap) =>
      Tooltip(
        message: tooltip,
        child: GestureDetector(
          onTap: onTap,
          child: Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: AppColor.background,
              shape: BoxShape.circle,
              border: Border.all(
                color: onTap != null
                    ? AppColor.fonts.secondary.withValues(alpha: 0.35)
                    : Colors.transparent,
              ),
            ),
            child: Icon(
              icon,
              size: 18,
              color: onTap != null
                  ? AppColor.fonts.primary
                  : AppColor.fonts.secondary.withValues(alpha: 0.4),
            ),
          ),
        ),
      );
}
