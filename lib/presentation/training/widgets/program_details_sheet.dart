import 'package:app/core/constants/theme/colors.dart';
import 'package:app/core/constants/theme/fonts.dart';
import 'package:app/presentation/widgets/buttons.dart';
import 'package:flutter/widgets.dart';

class ProgramDetailsSheet extends StatelessWidget {
  const ProgramDetailsSheet({
    super.key,
    required this.program,
    required this.onUseProgram,
  });

  final Map<String, dynamic> program;
  final VoidCallback onUseProgram;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColor.fonts.secondary.withOpacity(.4),
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
            const SizedBox(height: 22),
            Text(
              program['name'].toString(),
              style: TextStyle(
                color: AppColor.fonts.primary,
                fontSize: AppFont.header.secondary,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            _DetailRow(label: 'Goal', value: program['goal'].toString()),
            _DetailRow(label: 'Experience', value: program['level'].toString()),
            _DetailRow(
              label: 'Duration',
              value: '${program['duration']} weeks',
            ),
            _DetailRow(
              label: 'Training days',
              value: '${program['days']} days/week',
            ),
            _DetailRow(
              label: 'Equipment',
              value: program['equipment'].toString(),
            ),
            const SizedBox(height: 16),
            Text(
              program['description'].toString(),
              style: TextStyle(
                color: AppColor.fonts.secondary,
                height: 1.5,
                fontSize: AppFont.normal,
              ),
            ),
            const SizedBox(height: 24),
            Button(
              text: 'Use this program',
              variant: ButtonVariant.primary,
              onTap: onUseProgram,
            ),
          ],
        ),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                color: AppColor.fonts.secondary,
                fontSize: AppFont.normal,
              ),
            ),
          ),
          Text(
            value,
            style: TextStyle(
              color: AppColor.fonts.primary,
              fontSize: AppFont.normal,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
