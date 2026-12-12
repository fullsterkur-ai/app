class MediaMetadata {
  const MediaMetadata({
    this.lift,
    this.weight,
    this.reps,
    this.rpe,
    required this.date,
    this.bodyWeight,
  });

  final String? lift;
  final double? bodyWeight;
  final double? weight;
  final int? reps;
  final int? rpe;
  final DateTime date;

  Map<String, dynamic> toJson() => {
    'lift': lift,
    'weight': weight,
    'bodyWeight': bodyWeight,
    'reps': reps,
    'rpe': rpe,
    'date': date.toIso8601String(),
  };

  factory MediaMetadata.fromJson(Map<String, dynamic> json) => MediaMetadata(
    lift: json['lift'] as String?,
    weight: (json['weight'] as num?)?.toDouble(),
    bodyWeight: (json['bodyWeight'] as num?)?.toDouble(),
    reps: json['reps'] as int?,
    rpe: json['rpe'] as int?,
    date: DateTime.parse(json['date'] as String),
  );
}
