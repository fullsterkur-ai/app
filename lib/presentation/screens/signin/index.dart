// Sign-In Screen
//
// Supports both local email/password authentication and Google OAuth 2.0
// sign-in, routing authenticated users to /onboarding or /app.

import 'package:app/core/constants/theme/colors.dart';
import 'package:app/presentation/widgets/buttons.dart';
import 'package:app/presentation/widgets/heading.dart';
import 'package:app/presentation/widgets/inputs/base.dart';
import 'package:app/presentation/widgets/inputs/email_input.dart';
import 'package:app/presentation/widgets/inputs/password_input.dart';
import 'package:app/utils/notifications.dart';
import 'package:flutter/cupertino.dart';
import 'package:go_router/go_router.dart';
import 'package:app/services/auth.service.dart';
import 'package:toastification/toastification.dart';

class SigninScreen extends StatefulWidget {
  @override
  State<StatefulWidget> createState() => _SigninScreenState();
}

class _SigninScreenState extends State<SigninScreen> {
  final emailController = TextEditingController();
  final passwordController = TextEditingController();
  bool _isGoogleLoading = false;

  handleLogin() async {
    final email = emailController.text;
    final password = passwordController.text;
    bool success = false;
    String? err;
    (success, err) = await login(email, password);
    if (!mounted) return;
    if (!success)
      return showNotification(
        context,
        title: err ?? 'An error occured',
        type: ToastificationType.error,
      );
    context.go('/app');
  }

  // Launches Google OAuth flow and navigates based on onboarding completion.
  Future<void> handleGoogleLogin() async {
    if (_isGoogleLoading) return;
    setState(() => _isGoogleLoading = true);

    final (success, err, needsOnboarding) = await loginWithGoogle();
    if (!mounted) return;
    setState(() => _isGoogleLoading = false);

    if (!success) {
      showNotification(
        context,
        title: err ?? 'Google sign-in failed',
        type: ToastificationType.error,
      );
      return;
    }

    context.go(needsOnboarding ? '/onboarding' : '/app');
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    final horizontalPadding = width > 600 ? width * 0.25 : 20.0;

    return SafeArea(
      child: Padding(
        padding: EdgeInsetsGeometry.symmetric(
          vertical: 40,
          horizontal: horizontalPadding,
        ),
        child: ListenableBuilder(
          listenable: Listenable.merge([emailController, passwordController]),
          builder: (context, widget) => Column(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 40,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      PrimaryHeading(text: 'Welcome back!'),
                      Text(
                        'Sign in to continue',
                        style: TextStyle(color: AppColor.fonts.secondary),
                      ),
                    ],
                  ),
                  Column(
                    spacing: 50,
                    children: [
                      Column(
                        spacing: 14,
                        children: [
                          EmailInput(
                            inputProperties: InputProperties(
                              label: 'Email',
                              placeholder: 'jane.doe@example.com',
                              controller: emailController,
                            ),
                          ),
                          PasswordInput(
                            inputProperties: InputProperties(
                              label: 'Password',
                              placeholder: 'Enter your password',
                              controller: passwordController,
                            ),
                          ),
                        ],
                      ),
                      Column(
                        spacing: 10,
                        children: [
                          Button(
                            text: 'Sign in to Fullsterkur.AI',
                            disabled:
                                emailController.text.isEmpty ||
                                passwordController.text.isEmpty,
                            onTap: handleLogin,
                          ),
                          Row(
                            children: [
                              Expanded(
                                child: Container(
                                  height: 1,
                                  color: AppColor.fonts.secondary,
                                ),
                              ),
                              Padding(
                                padding: EdgeInsets.symmetric(horizontal: 8),
                                child: Text('or'),
                              ),
                              Expanded(
                                child: Container(
                                  height: 1,
                                  color: AppColor.fonts.secondary,
                                ),
                              ),
                            ],
                          ),
                          Button(
                            text: _isGoogleLoading
                                ? 'Signing in with Google...'
                                : 'Sign in with Google',
                            variant: ButtonVariant.secondary,
                            disabled: _isGoogleLoading,
                            onTap: handleGoogleLogin,
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),

              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text('Don\'t have an account? '),
                  MouseRegion(
                    cursor: SystemMouseCursors.click,
                    child: GestureDetector(
                      onTap: () => context.go('signup'),
                      child: Text(
                        ' Signup ',
                        style: TextStyle(color: AppColor.fonts.info),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
