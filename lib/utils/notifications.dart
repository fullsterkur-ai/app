import 'package:app/core/constants/theme/colors.dart';
import 'package:flutter/widgets.dart';
import 'package:toastification/toastification.dart';

void showNotification(
  BuildContext context, {
  required String title,
  ToastificationType type = ToastificationType.info,
}) {
  toastification.dismissAll();
  toastification.show(
    context: context,
    title: Text(title),
    type: type,
    style: ToastificationStyle.flat,
    backgroundColor: AppColor.background,
    foregroundColor: AppColor.fonts.secondary,
    borderSide: BorderSide(color: AppColor.secondary),
    autoCloseDuration: Duration(seconds: 4),
    alignment: Alignment.bottomCenter,
  );
}

/// Returns the value the sheet is popped with, so callers can react to what
/// the athlete picked (`Navigator.pop(context, value)`).
Future<T?> showAppBottomSheet<T>(
  BuildContext context, {
  required Widget child,
}) {
  return showGeneralDialog<T>(
    context: context,
    barrierDismissible: true,
    barrierLabel: '',
    barrierColor: const Color(0x88000000),
    transitionDuration: const Duration(milliseconds: 250),
    pageBuilder: (_, __, ___) => const SizedBox.shrink(),
    transitionBuilder: (context, animation, _, __) {
      final curved = CurvedAnimation(parent: animation, curve: Curves.easeOut);
      return SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, 1),
          end: Offset.zero,
        ).animate(curved),
        child: Align(
          alignment: Alignment.bottomCenter,
          child: MediaQuery.removePadding(
            context: context,
            removeTop: true,
            child: Container(
              width: double.infinity,
              padding: EdgeInsets.fromLTRB(
                20,
                20,
                20,
                MediaQuery.viewInsetsOf(context).bottom + 20,
              ),
              decoration: const BoxDecoration(
                color: AppColor.secondary,
                borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
              ),
              child: child,
            ),
          ),
        ),
      );
    },
  );
}
