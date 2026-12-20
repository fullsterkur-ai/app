import 'dart:async';
import 'dart:typed_data';

import 'package:app/core/constants/theme/colors.dart';
import 'package:app/features/biomechanics/models/bimodal_fusion_models.dart';
import 'package:app/features/biomechanics/services/squat_kinematic_analyzer.dart';
import 'package:app/features/biomechanics/widgets/pose_overlay_painter.dart';
import 'package:app/presentation/widgets/buttons.dart';
import 'package:app/presentation/widgets/container.dart';
import 'package:app/presentation/widgets/heading.dart';
import 'package:app/presentation/widgets/loading.dart';
import 'package:app/services/fatigue_api_service.dart';
import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:google_mlkit_pose_detection/google_mlkit_pose_detection.dart';

class SquatScannerScreen extends StatefulWidget {
  final double rmssdMs;
  final double? heartRateBpm;
  final String autonomicTier;
  final String autonomicScanId;
  final FatigueApiService apiService;
  final ValueChanged<BimodalFusionResult> onFusionComplete;
  final VoidCallback onCancel;

  const SquatScannerScreen({
    super.key,
    required this.rmssdMs,
    this.heartRateBpm,
    required this.autonomicTier,
    required this.autonomicScanId,
    required this.apiService,
    required this.onFusionComplete,
    required this.onCancel,
  });

  @override
  State<SquatScannerScreen> createState() => _SquatScannerScreenState();
}

class _SquatScannerScreenState extends State<SquatScannerScreen> {
  final SquatKinematicAnalyzer _analyzer = SquatKinematicAnalyzer();

  CameraController? _cameraController;
  PoseDetector? _poseDetector;
  bool _isProcessingFrame = false;
  bool _isScanning = false;
  bool _isSubmitting = false;
  bool _isSimulationMode = false;
  bool _useFrontCamera = true;

  Timer? _simTimer;
  int _simStartMs = 0;

  int _soreness = 2;
  SquatFrameSnapshot? _latestSnapshot;
  String? _errorMessage;
  String _guidance =
      'Stand 2m back in full view, select soreness, then start 5 squats';

  @override
  void initState() {
    super.initState();
    _initPoseAndCamera();
  }

  @override
  void dispose() {
    _simTimer?.cancel();
    _disposeCameraAndDetector();
    super.dispose();
  }

  Future<void> _disposeCameraAndDetector() async {
    final cam = _cameraController;
    _cameraController = null;
    if (cam != null) {
      try {
        if (cam.value.isStreamingImages) {
          await cam.stopImageStream();
        }
      } catch (e) {
        debugPrint('Squat stopImageStream error: $e');
      }
      try {
        await cam.dispose();
      } catch (e) {
        debugPrint('Squat camera dispose error: $e');
      }
    }

    final detector = _poseDetector;
    _poseDetector = null;
    if (detector != null) {
      try {
        await detector.close();
      } catch (e) {
        debugPrint('PoseDetector close error: $e');
      }
    }
  }

  Future<void> _initPoseAndCamera() async {
    if (kIsWeb) {
      if (!mounted) return;
      setState(() {
        _isSimulationMode = true;
        _guidance = 'Web preview mode: simulated 3D pose landmarks ready.';
      });
      return;
    }

    try {
      _poseDetector = PoseDetector(
        options: PoseDetectorOptions(
          mode: PoseDetectionMode.stream,
          model: PoseDetectionModel.accurate,
        ),
      );

      final cameras = await availableCameras();
      if (cameras.isEmpty) {
        if (!mounted) return;
        setState(() {
          _isSimulationMode = true;
          _guidance = 'No camera detected. Simulation mode ready.';
        });
        return;
      }

      final selected = cameras.firstWhere(
        (c) => c.lensDirection == CameraLensDirection.front,
        orElse: () => cameras.first,
      );
      _useFrontCamera = selected.lensDirection == CameraLensDirection.front;

      final controller = CameraController(
        selected,
        ResolutionPreset.medium,
        enableAudio: false,
        imageFormatGroup: ImageFormatGroup.nv21,
      );
      await controller.initialize();
      if (!mounted) {
        await controller.dispose();
        return;
      }
      setState(() {
        _cameraController = controller;
      });
    } catch (e) {
      debugPrint('Squat camera init error: $e');
      if (!mounted) return;
      setState(() {
        _isSimulationMode = true;
        _guidance = 'Camera unavailable. Simulation mode ready.';
      });
    }
  }

