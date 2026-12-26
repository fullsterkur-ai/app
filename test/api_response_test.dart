import 'dart:convert';

import 'package:app/core/api_response.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

void main() {
  test('reads text outside Latin-1, such as en dashes and Sinhala', () {
    const text = '1–3 hours before training · ආයුබෝවන්';
    final response = ApiResponse.fromHttpResponse(
      http.Response.bytes(
        utf8.encode(jsonEncode({'body': text})),
        200,
        headers: {'content-type': 'application/json; charset=utf-8'},
      ),
    );

    expect(response.success, isTrue);
    expect(response.apiResponseBody, text);
  });
}
