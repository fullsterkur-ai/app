import 'package:app/models/exercise.dart';

class WorkoutDay {
  final List<Exercise> exercises;

  WorkoutDay({List<Exercise>? exercises}) : exercises = exercises ?? [];

  factory WorkoutDay.fromJson(Map<String, dynamic> json) {
    return WorkoutDay(
      exercises: (json['exercises'] as List<dynamic>?)
          ?.map((e) => Exercise.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }

  Map<String, dynamic> toJson() => {
    'exercises': exercises.map((e) => e.toJson()).toList(),
  };
}
