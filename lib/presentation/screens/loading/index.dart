import 'package:app/core/auth_state.dart';
import 'package:app/presentation/widgets/branding.dart';
import 'package:app/presentation/widgets/loading.dart';
import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

class LoadingScreen extends StatefulWidget {
  @override
  State<StatefulWidget> createState() => _LoadingScreenState();
}

class _LoadingScreenState extends State<LoadingScreen> {
  @override
  void initState() {
    super.initState();
    goToStartPage();
  }

  Future<void> goToStartPage() async {
    final auth = context.read<AuthState>();
    await Future.delayed(const Duration(seconds: 1)); // show the splash screen
    final loggedIn = await auth.checkLogin();
    if (!mounted) return;

    if (loggedIn) {
      context.go('/app');
    } else {
      context.go('/signin');
    }
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: EdgeInsetsGeometry.only(top: 150, bottom: 150),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Column(children: [AppIcon(height: 160), AppLogo()]),
            CircularLoadingWidget(radius: 10),
          ],
        ),
      ),
    );
  }
}
