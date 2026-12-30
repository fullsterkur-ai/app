import 'package:app/core/auth_state.dart';
import 'package:app/core/constants/theme/colors.dart';
import 'package:app/core/constants/theme/fonts.dart';
import 'package:app/core/navigation/router.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_web_plugins/url_strategy.dart';
import 'package:provider/provider.dart';
import 'package:toastification/toastification.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  usePathUrlStrategy();
  WidgetsBinding.instance.addObserver(AuthState.instance);
  runApp(const App());
}

class App extends StatelessWidget {
  const App({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<AuthState>.value(
      value: AuthState.instance,
      child: WidgetsApp.router(
        color: AppColor.background,
        debugShowCheckedModeBanner: false,
        routerConfig: appRouter,
        builder: (context, child) => ColoredBox(
          color: AppColor.background,
          child: DefaultTextStyle(
            style: TextStyle(
              color: AppColor.fonts.primary,
              fontSize: AppFont.normal,
              fontFamily: 'Rubik',
            ),
            child: Localizations(
              locale: const Locale('en'),
              delegates: const [
                DefaultWidgetsLocalizations.delegate,
                DefaultCupertinoLocalizations.delegate,
                DefaultMaterialLocalizations.delegate,
              ],
              child: ToastificationWrapper(child: child!),
            ),
          ),
        ),
      ),
    );
  }
}
