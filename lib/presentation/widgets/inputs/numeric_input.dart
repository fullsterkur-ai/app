import 'package:app/core/constants/theme/colors.dart';
import 'package:app/presentation/widgets/clickable.dart';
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
    this.includeIncrementControls = true,
  });

  final InputProperties inputProperties;
  final List<TextInputFormatter>? inputFormatters;
  final Widget? prefix;
  final Widget? suffix;
  final bool includeIncrementControls;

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

  void _normalizeController() {
    final initialValue = widget.inputProperties.initialValue;
    final controller = widget.inputProperties.controller;

    if (controller == null) return;

    final value = (initialValue ?? controller.text).toString().replaceAll(
      RegExp(r'[^-\d.]'),
      '',
    );

    final normalized = value.isEmpty ? '0' : value;

    if (controller.text != normalized) {
      controller.text = normalized;
    }
  }

  @override
  void initState() {
    super.initState();
    _normalizeController();
  }

  @override
  void didUpdateWidget(covariant NumericInput oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.inputProperties.initialValue !=
            widget.inputProperties.initialValue ||
        oldWidget.inputProperties.controller !=
            widget.inputProperties.controller) {
      _normalizeController();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Input(
      keyboardType: const TextInputType.numberWithOptions(),
      inputProperties: widget.inputProperties,
      inputFormatters: [
        Input.digitsOnlyTextInputFormatter,
        if (widget.inputFormatters != null) ...widget.inputFormatters!,
      ],
      prefix: widget.prefix,
      suffix: Padding(
        padding: EdgeInsets.all(widget.includeIncrementControls ? 10 : 0),
        child: Row(
          spacing: 10,
          children: [
            if (widget.includeIncrementControls)
              Clickable(
                onTap: _onMinusTap,
                child: Padding(
                  padding: const EdgeInsetsGeometry.all(2),
                  child: Text(
                    '-',
                    style: TextStyle(color: AppColor.fonts.secondary),
                  ),
                ),
              ),
            if (widget.includeIncrementControls)
              Clickable(
                onTap: _onPlusTap,
                child: Padding(
                  padding: const EdgeInsetsGeometry.all(2),
                  child: Text(
                    '+',
                    style: TextStyle(color: AppColor.fonts.secondary),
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