  Future<void> _startScan() async {
    _analyzer.reset();
    setState(() {
      _errorMessage = null;
      _latestSnapshot = null;
      _isScanning = true;
      _guidance = 'Perform 5 bodyweight squats at natural tempo...';
    });

    if (_isSimulationMode || _cameraController == null) {
      _startSimulation();
      return;
    }

    try {
      await _cameraController!.startImageStream(_onCameraFrame);
    } catch (e) {
      setState(() {
        _errorMessage = 'Failed to start pose stream: $e';
        _isScanning = false;
      });
    }
  }

  void _startSimulation() {
    _simTimer?.cancel();
    _simStartMs = DateTime.now().millisecondsSinceEpoch;
    final simulateFatigued = widget.autonomicTier.toUpperCase() == 'RED';

    _simTimer = Timer.periodic(const Duration(milliseconds: 33), (timer) {
      if (!mounted || !_isScanning) {
        timer.cancel();
        return;
      }
      final elapsedSec =
          (DateTime.now().millisecondsSinceEpoch - _simStartMs) / 1000.0;
      final raw = SquatSimulationGenerator.sampleFrame(
        elapsedSec,
        fatigued: simulateFatigued,
      );
      final snap = _analyzer.processLandmarks(
        rawLandmarks: raw,
        timestampSec: elapsedSec,
      );

      setState(() {
        _latestSnapshot = snap;
        _guidance = snap.isCompleted
            ? '5 reps captured! Computing bimodal fusion...'
            : 'Squat Rep ${snap.repsCompleted} / ${SquatKinematicAnalyzer.targetReps}';
      });

      if (snap.isCompleted) {
        timer.cancel();
        _completeAndSubmit();
      }
    });
  }

  Future<void> _onCameraFrame(CameraImage image) async {
    if (!_isScanning || _isProcessingFrame || _poseDetector == null) return;
    _isProcessingFrame = true;

    try {
      final inputImage = _toInputImage(image);
      if (inputImage == null) return;

      final poses = await _poseDetector!.processImage(inputImage);
      if (!mounted || !_isScanning || poses.isEmpty) return;

      final pose = poses.first;
      final imgW = image.width.toDouble();
      final imgH = image.height.toDouble();
      final requiredTypes = <PoseLandmarkType>[
        PoseLandmarkType.leftShoulder,
        PoseLandmarkType.rightShoulder,
        PoseLandmarkType.leftHip,
        PoseLandmarkType.rightHip,
        PoseLandmarkType.leftKnee,
        PoseLandmarkType.rightKnee,
        PoseLandmarkType.leftAnkle,
        PoseLandmarkType.rightAnkle,
      ];

      for (final t in requiredTypes) {
        if (!pose.landmarks.containsKey(t)) return;
      }

      Point3D toNorm(PoseLandmark lm) => Point3D(
        (lm.x / imgW).clamp(0.0, 1.0),
        (lm.y / imgH).clamp(0.0, 1.0),
        lm.z / imgW,
      );

      final rawLandmarks = <int, Point3D>{
        11: toNorm(pose.landmarks[PoseLandmarkType.leftShoulder]!),
        12: toNorm(pose.landmarks[PoseLandmarkType.rightShoulder]!),
        23: toNorm(pose.landmarks[PoseLandmarkType.leftHip]!),
        24: toNorm(pose.landmarks[PoseLandmarkType.rightHip]!),
        25: toNorm(pose.landmarks[PoseLandmarkType.leftKnee]!),
        26: toNorm(pose.landmarks[PoseLandmarkType.rightKnee]!),
        27: toNorm(pose.landmarks[PoseLandmarkType.leftAnkle]!),
        28: toNorm(pose.landmarks[PoseLandmarkType.rightAnkle]!),
      };

      final timestampSec = DateTime.now().millisecondsSinceEpoch / 1000.0;
      final snap = _analyzer.processLandmarks(
        rawLandmarks: rawLandmarks,
        timestampSec: timestampSec,
      );

      if (!mounted) return;
      setState(() {
        _latestSnapshot = snap;
        _guidance = snap.isCompleted
            ? '5 reps captured! Submitting bimodal fusion...'
            : 'Squat Rep ${snap.repsCompleted} / ${SquatKinematicAnalyzer.targetReps}';
      });

      if (snap.isCompleted) {
        await _completeAndSubmit();
      }
    } catch (e) {
      debugPrint('Pose frame processing error: $e');
    } finally {
      _isProcessingFrame = false;
    }
  }

