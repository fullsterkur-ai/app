import 'dart:convert';

import 'package:app/core/api_response.dart';
import 'package:app/core/auth_state.dart';
import 'package:http/http.dart' as http;

class ApiClient {
  static const String _envBaseUrl = String.fromEnvironment('API_URL');
  final String baseUrl;
  final http.Client _client;
  final AuthState _auth;

  ApiClient({
    http.Client? httpClient,
    AuthState? auth,
    this.baseUrl = _envBaseUrl,
  }) : _client = httpClient ?? http.Client(),
       _auth = auth ?? AuthState.instance {
    if (baseUrl.isEmpty) {
      throw Exception(
        'API_URL is not defined. Run with --dart-define-from-file .env',
      );
    }
    print('Configured API client with base url $baseUrl');
  }

  Future<Map<String, String>> get defaultHeaders async {
    final token = await _auth.getToken();
    return {
      'Content-Type': 'application/json',
      'Accept': 'application/json',
      if (token != null) 'Authorization': 'Bearer $token',
    };
  }

  Future<ApiResponse> request(
    String method,
    String path, {
    Map<String, dynamic>? body,
    Map<String, String>? headers,
  }) async {
    final requestHeaders = {...await defaultHeaders, ...?headers};
    final response = await _send(method, path, body, requestHeaders);

    // 401 means the BFF did not accept our token (expired, wrong signature
    // or bad claims), so get a new token and try once more. The user is
    // logged out if the refresh token is not accepted either. On the login
    // page a 401 only means a wrong password, so that one is skipped.
    final sentToken = requestHeaders['Authorization']?.replaceFirst(
      'Bearer ',
      '',
    );
    if (response.statusCode == 401 &&
        sentToken != null &&
        path != '/auth/login') {
      final newToken = await _auth.tokenRejected(sentToken);
      if (newToken != null) {
        requestHeaders['Authorization'] = 'Bearer $newToken';
        return _send(method, path, body, requestHeaders);
      }
    }

    return response;
  }

  Future<ApiResponse> _send(
    String method,
    String path,
    Map<String, dynamic>? body,
    Map<String, String> headers,
  ) async {
    final request = http.Request(method, Uri.parse('$baseUrl$path'))
      ..headers.addAll(headers)
      ..body = body != null ? json.encode(body) : '';

    final streamedResponse = await _client.send(request);
    return ApiResponse.fromHttpResponse(
      await http.Response.fromStream(streamedResponse),
    );
  }

  Future<ApiResponse> get(String path, {Map<String, String>? headers}) =>
      request('GET', path, headers: headers);

  Future<ApiResponse> post(
    String path, {
    Map<String, dynamic>? body,
    Map<String, String>? headers,
  }) => request('POST', path, body: body, headers: headers);

  Future<ApiResponse> put(
    String path, {
    Map<String, dynamic>? body,
    Map<String, String>? headers,
  }) => request('PUT', path, body: body, headers: headers);

  Future<ApiResponse> patch(
    String path, {
    Map<String, dynamic>? body,
    Map<String, String>? headers,
  }) => request('PATCH', path, body: body, headers: headers);

  Future<ApiResponse> delete(String path, {Map<String, String>? headers}) =>
      request('DELETE', path, headers: headers);
}
