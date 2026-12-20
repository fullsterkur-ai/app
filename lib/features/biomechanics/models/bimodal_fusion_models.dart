import 'package:app/core/constants/theme/colors.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_lucide/flutter_lucide.dart';

class KinematicMetrics {
  final double bilateralAsymmetryIndexAsi;
  final double leftKneeValgusDeg;
  final double rightKneeValgusDeg;
  final double hipLateralShiftPct;
  final double trunkLeanDeg;

  const KinematicMetrics({
    required this.bilateralAsymmetryIndexAsi,
    required this.leftKneeValgusDeg,
    required this.rightKneeValgusDeg,
    required this.hipLateralShiftPct,
    required this.trunkLeanDeg,
  });

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'bilateral_asymmetry_index_asi': double.parse(
        bilateralAsymmetryIndexAsi.toStringAsFixed(2),
      ),
      'left_knee_valgus_deg': double.parse(
        leftKneeValgusDeg.toStringAsFixed(2),
      ),
      'right_knee_valgus_deg': double.parse(
        rightKneeValgusDeg.toStringAsFixed(2),
      ),
      'hip_lateral_shift_pct': double.parse(
        hipLateralShiftPct.toStringAsFixed(2),
      ),
      'trunk_lean_deg': double.parse(trunkLeanDeg.toStringAsFixed(2)),
    };
  }
}

class BimodalFusionRequest {
  final String userId;
  final String autonomicScanId;
  final double rmssdMs;
  final String autonomicTier; // 'Green' | 'Yellow' | 'Red'
  final int repsCompleted;
  final KinematicMetrics kinematicMetrics;
  final int subjectiveSoreness1To5;

  const BimodalFusionRequest({
    required this.userId,
    required this.autonomicScanId,
    required this.rmssdMs,
    required this.autonomicTier,
    required this.repsCompleted,
    required this.kinematicMetrics,
    required this.subjectiveSoreness1To5,
  });

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'user_id': userId,
      'autonomic_scan_id': autonomicScanId,
      'rmssd_ms': double.parse(rmssdMs.toStringAsFixed(2)),
      'autonomic_tier': autonomicTier,
      'reps_completed': repsCompleted,
      'kinematic_metrics': kinematicMetrics.toJson(),
      'subjective_soreness_1_to_5': subjectiveSoreness1To5,
    };
  }
}

class BimodalFusionResult {
  final String statusBanner;
  final String badgeColor; // 'GREEN' | 'YELLOW' | 'RED'
  final String diagnosis;
  final String rootCause;
  final String prescription;
  final String diagnosticSummary;
  final List<String> actionItems;
  final double rpeCap;
  final int volumeReductionPct;
  final double fusionConfidence;
  final double rmssdMs;
  final String autonomicTier;
  final double asiPct;
  final double maxValgusDeg;
  final double leftKneeValgusDeg;
  final double rightKneeValgusDeg;
  final double hipLateralShiftPct;
  final double trunkLeanDeg;
  final int repsCompleted;
  final int subjectiveSoreness;
  final String timestamp;

  const BimodalFusionResult({
    required this.statusBanner,
    required this.badgeColor,
    required this.diagnosis,
    required this.rootCause,
    required this.prescription,
    required this.diagnosticSummary,
    required this.actionItems,
    required this.rpeCap,
    required this.volumeReductionPct,
    required this.fusionConfidence,
    required this.rmssdMs,
    required this.autonomicTier,
    required this.asiPct,
    required this.maxValgusDeg,
    required this.leftKneeValgusDeg,
    required this.rightKneeValgusDeg,
    required this.hipLateralShiftPct,
    required this.trunkLeanDeg,
    required this.repsCompleted,
    required this.subjectiveSoreness,
    required this.timestamp,
  });

  factory BimodalFusionResult.fromJson(Map<String, dynamic> json) {
    return BimodalFusionResult(
      statusBanner: json['status_banner'] as String? ?? 'BIMODAL ANALYSIS',
      badgeColor: (json['badge_color'] as String? ?? 'YELLOW').toUpperCase(),
      diagnosis: json['diagnosis'] as String? ?? 'Autonomic Assessment',
      rootCause: json['root_cause'] as String? ?? 'Homeostatic Balance',
      prescription: json['prescription'] as String? ?? '',
      diagnosticSummary: json['diagnostic_summary'] as String? ?? '',
      actionItems:
          (json['action_items'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          const <String>[],
      rpeCap: (json['rpe_cap'] as num?)?.toDouble() ?? 7.5,
      volumeReductionPct: (json['volume_reduction_pct'] as num?)?.toInt() ?? 0,
      fusionConfidence: (json['fusion_confidence'] as num?)?.toDouble() ?? 85.0,
      rmssdMs: (json['rmssd_ms'] as num?)?.toDouble() ?? 0.0,
      autonomicTier: json['autonomic_tier'] as String? ?? 'YELLOW',
      asiPct: (json['asi_pct'] as num?)?.toDouble() ?? 0.0,
      maxValgusDeg: (json['max_valgus_deg'] as num?)?.toDouble() ?? 0.0,
      leftKneeValgusDeg:
          (json['left_knee_valgus_deg'] as num?)?.toDouble() ?? 0.0,
      rightKneeValgusDeg:
          (json['right_knee_valgus_deg'] as num?)?.toDouble() ?? 0.0,
      hipLateralShiftPct:
          (json['hip_lateral_shift_pct'] as num?)?.toDouble() ?? 0.0,
      trunkLeanDeg: (json['trunk_lean_deg'] as num?)?.toDouble() ?? 0.0,
      repsCompleted: (json['reps_completed'] as num?)?.toInt() ?? 5,
      subjectiveSoreness:
          (json['subjective_soreness_1_to_5'] as num?)?.toInt() ?? 2,
      timestamp:
          json['timestamp'] as String? ?? DateTime.now().toIso8601String(),
    );
  }

  Color get badgeSemanticColor {
    switch (badgeColor) {
      case 'GREEN':
        return AppColor.success;
      case 'RED':
        return AppColor.danger;
      default:
        return AppColor.warning;
    }
  }

  Color get badgeFontColor {
    switch (badgeColor) {
      case 'GREEN':
        return AppColor.fonts.success;
      case 'RED':
        return AppColor.fonts.danger;
      default:
        return AppColor.fonts.warning;
    }
  }

  IconData get badgeIcon {
    switch (badgeColor) {
      case 'GREEN':
        return LucideIcons.zap;
      case 'RED':
        return LucideIcons.triangle_exclamation_point;
      default:
        return LucideIcons.gauge;
    }
  }
}
