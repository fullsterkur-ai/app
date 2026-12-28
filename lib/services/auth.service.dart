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
      final body = response.apiResponseBody;
      final saved = await AuthState.instance.saveLogin(
        body['token'],
        body['refreshToken'],
      );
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
    // the old refresh tokens stop working, so save the new ones
    final body = response.apiResponseBody;
    if (body is Map) {
      await AuthState.instance.saveLogin(body['token'], body['refreshToken']);
    }
    return (response.success, response.error);
  } catch (e) {
    return (false, 'An error occured, please try again later');
  }
}

Future<void> logout() async {
  await AuthState.instance.logout();
}
