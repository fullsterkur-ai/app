import 'package:app/models/user_preferences.dart';
import 'package:app/utils/enums.dart';

enum UserGender with LabeledEnum {
  male('Male'),
  female('Female'),
  other('Other');

  @override
  final String label;
  const UserGender(this.label);
}

enum UserFocus with LabeledEnum {
  strength('Strength'),
  hypertrophy('Hypertrophy'),
  endurance('Endurance'),
  health('Health & Fitness');

  @override
  final String label;
  const UserFocus(this.label);
}

enum UserExperienceLevel with LabeledEnum {
  novice('Novice (less than 1 year)'),
  beginner('Beginner (1 to 2 years)'),
  intermediate('Intermediate (2 to 5 years)'),
  advanced('Advanced (5 to 10 years)'),
  elite('Elite (10+ years)');

  @override
  final String label;
  const UserExperienceLevel(this.label);
}

class User {
  User({
    required this.name,
    required this.email,
    required this.roles,
    this.gender,
    this.birthdate,
    this.focus,
    this.experienceLevel,
    this.createdAt,
    this.updatedAt,
    this.preferences = const UserPreferences(),
  });

  final String name;
  final String email;
  final List<String> roles;
  final UserGender? gender;
  final DateTime? birthdate;
  final UserFocus? focus;
  final UserExperienceLevel? experienceLevel;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final UserPreferences? preferences;

  factory User.fromJson(Map<String, dynamic> json) {
    return User(
      name: json['name'],
      email: json['email'],
      roles: List<String>.from(json['roles']),
      gender: UserGender.values.byName(json['gender']),
      birthdate: DateTime.tryParse(json['birthdate'].toString()),
      focus: UserFocus.values.byName(json['focus']),
      experienceLevel: UserExperienceLevel.values[json['experienceLevel']],
      createdAt: DateTime.parse(json['createdAt']),
      updatedAt: DateTime.parse(json['updatedAt']),
      preferences: UserPreferences.fromJson(json['preferences']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'email': email,
      'roles': roles,
      'gender': gender?.name,
      'birthdate': birthdate?.toIso8601String(),
      'focus': focus?.name,
      'experienceLevel': experienceLevel?.index,
      'createdAt': createdAt?.toIso8601String(),
      'updatedAt': updatedAt?.toIso8601String(),
      'preferences': preferences?.toJson(),
    };
  }
}
