import 'package:app/core/constants/theme/colors.dart';
import 'package:app/core/constants/theme/fonts.dart';
import 'package:app/presentation/widgets/buttons.dart';
import 'package:app/presentation/widgets/container.dart';
import 'package:app/presentation/widgets/heading.dart';
import 'package:app/presentation/widgets/inputs/base.dart';
import 'package:app/services/athlete_diary.dart';
import 'package:app/utils/notifications.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

export 'package:app/core/constants/theme/colors.dart';
export 'package:app/services/athlete_diary.dart';
export 'package:flutter/material.dart';
export 'package:go_router/go_router.dart';

class DiaryPage extends StatelessWidget {
  const DiaryPage(this.children, {super.key, this.footer});
  final List<Widget> children;
  final Widget? footer;
  @override
  Widget build(BuildContext context) => Center(
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 620),
      child: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                for (final child in children)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 14),
                    child: child,
                  ),
              ],
            ),
          ),
          if (footer != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 6, 16, 12),
              child: SizedBox(width: double.infinity, child: footer),
            ),
        ],
      ),
    ),
  );
}

class Panel extends StatelessWidget {
  const Panel(this.children, {super.key});
  final List<Widget> children;
  @override
  Widget build(BuildContext context) => AppContainer(
    // Material defaults its text style to the light theme, which renders
    // near-black text on the dark panel. Keep the app's root typography.
    child: Material(
      type: MaterialType.transparency,
      textStyle: DefaultTextStyle.of(context).style,
      // List rows take their font from the Material theme too.
      child: ListTileTheme.merge(
        titleTextStyle: DefaultTextStyle.of(context).style,
        subtitleTextStyle: DefaultTextStyle.of(context).style,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 12,
          children: children,
        ),
      ),
    ),
  );
}

Widget title(String text) => SecondaryHeading(text: text);

Text hint(String text) => Text(
  text,
  style: TextStyle(
    color: AppColor.fonts.secondary,
    fontSize: AppFont.normal,
    height: 1.35,
  ),
);

Widget action(String text, VoidCallback? tap, {IconData? icon}) =>
    Button(text: text, disabled: tap == null, onTap: tap);

Widget link(String text, IconData icon, VoidCallback tap, {String? subtitle}) =>
    ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(icon, color: AppColor.primary),
      title: Text(
        text,
        style: TextStyle(
          fontWeight: FontWeight.w600,
          color: AppColor.fonts.primary,
        ),
      ),
      subtitle: subtitle == null ? null : hint(subtitle),
      trailing: Icon(Icons.chevron_right, color: AppColor.fonts.primary),
      onTap: tap,
    );

String clockText(BuildContext c, DateTime t) =>
    TimeOfDay.fromDateTime(t.toLocal()).format(c);

String stamp(BuildContext c, DateTime t) {
  final local = t.toLocal();
  final now = DateTime.now();
  final isToday =
      local.year == now.year &&
      local.month == now.month &&
      local.day == now.day;
  final tomorrow = now.add(const Duration(days: 1));
  final isTomorrow =
      local.year == tomorrow.year &&
      local.month == tomorrow.month &&
      local.day == tomorrow.day;
  final dayLabel = isToday
      ? 'Today'
      : isTomorrow
      ? 'Tomorrow'
      : MaterialLocalizations.of(c).formatShortDate(local);
  return '$dayLabel · ${clockText(c, local)}';
}

String durationText(Duration d) =>
    '${d.inHours}h ${d.inMinutes.remainder(60)}m';

