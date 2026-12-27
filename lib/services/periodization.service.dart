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
    int weekNumber, {
    bool closeAsIncomplete = false,
  }) async {
    final response = await _api.post(
      '$_basePath/complete-week',
      body: {
        'week_number': weekNumber,
        'close_as_incomplete': closeAsIncomplete,
      },
    );

    return _handleResponse(response);
  }

  // Accept and save a selected training programme.
  Future<Map<String, dynamic>> acceptPlan({
    required Map<String, dynamic> plan,
  }) async {
    final response = await _api.post(
      '$_basePath/accept-plan',
      body: {'plan': plan},
    );

    return _handleResponse(response);
  }

  // Retrieve the user's saved programmes.
  Future<List<Map<String, dynamic>>> getMyPrograms() async {
    final response = await _api.get('$_basePath/my-programmes');

    final data = _handleResponse(response);

    return List<Map<String, dynamic>>.from(
      (data['programmes'] as List).map(
        (item) => Map<String, dynamic>.from(item as Map),
      ),
    );
  }

  // Save a programme to My Programmes.
  Future<Map<String, dynamic>> saveMyProgram({
    required String name,
    required String source,
    required Map<String, dynamic> plan,
    String? sourceProgramId,
  }) async {
    final response = await _api.post(
      '$_basePath/my-programmes/create',
      body: {
        'name': name,
        'source': source,
        'source_program_id': sourceProgramId,
        'plan': plan,
      },
    );

    final data = _handleResponse(response);

    return Map<String, dynamic>.from(data['programme'] as Map);
  }

  // Activate one of the user's saved programmes.
  Future<void> activateMyProgram(String programId) async {
    final response = await _api.put(
      '$_basePath/active-programme/activate',
      body: {'program_id': programId},
    );

    _handleResponse(response);
  }

  // Retrieve the active programme and its next session.
  Future<Map<String, dynamic>> getActiveProgram() async {
    final response = await _api.get('$_basePath/active-programme');

    return _handleResponse(response);
  }

  // Mark the current session as completed.
  Future<Map<String, dynamic>> completeActiveSession(String sessionKey) async {
    final response = await _api.post(
      '$_basePath/active-programme/complete-session',
      body: {'session_key': sessionKey},
    );

    return _handleResponse(response);
  }

  Future<List<Map<String, dynamic>>> getTrainingHistory() async {
    final response = await _api.get('$_basePath/training-history');
    final data = _handleResponse(response);

    return (data['records'] as List)
        .map((item) => Map<String, dynamic>.from(item as Map))
        .toList();
  }

  Future<Map<String, dynamic>> saveExerciseLog({
    required int weekNumber,
    required int dayNumber,
    required int exerciseIndex,
    required List<Map<String, dynamic>> actualSets,
  }) async {
    final response = await _api.put(
      '$_basePath/active-programme/exercise-log',
      body: {
        'week_number': weekNumber,
        'day_number': dayNumber,
        'exercise_index': exerciseIndex,
        'actual_sets': actualSets,
      },
    );
    return _handleResponse(response);
  }

  Future<List<Map<String, dynamic>>> getWorkoutLogs({
    required int weekNumber,
    required int dayNumber,
  }) async {
    final response = await _api.get(
      '$_basePath/active-programme/workout-logs'
      '?week_number=$weekNumber&day_number=$dayNumber',
    );

    final data = _handleResponse(response);

    return (data['logs'] as List)
        .map((item) => Map<String, dynamic>.from(item as Map))
        .toList();
  }

  Future<Map<String, dynamic>> saveEmptyWorkout({
    required String workoutDate,
    String workoutName = 'Empty Workout',
    required List<Map<String, dynamic>> exercises,
  }) async {
    final response = await _api.post(
      '$_basePath/empty-workout',
      body: {
        'workout_name': workoutName,
        'workout_date': workoutDate,
        'exercises': exercises,
      },
    );

    return _handleResponse(response);
  }
}
