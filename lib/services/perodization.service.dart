import 'package:app/core/clients/api.dart';
import 'package:app/core/api_response.dart';

/// Flutter-side adapter for the existing periodization-web FastAPI endpoints.
/// Endpoints remain: POST /generate-plan, /workout-feedback, /complete-week.
class PeriodizationService {
  final ApiClient _api = ApiClient();

  Future<Map<String, dynamic>> generatePlan(
    Map<String, dynamic> settings,
  ) async {
    final ApiResponse response = await _api.post(
      '/generate-plan',
      body: settings,
    );
    if (!response.success)
      throw Exception(response.error ?? 'Plan request failed');
    return Map<String, dynamic>.from(response.json());
  }

  Future<Map<String, dynamic>> submitWorkoutFeedback(
    Map<String, dynamic> feedback,
  ) async {
    final ApiResponse response = await _api.post(
      '/workout-feedback',
      body: feedback,
    );
    if (!response.success)
      throw Exception(response.error ?? 'Feedback request failed');
    return Map<String, dynamic>.from(response.json());
  }

  Future<Map<String, dynamic>> completeWeek(
    String athleteId,
    int weekNumber, {
    bool closeAsIncomplete = false,
  }) async {
    final ApiResponse response = await _api.post(
      '/complete-week',
      body: {
        'athlete_id': athleteId,
        'week_number': weekNumber,
        'close_as_incomplete': closeAsIncomplete,
      },
    );
    if (!response.success)
      throw Exception(response.error ?? 'Week completion request failed');
    return Map<String, dynamic>.from(response.json());
  }
}
