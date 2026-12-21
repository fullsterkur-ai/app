import 'package:app/core/api_response.dart';
import 'package:app/core/clients/api.dart';

final client = ApiClient();

Future<ApiResponse> createMediaUploadUrl() async {
  final response = await client.post('/media/upload/url');
  return response;
}
