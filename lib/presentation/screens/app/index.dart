import 'dart:math' as math;

import 'package:app/presentation/widgets/buttons.dart';
import 'package:app/presentation/widgets/container.dart';
import 'package:app/presentation/widgets/heading.dart';
import 'package:flutter_lucide/flutter_lucide.dart';

import '../diary/common.dart';
import '../diary/hydration.dart';

String homeGreeting(DateTime time, String? name) {
  final greeting = time.hour < 12
      ? 'Good morning'
      : time.hour < 17
      ? 'Good afternoon'
      : 'Good evening';
  final firstName = name?.trim().split(RegExp(r'\s+')).firstOrNull;
  return firstName == null || firstName.isEmpty
      ? greeting
      : '$greeting, $firstName';
}

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext c) {
    final diary = DiaryScope.of(c);
    final now = DateTime.now();
    final mood = diary.mood(now);
    final foodCount = diary.today('foods').length;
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
    final bedtime = DateTime.tryParse(diary.data['bedtime'] ?? '')?.toLocal();
    final latestSleep = ([
      ...diary.entries('sleep'),
    ]..sort((a, b) => entryTime(b).compareTo(entryTime(a)))).firstOrNull;
    final sleepHours = bedtime != null
        ? now.difference(bedtime).inMinutes / 60.0
        : latestSleep != null
        ? entryTime(latestSleep)
                  .difference(DateTime.parse(latestSleep['start']))
                  .inMinutes /
              60.0
        : 0.0;
    final sleepProgress = (sleepHours / 8.0).clamp(0.0, 1.0);
    final sleepQuality = bedtime != null
        ? 'Active sleep'
        : latestSleep != null
        ? '${latestSleep['quality']} quality'
        : 'Not logged';
    const fluidGoalMl = 3000;
    final fluidProgress = (diary.fluidMl / fluidGoalMl).clamp(0.0, 1.0);
    final weight = (diary.data['bodyWeightKg'] as num?)?.toDouble();
    final weightPoints = (diary.data['weightHistory'] as List? ?? [])
        .whereType<Map>()
        .map((e) => (e['kg'] as num?)?.toDouble())
        .whereType<double>()
        .toList();
    if (weightPoints.isEmpty && weight != null) {
      weightPoints.add(weight);
    }

    return DiaryPage([
      SecondaryHeading(text: homeGreeting(now, diary.displayName)),
      if (diary.data['onboarded'] != true)
        Panel([
          link(
            'Training setup',
            Icons.tune_rounded,
            () => c.push('/app/training-preferences'),
            subtitle: 'Choose your city and gym type',
          ),
        ]),

      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 8,
        children: [
          TertiaryHeading(text: 'How do you feel today?'),
          if (mood != null) hint('Feeling ${mood.toLowerCase()}'),
          AppContainer(
            child: _NumericMoodBar(
              selected: mood,
              onSelect: (s) =>
                  save(c, () => diary.change(diary.moodPatch(now, s))),
            ),
          ),
        ],
      ),

      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 8,
        children: [
          TertiaryHeading(text: 'Train'),
          AppContainer(
            child: LayoutBuilder(
              builder: (context, box) {
                final stacked = box.maxWidth < 310;
                final info = Row(
                  spacing: 12,
                  children: [
                    Icon(
                      LucideIcons.dumbbell,
                      color: AppColor.fonts.secondary,
                      size: 28,
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        spacing: 3,
                        children: [
                          Text(
                            upcoming != null
                                ? upcoming['name'].toString()
                                : 'PPL training',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 15,
                            ),
                          ),
                          hint(
                            upcoming != null
                                ? '${stamp(c, entryTime(upcoming))} · ${upcoming['duration']} min'
                                : 'Tap Start training',
                          ),
                        ],
                      ),
                    ),
                  ],
                );
                final buttons = Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 8,
                  children: [
                    Button(
                      text: 'Start training',
                      onTap: () => c.go('/app/train'),
                    ),
                    Button(
                      text: 'Nutrition plan',
                      variant: ButtonVariant.secondary,
                      onTap: () => c.push('/app/nutrition'),
                    ),
                  ],
                );
                if (stacked) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: 12,
                    children: [info, buttons],
                  );
                }
                return Row(
                  spacing: 12,
                  children: [
                    Expanded(flex: 5, child: info),
                    Expanded(flex: 5, child: buttons),
                  ],
                );
              },
            ),
          ),
        ],
      ),

      LayoutBuilder(
        builder: (context, box) {
          final textScale = MediaQuery.textScalerOf(context).scale(14) / 14;
          final stacked = box.maxWidth < 320 || textScale > 1.35;

          final sleepCard = GestureDetector(
            onTap: () => c.push('/app/sleep'),
            child: AppContainer(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                spacing: 12,
                children: [
                  Text(
                    'Sleep',
                    style: TextStyle(
                      color: AppColor.fonts.secondary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Center(
                    child: SizedBox(
                      width: 112,
                      height: 112,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          SizedBox.expand(
                            child: CircularProgressIndicator(
                              value: sleepProgress,
                              strokeWidth: 11,
                              backgroundColor: AppColor.background,
                              valueColor: const AlwaysStoppedAnimation<Color>(
                                AppColor.primary,
                              ),
                            ),
                          ),
                          Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                sleepHours > 0
                                    ? '${sleepHours.toStringAsFixed(1)} hours'
                                    : '0 hours',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 14,
                                ),
                              ),
                              Text(
                                'of 8 hours',
                                style: TextStyle(
                                  color: AppColor.fonts.secondary,
                                  fontSize: 11,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  Text(
                    sleepQuality,
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 13),
                  ),
                  Button(
                    text: bedtime == null ? 'Sleep now' : "I'm awake",
                    variant: ButtonVariant.secondary,
                    onTap: () => c.push('/app/sleep'),
                  ),
                ],
              ),
            ),
          );

          final nutritionCard = GestureDetector(
            onTap: () => c.push('/app/nutrition'),
            child: AppContainer(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 10,
                children: [
                  Text(
                    'Nutrition',
                    style: TextStyle(
                      color: AppColor.fonts.secondary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    '$foodCount ${foodCount == 1 ? 'meal' : 'meals'} logged',
                    style: const TextStyle(fontSize: 14),
                  ),
                  Button(
                    text: 'Log a meal',
                    variant: ButtonVariant.secondary,
                    onTap: () => c.push('/app/add-food'),
                  ),
                ],
              ),
            ),
          );

          final hydrationCard = GestureDetector(
            onTap: () => c.push('/app/hydration'),
            child: AppContainer(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 10,
                children: [
                  Text(
                    'Hydration',
                    style: TextStyle(
                      color: AppColor.fonts.secondary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: SizedBox(
                      height: 22,
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          const ColoredBox(color: AppColor.background),
                          FractionallySizedBox(
                            alignment: Alignment.centerLeft,
                            widthFactor: fluidProgress,
                            child: const ColoredBox(color: AppColor.primary),
                          ),
                          Center(
                            child: Text(
                              '${volume(diary.fluidMl)} drank',
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Button(
                    text: 'Log a drink',
                    variant: ButtonVariant.secondary,
                    onTap: () => quickDrink(c),
                  ),
                ],
              ),
            ),
          );

          final rightColumn = Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 12,
            children: [nutritionCard, hydrationCard],
          );

          if (stacked) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 12,
              children: [sleepCard, rightColumn],
            );
          }

          return IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 12,
              children: [
                Expanded(child: sleepCard),
                Expanded(child: rightColumn),
              ],
            ),
          );
        },
      ),

      AppContainer(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 12,
          children: [
            Row(
              spacing: 12,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 2,
                    children: [
                      Text(
                        'Weight',
                        style: TextStyle(
                          color: AppColor.fonts.secondary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      if (weight != null)
                        Text(
                          '${weight.toStringAsFixed(weight % 1 == 0 ? 0 : 1)} kg',
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 16,
                          ),
                        ),
                    ],
                  ),
                ),
                Expanded(
                  child: Button(
                    text: 'Log weight',
                    variant: ButtonVariant.secondary,
                    onTap: () => openWeightSheet(c, diary),
                  ),
                ),
              ],
            ),
            if (weightPoints.isNotEmpty)
              Container(
                height: 86,
                padding: const EdgeInsets.fromLTRB(10, 10, 12, 10),
                decoration: BoxDecoration(
                  color: AppColor.background,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: CustomPaint(
                  painter: _WeightTrendPainter(weightPoints),
                  size: const Size(double.infinity, 66),
                ),
              ),
          ],
        ),
      ),

      if (diary.data['gym'] == 'Indoor AC')
        AppContainer(
          child: Row(
            spacing: 12,
            children: [
              const Icon(
                LucideIcons.snowflake,
                color: AppColor.primary,
                size: 20,
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 2,
                  children: [
                    Text(
                      'Indoor AC gym',
                      style: TextStyle(
                        color: AppColor.fonts.secondary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      diary.data['gymTemperature'] != null
                          ? '${diary.data['gymTemperature']} °C'
                          : 'Set temperature',
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
              ),
              SizedBox(
                width: 96,
                child: Button(
                  text: 'Adjust',
                  variant: ButtonVariant.secondary,
                  onTap: () => openAcTempSheet(c, diary),
                ),
              ),
            ],
          ),
        ),
    ]);
  }
}

