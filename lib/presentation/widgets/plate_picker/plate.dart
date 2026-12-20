import 'package:app/core/constants/theme/colors.dart';
import 'package:flutter/widgets.dart';

class Plate extends StatefulWidget {
  const Plate({
    super.key,
    this.color = const Color.fromARGB(255, 230, 39, 39),
    this.weight = 25.0,
    this.selected = false,
    this.onTap,
  });

  final Color color;
  final double weight;
  final bool selected;
  final void Function(double weight, Color color)? onTap;

  @override
  State<StatefulWidget> createState() => _PlateState();
}

class _PlateState extends State<Plate> {
  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: () => widget.onTap?.call(widget.weight, widget.color),
        child: Column(
          spacing: 6,
          children: [
            DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: widget.color,
                border: Border.all(
                  color: widget.selected
                      ? AppColor.primary
                      : AppColor.secondary,
                  width: 3,
                ),
              ),
              child: Padding(
                padding: const EdgeInsetsGeometry.all(10),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: AppColor.background, width: 3),
                  ),
                  child: Padding(
                    padding: const EdgeInsetsGeometry.all(25),
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: AppColor.background,
                          width: 5,
                        ),
                      ),
                      child: Padding(
                        padding: const EdgeInsetsGeometry.all(6),
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: AppColor.fonts.secondary,
                          ),
                          child: const Padding(
                            padding: EdgeInsetsGeometry.all(4),
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: AppColor.background,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Text(
              '${widget.weight} kg',
              style: TextStyle(
                color: widget.selected
                    ? AppColor.primary
                    : AppColor.fonts.secondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
