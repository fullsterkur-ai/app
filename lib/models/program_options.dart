class ProgramOptions {
  final List<String> goals;
  final List<String> equipment;

  const ProgramOptions({required this.goals, required this.equipment});

  factory ProgramOptions.fromJson(Map<String, dynamic> json) {
    return ProgramOptions(
      goals: List<String>.from(json['goals'] ?? []),
      equipment: List<String>.from(json['equipment'] ?? []),
    );
  }
}
