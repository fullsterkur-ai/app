import 'dart:convert';

import 'package:http/http.dart';

class ApiResponse extends Response {
  ApiResponse(
    super.body,
    super.statusCode,
    this.response, {
    super.request,
    super.headers = const {'content-type': 'application/json; charset=utf-8'},
    super.isRedirect,
    super.persistentConnection,
    super.reasonPhrase,
  });

  ApiResponse._bytes(
    super.bodyBytes,
    super.statusCode,
    this.response, {
    super.request,
    super.headers,
    super.isRedirect,
    super.persistentConnection,
    super.reasonPhrase,
  }) : super.bytes();

  final Response? response;

  static ApiResponse fromHttpResponse(Response response) {
    return ApiResponse._bytes(
      response.bodyBytes,
      response.statusCode,
      response,
      request: response.request,
      headers: response.headers,
      isRedirect: response.isRedirect,
      persistentConnection: response.persistentConnection,
      reasonPhrase: response.reasonPhrase,
    );
  }

  bool get success {
    final statusCode = this.statusCode;
    return statusCode >= 200 && statusCode < 300;
  }

  dynamic json() {
    return jsonDecode(body);
  }

  dynamic get apiResponseBody {
    final body = json();
    if (success) return body['body'];
    return null;
  }

  String? get error {
    try {
      final body = json();
      final errorBody = body['body'];
      if (errorBody == null) return reasonPhrase;
      if (errorBody is String) return errorBody;
      return jsonEncode(errorBody);
    } catch (_) {
      return reasonPhrase;
    }
  }
}
