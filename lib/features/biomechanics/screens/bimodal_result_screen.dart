import 'package:app/core/constants/theme/colors.dart';
import 'package:app/core/constants/theme/fonts.dart';
import 'package:app/features/biomechanics/models/bimodal_fusion_models.dart';
import 'package:app/presentation/widgets/buttons.dart';
import 'package:app/presentation/widgets/container.dart';
import 'package:app/presentation/widgets/heading.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_lucide/flutter_lucide.dart';

class BimodalResultScreen extends StatelessWidget {
  final BimodalFusionResult result;
  final VoidCallback onRestart;

  const BimodalResultScreen({
    super.key,
    required this.result,
    required this.onRestart,
  });

  @override
  Widget build(BuildContext context) {
    final badgeColor = result.badgeSemanticColor;
    final badgeFontColor = result.badgeFontColor;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 14,
      children: <Widget>[
        // Unified Bimodal Status Banner
        DecoratedBox(
          decoration: BoxDecoration(
            color: badgeColor.withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(6),
            border: Border.all(
              color: badgeColor.withValues(alpha: 0.65),
              width: 1.5,
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Row(
              spacing: 12,
              children: <Widget>[
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: badgeColor,
                    shape: BoxShape.circle,
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(10),
                    child: Icon(
                      result.badgeIcon,
                      color: AppColor.fonts.primary,
                      size: 20,
                    ),
                  ),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 2,
                    children: <Widget>[
                      Text(
                        result.statusBanner,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: badgeFontColor,
                          letterSpacing: 0.8,
                        ),
                      ),
                      SecondaryHeading(text: result.diagnosis),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),

        // Side-by-side Subsystem 1 & Subsystem 2 Summary Cards
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 12,
          children: <Widget>[
            Expanded(
              child: AppContainer(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 6,
                  children: <Widget>[
                    Text(
                      'SUBSYSTEM 1 • HRV',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: AppColor.fonts.secondary,
                      ),
                    ),
                    Text(
                      '${result.rmssdMs.toStringAsFixed(1)} ms',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                        color: AppColor.fonts.primary,
                      ),
                    ),
                    Text(
                      'Tier: ${result.autonomicTier}',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColor.fonts.info,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Expanded(
              child: AppContainer(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 6,
                  children: <Widget>[
                    Text(
                      'SUBSYSTEM 2 • POSE',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: AppColor.fonts.secondary,
                      ),
                    ),
                    Text(
                      '${result.asiPct.toStringAsFixed(1)}% ASI',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                        color: AppColor.fonts.primary,
                      ),
                    ),
                    Text(
                      'Valgus: ${result.maxValgusDeg.toStringAsFixed(1)}°',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: badgeFontColor,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),

        // Root Cause & Loading Guardrails (Wrap prevents RenderFlex overflow)
        AppContainer(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 10,
            children: <Widget>[
              Text(
                'ROOT CAUSE DIAGNOSIS',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: AppColor.fonts.secondary,
                  letterSpacing: 1.0,
                ),
              ),
              Text(
                result.rootCause,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: badgeFontColor,
                ),
              ),
              Text(
                result.diagnosticSummary,
                style: TextStyle(
                  fontSize: AppFont.normal,
                  height: 1.4,
                  color: AppColor.fonts.primary,
                ),
              ),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: <Widget>[
                  _buildChip('RPE Cap: ${result.rpeCap.toStringAsFixed(1)}'),
                  _buildChip(
                    'Volume Reduction: -${result.volumeReductionPct}%',
                  ),
                  _buildChip(
                    'Hip Shift: ${result.hipLateralShiftPct.toStringAsFixed(1)}%',
                  ),
                  _buildChip(
                    'Confidence: ${result.fusionConfidence.toStringAsFixed(0)}%',
                  ),
                ],
              ),
            ],
          ),
        ),

        // Actionable Training Prescription
        AppContainer(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 10,
            children: <Widget>[
              Text(
                'ACTIONABLE PRESCRIPTION',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: AppColor.fonts.secondary,
                  letterSpacing: 1.0,
                ),
              ),
              Text(
                result.prescription,
                style: TextStyle(
                  fontSize: AppFont.normal,
                  fontWeight: FontWeight.w600,
                  height: 1.4,
                  color: AppColor.fonts.primary,
                ),
              ),
              ...result.actionItems.map(
                (item) => Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 10,
                  children: <Widget>[
                    Icon(
                      LucideIcons.circle_check,
                      size: 16,
                      color: badgeFontColor,
                    ),
                    Expanded(
                      child: Text(
                        item,
                        style: TextStyle(
                          fontSize: 13,
                          color: AppColor.fonts.secondary,
                          height: 1.35,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),

        Button(
          text: 'Start New Recovery Assessment',
          variant: ButtonVariant.secondary,
          onTap: onRestart,
        ),
      ],
    );
  }

  Widget _buildChip(String label) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColor.background,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: AppColor.fonts.secondary.withValues(alpha: 0.25),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: AppColor.fonts.primary,
          ),
        ),
      ),
    );
  }
}
