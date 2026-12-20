import 'dart:math' as math;
import 'package:app/features/biomechanics/models/bimodal_fusion_models.dart';

class Point3D {
  final double x;
  final double y;
  final double z;

  const Point3D(this.x, this.y, this.z);

  Point3D operator -(Point3D other) =>
      Point3D(x - other.x, y - other.y, z - other.z);

  double get norm => math.sqrt(x * x + y * y + z * z);

  double dot(Point3D other) => x * other.x + y * other.y + z * other.z;
}

/// Low-pass adaptive One-Euro Filter for jitter-free skeletal landmark smoothing.
class OneEuroFilter {
  final double minCutoff;
  final double beta;
  final double dCutoff;

  bool _initialized = false;
  double _prevX = 0.0;
  double _prevDx = 0.0;
  double _prevTimestampSec = 0.0;

  OneEuroFilter({
    this.minCutoff = 1.2,
    this.beta = 0.03,
    this.dCutoff = 1.0,
  });

  double _alpha(double cutoff, double dt) {
    final tau = 1.0 / (2.0 * math.pi * cutoff);
    return 1.0 / (1.0 + tau / dt);
  }

  double filter(double x, double timestampSec) {
    if (!_initialized) {
      _initialized = true;
      _prevX = x;
      _prevDx = 0.0;
      _prevTimestampSec = timestampSec;
      return x;
    }

    final dt = math.max(1e-3, timestampSec - _prevTimestampSec);
    _prevTimestampSec = timestampSec;

    final dx = (x - _prevX) / dt;
    final aD = _alpha(dCutoff, dt);
    final smoothedDx = aD * dx + (1.0 - aD) * _prevDx;
    _prevDx = smoothedDx;

    final cutoff = minCutoff + beta * smoothedDx.abs();
    final a = _alpha(cutoff, dt);
    final filteredX = a * x + (1.0 - a) * _prevX;
    _prevX = filteredX;

    return filteredX;
  }

  void reset() {
    _initialized = false;
    _prevX = 0.0;
    _prevDx = 0.0;
    _prevTimestampSec = 0.0;
  }
}

class OneEuroFilter3D {
  final OneEuroFilter _fx;
  final OneEuroFilter _fy;
  final OneEuroFilter _fz;

  OneEuroFilter3D({
    double minCutoff = 1.2,
    double beta = 0.03,
  })  : _fx = OneEuroFilter(minCutoff: minCutoff, beta: beta),
        _fy = OneEuroFilter(minCutoff: minCutoff, beta: beta),
        _fz = OneEuroFilter(minCutoff: minCutoff, beta: beta);

  Point3D filter(Point3D raw, double timestampSec) {
    return Point3D(
      _fx.filter(raw.x, timestampSec),
      _fy.filter(raw.y, timestampSec),
      _fz.filter(raw.z, timestampSec),
    );
  }

  void reset() {
    _fx.reset();
    _fy.reset();
    _fz.reset();
  }
}

class SmoothedSquatPose {
  final Point3D leftShoulder;
  final Point3D rightShoulder;
  final Point3D leftHip;
  final Point3D rightHip;
  final Point3D leftKnee;
  final Point3D rightKnee;
  final Point3D leftAnkle;
  final Point3D rightAnkle;

  const SmoothedSquatPose({
    required this.leftShoulder,
    required this.rightShoulder,
    required this.leftHip,
    required this.rightHip,
    required this.leftKnee,
    required this.rightKnee,
    required this.leftAnkle,
    required this.rightAnkle,
  });
}

enum _SquatPhase { standing, descending, ascending }

class SquatFrameSnapshot {
  final SmoothedSquatPose pose;
  final int repsCompleted;
  final double leftKneeFlexionDeg;
  final double rightKneeFlexionDeg;
  final double leftKneeValgusDeg;
  final double rightKneeValgusDeg;
  final double hipLateralShiftPct;
  final double trunkLeanDeg;
  final bool isCompleted;

  const SquatFrameSnapshot({
    required this.pose,
    required this.repsCompleted,
    required this.leftKneeFlexionDeg,
    required this.rightKneeFlexionDeg,
    required this.leftKneeValgusDeg,
    required this.rightKneeValgusDeg,
    required this.hipLateralShiftPct,
    required this.trunkLeanDeg,
    required this.isCompleted,
  });
}

class _RepPeakSample {
  double minKneeFlexionDeg = 180.0;
  double leftFlexionAtPeak = 180.0;
  double rightFlexionAtPeak = 180.0;
  double leftValgusAtPeak = 0.0;
  double rightValgusAtPeak = 0.0;
  double hipShiftAtPeak = 0.0;
  double trunkLeanAtPeak = 0.0;
  double maxHipY = -1e9;
}

