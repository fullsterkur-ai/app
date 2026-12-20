import 'package:app/core/clients/api.dart';
import 'package:app/core/api_response.dart';
import 'package:app/models/program_options.dart';

class PeriodizationService {
  final ApiClient _api = ApiClient();

  // All requests go through the BFF.
  static const String _basePath = '/training/periodization';

  // Common response handling.
  Map<String, dynamic> _handleResponse(ApiResponse response) {
    if (!response.success) {
      throw Exception(
        response.error ?? 'Periodization request failed: ${response.body}',
      );
    }

    return Map<String, dynamic>.from(response.json());
  }

  // Generate multiple candidate training plans.
  Future<Map<String, dynamic>> generateCandidates(
    Map<String, dynamic> settings,
  ) async {
    final response = await _api.post(
      '$_basePath/generate-candidates',
      body: settings,
    );

    return _handleResponse(response);
  }

  // Generate a training plan.
  Future<Map<String, dynamic>> generatePlan(
    Map<String, dynamic> settings,
  ) async {
    final response = await _api.post(
      '$_basePath/generate-plan',
      body: settings,
    );

    return _handleResponse(response);
  }

  // Get dropdown options for program creation.
  Future<ProgramOptions> getProgramOptions() async {
    final response = await _api.get('$_basePath/options');

    final data = _handleResponse(response);

    return ProgramOptions.fromJson(data);
  }

  // Retrieve training dashboard data.
  Future<Map<String, dynamic>> getTrainingDashboard() async {
    final response = await _api.get('$_basePath/training-dashboard');

    return _handleResponse(response);
  }

  // Submit workout feedback.
  Future<Map<String, dynamic>> submitWorkoutFeedback(
    Map<String, dynamic> feedback,
  ) async {
    final response = await _api.post(
      '$_basePath/workout-feedback',
      body: feedback,
    );

    return _handleResponse(response);
  }

  // Complete a training week.
  Future<Map<String, dynamic>> completeWeek(
    String athleteId,
    int weekNumber, {
    bool closeAsIncomplete = false,
  }) async {
    final response = await _api.post(
      '$_basePath/complete-week',
      body: {
        'athlete_id': athleteId,
        'week_number': weekNumber,
        'close_as_incomplete': closeAsIncomplete,
      },
    );

    return _handleResponse(response);
  }
}
