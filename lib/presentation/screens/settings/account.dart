import 'package:app/core/constants/theme/colors.dart';
import 'package:app/models/user.dart';
import 'package:app/presentation/screens/settings/widgets/tappable_field.dart';
import 'package:app/presentation/widgets/buttons.dart';
import 'package:app/presentation/widgets/container.dart';
import 'package:app/presentation/widgets/heading.dart';
import 'package:app/presentation/widgets/inputs/base.dart';
import 'package:app/presentation/widgets/inputs/text_input.dart';
import 'package:app/presentation/widgets/profilePicture.dart';
import 'package:app/presentation/widgets/radio.dart';
import 'package:app/services/user.service.dart';
import 'package:app/utils/datetime.dart';
import 'package:app/utils/notifications.dart';
import 'package:app/utils/strings.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart' hide Radio;
import 'package:toastification/toastification.dart';

class AccountSettingsScreen extends StatefulWidget {
  const AccountSettingsScreen({super.key});

  @override
  State<AccountSettingsScreen> createState() => _AccountSettingsScreenState();
}

class _AccountSettingsScreenState extends State<AccountSettingsScreen> {
  late Future<User> user = fetchMe();

  Future<void> updateUserField(String field, dynamic value) async {
    if (field == 'username') field = 'name';
    bool success = false;
    String? err;

    (success, err) = await updateMe({field: value.toString()});

    if (!success) {
      return showNotification(
        context,
        title: err ?? 'An error occured',
        type: ToastificationType.error,
      );
    } else {
      return showNotification(context, title: 'Profile updated!');
    }
  }

  @override
  Widget build(BuildContext context) {
    void handleField(
      String fieldName,
      String fieldType,
      dynamic value, {
      List<String> options = const [],
    }) {
      dynamic pending = value;
      final controller = TextEditingController(
        text: fieldType == 'text' ? value.toString() : '',
      );

      showAppBottomSheet(
        context,
        child: StatefulBuilder(
          builder: (sheetContext, setSheetState) => Column(
            mainAxisSize: MainAxisSize.min,
            spacing: 32,
            children: [
              Column(
                spacing: 14,
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.start,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TertiaryHeading(
                    text: 'Update ${capitalizeFirstLetter(fieldName)}',
                  ),
                  switch (fieldType) {
                    'text' => TextInput(
                      inputProperties: InputProperties(controller: controller),
                    ),
                    'datetime' => SizedBox(
                      height: 200,
                      child: CupertinoDatePicker(
                        initialDateTime: value is DateTime ? value : null,
                        onDateTimeChanged: (date) => pending = date,
                        mode: CupertinoDatePickerMode.date,
                      ),
                    ),
                    'select' => Column(
                      spacing: 14,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        for (final option in options)
                          Radio<String>(
                            label: capitalizeFirstLetter(option),
                            value: option,
                            groupValue: pending,
                            onChanged: (v) => setSheetState(() => pending = v),
                          ),
                      ],
                    ),
                    String() => throw UnimplementedError(),
                  },
                ],
              ),
              Button(
                text: 'Update',
                onTap: () async {
                  await updateUserField(
                    fieldName,
                    fieldType == 'text' ? controller.text : pending,
                  );
                  if (!sheetContext.mounted) return;
                  Navigator.of(sheetContext).pop();
                  setState(() {
                    user = fetchMe();
                  });
                },
              ),
            ],
          ),
        ),
      );
    }

    return SingleChildScrollView(
      padding: const EdgeInsetsGeometry.symmetric(vertical: 40, horizontal: 20),
      child: FutureBuilder(
        future: user,
        builder: (context, snapshot) {
          if (snapshot.hasData && snapshot.data != null) {
            final user = snapshot.data!;
            return Column(
              spacing: 14,
              crossAxisAlignment: CrossAxisAlignment.stretch,

              children: [
                AppContainer(
                  child: Row(
                    spacing: 20,
                    children: [
                      ProfilePicture(user, size: 40),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        spacing: 4,
                        children: [
                          Text(
                            user.name,
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          Text(user.email),
                          Text(
                            'Member since ${user.createdAt != null ? formatDate(user.createdAt!) : ''}',
                            style: TextStyle(
                              color: AppColor.fonts.secondary,
                              fontWeight: FontWeight.w100,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                AppContainer(
                  child: Column(
                    spacing: 5,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      TappableField(
                        name: 'Username',
                        value: user.name,
                        action: () =>
                            handleField('username', 'text', user.name),
                      ),
                      Divider(color: AppColor.fonts.secondary, thickness: 0.2),
                      TappableField(
                        name: 'Birthdate',
                        value: user.birthdate != null
                            ? formatDate(user.birthdate!)
                            : '',
                        action: () => handleField(
                          'birthdate',
                          'datetime',
                          user.birthdate,
                        ),
                      ),
                      Divider(color: AppColor.fonts.secondary, thickness: 0.2),
                      TappableField(
                        name: 'Gender',
                        value: capitalizeFirstLetter(
                          user.gender?.name ?? 'other',
                        ),
                        action: () => handleField(
                          'gender',
                          'select',
                          user.gender?.name ?? 'other',
                          options: ['male', 'female', 'other'],
                        ),
                      ),
                      Divider(color: AppColor.fonts.secondary, thickness: 0.2),
                      const TappableField(
                        name: 'Change password',
                        destination: '/settings/account/password',
                      ),
                    ],
                  ),
                ),
              ],
            );
          } else {
            return Text('Loading...');
          }
        },
      ),
    );
  }
}
