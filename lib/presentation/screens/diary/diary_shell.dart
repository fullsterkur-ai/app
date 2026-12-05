import 'package:app/core/clients/secure_storage.dart';
import 'package:app/core/constants/theme/colors.dart';
import 'package:app/core/navigation/router.dart';
import 'package:app/presentation/widgets/buttons.dart';
import 'package:app/presentation/widgets/heading.dart';
import 'package:app/services/athlete_diary.dart';
import 'package:flutter/material.dart';

/// Keeps a single [DiaryScope] mounted above the root router for the whole app
/// lifecycle so every diary feature screen can read and write the athlete diary
/// without each route re-opening it.
///
/// The diary is loaded only on authenticated routes and cleared on sign-out; a
/// failed load offers retry or re-sign-in. This shell adds no chrome of its own
/// to Seniru's screens — feature-specific UI (reminders bell, etc.) lives in the
/// feature that owns it.
class DiaryHost extends StatefulWidget {
  const DiaryHost({super.key, required this.child});

  final Widget child;

  @override
  State<DiaryHost> createState() => _DiaryHostState();
}

class _DiaryHostState extends State<DiaryHost> {
  static final AthleteDiary _emptyDiary = AthleteDiary((_) async {});

  AthleteDiary _diary = _emptyDiary;
  String? _loadedToken;
  Future<void>? _inFlight;
  bool _loading = false;
  Object? _error;

  @override
  void initState() {
    super.initState();
    appRouter.routerDelegate.addListener(_onRouteChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) => _syncForCurrentRoute());
  }

  @override
  void dispose() {
    appRouter.routerDelegate.removeListener(_onRouteChanged);
    super.dispose();
  }

  void _onRouteChanged() {
    if (mounted) setState(() {});
    _syncForCurrentRoute();
  }

  bool _isPublicLocation(String location) =>
      location == '/loading' ||
      location == '/signin' ||
      location == '/signup' ||
      location == '/components';

  String _currentLocation() {
    final config = appRouter.routerDelegate.currentConfiguration;
    if (config.isEmpty) return '/loading';
    return config.uri.path;
  }

  Future<void> _syncForCurrentRoute() async {
    final location = _currentLocation();
    if (_isPublicLocation(location)) {
      String? token;
      try {
        token = await SecureStorage.instance.getToken();
      } catch (_) {
        token = null;
      }
      if (token == null && (_loadedToken != null || _error != null)) {
        if (!mounted) return;
        setState(() {
          _diary = _emptyDiary;
          _loadedToken = null;
          _error = null;
          _loading = false;
        });
      }
      return;
    }

    await _ensureLoaded();
  }

  Future<void> _ensureLoaded({bool force = false}) async {
    if (_inFlight != null) return _inFlight;
    final task = _loadDiary(force: force);
    _inFlight = task;
    try {
      await task;
    } finally {
      if (identical(_inFlight, task)) {
        _inFlight = null;
      }
    }
  }

  Future<void> _loadDiary({bool force = false}) async {
    String? token;
    try {
      token = await SecureStorage.instance.getToken();
    } catch (_) {
      token = null;
    }
    if (token == null) {
      if (!mounted) return;
      setState(() {
        _diary = _emptyDiary;
        _loadedToken = null;
        _error = null;
        _loading = false;
      });
      return;
    }
    if (!force && token == _loadedToken && _error == null) {
      return;
    }

    if (mounted) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }

    try {
      final opened = await AthleteDiary.open();
      if (!mounted) return;
      setState(() {
        _diary = opened;
        _loadedToken = token;
        _loading = false;
        _error = null;
      });
    } on FormatException {
      await SecureStorage.instance.removeToken();
      if (!mounted) return;
      setState(() {
        _diary = _emptyDiary;
        _loadedToken = null;
        _loading = false;
        _error = null;
      });
      appRouter.go('/signin');
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = error;
      });
    }
  }

  Future<void> _signInAgain() async {
    await SecureStorage.instance.removeToken();
    if (!mounted) return;
    setState(() {
      _diary = _emptyDiary;
      _loadedToken = null;
      _loading = false;
      _error = null;
    });
    appRouter.go('/signin');
  }

  @override
  Widget build(BuildContext context) {
    final location = _currentLocation();
    final onAuthenticatedRoute = !_isPublicLocation(location);
    final showLoading =
        onAuthenticatedRoute && _loading && _loadedToken == null;
    final showError = onAuthenticatedRoute && _error != null;

    return DiaryScope(
      diary: _diary,
      child: Stack(
        fit: StackFit.expand,
        children: [
          widget.child,
          if (showLoading)
            const ColoredBox(
              color: AppColor.background,
              child: Center(
                child: CircularProgressIndicator(color: AppColor.primary),
              ),
            ),
          if (showError)
            ColoredBox(
              color: AppColor.background,
              child: SafeArea(
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      spacing: 12,
                      children: [
                        SecondaryHeading(text: 'Could not load your diary'),
                        Text(
                          'Check your connection and try again.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: AppColor.fonts.secondary),
                        ),
                        Button(
                          text: 'Try again',
                          onTap: () => _ensureLoaded(force: true),
                        ),
                        Button(
                          text: 'Sign in again',
                          variant: ButtonVariant.secondary,
                          onTap: _signInAgain,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
