import 'package:app/core/constants/theme/colors.dart';
import 'package:app/core/constants/theme/fonts.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

/// Mirrors the real application root from `lib/main.dart`.
///
/// The app runs on [WidgetsApp.router], not `MaterialApp`: there is no Material
/// `Theme` and no `Material` ancestor anywhere above a screen. Wrapping a
/// screen in `MaterialApp` (or a `Scaffold`) for a test hands it a Material
/// ancestor the real app never provides, so Material-only widgets such as
/// `Switch`, `ActionChip`, `ChoiceChip` and `ListTile` pass in tests and then
/// throw "No Material widget found" on a device. Mounting screens through the
/// helpers below keeps the widget tests honest about that.
///
/// Note what the real root *does* provide, because screens rely on it:
/// the background colour, the root `DefaultTextStyle` (Rubik / AppFont.normal
/// / AppColor.fonts.primary) and `Localizations` including
/// `DefaultMaterialLocalizations`, which is what makes `showTimePicker` and
/// friends usable without a `MaterialApp`.
Widget _chrome(Widget? child) => ColoredBox(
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
      child: child ?? const SizedBox.shrink(),
    ),
  ),
);

/// Hosts a single [home] screen under the same root the app really uses.
Widget appRoot(Widget home) => WidgetsApp(
  color: AppColor.background,
  debugShowCheckedModeBanner: false,
  pageRouteBuilder: <T>(RouteSettings settings, WidgetBuilder builder) =>
      PageRouteBuilder<T>(
        settings: settings,
        pageBuilder: (context, _, _) => builder(context),
      ),
  builder: (context, child) => _chrome(child),
  home: home,
);

/// Router variant, for screens reached through a real [RouterConfig].
Widget appRouterRoot(RouterConfig<Object> routerConfig) => WidgetsApp.router(
  color: AppColor.background,
  debugShowCheckedModeBanner: false,
  routerConfig: routerConfig,
  builder: (context, child) => _chrome(child),
);
