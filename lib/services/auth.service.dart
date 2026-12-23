import 'package:app/core/auth_state.dart';
import 'package:app/core/clients/api.dart';

final client = ApiClient();

Future<(bool, String?)> login(String email, String password) async {
  try {
    final response = await client.post(
      '/auth/login',
      body: {'email': email, 'password': password},
    );

    if (response.success) {
      final token = response.apiResponseBody['token'];
      final saved = await AuthState.instance.saveLogin(token);
      if (!saved) return (false, 'Login failed, please try again');
      return (true, '');
    }

    return (false, response.error);
  } catch (e) {
    return (false, 'An error occured, please try again later');
  }
}

Future<(bool, String?)> updatePassword(String password) async {
  try {
    final response = await client.patch(
      '/auth/password',
      body: {'password': password},
    );
    return (response.success, response.error);
  } catch (e) {
    return (false, 'An error occured, please try again later');
  }
}

Future<void> logout() async {
  await AuthState.instance.logout();
}
