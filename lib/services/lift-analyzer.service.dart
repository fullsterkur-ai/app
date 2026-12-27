import 'package:app/core/clients/api.dart';
import 'package:app/models/media_metadata.dart';

final client = ApiClient();

Future<void> analyzeLift(MediaMetadata metadata) async {
  if (metadata.url == null && metadata.uuid == null) {
    // TODO: handle scenario when no url (uploading)
    return;
  }
  final uuid = metadata.uuid!;
  await client.post('/training/analyzer/analyze', body: {'uuid': uuid});
}

Future<Map<String, dynamic>?> getAnalysis(String uuid) async {
  final response = await client.get('/training/analyzer/analysis/$uuid');
  if (!response.success) return null;
  return response.apiResponseBody;
}
