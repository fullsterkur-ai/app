import 'package:app/core/constants/theme/colors.dart';
import 'package:app/presentation/widgets/inputs/base.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

class NumericInput extends StatefulWidget {
  const NumericInput({
    super.key,
    this.inputProperties = const InputProperties(),
    this.inputFormatters,
    this.prefix,
    this.suffix,
  });

  final InputProperties inputProperties;
  final List<TextInputFormatter>? inputFormatters;
  final Widget? prefix;
  final Widget? suffix;

  @override
  State<StatefulWidget> createState() => _NumericInputState();
}

class _NumericInputState extends State<NumericInput> {
  void _onMinusTap() {
    final controller = widget.inputProperties.controller;
    if (controller != null) {
      controller.text = ((double.tryParse(controller.text) ?? 0) - 1)
          .toString();
    }
  }

  void _onPlusTap() {
    final controller = widget.inputProperties.controller;
    if (controller != null) {
      controller.text = ((double.tryParse(controller.text) ?? 0) + 1)
          .toString();
    }
  }

  @override
  Widget build(BuildContext context) {
    final initialValue = widget.inputProperties.initialValue;
    final existingController = widget.inputProperties.controller;

    final controller =
        existingController ??
        TextEditingController(text: initialValue?.toString() ?? '0');

    if (initialValue != null) {
      controller.text = initialValue.toString().replaceAll(
        RegExp(r'[^-\d.]'),
        '',
      );
    } else {
      controller.text = controller.text.replaceAll(RegExp(r'[^-\d.]'), '');
    }

    if (controller.text.isEmpty) controller.text = '0';

    return Input(
      keyboardType: const TextInputType.numberWithOptions(),
      inputProperties: widget.inputProperties,
      inputFormatters: [
        Input.digitsOnlyTextInputFormatter,
        if (widget.inputFormatters != null) ...widget.inputFormatters!,
      ],
      prefix: widget.prefix,
      suffix: Padding(
        padding: const EdgeInsets.all(10),
        child: Row(
          spacing: 10,
          children: [
            MouseRegion(
              cursor: SystemMouseCursors.click,
              child: GestureDetector(
                onTap: _onMinusTap,
                child: Padding(
                  padding: const EdgeInsetsGeometry.all(2),
                  child: Text(
                    '-',
                    style: TextStyle(color: AppColor.fonts.secondary),
                  ),
                ),
              ),
            ),
            MouseRegion(
              cursor: SystemMouseCursors.click,
              child: GestureDetector(
                onTap: _onPlusTap,
                child: Padding(
                  padding: const EdgeInsetsGeometry.all(2),
                  child: Text(
                    '+',
                    style: TextStyle(color: AppColor.fonts.secondary),
                  ),
                ),
              ),
            ),
            if (widget.suffix != null) widget.suffix!,
          ],
        ),
      ),
    );
  }
}