Future<DateTime?> pickTime(
  BuildContext c,
  DateTime initial, {
  bool future = false,
  bool allowPreviousDay = false,
  String? helpText,
}) async {
  final localInitial = initial.toLocal();
  final time = await showTimePicker(
    context: c,
    initialTime: TimeOfDay.fromDateTime(localInitial),
    helpText: helpText ?? (future ? 'Select reminder time' : 'Select time'),
  );
  if (time == null || !c.mounted) return null;

  final now = DateTime.now();
  if (future) {
    var picked = DateTime(now.year, now.month, now.day, time.hour, time.minute);
    if (!picked.isAfter(now)) {
      picked = picked.add(const Duration(days: 1));
    }
    return picked;
  }

  var picked = DateTime(
    localInitial.year,
    localInitial.month,
    localInitial.day,
    time.hour,
    time.minute,
  );
  if (picked.isAfter(now)) {
    if (allowPreviousDay) {
      picked = picked.subtract(const Duration(days: 1));
    } else {
      message(c, 'Please select a time earlier than right now.');
      return null;
    }
  }
  return picked;
}

void message(BuildContext c, String text) => showNotification(c, title: text);

Future<bool> save(BuildContext c, Future<void> Function() write) async {
  try {
    await write();
    return true;
  } on FormatException {
    if (c.mounted) {
      message(c, 'Session expired — please sign in again.');
      c.go('/signin');
    }
    return false;
  } catch (_) {
    if (c.mounted) message(c, 'Could not save. Please try again.');
    return false;
  }
}

const moods = ['Drained', 'Low', 'Okay', 'Good', 'Great'];
const qualities = ['Poor', 'Fair', 'Good', 'Great'];

double? moodToScale(String? value) => switch (value) {
  'Drained' || 'Awful' => 1.0,
  'Low' => 2.0,
  'Okay' => 3.0,
  'Good' => 4.0,
  'Great' || 'Fired up' => 5.0,
  _ => null,
};

const _moodIcons = <String, IconData>{
  'Drained': Icons.battery_1_bar_rounded,
  'Low': Icons.sentiment_dissatisfied_rounded,
  'Okay': Icons.sentiment_neutral_rounded,
  'Good': Icons.sentiment_satisfied_rounded,
  'Great': Icons.local_fire_department_rounded,
};

/// Responsive mood selector shared between Home and Sleep morning check-in.
/// Fits all 5 options cleanly across mobile widths and wraps safely under large text scaling.
class MoodPicker extends StatelessWidget {
  const MoodPicker({super.key, required this.selected, required this.onSelect});

  final String? selected;
  final ValueChanged<String> onSelect;

  @override
  Widget build(BuildContext context) {
    final textScale = MediaQuery.textScalerOf(context).scale(14) / 14;
    return LayoutBuilder(
      builder: (context, constraints) {
        final compactRow = constraints.maxWidth >= 290 && textScale <= 1.25;
        Widget item(String value) {
          final isSelected = value == selected;
          final icon = _moodIcons[value] ?? Icons.sentiment_satisfied_rounded;
          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => onSelect(value),
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: isSelected ? AppColor.primary : AppColor.background,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: isSelected
                      ? AppColor.primary
                      : AppColor.fonts.secondary.withValues(alpha: 0.3),
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 6,
                  vertical: 10,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  spacing: 5,
                  children: [
                    Icon(
                      icon,
                      size: 18,
                      color: isSelected
                          ? AppColor.fonts.primary
                          : AppColor.fonts.secondary,
                    ),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        value,
                        maxLines: 1,
                        style: TextStyle(
                          fontSize: AppFont.normal,
                          fontWeight: isSelected
                              ? FontWeight.w700
                              : FontWeight.w500,
                          color: isSelected
                              ? AppColor.fonts.primary
                              : AppColor.fonts.secondary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }

        if (compactRow) {
          return Row(
            spacing: 6,
            children: [for (final value in moods) Expanded(child: item(value))],
          );
        }
        return Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final value in moods)
              SizedBox(
                width: ((constraints.maxWidth - 16) / 3).clamp(84, 140),
                child: item(value),
              ),
          ],
        );
      },
    );
  }
}