/// Real-time 3D squat kinematic analyzer with One-Euro smoothing,
/// mid-hip trajectory rep segmentation, and biomechanical asymmetry extraction.
class SquatKinematicAnalyzer {
  static const int targetReps = 5;

  final Map<int, OneEuroFilter3D> _filters = <int, OneEuroFilter3D>{
    11: OneEuroFilter3D(), // Left Shoulder
    12: OneEuroFilter3D(), // Right Shoulder
    23: OneEuroFilter3D(), // Left Hip
    24: OneEuroFilter3D(), // Right Hip
    25: OneEuroFilter3D(), // Left Knee
    26: OneEuroFilter3D(), // Right Knee
    27: OneEuroFilter3D(), // Left Ankle
    28: OneEuroFilter3D(), // Right Ankle
  };

  _SquatPhase _phase = _SquatPhase.standing;
  int _repsCompleted = 0;
  double? _standingHipY;
  _RepPeakSample _currentPeak = _RepPeakSample();
  final List<_RepPeakSample> _completedRepPeaks = <_RepPeakSample>[];

  int get repsCompleted => _repsCompleted;
  bool get isComplete => _repsCompleted >= targetReps;

  void reset() {
    for (final f in _filters.values) {
      f.reset();
    }
    _phase = _SquatPhase.standing;
    _repsCompleted = 0;
    _standingHipY = null;
    _currentPeak = _RepPeakSample();
    _completedRepPeaks.clear();
  }

  /// Processes a single frame of raw 3D landmarks (keys: 11, 12, 23, 24, 25, 26, 27, 28).
  SquatFrameSnapshot processLandmarks({
    required Map<int, Point3D> rawLandmarks,
    required double timestampSec,
  }) {
    final lShoulder = _filters[11]!.filter(rawLandmarks[11]!, timestampSec);
    final rShoulder = _filters[12]!.filter(rawLandmarks[12]!, timestampSec);
    final lHip = _filters[23]!.filter(rawLandmarks[23]!, timestampSec);
    final rHip = _filters[24]!.filter(rawLandmarks[24]!, timestampSec);
    final lKnee = _filters[25]!.filter(rawLandmarks[25]!, timestampSec);
    final rKnee = _filters[26]!.filter(rawLandmarks[26]!, timestampSec);
    final lAnkle = _filters[27]!.filter(rawLandmarks[27]!, timestampSec);
    final rAnkle = _filters[28]!.filter(rawLandmarks[28]!, timestampSec);

    final pose = SmoothedSquatPose(
      leftShoulder: lShoulder,
      rightShoulder: rShoulder,
      leftHip: lHip,
      rightHip: rHip,
      leftKnee: lKnee,
      rightKnee: rKnee,
      leftAnkle: lAnkle,
      rightAnkle: rAnkle,
    );

    // 1. 3D Knee Flexion Angle via dot product of Hip->Knee and Ankle->Knee
    final leftKneeAngle = compute3DJointAngleDeg(lHip, lKnee, lAnkle);
    final rightKneeAngle = compute3DJointAngleDeg(rHip, rKnee, rAnkle);
    final avgKneeAngle = (leftKneeAngle + rightKneeAngle) / 2.0;

    // 2. Frontal Plane Projection Angle (Dynamic Knee Valgus / FPPA)
    final leftValgus = computeFrontalValgusDeg(
      hip: lHip,
      knee: lKnee,
      ankle: lAnkle,
      isLeftSide: true,
    );
    final rightValgus = computeFrontalValgusDeg(
      hip: rHip,
      knee: rKnee,
      ankle: rAnkle,
      isLeftSide: false,
    );

    // 3. Hip Lateral Shift (%) normalized by pelvic width |x23 - x24|
    final midHipX = (lHip.x + rHip.x) / 2.0;
    final midAnkleX = (lAnkle.x + rAnkle.x) / 2.0;
    final pelvicWidth = math.max(1e-3, (lHip.x - rHip.x).abs());
    final hipShiftPct =
        (((midHipX - midAnkleX).abs() / pelvicWidth) * 100.0).clamp(0.0, 100.0);

    // 4. Trunk Lean Angle (deg) relative to vertical axis
    final midShoulder = Point3D(
      (lShoulder.x + rShoulder.x) / 2.0,
      (lShoulder.y + rShoulder.y) / 2.0,
      (lShoulder.z + rShoulder.z) / 2.0,
    );
    final midHip = Point3D(
      midHipX,
      (lHip.y + rHip.y) / 2.0,
      (lHip.z + rHip.z) / 2.0,
    );
    final trunkLeanDeg = computeTrunkLeanDeg(midHip, midShoulder);

    // 5. Rep segmentation via mid-hip vertical trajectory y_hip(t) + knee flexion
    final hipY = midHip.y;
    final bodyScale = math.max(1e-3, (midHip.y - midShoulder.y).abs());
    _standingHipY ??= hipY;

    if (!isComplete) {
      if (_phase == _SquatPhase.standing) {
        // Slowly adapt standing baseline while upright
        if (avgKneeAngle > 155.0) {
          _standingHipY = 0.9 * _standingHipY! + 0.1 * hipY;
        }
        final hipDrop = hipY - _standingHipY!;
        if (avgKneeAngle < 142.0 || hipDrop > bodyScale * 0.18) {
          _phase = _SquatPhase.descending;
          _currentPeak = _RepPeakSample()
            ..minKneeFlexionDeg = avgKneeAngle
            ..leftFlexionAtPeak = leftKneeAngle
            ..rightFlexionAtPeak = rightKneeAngle
            ..leftValgusAtPeak = leftValgus
            ..rightValgusAtPeak = rightValgus
            ..hipShiftAtPeak = hipShiftPct
            ..trunkLeanAtPeak = trunkLeanDeg
            ..maxHipY = hipY;
        }
      } else if (_phase == _SquatPhase.descending) {
        // Track peak eccentric depth (lowest hip / smallest knee angle)
        if (hipY >= _currentPeak.maxHipY ||
            avgKneeAngle <= _currentPeak.minKneeFlexionDeg) {
          _currentPeak
            ..maxHipY = math.max(_currentPeak.maxHipY, hipY)
            ..minKneeFlexionDeg =
                math.min(_currentPeak.minKneeFlexionDeg, avgKneeAngle)
            ..leftFlexionAtPeak = leftKneeAngle
            ..rightFlexionAtPeak = rightKneeAngle
            ..leftValgusAtPeak = leftValgus
            ..rightValgusAtPeak = rightValgus
            ..hipShiftAtPeak = hipShiftPct
            ..trunkLeanAtPeak = trunkLeanDeg;
        } else if (hipY < _currentPeak.maxHipY - bodyScale * 0.08 &&
            avgKneeAngle > _currentPeak.minKneeFlexionDeg + 8.0) {
          _phase = _SquatPhase.ascending;
        }
      } else if (_phase == _SquatPhase.ascending) {
        final hipDrop = hipY - _standingHipY!;
        if (avgKneeAngle >= 152.0 || hipDrop < bodyScale * 0.10) {
          if (_currentPeak.minKneeFlexionDeg < 135.0) {
            _completedRepPeaks.add(_currentPeak);
            _repsCompleted = _completedRepPeaks.length;
          }
          _phase = _SquatPhase.standing;
        }
      }
    }

    return SquatFrameSnapshot(
      pose: pose,
      repsCompleted: _repsCompleted,
      leftKneeFlexionDeg: leftKneeAngle,
      rightKneeFlexionDeg: rightKneeAngle,
      leftKneeValgusDeg: leftValgus,
      rightKneeValgusDeg: rightValgus,
      hipLateralShiftPct: hipShiftPct,
      trunkLeanDeg: trunkLeanDeg,
      isCompleted: isComplete,
    );
  }

