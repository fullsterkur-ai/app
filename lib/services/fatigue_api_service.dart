import 'dart:async';
import 'dart:convert';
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
  static const String _envApiUrl = String.fromEnvironment('API_URL');

  /// Default base URL configuration:
  /// - Uses RECOVERY_API_URL if defined via --dart-define-from-file
  /// - Otherwise defaults to http://127.0.0.1:8000 (USB adb reverse / local)
  static String defaultBaseUrl() {
    if (_envRecoveryUrl.isNotEmpty) return _envRecoveryUrl;
    return 'http://127.0.0.1:8000';
  }

  String baseUrl;

  FatigueApiService({String? initialBaseUrl})
      : baseUrl = initialBaseUrl ?? defaultBaseUrl();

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
