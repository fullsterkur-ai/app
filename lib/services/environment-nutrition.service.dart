import 'dart:async';

import 'package:app/core/api_response.dart';
import 'package:app/core/clients/api.dart';
import 'package:app/models/environmentNutrition.dart';
import 'package:flutter/foundation.dart' show debugPrint;

class EnvironmentNutritionException implements Exception {
  const EnvironmentNutritionException(this.message);

  final String message;

  @override
  String toString() => message;
}

class EnvironmentNutritionService {
  EnvironmentNutritionService({ApiClient? client})
    : _client = client ?? ApiClient();

  final ApiClient _client;

  void close() {}

  Future<EnvironmentCurrentResponse> getCurrentEnvironment({
    required String city,
    String? countryCode,
  }) async {
    final query = Uri(
      queryParameters: {
        'city': city.trim(),
        if (countryCode != null && countryCode.trim().isNotEmpty)
          'country_code': countryCode.trim().toUpperCase(),
      },
    ).query;
    final body = await _get(
      '/environment-nutrition/environment/current?$query',
    );
    return EnvironmentCurrentResponse.fromJson(body);
  }

  Future<TeqsEvaluationResponse> evaluateTeqs(
    Map<String, dynamic> payload,
  ) async {
    final body = await _post('/environment-nutrition/teqs/evaluate', payload);
    return TeqsEvaluationResponse.fromJson(body);
  }

  Future<TimingEvaluationResponse> evaluateTiming(
    TimingEvaluationRequest request,
  ) async {
    final body = await _post(
      '/environment-nutrition/timing/evaluate',
      request.toJson(),
    );
    return TimingEvaluationResponse.fromJson(body);
  }

  Future<Map<String, dynamic>> _get(String path) =>
      _send(() => _client.get(path));

  Future<Map<String, dynamic>> _post(
    String path,
    Map<String, dynamic> payload,
  ) => _send(() => _client.post(path, body: payload));

  Future<Map<String, dynamic>> _send(
    Future<ApiResponse> Function() request,
  ) async {
    try {
      final response = await request();
      return _unwrap(response);
    } on EnvironmentNutritionException {
      rethrow;
    } on TimeoutException {
      throw const EnvironmentNutritionException(
        'The server took too long to respond. Please try again.',
      );
    } on FormatException catch (error) {
      debugPrint('EnvironmentNutritionService parse error: $error');
      throw const EnvironmentNutritionException(
        'The server returned an unexpected response.',
      );
    } catch (error) {
      debugPrint('EnvironmentNutritionService request error: $error');
      throw const EnvironmentNutritionException(
        'Cannot reach the environment and nutrition service.',
      );
    }
  }

  Map<String, dynamic> _unwrap(ApiResponse response) {
    if (!response.success) {
      if (response.statusCode == 401) {
        throw const EnvironmentNutritionException(
          'Your session expired or you are not signed in. Please sign in again.',
        );
      }
      throw EnvironmentNutritionException(
        response.error ?? 'The request could not be completed.',
      );
    }
    final body = response.apiResponseBody;
    if (body is! Map<String, dynamic>) {
      throw const EnvironmentNutritionException(
        'The server returned an unexpected response.',
      );
    }
    return body;
  }
}
