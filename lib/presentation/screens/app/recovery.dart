import 'dart:async';
import 'dart:math' as math;
import 'package:app/core/constants/theme/colors.dart';
import 'package:app/core/constants/theme/fonts.dart';
import 'package:app/features/biomechanics/models/bimodal_fusion_models.dart';
import 'package:app/features/biomechanics/screens/bimodal_result_screen.dart';
import 'package:app/features/biomechanics/screens/squat_scanner_screen.dart';
import 'package:app/models/recovery_result.dart';
import 'package:app/presentation/widgets/buttons.dart';
import 'package:app/presentation/widgets/container.dart';
import 'package:app/presentation/widgets/heading.dart';
import 'package:app/presentation/widgets/inputs/base.dart';
import 'package:app/presentation/widgets/inputs/text_input.dart';
import 'package:app/presentation/widgets/loading.dart';
import 'package:app/presentation/widgets/pulse_waveform_painter.dart';
import 'package:app/services/fatigue_api_service.dart';
import 'package:app/utils/notifications.dart';
import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:toastification/toastification.dart';

enum ScannerState {
  idle,
  fingerDetecting,
  measuring,
  analyzing,
  resultsView,
  squatScanning,
  bimodalResultsView,
}

class RecoveryScreen extends StatefulWidget {
  const RecoveryScreen({super.key});

  @override
  State<RecoveryScreen> createState() => _RecoveryScreenState();
}

