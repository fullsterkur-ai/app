import 'package:app/core/constants/theme/colors.dart';
import 'package:app/presentation/widgets/buttons.dart';
import 'package:app/presentation/widgets/inputs/base.dart';
import 'package:app/utils/notifications.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'package:flutter_lucide/flutter_lucide.dart';

/// Opens the date/time wheel that [DateInput] uses, for places that need the
/// picker without a field. Returns null when it is dismissed.
Future<DateTime?> showDateInputPicker(
  BuildContext context, {
  required CupertinoDatePickerMode mode,
  required DateTime initialDate,
  DateTime? maximumDate,
}) {
  DateTime picked = initialDate;

  return showAppBottomSheet<DateTime>(
    context,
    child: Builder(
      builder: (sheetContext) => SizedBox(
        height: 300,
        child: Column(
          spacing: 14,
          children: [
            Expanded(
              child: CupertinoDatePicker(
                mode: mode,
                initialDateTime: picked,
                maximumDate: maximumDate,
                onDateTimeChanged: (date) => picked = date,
              ),
            ),
            Button(
              text: mode == CupertinoDatePickerMode.time
                  ? 'Select time'
                  : 'Select date',
              onTap: () => Navigator.of(sheetContext).pop(picked),
            ),
          ],
        ),
      ),
    ),
  );
}

class DateInput extends StatefulWidget {
  const DateInput({
    super.key,
    this.inputProperties = const InputProperties(),
    this.inputFormatters,
    this.prefix,
    required this.mode,
    this.maximumDate,
    this.initialDate,
    this.format,
    this.onChanged,
  });

  final InputProperties inputProperties;
  final List<TextInputFormatter>? inputFormatters;
  final Widget? prefix;
  final CupertinoDatePickerMode mode;
  final DateTime? maximumDate;

  /// Where the wheel starts before anything is selected. Defaults to now.
  final DateTime? initialDate;

  /// How the selected value is written in the field. Defaults to dd/mm/yyyy.
  final String Function(DateTime)? format;
  final ValueChanged<DateTime>? onChanged;

  @override
  State<StatefulWidget> createState() => _DateInputState();
}

class _DateInputState extends State<DateInput> {
  DateTime? _selected;

  String _format(DateTime d) {
    final day = d.day.toString().padLeft(2, '0');
    final month = d.month.toString().padLeft(2, '0');
    return '$day/$month/${d.year}';
  }

  Future<void> openDatePicker() async {
    final now = DateTime.now();
    final picked = await showDateInputPicker(
      context,
      mode: widget.mode,
      initialDate:
          _selected ??
          widget.initialDate ??
          (widget.maximumDate != null && widget.maximumDate!.isBefore(now)
              ? widget.maximumDate!
              : now),
      maximumDate: widget.maximumDate,
    );
    if (picked == null || !mounted) return;

    setState(() => _selected = picked);
    widget.inputProperties.controller?.text = (widget.format ?? _format)(
      picked,
    );
    widget.onChanged?.call(picked);
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: openDatePicker,
      child: AbsorbPointer(
        child: Input(
          keyboardType: TextInputType.datetime,
          inputProperties: widget.inputProperties,
          inputFormatters: widget.inputFormatters,
          prefix: widget.prefix,
          suffix: Padding(
            padding: const EdgeInsetsGeometry.symmetric(
              horizontal: 8,
              vertical: 4,
            ),
            child: Icon(
              widget.mode == CupertinoDatePickerMode.time
                  ? LucideIcons.clock
                  : LucideIcons.calendar,
              color: AppColor.secondary,
            ),
          ),
        ),
      ),
    );
  }
}