  /// Aggregates peak-depth metrics across the completed 5 repetitions.
  KinematicMetrics buildAggregatedMetrics() {
    if (_completedRepPeaks.isEmpty) {
      return const KinematicMetrics(
        bilateralAsymmetryIndexAsi: 0.0,
        leftKneeValgusDeg: 0.0,
        rightKneeValgusDeg: 0.0,
        hipLateralShiftPct: 0.0,
        trunkLeanDeg: 0.0,
      );
    }

    final n = _completedRepPeaks.length.toDouble();
    double sumLeftFlex = 0.0;
    double sumRightFlex = 0.0;
    double sumLeftValgus = 0.0;
    double sumRightValgus = 0.0;
    double sumHipShift = 0.0;
    double sumTrunkLean = 0.0;

    for (final p in _completedRepPeaks) {
      sumLeftFlex += p.leftFlexionAtPeak;
      sumRightFlex += p.rightFlexionAtPeak;
      sumLeftValgus += p.leftValgusAtPeak;
      sumRightValgus += p.rightValgusAtPeak;
      sumHipShift += p.hipShiftAtPeak;
      sumTrunkLean += p.trunkLeanAtPeak;
    }

    final meanLeftFlex = sumLeftFlex / n;
    final meanRightFlex = sumRightFlex / n;
    final meanLeftValgus = sumLeftValgus / n;
    final meanRightValgus = sumRightValgus / n;
    final meanHipShift = sumHipShift / n;
    final meanTrunkLean = sumTrunkLean / n;

    // ASI = |X_Left - X_Right| / max(X_Left, X_Right) * 100%
    final flexAsym = computeAsymmetryPct(meanLeftFlex, meanRightFlex);
    final valgusAsym =
        (meanLeftValgus > 2.0 || meanRightValgus > 2.0)
            ? computeAsymmetryPct(
                meanLeftValgus + 5.0,
                meanRightValgus + 5.0,
              )
            : 0.0;
    final compositeAsi = (0.55 * flexAsym + 0.45 * valgusAsym).clamp(0.0, 100.0);

    return KinematicMetrics(
      bilateralAsymmetryIndexAsi: compositeAsi,
      leftKneeValgusDeg: meanLeftValgus,
      rightKneeValgusDeg: meanRightValgus,
      hipLateralShiftPct: meanHipShift,
      trunkLeanDeg: meanTrunkLean,
    );
  }

