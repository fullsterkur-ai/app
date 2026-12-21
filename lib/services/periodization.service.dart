import 'package:app/core/clients/api.dart';
import 'package:app/core/api_response.dart';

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

  // Handle the BFF response format:
  // { success: true, statusMessage: "...", body: {...} }
  Map<String, dynamic> _handleBffResponse(ApiResponse response) {
    final decoded = response.json();

    if (!response.success) {
      throw Exception(decoded['body']?.toString() ?? 'Request failed');
    }

    return Map<String, dynamic>.from(decoded['body'] as Map);
  }

  // Retrieve expert-created programs.
  Future<List<Map<String, dynamic>>> getPrograms() async {
    final response = await _api.get('$_basePath/programs');

    final data = _handleBffResponse(response);

    return List<Map<String, dynamic>>.from(
      (data['programs'] as List).map(
        (program) => Map<String, dynamic>.from(program as Map),
      ),
    );
  }

  // Retrieve one program.
  Future<Map<String, dynamic>> getProgram(String id) async {
    final response = await _api.get('$_basePath/programs/$id');

    final data = _handleBffResponse(response);

    return Map<String, dynamic>.from(data['program'] as Map);
  }

  // Create an expert-created program.
  Future<Map<String, dynamic>> createProgram(
    Map<String, dynamic> program,
  ) async {
    final response = await _api.post('$_basePath/programs', body: program);

    final data = _handleBffResponse(response);

    return Map<String, dynamic>.from(data['program'] as Map);
  }

  // Update a program.
  Future<Map<String, dynamic>> updateProgram(
    String id,
    Map<String, dynamic> program,
  ) async {
    final response = await _api.put('$_basePath/programs/$id', body: program);

    final data = _handleBffResponse(response);

    return Map<String, dynamic>.from(data['program'] as Map);
  }

  // Delete a program.
  Future<void> deleteProgram(String id) async {
    final response = await _api.delete('$_basePath/programs/$id');

    _handleBffResponse(response);
  }
}