// ChoiceChip needs a Material ancestor, which not every call site has (the
// app root is a WidgetsApp, and some call this from inside showAppBottomSheet,
// which does not provide one either). Built from plain widgets instead, the
// same way as MoodPicker below.
Widget choices(
  List<String> options,
  String? selected,
  ValueChanged<String> change,
) => Wrap(
  spacing: 8,
  runSpacing: 8,
  children: [
    for (final value in options)
      GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => change(value),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: value == selected ? AppColor.primary : AppColor.background,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            child: Text(
              value,
              style: TextStyle(
                fontWeight: FontWeight.w600,
                color: AppColor.fonts.primary,
              ),
            ),
          ),
        ),
      ),
  ],
);

/// Shared "type one number" sheet used for body weight and gym temperature.
Future<double?> _openNumberSheet(
  BuildContext context, {
  required String heading,
  required String note,
  required String label,
  required String placeholder,
  required String initial,
  required double min,
  required double max,
  required String error,
}) async {
  final controller = TextEditingController(text: initial);
  final saved = await showAppBottomSheet<double>(
    context,
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        title(heading),
        hint(note),
        // Input rather than TextInput: this sheet only ever takes a number
        // (body weight, gym temperature), and TextInput pins the keyboard to
        // TextInputType.text, which opens the letter keyboard over a field
        // that rejects letters.
        Input(
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          inputProperties: InputProperties(
            label: label,
            placeholder: placeholder,
            controller: controller,
          ),
          inputFormatters: [Input.digitsOnlyTextInputFormatter],
        ),
        // The sheet's own context: the screen's context would pop the
        // screen underneath instead of this sheet.
        Builder(
          builder: (sheet) => action('Save', () {
            final v = double.tryParse(controller.text.trim());
            if (v == null || !v.isFinite || v < min || v > max) {
              message(context, error);
              return;
            }
            Navigator.pop(sheet, v);
          }),
        ),
      ],
    ),
  );
  controller.dispose();
  return saved;
}

Future<void> openWeightSheet(BuildContext context, AthleteDiary diary) async {
  final saved = await _openNumberSheet(
    context,
    heading: 'Body weight',
    note: 'Used internally to tailor carb, protein, and fluid targets.',
    label: 'Body weight (kg)',
    placeholder: 'e.g. 72',
    initial: diary.data['bodyWeightKg']?.toString() ?? '',
    min: 30,
    max: 250,
    error: 'Enter a weight between 30 and 250 kg.',
  );
  if (saved != null && context.mounted) {
    final nowIso = DateTime.now().toUtc().toIso8601String();
    final existingHistory = (diary.data['weightHistory'] as List? ?? [])
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
    existingHistory.add({'kg': saved, 'time': nowIso});
    final trimmed = existingHistory.length > 14
        ? existingHistory.sublist(existingHistory.length - 14)
        : existingHistory;
    await save(
      context,
      () => diary.change({
        'bodyWeightKg': saved,
        'bodyWeightUpdatedAt': nowIso,
        'weightHistory': trimmed,
        'planUpdateReason': 'body_weight_updated',
      }),
    );
  }
}

Future<void> openAcTempSheet(BuildContext context, AthleteDiary diary) async {
  final saved = await _openNumberSheet(
    context,
    heading: 'Indoor AC gym temperature',
    note: 'Adjust today’s AC setting if your gym feels warmer or cooler.',
    label: 'Gym temperature (°C)',
    placeholder: '22',
    initial: diary.data['gymTemperature']?.toString() ?? '22',
    min: 10,
    max: 40,
    error: 'Enter a gym temperature between 10 and 40 °C.',
  );
  if (saved != null && context.mounted) {
    await save(
      context,
      () => diary.change({
        'gymTemperature': saved,
        'gymTemperatureUpdatedAt': DateTime.now().toUtc().toIso8601String(),
        'planUpdateReason': 'ac_temperature_updated',
      }),
    );
  }
}
