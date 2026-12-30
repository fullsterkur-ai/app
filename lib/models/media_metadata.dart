class MediaMetadata {
  const MediaMetadata({
    required this.date,
    this.lift,
    this.weight,
    this.reps,
    this.rpe,
    this.bodyWeight,
    this.uuid,
    this.url,
  });

  final String? lift;
  final Uri? url;
  final String? uuid;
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
    'url': url?.toString(),
    'uuid': uuid,
  };

  factory MediaMetadata.fromJson(Map<String, dynamic> json) => MediaMetadata(
    lift: json['lift'] as String?,
    weight: (json['weight'] as num?)?.toDouble(),
    bodyWeight: (json['bodyWeight'] as num?)?.toDouble(),
    reps: json['reps'] as int?,
    rpe: json['rpe'] as int?,
    date: DateTime.parse(json['date'] as String),
    uuid: json['uuid'] as String?,
    url: switch (Uri.tryParse(json['url']?.toString() ?? '')) {
      final uri? when uri.hasScheme => uri,
      _ => null,
    },
  );
}