  /// Computes 3D angle (degrees) at vertex [b] between vectors (a - b) and (c - b).
  static double compute3DJointAngleDeg(Point3D a, Point3D b, Point3D c) {
    final u = a - b;
    final v = c - b;
    final denom = u.norm * v.norm;
    if (denom < 1e-6) return 180.0;
    final cosTheta = (u.dot(v) / denom).clamp(-1.0, 1.0);
    return math.acos(cosTheta) * (180.0 / math.pi);
  }

  /// Computes Frontal Plane Projection Angle (medial knee valgus in degrees).
  static double computeFrontalValgusDeg({
    required Point3D hip,
    required Point3D knee,
    required Point3D ankle,
    required bool isLeftSide,
  }) {
    final ux = hip.x - knee.x;
    final uy = hip.y - knee.y;
    final vx = ankle.x - knee.x;
    final vy = ankle.y - knee.y;

    final uNorm = math.sqrt(ux * ux + uy * uy);
    final vNorm = math.sqrt(vx * vx + vy * vy);
    if (uNorm < 1e-5 || vNorm < 1e-5) return 0.0;

    final cosTheta = ((ux * vx + uy * vy) / (uNorm * vNorm)).clamp(-1.0, 1.0);
    final frontalAngle = math.acos(cosTheta) * (180.0 / math.pi);
    final deviation = (180.0 - frontalAngle).abs();

    // Check medial inward direction relative to Hip-Ankle line
    final midLineX = (hip.x + ankle.x) / 2.0;
    final medialShift = isLeftSide ? (midLineX - knee.x) : (knee.x - midLineX);
    if (medialShift <= 0.0) {
      return (deviation * 0.25).clamp(0.0, 45.0);
    }
    return deviation.clamp(0.0, 45.0);
  }

  static double computeTrunkLeanDeg(Point3D midHip, Point3D midShoulder) {
    final dx = (midShoulder.x - midHip.x).abs();
    final dy = (midHip.y - midShoulder.y).abs();
    if (dy < 1e-5) return 0.0;
    return (math.atan2(dx, dy) * (180.0 / math.pi)).clamp(0.0, 85.0);
  }

  static double computeAsymmetryPct(double leftVal, double rightVal) {
    final maxVal = math.max(leftVal.abs(), rightVal.abs());
    if (maxVal < 1e-5) return 0.0;
    return ((leftVal - rightVal).abs() / maxVal) * 100.0;
  }
}

/// Generates realistic 5-rep squat landmark streams when camera hardware
/// or ML Kit is unavailable (e.g., Web preview or Desktop).
class SquatSimulationGenerator {
  static Map<int, Point3D> sampleFrame(double elapsedSec, {bool fatigued = false}) {
    // 1 rep every 2.2 seconds
    const double repPeriod = 2.2;
    final double phase = (elapsedSec % repPeriod) / repPeriod;
    // Smooth squat depth curve 0.0 (standing) -> 1.0 (bottom) -> 0.0
    final double depth = 0.5 - 0.5 * math.cos(2 * math.pi * phase);

    final double hipDrop = 0.19 * depth;
    final double valgusOffset = fatigued ? (0.045 * depth) : (0.012 * depth);
    final double shiftX = fatigued ? (0.032 * depth) : (0.006 * depth);
    final double trunkShift = 0.08 * depth;

    return <int, Point3D>{
      11: Point3D(0.60 + shiftX - trunkShift * 0.2, 0.24 + hipDrop * 0.85, 0.0),
      12: Point3D(0.40 + shiftX - trunkShift * 0.2, 0.24 + hipDrop * 0.85, 0.0),
      23: Point3D(0.57 + shiftX, 0.50 + hipDrop, 0.0),
      24: Point3D(0.43 + shiftX, 0.50 + hipDrop, 0.0),
      25: Point3D(0.59 - valgusOffset, 0.72 + hipDrop * 0.2, -0.14 * depth),
      26: Point3D(0.41 + valgusOffset * 0.35, 0.72 + hipDrop * 0.2, -0.12 * depth),
      27: const Point3D(0.60, 0.92, 0.0),
      28: const Point3D(0.40, 0.92, 0.0),
    };
  }
}
