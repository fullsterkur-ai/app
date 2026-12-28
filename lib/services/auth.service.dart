// Authentication Service (Frontend)
//
// Manages local email/password login, Google OAuth 2.0 sign-in/sign-up via
// google_sign_in + BFF POST /auth/google, password updates, and session logout.

import 'package:app/core/auth_state.dart';
import 'package:app/core/clients/api.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';

final client = ApiClient();

const String _googleClientId = String.fromEnvironment('GOOGLE_CLIENT_ID');
const String _googleServerClientId = String.fromEnvironment(
  'GOOGLE_SERVER_CLIENT_ID',
);

/// Builds a platform-aware GoogleSignIn instance using compile-time
/// --dart-define client IDs (GOOGLE_CLIENT_ID for Web, GOOGLE_SERVER_CLIENT_ID for mobile).
GoogleSignIn _createGoogleSignIn() {
  return GoogleSignIn(
    scopes: const <String>['email', 'profile'],
    clientId: kIsWeb && _googleClientId.isNotEmpty ? _googleClientId : null,
    serverClientId: !kIsWeb && _googleServerClientId.isNotEmpty
        ? _googleServerClientId
        : null,
  );
}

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

/// Signs in or signs up via Google OAuth 2.0 and exchanges the Google token
/// for a BFF JWT at POST /auth/google.
/// Returns (success, errorMessage, needsOnboarding).
Future<(bool, String?, bool)> loginWithGoogle() async {
  try {
    if (kIsWeb && _googleClientId.isEmpty) {
      return (
        false,
        'GOOGLE_CLIENT_ID is not configured in config.json',
        false,
      );
    }

    final googleSignIn = _createGoogleSignIn();
    final account = await googleSignIn.signIn();
    if (account == null) {
      return (false, 'Google sign-in was cancelled', false);
    }

    final auth = await account.authentication;
    if (auth.idToken == null && auth.accessToken == null) {
      return (false, 'Could not retrieve Google authentication token', false);
    }

    final response = await client.post(
      '/auth/google',
      body: <String, dynamic>{
        if (auth.idToken != null) 'idToken': auth.idToken,
        if (auth.accessToken != null) 'accessToken': auth.accessToken,
      },
    );

    if (response.success) {
      final body = response.apiResponseBody;
      final token = body['token'] as String?;
      if (token == null || token.isEmpty) {
        return (false, 'Login failed, please try again', false);
      }

      final saved = await AuthState.instance.saveLogin(token);
      if (!saved) return (false, 'Login failed, please try again', false);

      final isNewUser = body['isNewUser'] == true;
      final onboarded = body['onboarded'] == true;
      return (true, '', isNewUser || !onboarded);
    }

    return (false, response.error ?? 'Google sign-in failed', false);
  } catch (e) {
    return (false, 'Google sign-in failed, please try again later', false);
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
  try {
    final googleSignIn = _createGoogleSignIn();
    if (await googleSignIn.isSignedIn()) {
      await googleSignIn.signOut();
    }
  } catch (_) {}
  await AuthState.instance.logout();
}
