import 'package:app/core/constants/theme/colors.dart';
import 'package:app/presentation/widgets/buttons.dart';
import 'package:app/presentation/widgets/inputs/base.dart';
import 'package:app/utils/notifications.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_lucide/flutter_lucide.dart';

class DateInput extends StatefulWidget {
  const DateInput({
    super.key,
    this.inputProperties = const InputProperties(),
    this.inputFormatters,
    this.prefix,
    required this.mode,
  });

  final InputProperties inputProperties;
  final List<TextInputFormatter>? inputFormatters;
  final Widget? prefix;
  final CupertinoDatePickerMode mode;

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

  void openDatePicker() {
    DateTime picked = _selected ?? DateTime.now();

    showAppBottomSheet(
      context,
      child: SizedBox(
        height: 300,
        child: Column(
          spacing: 14,
          children: [
            Expanded(
              child: CupertinoDatePicker(
                mode: widget.mode,
                initialDateTime: picked,
                maximumDate: DateTime.now(),
                onDateTimeChanged: (date) => picked = date,
              ),
            ),
            Button(
              text: 'Select date',
              onTap: () {
                setState(() => _selected = picked);
                widget.inputProperties.controller?.text = _format(picked);
                Navigator.of(context).pop();
              },
            ),
          ],
        ),
      ),
    );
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
          suffix: const Padding(
            padding: EdgeInsetsGeometry.symmetric(horizontal: 8, vertical: 4),
            child: Icon(LucideIcons.calendar, color: AppColor.secondary),
          ),
        ),
      ),
    );
  }
}
