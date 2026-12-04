import 'package:app/core/clients/api.dart';
import 'package:app/models/user.dart';
import 'package:app/models/user_preferences.dart';

final client = ApiClient();

Future<(bool, String?)> createAccount(User user, String password) async {
  try {
    final response = await client.post(
      '/users',
      body: {'name': user.name, 'email': user.email, 'password': password},
    );
    return (response.success, response.error);
  } catch (e) {
    print(e);
    return (false, 'An error occured. Please try again later');
  }
}

Future<User> fetchMe() async {
  final response = await client.get('/users/me');
  final u = User.fromJson(response.apiResponseBody);
  return u;
}

Future<(bool, String?)> updateMe(String field, dynamic value) async {
  try {
    final response = await client.patch('/users/me', body: {field: value});
    return (response.success, response.error);
  } catch (e) {
    print(e.toString());
    return (false, 'An error occured. Please try again later');
  }
}

Future<UserPreferences> fetchMyPreferences() async {
  final response = await client.get('/users/me/preferences');
  final preferences = UserPreferences.fromJson(
    response.apiResponseBody['preferences'],
  );
  return preferences;
}

Future<(bool, String?)> updateMyPreferences(UserPreferences preferences) async {
  try {
    final response = await client.patch(
      '/users/me/preferences',
      body: preferences.toJson(),
    );
    return (response.success, response.error);
  } catch (e) {
    print(e.toString());
    return (false, 'An error occured. Please try again later');
  }
}

Future<dynamic> fetchMyGoals() async {
  final response = await client.get('/users/me/goals');
  return response.apiResponseBody;
}

Future<(bool, String?)> updateMyGoals(String focus, int experienceLevel) async {
  try {
    final response = await client.put(
      '/users/me/goals',
      body: {'focus': focus, 'experienceLevel': experienceLevel},
    );
    return (response.success, response.error);
  } catch (e) {
    print(e.toString());
    return (false, 'An error occured. Please try again later');
  }
}
