import 'package:app/core/constants/theme/colors.dart';
import 'package:app/core/constants/theme/fonts.dart';
import 'package:flutter/widgets.dart';

class ProgramInfoChip extends StatelessWidget {
  const ProgramInfoChip({super.key, required this.label});

  final String label;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
    decoration: const BoxDecoration(
      color: AppColor.secondary,
      borderRadius: BorderRadius.all(Radius.circular(20)),
    ),
    child: Text(
      label,
      style: TextStyle(
        color: AppColor.fonts.primary,
        fontSize: AppFont.normal - 2,
      ),
    ),
  );
}
