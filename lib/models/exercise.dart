class Exercise {
  String name;
  int sets;
  int reps;

  Exercise({this.name = '', this.sets = 3, this.reps = 3});

  factory Exercise.fromJson(Map<String, dynamic> json) {
    return Exercise(
      name: json['name'] as String? ?? '',
      sets: json['sets'] as int? ?? 3,
      reps: json['reps'] as int? ?? 3,
    );
  }

  Map<String, dynamic> toJson() => {'name': name, 'sets': sets, 'reps': reps};
}
