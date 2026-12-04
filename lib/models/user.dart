import 'package:app/models/user_preferences.dart';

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
  final String? gender;
  final DateTime? birthdate;
  final String? focus;
  final int? experienceLevel;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final UserPreferences? preferences;

  factory User.fromJson(Map<String, dynamic> json) {
    return User(
      name: json['name'],
      email: json['email'],
      roles: List<String>.from(json['roles']),
      gender: json['gender'],
      birthdate: DateTime.tryParse(json['birthdate'].toString()),
      focus: json['focus'],
      experienceLevel: json['experienceLevel'],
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
      'gender': gender,
      'birthdate': birthdate?.toIso8601String(),
      'focus': focus,
      'experienceLevel': experienceLevel,
      'createdAt': createdAt?.toIso8601String(),
      'updatedAt': updatedAt?.toIso8601String(),
      'preferences': preferences?.toJson(),
    };
  }
}
