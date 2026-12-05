import 'package:app/core/constants/theme/colors.dart';
import 'package:app/core/constants/theme/fonts.dart';
import 'package:app/presentation/widgets/container.dart';
import 'package:app/presentation/screens/training/widgets/program_info.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_lucide/flutter_lucide.dart';

class ProgramCard extends StatelessWidget {
  const ProgramCard({super.key, required this.program, required this.onTap});

  final Map<String, dynamic> program;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: GestureDetector(
        onTap: onTap,
        child: AppContainer(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      program['name'].toString(),
                      style: TextStyle(
                        color: AppColor.fonts.primary,
                        fontSize: AppFont.header.tertiary,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  Icon(
                    LucideIcons.chevron_right,
                    size: 16,
                    color: AppColor.fonts.secondary,
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  ProgramInfoChip(label: program['goal'].toString()),
                  ProgramInfoChip(label: program['level'].toString()),
                ],
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Icon(
                    LucideIcons.calendar,
                    size: 17,
                    color: AppColor.fonts.secondary,
                  ),
                  const SizedBox(width: 5),
                  Text(
                    '${program['duration']} weeks',
                    style: TextStyle(
                      color: AppColor.fonts.secondary,
                      fontSize: AppFont.normal,
                    ),
                  ),
                  const SizedBox(width: 18),
                  Icon(
                    LucideIcons.dumbbell,
                    size: 17,
                    color: AppColor.fonts.secondary,
                  ),
                  const SizedBox(width: 5),
                  Text(
                    '${program['days']} days/week',
                    style: TextStyle(
                      color: AppColor.fonts.secondary,
                      fontSize: AppFont.normal,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