  InputImage? _toInputImage(CameraImage image) {
    final cam = _cameraController;
    if (cam == null) return null;

    final rotation = InputImageRotationValue.fromRawValue(
      cam.description.sensorOrientation,
    );
    if (rotation == null) return null;

    final format = InputImageFormatValue.fromRawValue(image.format.raw);
    if (format == null) return null;

    final bytesBuilder = BytesBuilder(copy: false);
    for (final plane in image.planes) {
      bytesBuilder.add(plane.bytes);
    }

    return InputImage.fromBytes(
      bytes: bytesBuilder.toBytes(),
      metadata: InputImageMetadata(
        size: Size(image.width.toDouble(), image.height.toDouble()),
        rotation: rotation,
        format: format,
        bytesPerRow: image.planes.first.bytesPerRow,
      ),
    );
  }

  Future<void> _completeAndSubmit() async {
    if (_isSubmitting) return;
    _simTimer?.cancel();

    setState(() {
      _isScanning = false;
      _isSubmitting = true;
    });

    try {
      if (_cameraController != null &&
          _cameraController!.value.isStreamingImages) {
        await _cameraController!.stopImageStream();
      }
    } catch (e) {
      debugPrint('Stop stream error: $e');
    }

    try {
      final metrics = _analyzer.buildAggregatedMetrics();
      final req = BimodalFusionRequest(
        userId: 'athlete_primary',
        autonomicScanId: widget.autonomicScanId,
        rmssdMs: widget.rmssdMs,
        autonomicTier: widget.autonomicTier,
        repsCompleted: _analyzer.repsCompleted,
        kinematicMetrics: metrics,
        subjectiveSoreness1To5: _soreness,
      );

      final result = await widget.apiService.submitBimodalFusion(req);
      if (!mounted) return;
      widget.onFusionComplete(result);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = e.message;
        _isSubmitting = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = 'Bimodal fusion failed: $e';
        _isSubmitting = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final reps = _latestSnapshot?.repsCompleted ?? _analyzer.repsCompleted;
    final leftValgus = _latestSnapshot?.leftKneeValgusDeg ?? 0.0;
    final rightValgus = _latestSnapshot?.rightKneeValgusDeg ?? 0.0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 14,
      children: <Widget>[
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: <Widget>[
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  SecondaryHeading(text: 'Joint Asymmetry Scan'),
                  Text(
                    'Subsystem 2 • 5-Rep Bodyweight Squat',
                    style: TextStyle(
                      fontSize: 12,
                      color: AppColor.fonts.secondary,
                    ),
                  ),
                ],
              ),
            ),
            DecoratedBox(
              decoration: BoxDecoration(
                color: AppColor.primary.withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: AppColor.primary.withValues(alpha: 0.5),
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                child: Text(
                  'Rep $reps / ${SquatKinematicAnalyzer.targetReps}',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppColor.fonts.primary,
                  ),
                ),
              ),
            ),
          ],
        ),

        if (widget.heartRateBpm != null)
          DecoratedBox(
            decoration: BoxDecoration(
              color:
                  (widget.autonomicTier.toUpperCase() == 'RED'
                          ? AppColor.danger
                          : AppColor.warning)
                      .withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(6),
              border: Border.all(
                color:
                    (widget.autonomicTier.toUpperCase() == 'RED'
                            ? AppColor.danger
                            : AppColor.warning)
                        .withValues(alpha: 0.55),
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                spacing: 10,
                children: <Widget>[
                  Icon(
                    LucideIcons.heart_pulse,
                    size: 18,
                    color: widget.autonomicTier.toUpperCase() == 'RED'
                        ? AppColor.danger
                        : AppColor.warning,
                  ),
                  Expanded(
                    child: Text(
                      'Subsystem 1: ${widget.autonomicTier.toUpperCase()} '
                      '(${widget.heartRateBpm!.toStringAsFixed(1)} BPM • '
                      'rMSSD ${widget.rmssdMs.toStringAsFixed(1)} ms). '
                      'Complete 5 squats to check joint asymmetry.',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColor.fonts.primary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

        if (_errorMessage != null)
          DecoratedBox(
            decoration: BoxDecoration(
              color: AppColor.danger.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: AppColor.danger.withValues(alpha: 0.5)),
            ),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Text(
                _errorMessage!,
                style: TextStyle(fontSize: 13, color: AppColor.fonts.danger),
              ),
            ),
          ),

        // Guidance Banner
        AppContainer(
          child: Row(
            spacing: 10,
            children: <Widget>[
              const Icon(
                LucideIcons.activity,
                size: 18,
                color: AppColor.primary,
              ),
              Expanded(
                child: Text(
                  _guidance,
                  style: TextStyle(fontSize: 13, color: AppColor.fonts.primary),
                ),
              ),
            ],
          ),
        ),

        // Camera Preview + Pose Skeleton Overlay
        AppContainer(
          child: SizedBox(
            height: 290,
            width: double.infinity,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: DecoratedBox(
                decoration: const BoxDecoration(color: AppColor.background),
                child: Stack(
                  fit: StackFit.expand,
                  children: <Widget>[
                    if (_cameraController != null &&
                        _cameraController!.value.isInitialized)
                      CameraPreview(_cameraController!)
                    else
                      Center(
                        child: Text(
                          _isSimulationMode
                              ? 'Simulated Pose Viewport'
                              : 'Initializing Camera...',
                          style: TextStyle(
                            fontSize: 12,
                            color: AppColor.fonts.secondary,
                          ),
                        ),
                      ),
                    CustomPaint(
                      painter: PoseOverlayPainter(
                        pose: _latestSnapshot?.pose,
                        leftValgusDeg: leftValgus,
                        rightValgusDeg: rightValgus,
                        mirrorHorizontally:
                            _useFrontCamera && !_isSimulationMode,
                      ),
                    ),
                    if (_isSubmitting)
                      DecoratedBox(
                        decoration: BoxDecoration(
                          color: AppColor.background.withValues(alpha: 0.8),
                        ),
                        child: Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            spacing: 10,
                            children: <Widget>[
                              CircularLoadingWidget(
                                radius: 16,
                                variant: CircularLoadingWidgetVariants.primary,
                              ),
                              Text(
                                'Running Bimodal Fusion...',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: AppColor.fonts.primary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),

        // Live Knee Valgus Readout
        Row(
          spacing: 12,
          children: <Widget>[
            Expanded(
              child: AppContainer(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 4,
                  children: <Widget>[
                    Text(
                      'LEFT KNEE VALGUS',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: AppColor.fonts.secondary,
                      ),
                    ),
                    Text(
                      '${leftValgus.toStringAsFixed(1)}°',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        color: leftValgus >= 15.0
                            ? AppColor.fonts.danger
                            : (leftValgus >= 10.0
                                  ? AppColor.fonts.warning
                                  : AppColor.fonts.success),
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
                  spacing: 4,
                  children: <Widget>[
                    Text(
                      'RIGHT KNEE VALGUS',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: AppColor.fonts.secondary,
                      ),
                    ),
                    Text(
                      '${rightValgus.toStringAsFixed(1)}°',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        color: rightValgus >= 15.0
                            ? AppColor.fonts.danger
                            : (rightValgus >= 10.0
                                  ? AppColor.fonts.warning
                                  : AppColor.fonts.success),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),

        // Subjective Soreness (1-5)
        AppContainer(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 8,
            children: <Widget>[
              Text(
                'SUBJECTIVE MUSCLE SORENESS (1 = FRESH, 5 = SEVERE)',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  color: AppColor.fonts.secondary,
                ),
              ),
              Row(
                spacing: 8,
                children: List<Widget>.generate(5, (index) {
                  final val = index + 1;
                  final selected = _soreness == val;
                  return Expanded(
                    child: GestureDetector(
                      onTap: _isScanning
                          ? null
                          : () => setState(() => _soreness = val),
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: selected
                              ? AppColor.primary
                              : AppColor.background,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: selected
                                ? AppColor.primary
                                : AppColor.fonts.secondary.withValues(
                                    alpha: 0.3,
                                  ),
                          ),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          child: Text(
                            '$val',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              color: AppColor.fonts.primary,
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                }),
              ),
            ],
          ),
        ),

        if (!_isScanning && !_isSubmitting)
          Button(
            text: 'Start 5-Rep Squat Scan',
            variant: ButtonVariant.primary,
            onTap: _startScan,
          ),
        Button(
          text: _isScanning ? 'Cancel Squat Scan' : 'Back to Autonomic Scan',
          variant: ButtonVariant.danger_secondary,
          onTap: widget.onCancel,
        ),
      ],
    );
  }
}
