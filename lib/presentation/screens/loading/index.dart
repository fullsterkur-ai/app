import 'package:app/core/clients/secure_storage.dart';
import 'package:app/presentation/widgets/branding.dart';
import 'package:app/presentation/widgets/loading.dart';
import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

class LoadingScreen extends StatefulWidget {
  const LoadingScreen({super.key});

  @override
  State<StatefulWidget> createState() => _LoadingScreenState();
}

class _LoadingScreenState extends State<LoadingScreen> {
  @override
  void initState() {
    super.initState();
    _resolveStartRoute();
  }

  Future<void> _resolveStartRoute() async {
    String? token;
    try {
      token = await SecureStorage.instance.getToken();
    } catch (_) {
      token = null;
    }
    if (!mounted) return;
    context.go(token == null ? '/signup' : '/app');
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.only(top: 150, bottom: 150),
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
