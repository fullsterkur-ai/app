import 'package:app/core/constants/theme/colors.dart';
import 'package:app/core/constants/theme/fonts.dart';
import 'package:app/core/navigation/router.dart';
import 'package:app/presentation/screens/diary/diary_shell.dart';
import 'package:flutter/material.dart';
import 'package:flutter_web_plugins/url_strategy.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  usePathUrlStrategy();
  runApp(const App());
}

class App extends StatelessWidget {
  const App({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        fontFamily: 'Rubik',
        scaffoldBackgroundColor: AppColor.background,
        colorScheme: const ColorScheme.dark(
          primary: AppColor.primary,
          onPrimary: Colors.white,
          surface: AppColor.secondary,
        ),
        dialogTheme: DialogThemeData(backgroundColor: AppColor.secondary),
        bottomSheetTheme: BottomSheetThemeData(
          backgroundColor: AppColor.secondary,
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: AppColor.background,
          labelStyle: TextStyle(
            fontFamily: 'Rubik',
            color: AppColor.fonts.secondary,
          ),
          hintStyle: TextStyle(
            fontFamily: 'Rubik',
            color: AppColor.fonts.secondary,
          ),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 12,
            vertical: 12,
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: const BorderSide(color: AppColor.secondary),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: const BorderSide(color: AppColor.primary),
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: const BorderSide(color: AppColor.secondary),
          ),
        ),
      ),
      color: AppColor.background,
      debugShowCheckedModeBanner: false,
      routerConfig: appRouter,
      builder: (context, child) => DiaryHost(
        child: ColoredBox(
          color: AppColor.background,
          child: DefaultTextStyle(
            style: TextStyle(
              color: AppColor.fonts.primary,
              fontSize: AppFont.normal,
              fontFamily: 'Rubik',
            ),
            child: child!,
          ),
        ),
      ),
    );
  }
}