class _RecoveryScreenState extends State<RecoveryScreen>
    with SingleTickerProviderStateMixin {
  ScannerState _state = ScannerState.idle;

  CameraController? _cameraController;
  final List<double> _rawSignals = <double>[];
  final List<double> _timestampsMs = <double>[];
  final List<double> _displayWaveformBuffer = <double>[];

  static const int _targetDurationSec = 30;
  int _secondsRemaining = _targetDurationSec;
  Timer? _countdownTimer;
  int _lastFrameTimestampMs = 0;

  bool _isFingerCoveringLens = false;
  bool _isPausedDueToFingerLoss = false;
  int _consecutiveValidFrames = 0;
  int _contactLostFrames = 0;
  double _accumulatedValidMs = 0.0;
  String _guidanceMessage =
      'Position index finger gently over rear camera & flash';

  late final AnimationController _animController;
  final FatigueApiService _apiService = FatigueApiService();
  late final TextEditingController _hostController;
  late final TextEditingController _jointHostController;
  bool _showHostSettings = false;

  RecoveryResult? _analysisResult;
  BimodalFusionResult? _bimodalResult;
  String? _errorMessage;

  bool _isSimulationMode = false;
  Timer? _simulationTimer;

  @override
  void initState() {
    super.initState();
    _hostController = TextEditingController(text: _apiService.baseUrl);
    _jointHostController =
        TextEditingController(text: _apiService.jointAnalysisBaseUrl);
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat();

    _initializeCamera();
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    _simulationTimer?.cancel();
    _animController.dispose();
    _hostController.dispose();
    _jointHostController.dispose();
    _disposeCamera();
    super.dispose();
  }

  Future<void> _disposeCamera() async {
    final controller = _cameraController;
    _cameraController = null;
    if (controller != null) {
      try {
        if (controller.value.isStreamingImages) {
          await controller.stopImageStream();
        }
      } catch (e) {
        debugPrint('Camera stopImageStream error: $e');
      }
      try {
        await controller.dispose();
      } catch (e) {
        debugPrint('Camera dispose error: $e');
      }
    }
  }

  Future<void> _initializeCamera() async {
    if (kIsWeb) {
      if (!mounted) return;
      setState(() {
        _isSimulationMode = true;
        _guidanceMessage =
            'Web preview detected. Physiological simulation mode ready.';
      });
      return;
    }

    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) {
        if (!mounted) return;
        setState(() {
          _isSimulationMode = true;
          _guidanceMessage =
              'No camera hardware found. Simulation mode activated.';
        });
        return;
      }

      final rearCamera = cameras.firstWhere(
        (cam) => cam.lensDirection == CameraLensDirection.back,
        orElse: () => cameras.first,
      );

      final controller = CameraController(
        rearCamera,
        ResolutionPreset.low,
        enableAudio: false,
        imageFormatGroup: ImageFormatGroup.yuv420,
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
      debugPrint('Camera init error: $e');
      if (!mounted) return;
      setState(() {
        _isSimulationMode = true;
        _guidanceMessage =
            'Camera unavailable. Switching to physiological simulation.';
      });
    }
  }

  Future<void> _startMeasurementFlow() async {
    setState(() {
      _errorMessage = null;
      _analysisResult = null;
      _rawSignals.clear();
      _timestampsMs.clear();
      _displayWaveformBuffer.clear();
      _secondsRemaining = _targetDurationSec;
      _isFingerCoveringLens = false;
      _isPausedDueToFingerLoss = false;
      _consecutiveValidFrames = 0;
      _contactLostFrames = 0;
      _accumulatedValidMs = 0.0;
      _state = ScannerState.fingerDetecting;
      _guidanceMessage =
          'Locking camera sensors & detecting fingertip pulse...';
    });

    if (_isSimulationMode || _cameraController == null) {
      _startSimulationScan();
      return;
    }

    try {
      await _cameraController!.setFlashMode(FlashMode.torch);

      try {
        await _cameraController!.setExposureMode(ExposureMode.locked);
      } catch (e) {
        debugPrint('Could not lock exposure: $e');
      }

      try {
        await _cameraController!.setFocusMode(FocusMode.locked);
      } catch (e) {
        debugPrint('Could not lock focus: $e');
      }

      _lastFrameTimestampMs = DateTime.now().millisecondsSinceEpoch;
      await _cameraController!.startImageStream(_processCameraFrame);
    } catch (e) {
      setState(() {
        _errorMessage = 'Hardware camera lock error: $e';
        _state = ScannerState.idle;
      });
    }
  }

  void _processCameraFrame(CameraImage image) {
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    if (nowMs - _lastFrameTimestampMs < 30) {
      return;
    }
    final frameDtMs =
        _lastFrameTimestampMs > 0 ? (nowMs - _lastFrameTimestampMs) : 33;
    _lastFrameTimestampMs = nowMs;

    final metrics = _extractFrameOpticalMetrics(image);
    final double luminance = metrics.luminance;
    final bool isFingerPresent = metrics.isFingerCovering;

    if (!mounted) return;

    if (_state == ScannerState.fingerDetecting) {
      if (isFingerPresent) {
        _consecutiveValidFrames++;
        if (_consecutiveValidFrames >= 20) {
          setState(() {
            _state = ScannerState.measuring;
            _isFingerCoveringLens = true;
            _isPausedDueToFingerLoss = false;
            _contactLostFrames = 0;
            _accumulatedValidMs = 0.0;
            _secondsRemaining = _targetDurationSec;
            _guidanceMessage =
                'Fingertip locked. Keep still for ${_targetDurationSec}s autonomic scan...';
          });
        } else {
          setState(() {
            _isFingerCoveringLens = true;
            _guidanceMessage =
                'Detecting pulse: hold finger steady... (${(_consecutiveValidFrames / 20 * 100).toInt()}%)';
          });
        }
      } else {
        _consecutiveValidFrames = 0;
        setState(() {
          _isFingerCoveringLens = false;
          _guidanceMessage =
              'Place index fingertip firmly covering both camera & flash';
        });
      }
    } else if (_state == ScannerState.measuring) {
      if (isFingerPresent) {
        _contactLostFrames = 0;
        final clampedDt = frameDtMs.clamp(15, 55);
        _accumulatedValidMs += clampedDt;

        final newSecondsRemaining =
            (_targetDurationSec - (_accumulatedValidMs / 1000.0))
                .ceil()
                .clamp(0, _targetDurationSec);

        setState(() {
          _isFingerCoveringLens = true;
          _isPausedDueToFingerLoss = false;
          _secondsRemaining = newSecondsRemaining;
          _guidanceMessage =
              'Capturing microvascular pulse wave... ($_secondsRemaining s)';

          _timestampsMs.add(_accumulatedValidMs);
          _rawSignals.add(luminance);

          _displayWaveformBuffer.add(luminance);
          if (_displayWaveformBuffer.length > 80) {
            _displayWaveformBuffer.removeAt(0);
          }
        });

        if ((_accumulatedValidMs >= (_targetDurationSec * 1000.0) ||
                _secondsRemaining <= 0) &&
            _state == ScannerState.measuring) {
          _concludeMeasurement();
        }
      } else {
        _contactLostFrames++;

        if (_contactLostFrames > 240) {
          _resetToIdle();
          setState(() {
            _errorMessage =
                'Scan cancelled: Fingertip was removed for over 8 seconds. Please keep your finger firmly covering the camera and flashlight throughout the test.';
          });
          return;
        }

        setState(() {
          _isFingerCoveringLens = false;
          _isPausedDueToFingerLoss = true;
          _guidanceMessage =
              'FINGERTIP CONTACT LOST! PAUSED - Press finger firmly on lens & flash to resume.';
        });
      }
    }
  }

  _OpticalMetrics _extractFrameOpticalMetrics(CameraImage image) {
    double totalY = 0.0;
    double totalY2 = 0.0;
    int sampleCount = 0;

    if (image.format.group == ImageFormatGroup.yuv420 &&
        image.planes.length >= 3) {
      final yPlane = image.planes[0];
      final uPlane = image.planes[1];
      final vPlane = image.planes[2];
      final bytesY = yPlane.bytes;
      final bytesU = uPlane.bytes;
      final bytesV = vPlane.bytes;

      const stepY = 16;
      for (int i = 0; i < bytesY.length; i += stepY) {
        final yVal = bytesY[i].toDouble();
        totalY += yVal;
        totalY2 += yVal * yVal;
        sampleCount++;
      }

      int totalU = 0;
      int totalV = 0;
      int chromaCount = 0;
      int redPassCount = 0;
      const stepChroma = 16;
      final minChromaLen = math.min(bytesU.length, bytesV.length);
      for (int i = 0; i < minChromaLen; i += stepChroma) {
        final uVal = bytesU[i];
        final vVal = bytesV[i];
        totalU += uVal;
        totalV += vVal;
        chromaCount++;
        if (vVal >= 165 && (vVal - uVal) >= 48) {
          redPassCount++;
        }
      }

      final meanY = sampleCount > 0 ? totalY / sampleCount : 0.0;
      final varianceY = sampleCount > 0
          ? math.max(0.0, (totalY2 / sampleCount) - (meanY * meanY))
          : 999.0;
      final stdY = math.sqrt(varianceY);
      final meanU = chromaCount > 0 ? totalU / chromaCount : 128.0;
      final meanV = chromaCount > 0 ? totalV / chromaCount : 128.0;
      final chromaDiff = meanV - meanU;
      final redCoverage = chromaCount > 0 ? redPassCount / chromaCount : 0.0;

      // Strict fingertip transillumination + full-lens spatial uniformity check
      final bool isFinger = (meanV >= 168.0) &&
          (meanU <= 116.0) &&
          (chromaDiff >= 52.0) &&
          (meanY >= 35.0 && meanY <= 240.0) &&
          (stdY <= 38.0) &&
          (redCoverage >= 0.85);

      return _OpticalMetrics(
        luminance: meanY,
        isFingerCovering: isFinger,
      );
    } else {
      final plane = image.planes[0];
      final bytes = plane.bytes;
      double totalR = 0.0;
      double totalG = 0.0;
      double totalG2 = 0.0;
      double totalB = 0.0;
      int redPassCount = 0;

      const step = 24;
      for (int i = 0; i < bytes.length - 3; i += step) {
        final b = bytes[i];
        final g = bytes[i + 1];
        final r = bytes[i + 2];
        totalR += r;
        totalG += g;
        totalG2 += g * g;
        totalB += b;
        sampleCount++;
        if (r >= 140 && r >= g * 1.5 && r >= b * 2.2) {
          redPassCount++;
        }
      }

      final meanR = sampleCount > 0 ? totalR / sampleCount : 0.0;
      final meanG = sampleCount > 0 ? totalG / sampleCount : 0.0;
      final meanB = sampleCount > 0 ? totalB / sampleCount : 0.0;
      final varianceG = sampleCount > 0
          ? math.max(0.0, (totalG2 / sampleCount) - (meanG * meanG))
          : 999.0;
      final stdG = math.sqrt(varianceG);
      final redCoverage = sampleCount > 0 ? redPassCount / sampleCount : 0.0;

      final luminance = (0.299 * meanR) + (0.587 * meanG) + (0.114 * meanB);
      final isFinger = (meanR >= 140.0) &&
          (meanR >= meanG * 1.5) &&
          (meanR >= meanB * 2.2) &&
          (meanB <= 90.0) &&
          (stdG <= 38.0) &&
          (redCoverage >= 0.85);

      return _OpticalMetrics(
        luminance: meanG > 0 ? meanG : luminance,
        isFingerCovering: isFinger,
      );
    }
  }

  void _startCountdownTimer() {
    _countdownTimer?.cancel();
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) return;
      setState(() {
        if (_secondsRemaining > 1) {
          _secondsRemaining--;
        } else {
          _secondsRemaining = 0;
          timer.cancel();
          _concludeMeasurement();
        }
      });
    });
  }

  Future<void> _concludeMeasurement() async {
    if (_state == ScannerState.analyzing) return;

    _countdownTimer?.cancel();
    _simulationTimer?.cancel();

    setState(() {
      _state = ScannerState.analyzing;
      _guidanceMessage =
          'Transmitting raw optical stream to SciPy DSP service...';
    });

    try {
      if (_cameraController != null &&
          _cameraController!.value.isStreamingImages) {
        await _cameraController!.stopImageStream();
        await _cameraController!.setFlashMode(FlashMode.off);
      }
    } catch (e) {
      debugPrint('Camera cleanup: $e');
    }

    if (_rawSignals.length < 360 || _timestampsMs.length < 360) {
      setState(() {
        _errorMessage =
            'Scan incomplete: Less than 12 seconds of stable pulse data was captured. Please hold your finger steadily over the camera and flashlight.';
        _state = ScannerState.idle;
      });
      return;
    }

    try {
      final result = await _apiService.analyzeFatigue(
        timestampsMs: _timestampsMs,
        rawSignals: _rawSignals,
      );

      if (!mounted) return;
      final tierUpper = result.recoveryTier.toUpperCase();
      final needsJointScan = tierUpper == 'YELLOW' || tierUpper == 'RED';

      if (needsJointScan) {
        // Release PPG rear camera before handing off to ML Kit Pose camera
        await _disposeCamera();
        if (!mounted) return;
        showNotification(
          context,
          title:
              '$tierUpper fatigue detected (rMSSD ${result.rmssdMs.toStringAsFixed(1)} ms). Moving to Joint Analysis...',
          type: ToastificationType.warning,
        );
      }

      setState(() {
        _analysisResult = result;
        _state = needsJointScan
            ? ScannerState.squatScanning
            : ScannerState.resultsView;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = e.message;
        _state = ScannerState.idle;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = 'Analysis failed: $e';
        _state = ScannerState.idle;
      });
    }
  }

  void _startSimulationScan() {
    _consecutiveValidFrames = 0;
    Timer(const Duration(milliseconds: 800), () {
      if (!mounted) return;
      setState(() {
        _state = ScannerState.measuring;
        _isFingerCoveringLens = true;
        _isPausedDueToFingerLoss = false;
        _accumulatedValidMs = 0.0;
        _guidanceMessage =
            'Simulating ${_targetDurationSec}s physiological pulse stream...';
      });
      _startCountdownTimer();

      int tick = 0;
      _simulationTimer =
          Timer.periodic(const Duration(milliseconds: 33), (timer) {
        if (!mounted || _state != ScannerState.measuring) {
          timer.cancel();
          return;
        }
        tick++;
        final tSec = tick * 0.0333;
        final elapsedMs = tSec * 1000.0;

        final cardiac = 0.8 * math.sin(2 * math.pi * 1.15 * tSec) +
            0.35 * math.sin(4 * math.pi * 1.15 * tSec + 0.5) +
            0.15 * math.sin(6 * math.pi * 1.15 * tSec + 1.2);
        final rsa = 0.2 * math.sin(2 * math.pi * 0.25 * tSec);
        final noise = (math.Random().nextDouble() - 0.5) * 0.08;
        final signalVal = 120.0 + cardiac + rsa + noise;

        setState(() {
          _timestampsMs.add(elapsedMs);
          _rawSignals.add(signalVal);
          _displayWaveformBuffer.add(signalVal);
          if (_displayWaveformBuffer.length > 80) {
            _displayWaveformBuffer.removeAt(0);
          }
        });
      });
    });
  }

  Future<void> _resetToIdle() async {
    _countdownTimer?.cancel();
    _simulationTimer?.cancel();
    try {
      if (_cameraController != null &&
          _cameraController!.value.isStreamingImages) {
        await _cameraController!.stopImageStream();
        await _cameraController!.setFlashMode(FlashMode.off);
      }
    } catch (e) {
      debugPrint('Reset camera cleanup: $e');
    }
    if (!mounted) return;
    setState(() {
      _state = ScannerState.idle;
      _errorMessage = null;
      _analysisResult = null;
      _bimodalResult = null;
      _secondsRemaining = _targetDurationSec;
      _displayWaveformBuffer.clear();
      _rawSignals.clear();
      _timestampsMs.clear();
      _isFingerCoveringLens = false;
      _isPausedDueToFingerLoss = false;
      _consecutiveValidFrames = 0;
      _contactLostFrames = 0;
      _accumulatedValidMs = 0.0;
      _guidanceMessage =
          'Position index finger gently over rear camera & flash';
    });
    if (_cameraController == null && !_isSimulationMode) {
      await _initializeCamera();
    }
  }

  Future<void> _openSquatScanner() async {
    await _disposeCamera();
    if (!mounted) return;
    setState(() {
      _errorMessage = null;
      _state = ScannerState.squatScanning;
    });
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 14,
        children: <Widget>[
          _buildTopBar(),
          if (_showHostSettings) _buildHostSettingsPanel(),
          if (_errorMessage != null) _buildErrorBanner(),
          if (_state == ScannerState.bimodalResultsView &&
              _bimodalResult != null)
            BimodalResultScreen(
              result: _bimodalResult!,
              onRestart: _resetToIdle,
            )
          else if (_state == ScannerState.squatScanning)
            SquatScannerScreen(
              rmssdMs: _analysisResult?.rmssdMs ?? 38.0,
              heartRateBpm: _analysisResult?.heartRateBpm,
              autonomicTier: _analysisResult?.recoveryTier ?? 'Yellow',
              autonomicScanId:
                  _analysisResult?.timestamp ?? 'standalone_scan',
              apiService: _apiService,
              onFusionComplete: (fusionRes) {
                setState(() {
                  _bimodalResult = fusionRes;
                  _state = ScannerState.bimodalResultsView;
                });
              },
              onCancel: () async {
                setState(() {
                  _state = _analysisResult != null
                      ? ScannerState.resultsView
                      : ScannerState.idle;
                });
                if (_cameraController == null && !_isSimulationMode) {
                  await _initializeCamera();
                }
              },
            )
          else if (_state == ScannerState.resultsView &&
              _analysisResult != null)
            _buildResultsView()
          else
            _buildScannerActiveFlow(),
        ],
      ),
    );
  }

  Widget _buildTopBar() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: <Widget>[
        Row(
          spacing: 10,
          children: <Widget>[
            DecoratedBox(
              decoration: BoxDecoration(
                color: AppColor.primary.withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Padding(
                padding: EdgeInsets.all(8),
                child: Icon(
                  LucideIcons.activity,
                  color: AppColor.primary,
                  size: 20,
                ),
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                PrimaryHeading(text: 'Recovery Pulse'),
                Text(
                  'Autonomic HRV & CNS Readiness',
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColor.fonts.secondary,
                  ),
                ),
              ],
            ),
          ],
        ),
        GestureDetector(
          onTap: () => setState(() => _showHostSettings = !_showHostSettings),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: _showHostSettings
                  ? AppColor.primary.withValues(alpha: 0.2)
                  : AppColor.secondary,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: _showHostSettings
                    ? AppColor.primary
                    : AppColor.secondary,
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.all(10),
              child: Icon(
                LucideIcons.settings,
                size: 18,
                color: _showHostSettings
                    ? AppColor.primary
                    : AppColor.fonts.secondary,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildHostSettingsPanel() {
    return AppContainer(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 10,
        children: <Widget>[
          TertiaryHeading(text: 'Recovery & Joint Analysis Hosts'),
          TextInput(
            inputProperties: InputProperties(
              label: 'Subsystem 1: Recovery PPG URL',
              placeholder: 'http://127.0.0.1:8000',
              controller: _hostController,
            ),
          ),
          TextInput(
            inputProperties: InputProperties(
              label: 'Subsystem 2: Joint Analysis URL',
              placeholder: 'http://127.0.0.1:8004',
              controller: _jointHostController,
            ),
          ),
          Text(
            '• USB / Local: http://127.0.0.1:8000 (PPG) & :8004 (Joint)\n'
            '• Android Emulator: http://10.0.2.2:8000 & :8004\n'
            '• Physical Device (Wi-Fi): http://<PC_LAN_IP>:8000 & :8004',
            style: TextStyle(
              fontSize: 11,
              height: 1.4,
              color: AppColor.fonts.secondary,
            ),
          ),
          Row(
            spacing: 8,
            children: <Widget>[
              Expanded(
                child: Button(
                  text: 'Cancel',
                  variant: ButtonVariant.secondary,
                  onTap: () => setState(() => _showHostSettings = false),
                ),
              ),
              Expanded(
                child: Button(
                  text: 'Save Hosts',
                  variant: ButtonVariant.primary,
                  onTap: () {
                    setState(() {
                      _apiService.baseUrl = _hostController.text.trim();
                      _apiService.jointAnalysisBaseUrl =
                          _jointHostController.text.trim();
                      _showHostSettings = false;
                    });
                    showNotification(
                      context,
                      title: 'Backend hosts updated',
                      type: ToastificationType.success,
                    );
                  },
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildScannerActiveFlow() {
    final progress =
        (_targetDurationSec - _secondsRemaining) / _targetDurationSec;

    final Color statusColor = _isPausedDueToFingerLoss
        ? AppColor.warning
        : (_isFingerCoveringLens ? AppColor.success : AppColor.primary);

    final Color statusFontColor = _isPausedDueToFingerLoss
        ? AppColor.fonts.warning
        : (_isFingerCoveringLens
            ? AppColor.fonts.success
            : AppColor.fonts.secondary);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 20,
      children: <Widget>[
        // Guidance Pill
        DecoratedBox(
          decoration: BoxDecoration(
            color: _isPausedDueToFingerLoss
                ? AppColor.warning.withValues(alpha: 0.14)
                : (_isFingerCoveringLens
                    ? AppColor.success.withValues(alpha: 0.14)
                    : AppColor.secondary),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: _isPausedDueToFingerLoss
                  ? AppColor.warning.withValues(alpha: 0.6)
                  : (_isFingerCoveringLens
                      ? AppColor.success.withValues(alpha: 0.5)
                      : AppColor.secondary),
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Row(
              spacing: 10,
              children: <Widget>[
                Icon(
                  _isPausedDueToFingerLoss
                      ? LucideIcons.triangle_exclamation_point
                      : (_isFingerCoveringLens
                          ? LucideIcons.fingerprint_pattern
                          : LucideIcons.info),
                  size: 18,
                  color: statusColor,
                ),
                Expanded(
                  child: Text(
                    _guidanceMessage,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: statusFontColor,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),

        // 30-Second Circular Progress Ring & Countdown
        Center(
          child: SizedBox(
            width: 210,
            height: 210,
            child: Stack(
              alignment: Alignment.center,
              children: <Widget>[
                SizedBox(
                  width: 210,
                  height: 210,
                  child: CustomPaint(
                    painter: _RingProgressPainter(
                      progress: _state == ScannerState.measuring
                          ? progress
                          : 0.0,
                      trackColor: AppColor.secondary,
                      progressColor: _isPausedDueToFingerLoss
                          ? AppColor.warning
                          : AppColor.primary,
                    ),
                  ),
                ),
                DecoratedBox(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppColor.secondary,
                    border: Border.all(
                      color: AppColor.background,
                      width: 3,
                    ),
                  ),
                  child: SizedBox(
                    width: 176,
                    height: 176,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: <Widget>[
                        if (_state == ScannerState.analyzing) ...<Widget>[
                          CircularLoadingWidget(
                            radius: 16,
                            variant: CircularLoadingWidgetVariants.primary,
                          ),
                          const SizedBox(height: 12),
                          Text(
                            'COMPUTING DSP',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: AppColor.fonts.info,
                              letterSpacing: 1.0,
                            ),
                          ),
                        ] else if (_isPausedDueToFingerLoss) ...<Widget>[
                          const Icon(
                            LucideIcons.circle_pause,
                            color: AppColor.warning,
                            size: 40,
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'PAUSED',
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w700,
                              color: AppColor.fonts.warning,
                              letterSpacing: 1.2,
                            ),
                          ),
                          Text(
                            'COVER CAMERA & FLASH',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                              color: AppColor.fonts.secondary,
                            ),
                          ),
                        ] else ...<Widget>[
                          Text(
                            '$_secondsRemaining',
                            style: TextStyle(
                              fontSize: 52,
                              fontWeight: FontWeight.w700,
                              color: AppColor.fonts.primary,
                            ),
                          ),
                          Text(
                            _state == ScannerState.measuring
                                ? 'SECONDS LEFT'
                                : '$_targetDurationSec SEC TEST',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              letterSpacing: 1.2,
                              color: AppColor.fonts.secondary,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),

        // Real-time Pulse Waveform Visualizer
        AppContainer(
          child: SizedBox(
            height: 120,
            width: double.infinity,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: AnimatedBuilder(
                animation: _animController,
                builder: (context, child) {
                  return CustomPaint(
                    painter: PulseWaveformPainter(
                      values: _displayWaveformBuffer,
                      primaryColor: _isPausedDueToFingerLoss
                          ? AppColor.warning
                          : (_isFingerCoveringLens
                              ? AppColor.success
                              : AppColor.primary),
                      isMeasuring: _state == ScannerState.measuring &&
                          !_isPausedDueToFingerLoss,
                      animationPhase: _animController.value,
                    ),
                    child: const SizedBox.expand(),
                  );
                },
              ),
            ),
          ),
        ),

        // Action Trigger Button
        if (_state == ScannerState.idle) ...<Widget>[
          Button(
            text: 'Initiate ${_targetDurationSec}s Scan',
            variant: ButtonVariant.primary,
            onTap: _startMeasurementFlow,
          ),
          Button(
            text: 'Standalone 5-Rep Squat Scan',
            variant: ButtonVariant.secondary,
            onTap: _openSquatScanner,
          ),
        ],
        if (_state == ScannerState.measuring ||
            _state == ScannerState.fingerDetecting)
          Button(
            text: 'Cancel Measurement',
            variant: ButtonVariant.danger_secondary,
            onTap: _resetToIdle,
          ),
      ],
    );
  }

  Widget _buildResultsView() {
    final result = _analysisResult!;
    final tierColor = result.tierColor;
    final tierFontColor = result.tierFontColor;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 14,
      children: <Widget>[
        // Status Tier Badge Banner
        DecoratedBox(
          decoration: BoxDecoration(
            color: tierColor.withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(6),
            border: Border.all(
              color: tierColor.withValues(alpha: 0.65),
              width: 1.5,
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Row(
              spacing: 14,
              children: <Widget>[
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: tierColor,
                    shape: BoxShape.circle,
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(10),
                    child: Icon(
                      result.tierIcon,
                      color: AppColor.fonts.primary,
                      size: 22,
                    ),
                  ),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 2,
                    children: <Widget>[
                      Text(
                        'TIER: ${result.recoveryTier} READINESS',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: tierFontColor,
                          letterSpacing: 1.1,
                        ),
                      ),
                      SecondaryHeading(text: result.stateLabel),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),

        // Neuromuscular Readiness Score Gauge
        AppContainer(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 8,
            children: <Widget>[
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: <Widget>[
                  Text(
                    'NEUROMUSCULAR READINESS',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: AppColor.fonts.secondary,
                      letterSpacing: 1.0,
                    ),
                  ),
                  Text(
                    '${result.readinessScore.toStringAsFixed(1)}%',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: tierFontColor,
                    ),
                  ),
                ],
              ),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: SizedBox(
                  height: 8,
                  width: double.infinity,
                  child: DecoratedBox(
                    decoration: const BoxDecoration(color: AppColor.background),
                    child: FractionallySizedBox(
                      alignment: Alignment.centerLeft,
                      widthFactor:
                          (result.readinessScore / 100.0).clamp(0.0, 1.0),
                      child: DecoratedBox(
                        decoration: BoxDecoration(color: tierColor),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),

        // Primary Metrics: Heart Rate & rMSSD
        Row(
          spacing: 12,
          children: <Widget>[
            Expanded(
              child: _buildMetricTile(
                label: 'HEART RATE',
                value: result.heartRateBpm.toStringAsFixed(1),
                unit: 'BPM',
                icon: LucideIcons.heart,
                accentColor: AppColor.danger,
                unitColor: AppColor.fonts.danger,
              ),
            ),
            Expanded(
              child: _buildMetricTile(
                label: 'rMSSD (HRV)',
                value: result.rmssdMs.toStringAsFixed(1),
                unit: 'ms',
                icon: LucideIcons.audio_waveform,
                accentColor: AppColor.primary,
                unitColor: AppColor.fonts.info,
              ),
            ),
          ],
        ),

        // Training Volume Prescription Card
        AppContainer(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 10,
            children: <Widget>[
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                spacing: 8,
                children: <Widget>[
                  Text(
                    'PRESCRIPTION',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: AppColor.fonts.secondary,
                      letterSpacing: 1.1,
                    ),
                  ),
                  Flexible(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: tierColor.withValues(alpha: 0.18),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        child: Text(
                          result.volumeAdjustment,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: tierFontColor,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              Text(
                result.trainingPrescription,
                style: TextStyle(
                  fontSize: AppFont.normal,
                  height: 1.45,
                  color: AppColor.fonts.primary,
                ),
              ),
              const SizedBox(
                height: 1,
                width: double.infinity,
                child: DecoratedBox(
                  decoration: BoxDecoration(color: AppColor.background),
                ),
              ),
              Text(
                'JOINT & CNS ADVISORY',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: AppColor.fonts.secondary,
                  letterSpacing: 1.1,
                ),
              ),
              Text(
                result.jointHealthAdvisory,
                style: TextStyle(
                  fontSize: 13,
                  height: 1.4,
                  color: AppColor.fonts.secondary,
                ),
              ),
            ],
          ),
        ),

        // Recommended Activities
        if (result.recommendedActivities.isNotEmpty)
          AppContainer(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 10,
              children: <Widget>[
                Text(
                  'RECOMMENDED PROTOCOL',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: AppColor.fonts.secondary,
                    letterSpacing: 1.1,
                  ),
                ),
                ...result.recommendedActivities.map(
                  (act) => Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 10,
                    children: <Widget>[
                      Icon(
                        LucideIcons.circle_check,
                        size: 16,
                        color: tierFontColor,
                      ),
                      Expanded(
                        child: Text(
                          act,
                          style: TextStyle(
                            fontSize: 13,
                            color: AppColor.fonts.primary,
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
          text: 'Run 5-Rep Squat Joint Scan',
          variant: ButtonVariant.primary,
          onTap: _openSquatScanner,
        ),

        // Record New Session Button
        Button(
          text: 'Record New Session',
          variant: ButtonVariant.secondary,
          onTap: _resetToIdle,
        ),
      ],
    );
  }

  Widget _buildMetricTile({
    required String label,
    required String value,
    required String unit,
    required IconData icon,
    required Color accentColor,
    required Color unitColor,
  }) {
    return AppContainer(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 10,
        children: <Widget>[
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: <Widget>[
              Text(
                label,
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  color: AppColor.fonts.secondary,
                  letterSpacing: 1.0,
                ),
              ),
              Icon(icon, size: 16, color: accentColor),
            ],
          ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            spacing: 4,
            children: <Widget>[
              Text(
                value,
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w700,
                  color: AppColor.fonts.primary,
                ),
              ),
              Text(
                unit,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: unitColor,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildErrorBanner() {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColor.danger.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: AppColor.danger.withValues(alpha: 0.55)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          spacing: 10,
          children: <Widget>[
            const Icon(
              LucideIcons.circle_x,
              color: AppColor.danger,
              size: 20,
            ),
            Expanded(
              child: Text(
                _errorMessage!,
                style: TextStyle(
                  fontSize: 13,
                  color: AppColor.fonts.danger,
                  height: 1.35,
                ),
              ),
            ),
            GestureDetector(
              onTap: () => setState(() => _errorMessage = null),
              child: Icon(
                LucideIcons.x,
                size: 18,
                color: AppColor.fonts.secondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RingProgressPainter extends CustomPainter {
  final double progress;
  final Color trackColor;
  final Color progressColor;

  const _RingProgressPainter({
    required this.progress,
    required this.trackColor,
    required this.progressColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    const strokeWidth = 8.0;
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (math.min(size.width, size.height) - strokeWidth) / 2;

    final trackPaint = Paint()
      ..color = trackColor
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke;

    canvas.drawCircle(center, radius, trackPaint);

    if (progress > 0.0) {
      final progressPaint = Paint()
        ..color = progressColor
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round
        ..style = PaintingStyle.stroke;

      final sweepAngle = 2 * math.pi * progress.clamp(0.0, 1.0);
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        -math.pi / 2,
        sweepAngle,
        false,
        progressPaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _RingProgressPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.trackColor != trackColor ||
        oldDelegate.progressColor != progressColor;
  }
}

class _OpticalMetrics {
  final double luminance;
  final bool isFingerCovering;

  const _OpticalMetrics({
    required this.luminance,
    required this.isFingerCovering,
  });
}
