import 'package:app/core/constants/theme/colors.dart';
import 'package:app/presentation/widgets/inputs/base.dart';
import 'package:app/presentation/widgets/inputs/numeric_input.dart';
import 'package:app/presentation/widgets/plate_picker/plate.dart';
import 'package:flutter/widgets.dart';

class PlatePicker extends StatefulWidget {
  const PlatePicker({
    super.key,
    required this.onValueChange,
    required this.initialValue,
  });

  final double initialValue;
  final void Function(double weight) onValueChange;

  @override
  State<StatefulWidget> createState() => _PlatePickerState();
}

class _PlatePickerState extends State<PlatePicker> {
  static const _whitePlateColor = Color(0xFFF2F2F2);
  static const _greenPlateColor = Color(0xFF169B62);
  static const _redPlateColor = Color(0xFFDC2626);
  static const _yellowPlateColor = Color(0xFFF4CD32);
  static const _bluePlateColor = Color(0xFF138CF5);

  List<(double, Color)> get _weightPresets => const [
    (0.5, _whitePlateColor),
    (1.0, _greenPlateColor),
    (2.5, _redPlateColor),
    (5.0, _whitePlateColor),
    (10.0, _greenPlateColor),
    (15.0, _yellowPlateColor),
    (20.0, _bluePlateColor),
    (25.0, _redPlateColor),
  ];

  double _selected = 0.5;
  bool _selectedCustomWeight = false;

  final customWeightController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _selected = widget.initialValue;
    customWeightController.addListener(() {
      final text = customWeightController.text;
      if (text.isEmpty) return;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || text != customWeightController.text) return;
        widget.onValueChange(double.parse(text));
      });
    });
  }

  @override
  void didUpdateWidget(covariant PlatePicker oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.initialValue != widget.initialValue) {
      final isPreset = _weightPresets.any((p) => p.$1 == widget.initialValue);

      setState(() {
        _selected = isPreset ? widget.initialValue : 0;
        _selectedCustomWeight = !isPreset;
        if (!isPreset) {
          customWeightController.text = widget.initialValue.toString();
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 3,
            mainAxisSpacing: 14,
            crossAxisSpacing: 14,
            mainAxisExtent: 140,
          ),
          itemCount: 9,
          itemBuilder: (_, int index) {
            if (index >= 8) {
              return MouseRegion(
                cursor: SystemMouseCursors.click,
                child: GestureDetector(
                  onTap: () => setState(() {
                    _selected = 0;
                    _selectedCustomWeight = true;
                    widget.onValueChange(
                      double.parse(customWeightController.text.toString()),
                    );
                  }),
                  child: Align(
                    alignment: Alignment.topCenter,
                    child: Column(
                      spacing: 14,
                      children: [
                        DecoratedBox(
                          decoration: BoxDecoration(
                            border: Border.all(
                              color: _selectedCustomWeight
                                  ? AppColor.primary
                                  : const Color(0xFF56606D),
                              width: 1,
                            ),
                            borderRadius: BorderRadius.circular(14),
                            color: AppColor.secondary,
                          ),
                          child: SizedBox(
                            width: 80,
                            height: 80,
                            child: Center(
                              child: Text(
                                '+',
                                style: TextStyle(
                                  fontSize: 48,
                                  color: AppColor.fonts.secondary,
                                ),
                              ),
                            ),
                          ),
                        ),
                        Text(
                          'Custom',
                          style: TextStyle(color: AppColor.fonts.secondary),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }
            final (weight, color) = _weightPresets[index];
            return Plate(
              weight: weight,
              color: color,
              selected: _selected == weight,
              onTap: (double weight, Color color) => setState(() {
                _selected = weight;
                _selectedCustomWeight = false;
                widget.onValueChange(weight);
              }),
            );
          },
        ),
        NumericInput(
          inputProperties: InputProperties(
            label: 'Custom Weight',
            controller: customWeightController,
            min: 0,
            enabled: _selectedCustomWeight,
          ),
          suffix: DecoratedBox(
            decoration: BoxDecoration(
              color: AppColor.secondary,
              borderRadius: BorderRadius.circular(6),
            ),
            child: const Padding(
              padding: EdgeInsetsGeometry.symmetric(
                vertical: 5,
                horizontal: 10,
              ),
              child: Text('kg'),
            ),
          ),
        ),
      ],
    );
  }
}