class _NumericMoodBar extends StatelessWidget {
  const _NumericMoodBar({required this.selected, required this.onSelect});

  final String? selected;
  final ValueChanged<String> onSelect;

  @override
  Widget build(BuildContext context) {
    final selectedIndex = selected == null ? -1 : moods.indexOf(selected!);
    final textScale = MediaQuery.textScalerOf(context).scale(14) / 14;
    return LayoutBuilder(
      builder: (context, box) {
        final compact = box.maxWidth >= 290 && textScale <= 1.25;
        final numberRow = Row(
          mainAxisAlignment: MainAxisAlignment.center,
          spacing: 6,
          children: [
            for (var i = 0; i < moods.length; i++)
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => onSelect(moods[i]),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 140),
                  width: compact ? 32 : 36,
                  height: 32,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: AppColor.background,
                    borderRadius: BorderRadius.circular(7),
                    border: Border.all(
                      color: selectedIndex == i
                          ? AppColor.primary
                          : Colors.transparent,
                      width: 1.8,
                    ),
                  ),
                  child: Text(
                    '${i + 1}',
                    style: TextStyle(
                      fontFamily: 'Rubik',
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                      color: selectedIndex == i
                          ? AppColor.fonts.primary
                          : AppColor.fonts.secondary,
                    ),
                  ),
                ),
              ),
          ],
        );

        if (compact) {
          return Row(
            children: [
              Text(
                'Drained',
                style: TextStyle(
                  color: AppColor.fonts.secondary,
                  fontSize: 12.5,
                ),
              ),
              Expanded(child: Center(child: numberRow)),
              Text(
                'Great',
                style: TextStyle(
                  color: AppColor.fonts.secondary,
                  fontSize: 12.5,
                ),
              ),
            ],
          );
        }

        return Column(
          spacing: 8,
          children: [
            numberRow,
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Drained',
                  style: TextStyle(
                    color: AppColor.fonts.secondary,
                    fontSize: 12,
                  ),
                ),
                Text(
                  'Great',
                  style: TextStyle(
                    color: AppColor.fonts.secondary,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ],
        );
      },
    );
  }
}

