import 'package:app/core/clients/api.dart';
import 'package:app/models/media_metadata.dart';

final client = ApiClient();

Future<void> analyzeLift(MediaMetadata metadata) async {
  final uuid = metadata.uuid!;
  final response = await client.post(
    '/training/analyzer/analyze',
    body: {'uuid': uuid},
  );
  if (!response.success) throw Exception(response.error);
}

Future<Map<String, dynamic>?> getAnalysis(String uuid) async {
  final response = await client.get('/training/analyzer/analysis/$uuid');
  if (!response.success) return null;
  return response.apiResponseBody;
}
