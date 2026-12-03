import 'package:app/presentation/widgets/buttons.dart';
import 'package:app/presentation/widgets/inputs/base.dart';
import 'package:app/presentation/widgets/inputs/password_input.dart';
import 'package:app/services/auth.service.dart';
import 'package:app/utils/notifications.dart';
import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';
import 'package:toastification/toastification.dart';

class AccountPasswordSettingScreen extends StatefulWidget {
  const AccountPasswordSettingScreen({super.key});

  @override
  State<StatefulWidget> createState() => _AccountPasswordSettingScreenState();
}

class _AccountPasswordSettingScreenState
    extends State<AccountPasswordSettingScreen> {
  final passwordController = TextEditingController();
  final confirmPasswordController = TextEditingController();

  void handleCancel() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/settings');
    }
  }

  Future<void> handleUpdate() async {
    final String password = passwordController.text;
    final String confirmPassword = confirmPasswordController.text;

    if (password != confirmPassword) {
      return showNotification(
        context,
        title: 'Password and confirmation password should match',
        type: ToastificationType.error,
      );
    }

    bool success = false;
    String? err;

    (success, err) = await updatePassword(password);

    if (!success) {
      return showNotification(
        context,
        title: err ?? 'An error occured',
        type: ToastificationType.error,
      );
    } else {
      return showNotification(context, title: 'Password updated!');
    }
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsetsGeometry.symmetric(vertical: 40, horizontal: 20),
      child: ListenableBuilder(
        listenable: Listenable.merge([
          passwordController,
          confirmPasswordController,
        ]),
        builder: (context, child) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 14,
          children: [
            PasswordInput(
              inputProperties: InputProperties(
                label: 'New password',
                controller: passwordController,
              ),
            ),
            PasswordInput(
              inputProperties: InputProperties(
                label: 'Confirm new password',
                controller: confirmPasswordController,
              ),
            ),
            Button(
              text: 'Update password',
              variant: ButtonVariant.danger_primary,
              disabled:
                  passwordController.text.isEmpty ||
                  confirmPasswordController.text.isEmpty,
              onTap: handleUpdate,
            ),
            Button(
              text: 'Cancel',
              variant: ButtonVariant.secondary,
              onTap: handleCancel,
            ),
          ],
        ),
      ),
    );
  }
}
