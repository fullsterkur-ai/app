import 'dart:async';
import 'dart:convert';
import 'package:app/features/biomechanics/models/bimodal_fusion_models.dart';
import 'package:app/models/recovery_result.dart';
import 'package:http/http.dart' as http;

class ApiException implements Exception {
  final String message;
  final String? errorCode;
  final String? recommendation;

  ApiException(this.message, {this.errorCode, this.recommendation});

  @override
  String toString() => message;
}

class FatigueApiService {
  static const String _envRecoveryUrl =
      String.fromEnvironment('RECOVERY_API_URL');
  static const String _envJointUrl =
      String.fromEnvironment('JOINT_ANALYSIS_API_URL');
  static const String _envApiUrl = String.fromEnvironment('API_URL');

  /// Default base URL configuration:
  /// - Uses RECOVERY_API_URL if defined via --dart-define-from-file
  /// - Otherwise defaults to http://127.0.0.1:8000 (USB adb reverse / local)
  static String defaultBaseUrl() {
    if (_envRecoveryUrl.isNotEmpty) return _envRecoveryUrl;
    return 'http://127.0.0.1:8000';
  }

  static String defaultJointAnalysisBaseUrl() {
    if (_envJointUrl.isNotEmpty) return _envJointUrl;
    return 'http://127.0.0.1:8004';
  }

  String baseUrl;
  String jointAnalysisBaseUrl;

  FatigueApiService({
    String? initialBaseUrl,
    String? initialJointAnalysisBaseUrl,
  })  : baseUrl = initialBaseUrl ?? defaultBaseUrl(),
        jointAnalysisBaseUrl =
            initialJointAnalysisBaseUrl ?? defaultJointAnalysisBaseUrl();

  /// Post optical time-series stream to backend DSP & ML pipeline.
  /// Automatically tries candidate URLs if primary host is unreachable.
  Future<RecoveryResult> analyzeFatigue({
    required List<double> timestampsMs,
    required List<double> rawSignals,
    String? subjectId,
  }) async {
    final payload = <String, dynamic>{
      'timestamps_ms': timestampsMs,
      'raw_signals': rawSignals,
      'device_info': 'Flutter Mobile Camera PPG (Android/iOS)',
      'subject_id': subjectId ?? 'athlete_primary',
    };

    final candidateHosts = <String>{
      baseUrl,
      if (_envRecoveryUrl.isNotEmpty) _envRecoveryUrl,
      if (_envApiUrl.isNotEmpty) _envApiUrl,
      'http://127.0.0.1:8000',
      'http://localhost:8000',
      'http://10.0.2.2:8000',
    }.toList();

    String? lastErrorMsg;

    for (final host in candidateHosts) {
      try {
        final uri = Uri.parse('$host/api/analyze-fatigue');
        final response = await http
            .post(
              uri,
              headers: const <String, String>{
                'Content-Type': 'application/json',
                'Accept': 'application/json',
              },
              body: jsonEncode(payload),
            )
            .timeout(const Duration(seconds: 10));

        final Map<String, dynamic> data =
            jsonDecode(response.body) as Map<String, dynamic>;

        if (response.statusCode >= 200 && response.statusCode < 300) {
          baseUrl = host;
          return RecoveryResult.fromJson(data);
        } else {
          final message =
              data['message'] ?? data['detail'] ?? 'Analysis failed';
          final errorCode = data['error_code'];
          final recommendation = data['recommendation'];
          throw ApiException(
            message.toString(),
            errorCode: errorCode?.toString(),
            recommendation: recommendation?.toString(),
          );
        }
      } on TimeoutException {
        lastErrorMsg = 'Connection to $host timed out';
        continue;
      } on FormatException catch (e) {
        throw ApiException(
          'Failed to parse backend response: ${e.message}',
          errorCode: 'INVALID_RESPONSE_FORMAT',
        );
      } catch (e) {
        if (e is ApiException) rethrow;
        lastErrorMsg = e.toString();
        continue;
      }
    }

    throw ApiException(
      'Could not connect to FastAPI recovery backend at any known address.\n'
      'Last error: $lastErrorMsg\n\n'
      'Ensure the recovery_backend server is running on port 8000 or update the Backend URL below.',
      errorCode: 'ALL_HOSTS_UNREACHABLE',
      recommendation:
          'Check that USB cable is plugged in (adb reverse tcp:8000 tcp:8000) or Wi-Fi IP is correct.',
    );
  }

  /// Post Subsystem 1 + Subsystem 2 metrics to the standalone
  /// recovery_joint_analysis Bimodal Fusion Engine.
  Future<BimodalFusionResult> submitBimodalFusion(
    BimodalFusionRequest requestPayload,
  ) async {
    final candidateHosts = <String>{
      jointAnalysisBaseUrl,
      if (_envJointUrl.isNotEmpty) _envJointUrl,
      'http://127.0.0.1:8004',
      'http://localhost:8004',
      'http://10.0.2.2:8004',
    }.toList();

    String? lastErrorMsg;

    for (final host in candidateHosts) {
      try {
        final uri = Uri.parse('$host/api/v1/recovery/bimodal-fusion');
        final response = await http
            .post(
              uri,
              headers: const <String, String>{
                'Content-Type': 'application/json',
                'Accept': 'application/json',
              },
              body: jsonEncode(requestPayload.toJson()),
            )
            .timeout(const Duration(seconds: 10));

        final Map<String, dynamic> data =
            jsonDecode(response.body) as Map<String, dynamic>;

        if (response.statusCode >= 200 && response.statusCode < 300) {
          jointAnalysisBaseUrl = host;
          return BimodalFusionResult.fromJson(data);
        } else {
          final message =
              data['message'] ?? data['detail'] ?? 'Bimodal fusion failed';
          throw ApiException(
            message.toString(),
            errorCode: data['error_code']?.toString(),
            recommendation: data['recommendation']?.toString(),
          );
        }
      } on TimeoutException {
        lastErrorMsg = 'Connection to $host timed out';
        continue;
      } on FormatException catch (e) {
        throw ApiException(
          'Failed to parse bimodal response: ${e.message}',
          errorCode: 'INVALID_RESPONSE_FORMAT',
        );
      } catch (e) {
        if (e is ApiException) rethrow;
        lastErrorMsg = e.toString();
        continue;
      }
    }

    throw ApiException(
      'Could not reach recovery_joint_analysis backend on port 8004.\n'
      'Last error: $lastErrorMsg',
      errorCode: 'JOINT_ANALYSIS_UNREACHABLE',
      recommendation:
          'Start recovery_joint_analysis (port 8004) or update the Joint Analysis URL in settings.',
    );
  }

  Future<bool> checkHealth() async {
    try {
      final response = await http
          .get(Uri.parse('$baseUrl/health'))
          .timeout(const Duration(seconds: 4));
      return response.statusCode == 200;
    } catch (_) {
      return false;
    }
  }
}