class _WeightTrendPainter extends CustomPainter {
  const _WeightTrendPainter(this.values);

  final List<double> values;

  @override
  void paint(Canvas canvas, Size size) {
    final gridPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.14)
      ..strokeWidth = 1;
    for (var i = 0; i < 3; i++) {
      final y = size.height * (i / 2);
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }
    if (values.isEmpty) return;

    final minV = values.reduce(math.min);
    final maxV = values.reduce(math.max);
    final span = math.max(maxV - minV, 2.0);
    final padY = 8.0;
    final usableH = size.height - padY * 2;

    final pts = <Offset>[];
    for (var i = 0; i < values.length; i++) {
      final x = values.length == 1
          ? size.width / 2
          : (i / (values.length - 1)) * size.width;
      final norm = (values[i] - minV) / span;
      final y = size.height - padY - norm * usableH;
      pts.add(Offset(x, y));
    }

    if (pts.length > 1) {
      final path = Path()..moveTo(pts.first.dx, pts.first.dy);
      for (var i = 1; i < pts.length; i++) {
        path.lineTo(pts[i].dx, pts[i].dy);
      }
      canvas.drawPath(
        path,
        Paint()
          ..color = AppColor.primary
          ..strokeWidth = 2.4
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );
    }

    final dotFill = Paint()..color = const Color(0xff7ec8ff);
    final dotRing = Paint()
      ..color = AppColor.primary
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;
    for (final p in pts) {
      canvas.drawCircle(p, 3.6, dotFill);
      canvas.drawCircle(p, 3.6, dotRing);
    }
  }

  @override
  bool shouldRepaint(_WeightTrendPainter old) => old.values != values;
}
