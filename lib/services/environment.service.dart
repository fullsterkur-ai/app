import 'dart:async';

import 'package:app/core/api_response.dart';
import 'package:app/core/clients/api.dart';
import 'package:app/models/environment.dart';
import 'package:flutter/foundation.dart' show debugPrint;

/// Thrown for any problem talking to the environment service. The [message] is
/// already safe to show to the athlete (no internal detail, no stack trace).
class EnvironmentServiceException implements Exception {
  const EnvironmentServiceException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Reads outdoor weather from the backend (which proxies OpenWeather).
///
/// The service only ever returns an *outdoor estimate*; measured indoor
/// conditions are entered by the athlete on the screen and never come from
/// here. If the backend is not running, the call fails with a friendly message
/// and the screen stays usable for indoor entry.
class EnvironmentService {
  EnvironmentService({ApiClient? client}) : _injectedClient = client;

  final ApiClient? _injectedClient;

  // Built lazily so constructing the service (or a test double that overrides
  // the fetch) never forces an ApiClient, which needs API_URL at build time.
  late final ApiClient _client = _injectedClient ?? ApiClient();

  /// Current outdoor weather for [city] (optionally narrowed by ISO
  /// [countryCode], e.g. "LK").
  Future<EnvironmentCurrentResponse> getCurrentEnvironment({
    required String city,
    String? countryCode,
  }) async {
    final trimmedCity = city.trim();
    if (trimmedCity.isEmpty) {
      throw const EnvironmentServiceException('Enter a city first.');
    }
    final query = Uri(
      queryParameters: {
        'city': trimmedCity,
        if (countryCode != null && countryCode.trim().isNotEmpty)
          'country_code': countryCode.trim().toUpperCase(),
      },
    ).query;
    final body = await _get(
      '/environment-nutrition/environment/current?$query',
    );
    return EnvironmentCurrentResponse.fromJson(body);
  }

  Future<Map<String, dynamic>> _get(String path) async {
    try {
      final response = await _client.get(path);
      return _unwrap(response);
    } on EnvironmentServiceException {
      rethrow;
    } on TimeoutException {
      throw const EnvironmentServiceException(
        'The weather service took too long to respond. Please try again.',
      );
    } on FormatException catch (error) {
      debugPrint('EnvironmentService parse error: $error');
      throw const EnvironmentServiceException(
        'The weather service returned an unexpected response.',
      );
    } catch (error) {
      debugPrint('EnvironmentService request error: $error');
      throw const EnvironmentServiceException(
        'Cannot reach the weather service. You can still enter indoor '
        'readings by hand.',
      );
    }
  }

  Map<String, dynamic> _unwrap(ApiResponse response) {
    if (!response.success) {
      if (response.statusCode == 401) {
        throw const EnvironmentServiceException(
          'Your session expired. Please sign in again.',
        );
      }
      throw EnvironmentServiceException(
        response.error ?? 'The request could not be completed.',
      );
    }
    final body = response.apiResponseBody;
    if (body is! Map<String, dynamic>) {
      throw const EnvironmentServiceException(
        'The weather service returned an unexpected response.',
      );
    }
    return body;
  }
}
